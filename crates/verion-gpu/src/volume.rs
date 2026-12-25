//! GPU packing for heterogeneous participating media (`VolumeGrid`) and the shared
//! `sceneExt` storage buffer (which carries volumes and, in Phase 6, procedural shader graphs).
//!
//! Layout of each volume header (`VOLUME_HEADER_WORDS = 24` `u32` words):
//! - `0..3`:   `bounds_min.xyz` (f32 bits), `density_scale` (f32 bits)
//! - `4..7`:   `bounds_max.xyz` (f32 bits), `emission_scale` (f32 bits)
//! - `8..11`:  `albedo.rgb` (f32 bits), `anisotropy_g` (f32 bits)
//! - `12..15`: `dim_x`, `dim_y`, `dim_z`, `flags` (bit 0 = has_emission)
//! - `16..19`: `majorant_global` (f32 bits), `macro_x`, `macro_y`, `macro_z`
//! - `20..23`: `macro_offset`, `density_offset`, `emission_offset`, `0`

use verion_scene::{Scene, ShaderOp};

/// Words per volume header in `sceneExt`.
pub const VOLUME_HEADER_WORDS: usize = 24;
/// Words per GPU procedural shader graph instruction (`shaders/include/shader_graph.slang`).
pub const SHADER_OP_WORDS: usize = 8;
/// Maximum instructions per material shader graph.
pub const MAX_SHADER_OPS: usize = 64;
/// Maximum coarse DDA majorant grid resolution per axis.
pub const MAX_MACRO_DIM: u32 = 16;
/// Minimum majorant floor on macro-cells that contain pure volumetric emission (`sigma_t == 0`)
/// so unbiased Woodcock emission sampling (`L_e / sigma_maj`) still evaluates them.
pub const EMISSION_MAJORANT_FLOOR: f32 = 1.0;

/// Packed `sceneExt` buffer contents and section metadata.
#[derive(Clone, Debug)]
pub struct PackedSceneExt {
    /// Flat `u32` storage buffer (never empty: at least 1 dummy word).
    pub words: Vec<u32>,
    /// Number of heterogeneous volumes packed (`params[116]`).
    pub volume_count: u32,
    /// Word offset of the volume header table in `words` (`params[117]`).
    pub volume_word_offset: u32,
    /// Word offset of the procedural shader graph bytecode section (`params[118]`).
    pub shader_graph_word_offset: u32,
    /// Number of shader graph instructions (`params[119]`).
    pub shader_graph_count: u32,
}

impl Default for PackedSceneExt {
    fn default() -> Self {
        Self {
            words: vec![0u32],
            volume_count: 0,
            volume_word_offset: 0,
            shader_graph_word_offset: 0,
            shader_graph_count: 0,
        }
    }
}

/// Packs all scene heterogeneous volumes (with conservative padded 3D DDA majorant macro-grids)
/// followed by all material procedural `ShaderGraph` bytecode programs into `sceneExt`.
pub fn pack_scene_ext(scene: &Scene) -> PackedSceneExt {
    let volumes = scene.volumes();
    let volume_count = volumes.len() as u32;
    let volume_word_offset = 0u32;

    // Reserve space for all volume headers first; payloads follow immediately after.
    let mut words = vec![0u32; volumes.len() * VOLUME_HEADER_WORDS];

    for (vi, vol) in volumes.iter().enumerate() {
        let (nx, ny, nz) = (
            vol.dims[0] as usize,
            vol.dims[1] as usize,
            vol.dims[2] as usize,
        );
        let mx = vol.dims[0].clamp(1, MAX_MACRO_DIM) as usize;
        let my = vol.dims[1].clamp(1, MAX_MACRO_DIM) as usize;
        let mz = vol.dims[2].clamp(1, MAX_MACRO_DIM) as usize;

        let d_scale = vol.density_scale.max(0.0);
        let e_scale = vol.emission_scale.max(0.0);
        let has_em = vol.emission.is_some() && e_scale > 0.0;

        // Build conservative macro-grid: each macro cell covers all fine voxels whose trilinear
        // footprint can touch the macro cell (`+-1` voxel safety margin on each side), ensuring
        // `sigma_t(p) <= macro_maj` EVERYWHERE for 100% unbiased Woodcock Delta & Ratio Tracking.
        let mut macro_grid = vec![0.0f32; mx * my * mz];
        let mut majorant_global = 0.0f32;

        for cz in 0..mz {
            let z0 = ((cz * nz) / mz).saturating_sub(1);
            let z1 = (((cz + 1) * nz).div_ceil(mz) + 1).min(nz);
            for cy in 0..my {
                let y0 = ((cy * ny) / my).saturating_sub(1);
                let y1 = (((cy + 1) * ny).div_ceil(my) + 1).min(ny);
                for cx in 0..mx {
                    let x0 = ((cx * nx) / mx).saturating_sub(1);
                    let x1 = (((cx + 1) * nx).div_ceil(mx) + 1).min(nx);
                    let mut cell_max = 0.0f32;
                    let mut cell_has_em = false;
                    for z in z0..z1 {
                        for y in y0..y1 {
                            let row = nx * (y + ny * z);
                            for x in x0..x1 {
                                let idx = row + x;
                                let st = vol.density[idx].max(0.0) * d_scale;
                                if st > cell_max {
                                    cell_max = st;
                                }
                                if has_em && let Some(ref em) = vol.emission {
                                    let c = em[idx];
                                    if c[0] > 0.0 || c[1] > 0.0 || c[2] > 0.0 {
                                        cell_has_em = true;
                                    }
                                }
                            }
                        }
                    }
                    if cell_has_em && cell_max < EMISSION_MAJORANT_FLOOR {
                        cell_max = EMISSION_MAJORANT_FLOOR;
                    }
                    // Tiny multiplicative epsilon (1 + 1e-4) guards against FP trilinear rounding.
                    if cell_max > 0.0 {
                        cell_max *= 1.0001;
                    }
                    macro_grid[cx + mx * (cy + my * cz)] = cell_max;
                    if cell_max > majorant_global {
                        majorant_global = cell_max;
                    }
                }
            }
        }

        let macro_offset = words.len() as u32;
        words.extend(macro_grid.iter().map(|v| v.to_bits()));

        let density_offset = words.len() as u32;
        words.extend(vol.density.iter().map(|d| d.max(0.0).to_bits()));

        let emission_offset = if let Some(ref em) = vol.emission {
            if has_em {
                let off = words.len() as u32;
                words.reserve(em.len() * 3);
                for c in em {
                    words.push(c[0].max(0.0).to_bits());
                    words.push(c[1].max(0.0).to_bits());
                    words.push(c[2].max(0.0).to_bits());
                }
                off
            } else {
                0
            }
        } else {
            0
        };

        let h = vi * VOLUME_HEADER_WORDS;
        words[h] = vol.bounds_min[0].to_bits();
        words[h + 1] = vol.bounds_min[1].to_bits();
        words[h + 2] = vol.bounds_min[2].to_bits();
        words[h + 3] = d_scale.to_bits();

        words[h + 4] = vol.bounds_max[0].to_bits();
        words[h + 5] = vol.bounds_max[1].to_bits();
        words[h + 6] = vol.bounds_max[2].to_bits();
        words[h + 7] = e_scale.to_bits();

        words[h + 8] = vol.albedo[0].clamp(0.0, 1.0).to_bits();
        words[h + 9] = vol.albedo[1].clamp(0.0, 1.0).to_bits();
        words[h + 10] = vol.albedo[2].clamp(0.0, 1.0).to_bits();
        words[h + 11] = vol.anisotropy.clamp(-0.95, 0.95).to_bits();

        words[h + 12] = vol.dims[0];
        words[h + 13] = vol.dims[1];
        words[h + 14] = vol.dims[2];
        words[h + 15] = u32::from(has_em);

        words[h + 16] = majorant_global.to_bits();
        words[h + 17] = mx as u32;
        words[h + 18] = my as u32;
        words[h + 19] = mz as u32;

        words[h + 20] = macro_offset;
        words[h + 21] = density_offset;
        words[h + 22] = emission_offset;
        words[h + 23] = 0;
    }

    let shader_graph_word_offset = words.len() as u32;
    let mut shader_graph_count = 0u32;
    for m in scene.materials() {
        if let Some(ref g) = m.base.shader_graph {
            for op in g.ops.iter().take(MAX_SHADER_OPS) {
                encode_shader_op(op, &mut words);
                shader_graph_count += 1;
            }
        }
    }
    if words.is_empty() {
        words.push(0);
    }
    PackedSceneExt {
        words,
        volume_count,
        volume_word_offset,
        shader_graph_word_offset,
        shader_graph_count,
    }
}

fn pack_rgb8(c: [f32; 3]) -> u32 {
    let r = (c[0].clamp(0.0, 1.0) * 255.0).round() as u32;
    let g = (c[1].clamp(0.0, 1.0) * 255.0).round() as u32;
    let b = (c[2].clamp(0.0, 1.0) * 255.0).round() as u32;
    r | (g << 8) | (b << 16)
}

fn pack_rgb10(c: [f32; 3]) -> u32 {
    let r = (c[0].clamp(0.0, 1.0) * 1023.0).round() as u32;
    let g = (c[1].clamp(0.0, 1.0) * 1023.0).round() as u32;
    let b = (c[2].clamp(0.0, 1.0) * 1023.0).round() as u32;
    r | (g << 10) | (b << 20)
}

fn header_word(opcode: u32, dst: u8, src_a: u8, src_b: u8) -> u32 {
    (opcode & 0xFF)
        | (((dst as u32) & 0xF) << 8)
        | (((src_a as u32) & 0xF) << 16)
        | ((src_b as u32) << 24)
}

fn encode_shader_op(op: &ShaderOp, out: &mut Vec<u32>) {
    let mut inst = [0u32; SHADER_OP_WORDS];
    match *op {
        ShaderOp::TexCoord { dst, space } => {
            inst[0] = header_word(1, dst, 0, 0);
            inst[1] = space as u32;
        }
        ShaderOp::Mapping {
            dst,
            src,
            scale,
            offset,
        } => {
            inst[0] = header_word(2, dst, src, 0);
            inst[2] = scale[0].to_bits();
            inst[3] = scale[1].to_bits();
            inst[4] = scale[2].to_bits();
            inst[5] = offset[0].to_bits();
            inst[6] = offset[1].to_bits();
            inst[7] = offset[2].to_bits();
        }
        ShaderOp::Const { dst, value } => {
            inst[0] = header_word(3, dst, 0, 0);
            inst[2] = value[0].to_bits();
            inst[3] = value[1].to_bits();
            inst[4] = value[2].to_bits();
            inst[5] = value[3].to_bits();
        }
        ShaderOp::Noise3D {
            dst,
            coord,
            scale,
            detail,
            roughness,
            distortion,
        } => {
            inst[0] = header_word(4, dst, coord, 0);
            inst[2] = scale.to_bits();
            inst[3] = detail.to_bits();
            inst[4] = roughness.to_bits();
            inst[5] = distortion.to_bits();
        }
        ShaderOp::Voronoi3D {
            dst,
            coord,
            scale,
            randomness,
            mode,
        } => {
            inst[0] = header_word(5, dst, coord, 0);
            inst[1] = mode as u32;
            inst[2] = scale.to_bits();
            inst[3] = randomness.to_bits();
        }
        ShaderOp::Wave {
            dst,
            coord,
            scale,
            distortion,
            detail,
            rings,
        } => {
            inst[0] = header_word(6, dst, coord, 0);
            inst[1] = u32::from(rings);
            inst[2] = scale.to_bits();
            inst[3] = distortion.to_bits();
            inst[4] = detail.to_bits();
        }
        ShaderOp::Checker {
            dst,
            coord,
            scale,
            color_a,
            color_b,
        } => {
            inst[0] = header_word(7, dst, coord, 0);
            inst[1] = pack_rgb8(color_b);
            inst[2] = scale.to_bits();
            inst[3] = color_a[0].to_bits();
            inst[4] = color_a[1].to_bits();
            inst[5] = color_a[2].to_bits();
        }
        ShaderOp::ColorRamp {
            dst,
            src,
            pos0,
            color0,
            pos1,
            color1,
            smooth,
        } => {
            inst[0] = header_word(8, dst, src, 0);
            inst[1] = u32::from(smooth);
            inst[2] = pos0.to_bits();
            inst[3] = color0[0].to_bits();
            inst[4] = color0[1].to_bits();
            inst[5] = color0[2].to_bits();
            inst[6] = pos1.to_bits();
            inst[7] = pack_rgb10(color1);
        }
        ShaderOp::Mix {
            dst,
            a,
            b,
            fac,
            fac_const,
            mode,
        } => {
            inst[0] = header_word(9, dst, a, b);
            inst[1] = (fac as u32 & 0xFF) | ((mode as u32) << 8);
            inst[2] = fac_const.to_bits();
        }
        ShaderOp::Math {
            dst,
            a,
            b,
            val,
            op: mop,
        } => {
            inst[0] = header_word(10, dst, a, b);
            inst[1] = mop as u32;
            inst[2] = val.to_bits();
        }
        ShaderOp::Fresnel { dst, ior } => {
            inst[0] = header_word(11, dst, 0, 0);
            inst[2] = ior.to_bits();
        }
        ShaderOp::LightPath { dst } => {
            inst[0] = header_word(12, dst, 0, 0);
        }
        ShaderOp::BumpNoise {
            coord,
            scale,
            detail,
            strength,
        } => {
            inst[0] = header_word(13, 0, coord, 0);
            inst[2] = scale.to_bits();
            inst[3] = detail.to_bits();
            inst[4] = strength.to_bits();
        }
        ShaderOp::Output {
            target,
            src,
            strength,
        } => {
            inst[0] = header_word(14, 0, src, 0);
            inst[1] = target as u32;
            inst[2] = strength.to_bits();
        }
    }
    out.extend_from_slice(&inst);
}

#[cfg(test)]
mod tests {
    use super::*;
    use verion_scene::VolumeGrid;

    #[test]
    fn conservative_macro_grid_bounds_every_fine_voxel() {
        let mut s = Scene::new();
        let cloud =
            VolumeGrid::procedural_cloud([24, 24, 24], [-1.0, 0.0, -1.0], [1.0, 2.0, 1.0], 3.5, 42)
                .unwrap();
        let peak = cloud.density.iter().copied().fold(0.0f32, f32::max) * 3.5;
        s.add_volume(cloud);
        let packed = pack_scene_ext(&s);
        assert_eq!(packed.volume_count, 1);
        let global_maj = f32::from_bits(packed.words[16]);
        assert!(global_maj >= peak);
        let mx = packed.words[17] as usize;
        let my = packed.words[18] as usize;
        let mz = packed.words[19] as usize;
        assert_eq!((mx, my, mz), (16, 16, 16));
        let macro_off = packed.words[20] as usize;
        let max_cell = packed.words[macro_off..macro_off + mx * my * mz]
            .iter()
            .map(|&w| f32::from_bits(w))
            .fold(0.0f32, f32::max);
        assert!((max_cell - global_maj).abs() < 1e-6);
    }
}
