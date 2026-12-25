//! The shape of the wavefront's GPU buffers (REQ-GPU-005), shared by the backends. The layout is
//! mirrored in `shaders/include/wf_state.slang`.

use crate::pack::MAX_DEPTH_CAP;

/// Path-state words per path (`WF_BASE` in `wf_state.slang`).
pub const BASE_WORDS: usize = 20;
/// More words per path when the lighting AOVs are on.
pub const SPLIT_WORDS: usize = 17;
/// Closest-hit record words per path (`WF_HIT_WORDS`: inst, prim, t, b1, b2).
pub const HIT_WORDS: usize = 5;
/// Deferred shadow queue record words per ray (`WF_SHADOW_WORDS`: 48 bytes).
pub const SHADOW_WORDS: usize = 12;
/// Threads per group of the extend, shade, and shadow kernels (`WF_GROUP`).
pub const GROUP: u32 = 64;
/// Byte offset inside `args` for the deferred shadow dispatch arguments.
pub const SHADOW_ARGS_BYTE_OFFSET: usize = (MAX_DEPTH_CAP as usize) * 12;

/// Byte sizes of the buffers one accumulation's wavefront needs.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Sizes {
    pub state: usize,
    /// Closest-hit records: 5 words per path (includes hardware barycentrics).
    pub hits: usize,
    /// Each of the two path queues.
    pub queue: usize,
    /// Live paths per depth plus shadow ray count slot.
    pub counts: usize,
    /// Indirect dispatch arguments, 3 words per depth plus shadow args.
    pub args: usize,
    /// Deferred shadow ray queue (12 words per path, allocated when deferred shadows run).
    pub shadows: usize,
}

impl Sizes {
    pub fn new(paths: usize, lighting: bool) -> Self {
        let words = BASE_WORDS + if lighting { SPLIT_WORDS } else { 0 };
        let depth = MAX_DEPTH_CAP as usize;
        Self {
            state: paths * words * 4,
            hits: paths * HIT_WORDS * 4,
            queue: paths * 4,
            counts: (depth + 2) * 4,
            args: (depth + 1) * 12,
            shadows: if lighting {
                4
            } else {
                paths * SHADOW_WORDS * 4
            },
        }
    }

    pub fn total(&self) -> usize {
        self.state + self.hits + 2 * self.queue + self.counts + self.args + self.shadows
    }
}

/// Which stages one bounce depth runs, in order: adaptive sampling first selects the pixels at
/// depth 0, then every depth sizes its dispatch, finds the closest hits, shades, and optionally
/// traces deferred NEE shadow rays.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Stage {
    Select,
    Args,
    Extend,
    Shade,
    ShadowArgs,
    Shadow,
}

impl Stage {
    pub fn of_depth(depth: usize, adaptive: bool) -> impl Iterator<Item = Stage> {
        Self::of_depth_with_shadow(depth, adaptive, false)
    }

    pub fn of_depth_with_shadow(
        depth: usize,
        adaptive: bool,
        deferred_shadow: bool,
    ) -> impl Iterator<Item = Stage> {
        (depth == 0 && adaptive)
            .then_some(Stage::Select)
            .into_iter()
            .chain([Stage::Args, Stage::Extend, Stage::Shade])
            .chain(
                deferred_shadow
                    .then_some([Stage::ShadowArgs, Stage::Shadow])
                    .into_iter()
                    .flatten(),
            )
    }

    /// Stage-timing bucket: 0 is extend/shadow ray tracing (with dispatch sizing), 1 shade.
    pub fn timing_slot(self) -> usize {
        usize::from(self == Stage::Shade)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sizes_follow_the_path_count() {
        let s = Sizes::new(100, false);
        assert_eq!(s.state, 100 * BASE_WORDS * 4);
        assert_eq!(
            Sizes::new(100, true).state,
            100 * (BASE_WORDS + SPLIT_WORDS) * 4
        );
        assert_eq!(
            s.total(),
            100 * BASE_WORDS * 4
                + 100 * HIT_WORDS * 4
                + 800
                + (MAX_DEPTH_CAP as usize + 2) * 4
                + (MAX_DEPTH_CAP as usize + 1) * 12
                + 100 * SHADOW_WORDS * 4
        );
    }

    #[test]
    fn adaptive_sampling_adds_select_at_depth_zero_only() {
        assert_eq!(Stage::of_depth(0, true).count(), 4);
        assert_eq!(Stage::of_depth(0, false).count(), 3);
        assert_eq!(Stage::of_depth(3, true).count(), 3);
        assert_eq!(Stage::of_depth_with_shadow(0, false, true).count(), 5);
    }
}
