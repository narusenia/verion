//! Render Graph (pass DAG, topological scheduling, resource lifetime intervals, and GPU timings).

use std::fmt;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct ResourceId(pub usize);

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct PassId(pub usize);

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum TextureFormat {
    Depth32Float,
    /// Visibility Buffer payload: `(instance_id, primitive_id)`.
    Rg32Uint,
    Rgba16Float,
    Rgba32Float,
    /// Screen-space motion vector `(prev_x - cur_x, prev_y - cur_y)`.
    Rg16Float,
    R32Uint,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ResourceKind {
    Texture {
        format: TextureFormat,
        width: u32,
        height: u32,
    },
    Buffer {
        bytes: usize,
    },
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ResourceDesc {
    pub name: String,
    pub kind: ResourceKind,
    /// External (imported or persistent) resources are not aliased as transients.
    pub external: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PassKind {
    Raster,
    Compute,
    Blit,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct PassDesc {
    pub name: String,
    pub kind: PassKind,
    pub reads: Vec<ResourceId>,
    pub writes: Vec<ResourceId>,
}

/// Inclusive pass execution index span `[first, last]` during which a resource must remain live.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct ResourceLifetime {
    pub resource: ResourceId,
    pub first: usize,
    pub last: usize,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum GraphError {
    InvalidResource(ResourceId),
    CycleDetected,
}

impl fmt::Display for GraphError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidResource(id) => write!(f, "unknown render graph resource {:?}", id.0),
            Self::CycleDetected => write!(f, "render graph contains a dependency cycle"),
        }
    }
}

impl std::error::Error for GraphError {}

/// Validated, topologically sorted Render Graph with transient resource lifetimes.
#[derive(Clone, Debug)]
pub struct CompiledGraph {
    pub order: Vec<PassId>,
    pub passes: Vec<PassDesc>,
    pub resources: Vec<ResourceDesc>,
    pub lifetimes: Vec<ResourceLifetime>,
}

impl CompiledGraph {
    pub fn pass(&self, id: PassId) -> &PassDesc {
        &self.passes[id.0]
    }

    pub fn resource(&self, id: ResourceId) -> &ResourceDesc {
        &self.resources[id.0]
    }
}

/// Declarative builder for one frame's pass DAG.
#[derive(Clone, Debug, Default)]
pub struct RenderGraph {
    resources: Vec<ResourceDesc>,
    passes: Vec<PassDesc>,
}

impl RenderGraph {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn add_transient(&mut self, name: impl Into<String>, kind: ResourceKind) -> ResourceId {
        let id = ResourceId(self.resources.len());
        self.resources.push(ResourceDesc {
            name: name.into(),
            kind,
            external: false,
        });
        id
    }

    pub fn add_external(&mut self, name: impl Into<String>, kind: ResourceKind) -> ResourceId {
        let id = ResourceId(self.resources.len());
        self.resources.push(ResourceDesc {
            name: name.into(),
            kind,
            external: true,
        });
        id
    }

    pub fn add_pass(
        &mut self,
        name: impl Into<String>,
        kind: PassKind,
        reads: impl Into<Vec<ResourceId>>,
        writes: impl Into<Vec<ResourceId>>,
    ) -> PassId {
        let id = PassId(self.passes.len());
        self.passes.push(PassDesc {
            name: name.into(),
            kind,
            reads: reads.into(),
            writes: writes.into(),
        });
        id
    }

    /// Validates resource references, builds write-before-read / write-after-write edges in
    /// declaration order, topologically sorts passes (Kahn's algorithm preserving declaration order
    /// on ties), and computes resource lifetime intervals.
    pub fn compile(&self) -> Result<CompiledGraph, GraphError> {
        let n_res = self.resources.len();
        let n_pass = self.passes.len();
        for p in &self.passes {
            for &r in p.reads.iter().chain(&p.writes) {
                if r.0 >= n_res {
                    return Err(GraphError::InvalidResource(r));
                }
            }
        }

        // Track last writer and active readers per resource in declaration order to build DAG edges.
        let mut adj: Vec<Vec<usize>> = vec![Vec::new(); n_pass];
        let mut indeg: Vec<usize> = vec![0; n_pass];
        let mut last_writer: Vec<Option<usize>> = vec![None; n_res];
        let mut last_readers: Vec<Vec<usize>> = vec![Vec::new(); n_res];

        let mut add_edge = |from: usize, to: usize| {
            if from != to && !adj[from].contains(&to) {
                adj[from].push(to);
                indeg[to] += 1;
            }
        };

        for (pi, p) in self.passes.iter().enumerate() {
            for &r in &p.reads {
                if let Some(w) = last_writer[r.0] {
                    add_edge(w, pi);
                }
            }
            for &w in &p.writes {
                if let Some(prev_w) = last_writer[w.0] {
                    add_edge(prev_w, pi);
                }
                for &reader in &last_readers[w.0] {
                    add_edge(reader, pi);
                }
            }
            for &r in &p.reads {
                if !last_readers[r.0].contains(&pi) {
                    last_readers[r.0].push(pi);
                }
            }
            for &w in &p.writes {
                last_writer[w.0] = Some(pi);
                last_readers[w.0].clear();
            }
        }

        // Kahn's algorithm picking lowest PassId first for deterministic tie-breaking.
        let mut ready: Vec<usize> = (0..n_pass).filter(|&i| indeg[i] == 0).collect();
        let mut order = Vec::with_capacity(n_pass);
        while !ready.is_empty() {
            ready.sort_unstable();
            let u = ready.remove(0);
            order.push(PassId(u));
            for &v in &adj[u] {
                indeg[v] -= 1;
                if indeg[v] == 0 {
                    ready.push(v);
                }
            }
        }
        if order.len() != n_pass {
            return Err(GraphError::CycleDetected);
        }

        // Resource lifetimes in compiled execution-order indices.
        let mut first_use: Vec<Option<usize>> = vec![None; n_res];
        let mut last_use: Vec<Option<usize>> = vec![None; n_res];
        for (exec_idx, &pid) in order.iter().enumerate() {
            let p = &self.passes[pid.0];
            for &r in p.reads.iter().chain(&p.writes) {
                first_use[r.0] = Some(first_use[r.0].map_or(exec_idx, |f| f.min(exec_idx)));
                last_use[r.0] = Some(last_use[r.0].map_or(exec_idx, |l| l.max(exec_idx)));
            }
        }
        let lifetimes = (0..n_res)
            .filter_map(|i| match (first_use[i], last_use[i]) {
                (Some(first), Some(last)) => Some(ResourceLifetime {
                    resource: ResourceId(i),
                    first,
                    last,
                }),
                _ => None,
            })
            .collect();

        Ok(CompiledGraph {
            order,
            passes: self.passes.clone(),
            resources: self.resources.clone(),
            lifetimes,
        })
    }
}

/// GPU duration of one Render Graph pass (milliseconds).
#[derive(Clone, Debug)]
pub struct PassTiming {
    pub name: String,
    pub kind: PassKind,
    pub gpu_ms: f64,
}

/// Timing breakdown for one executed frame.
#[derive(Clone, Debug, Default)]
pub struct FrameTimings {
    pub passes: Vec<PassTiming>,
    pub total_gpu_ms: f64,
    pub cpu_ms: f64,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn compiles_vbuffer_resolve_stylize_dag_with_exact_lifetimes() {
        let mut g = RenderGraph::new();
        let depth = g.add_transient(
            "depth",
            ResourceKind::Texture {
                format: TextureFormat::Depth32Float,
                width: 1920,
                height: 1080,
            },
        );
        let vbuf = g.add_transient(
            "vbuffer",
            ResourceKind::Texture {
                format: TextureFormat::Rg32Uint,
                width: 1920,
                height: 1080,
            },
        );
        let lit = g.add_transient(
            "lighting",
            ResourceKind::Texture {
                format: TextureFormat::Rgba16Float,
                width: 1920,
                height: 1080,
            },
        );
        let out = g.add_external(
            "output",
            ResourceKind::Texture {
                format: TextureFormat::Rgba16Float,
                width: 1920,
                height: 1080,
            },
        );

        let p_vis = g.add_pass("visibility", PassKind::Raster, vec![], vec![depth, vbuf]);
        let p_res = g.add_pass("resolve", PassKind::Compute, vec![depth, vbuf], vec![lit]);
        let p_sty = g.add_pass("stylize", PassKind::Compute, vec![lit], vec![out]);

        let compiled = g.compile().unwrap();
        assert_eq!(compiled.order, vec![p_vis, p_res, p_sty]);
        assert_eq!(
            compiled.lifetimes,
            vec![
                ResourceLifetime {
                    resource: depth,
                    first: 0,
                    last: 1
                },
                ResourceLifetime {
                    resource: vbuf,
                    first: 0,
                    last: 1
                },
                ResourceLifetime {
                    resource: lit,
                    first: 1,
                    last: 2
                },
                ResourceLifetime {
                    resource: out,
                    first: 2,
                    last: 2
                },
            ]
        );
    }

    #[test]
    fn rejects_invalid_resource_reference() {
        let mut g = RenderGraph::new();
        g.add_pass("bad", PassKind::Compute, vec![ResourceId(99)], vec![]);
        assert_eq!(
            g.compile().unwrap_err(),
            GraphError::InvalidResource(ResourceId(99))
        );
    }
}
