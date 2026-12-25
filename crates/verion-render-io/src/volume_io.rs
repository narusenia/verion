//! Heterogeneous volume file I/O:
//! - `.vvol`: native lossless dense 3D float density + optional RGB emission binary format.
//! - `.nvdb`: zero-dependency NanoVDB (`NanoVDB0`, grid type Float32) reader supporting dense
//!   resampling into `VolumeGrid` (uncompressed NanoVDB v32.x standard layout).

use std::fmt;
use std::path::Path;

use verion_scene::{VolumeError, VolumeGrid};

const VVOL_MAGIC: &[u8; 4] = b"VVOL";
const VVOL_VERSION: u32 = 1;
const NVDB_MAGIC: u64 = 0x3042_4456_6F6E_614E; // "NanoVDB0" little-endian

#[derive(Debug)]
pub enum VolumeIoError {
    Io(std::io::Error),
    InvalidFormat(String),
    Volume(VolumeError),
}

impl fmt::Display for VolumeIoError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Io(e) => write!(f, "volume I/O error: {e}"),
            Self::InvalidFormat(msg) => write!(f, "invalid volume file: {msg}"),
            Self::Volume(e) => write!(f, "{e}"),
        }
    }
}

impl std::error::Error for VolumeIoError {}

impl From<std::io::Error> for VolumeIoError {
    fn from(e: std::io::Error) -> Self {
        Self::Io(e)
    }
}

impl From<VolumeError> for VolumeIoError {
    fn from(e: VolumeError) -> Self {
        Self::Volume(e)
    }
}

/// Writes a `VolumeGrid` to the native `.vvol` binary format.
pub fn write_vvol(path: impl AsRef<Path>, vol: &VolumeGrid) -> Result<(), VolumeIoError> {
    let mut out = Vec::new();
    out.extend_from_slice(VVOL_MAGIC);
    out.extend_from_slice(&VVOL_VERSION.to_le_bytes());
    for d in vol.dims {
        out.extend_from_slice(&d.to_le_bytes());
    }
    let flags: u32 = u32::from(vol.emission.is_some());
    out.extend_from_slice(&flags.to_le_bytes());
    for v in vol
        .bounds_min
        .iter()
        .chain(&vol.bounds_max)
        .chain(&vol.albedo)
    {
        out.extend_from_slice(&v.to_le_bytes());
    }
    out.extend_from_slice(&vol.anisotropy.to_le_bytes());
    out.extend_from_slice(&vol.density_scale.to_le_bytes());
    out.extend_from_slice(&vol.emission_scale.to_le_bytes());
    for &d in &vol.density {
        out.extend_from_slice(&d.to_le_bytes());
    }
    if let Some(ref em) = vol.emission {
        for c in em {
            out.extend_from_slice(&c[0].to_le_bytes());
            out.extend_from_slice(&c[1].to_le_bytes());
            out.extend_from_slice(&c[2].to_le_bytes());
        }
    }
    std::fs::write(path, out)?;
    Ok(())
}

/// Loads a `.vvol` or uncompressed `.nvdb` volume file from disk.
pub fn load_volume(path: impl AsRef<Path>) -> Result<VolumeGrid, VolumeIoError> {
    let bytes = std::fs::read(path.as_ref())?;
    if bytes.len() >= 4 && &bytes[0..4] == VVOL_MAGIC {
        parse_vvol(&bytes)
    } else if bytes.len() >= 8 && read_u64(&bytes, 0) == NVDB_MAGIC {
        parse_nvdb_float(&bytes)
    } else {
        Err(VolumeIoError::InvalidFormat(
            "expected VVOL or NanoVDB0 magic header".into(),
        ))
    }
}

/// Parses a native `.vvol` binary buffer.
pub fn parse_vvol(bytes: &[u8]) -> Result<VolumeGrid, VolumeIoError> {
    // Header: 4 (magic) + 4 (ver) + 12 (dims) + 4 (flags) + 48 (12 floats) = 72 bytes.
    if bytes.len() < 72 || &bytes[0..4] != VVOL_MAGIC {
        return Err(VolumeIoError::InvalidFormat("truncated VVOL header".into()));
    }
    let version = read_u32(bytes, 4);
    if version != VVOL_VERSION {
        return Err(VolumeIoError::InvalidFormat(format!(
            "unsupported VVOL version {version}"
        )));
    }
    let dims = [read_u32(bytes, 8), read_u32(bytes, 12), read_u32(bytes, 16)];
    let flags = read_u32(bytes, 20);
    let bounds_min = [
        read_f32(bytes, 24),
        read_f32(bytes, 28),
        read_f32(bytes, 32),
    ];
    let bounds_max = [
        read_f32(bytes, 36),
        read_f32(bytes, 40),
        read_f32(bytes, 44),
    ];
    let albedo = [
        read_f32(bytes, 48),
        read_f32(bytes, 52),
        read_f32(bytes, 56),
    ];
    let anisotropy = read_f32(bytes, 60);
    let density_scale = read_f32(bytes, 64);
    let emission_scale = read_f32(bytes, 68);

    let count = (dims[0] as usize)
        .checked_mul(dims[1] as usize)
        .and_then(|v| v.checked_mul(dims[2] as usize))
        .ok_or_else(|| VolumeIoError::InvalidFormat("dimension overflow".into()))?;
    let has_em = (flags & 1) != 0;
    let need = 72 + count * 4 + if has_em { count * 12 } else { 0 };
    if bytes.len() < need {
        return Err(VolumeIoError::InvalidFormat(
            "truncated VVOL payload".into(),
        ));
    }
    let mut density = Vec::with_capacity(count);
    let mut off = 72;
    for _ in 0..count {
        density.push(read_f32(bytes, off));
        off += 4;
    }
    let emission = if has_em {
        let mut em = Vec::with_capacity(count);
        for _ in 0..count {
            em.push([
                read_f32(bytes, off),
                read_f32(bytes, off + 4),
                read_f32(bytes, off + 8),
            ]);
            off += 12;
        }
        Some(em)
    } else {
        None
    };

    let mut vol = VolumeGrid::new(dims, bounds_min, bounds_max, density, emission)?;
    vol.albedo = albedo;
    vol.anisotropy = anisotropy;
    vol.density_scale = density_scale;
    vol.emission_scale = emission_scale;
    Ok(vol)
}

/// Parses an uncompressed NanoVDB (`NanoVDB0`, `GridType::Float = 1`) buffer by walking its
/// 8x8x8 leaf nodes directly into a dense `VolumeGrid` capped at `256^3` voxels.
pub fn parse_nvdb_float(bytes: &[u8]) -> Result<VolumeGrid, VolumeIoError> {
    // Standard NanoVDB GridData is 672 bytes, followed by TreeData (64 bytes).
    if bytes.len() < 736 || read_u64(bytes, 0) != NVDB_MAGIC {
        return Err(VolumeIoError::InvalidFormat(
            "invalid NanoVDB header".into(),
        ));
    }
    let grid_type = read_u32(bytes, 552);
    if grid_type != 1 {
        return Err(VolumeIoError::InvalidFormat(format!(
            "only NanoVDB Float32 grids (type 1) are supported, got {grid_type}"
        )));
    }
    // World bounding box (6 f64 values at offset 560 in NanoVDB GridData).
    let bmin = [
        read_f64(bytes, 560) as f32,
        read_f64(bytes, 568) as f32,
        read_f64(bytes, 576) as f32,
    ];
    let bmax = [
        read_f64(bytes, 584) as f32,
        read_f64(bytes, 592) as f32,
        read_f64(bytes, 600) as f32,
    ];

    // TreeData starts at byte 672:
    //   0..32: mNodeOffset[4] (u64: leaf, lower, upper, root)
    //   32..44: mNodeCount[3] (u32: leaf, lower, upper)
    let tree_base = 672usize;
    let leaf_off_rel = read_u64(bytes, tree_base) as usize;
    let leaf_count = read_u32(bytes, tree_base + 32) as usize;
    if leaf_count == 0 {
        return VolumeGrid::homogeneous(bmin, bmax, 0.0, [0.9; 3], 0.0)
            .map_err(VolumeIoError::from);
    }

    // Standard NanoVDB Float LeafData<3>:
    //   0..12:  mBBoxMin (i32 x 3)
    //   12..16: mBBoxDifAndFlags (u32)
    //   16..80: mValueMask (64 bytes = 512 bits)
    //   80..96: mMinimum, mMaximum, mAverage, mStdDevi (4 x f32)
    //   96..2144: mValues[512] (512 x f32 = 2048 bytes)
    // Total leaf stride = 2144 bytes (aligned to 32).
    const LEAF_STRIDE: usize = 2144;
    let leaves_start = tree_base + leaf_off_rel;
    if leaves_start + leaf_count * LEAF_STRIDE > bytes.len() {
        return Err(VolumeIoError::InvalidFormat(
            "truncated NanoVDB leaf array".into(),
        ));
    }

    let mut imin = [i32::MAX; 3];
    let mut imax = [i32::MIN; 3];
    for li in 0..leaf_count {
        let base = leaves_start + li * LEAF_STRIDE;
        let ox = read_i32(bytes, base) & !7;
        let oy = read_i32(bytes, base + 4) & !7;
        let oz = read_i32(bytes, base + 8) & !7;
        imin[0] = imin[0].min(ox);
        imin[1] = imin[1].min(oy);
        imin[2] = imin[2].min(oz);
        imax[0] = imax[0].max(ox + 8);
        imax[1] = imax[1].max(oy + 8);
        imax[2] = imax[2].max(oz + 8);
    }

    let raw_dims = [
        (imax[0] - imin[0]).max(1) as usize,
        (imax[1] - imin[1]).max(1) as usize,
        (imax[2] - imin[2]).max(1) as usize,
    ];
    let max_dim = raw_dims[0].max(raw_dims[1]).max(raw_dims[2]);
    let stride = max_dim.div_ceil(256).max(1);
    let dims = [
        raw_dims[0].div_ceil(stride).max(1),
        raw_dims[1].div_ceil(stride).max(1),
        raw_dims[2].div_ceil(stride).max(1),
    ];

    let mut density = vec![0.0f32; dims[0] * dims[1] * dims[2]];
    for li in 0..leaf_count {
        let base = leaves_start + li * LEAF_STRIDE;
        let ox = read_i32(bytes, base) & !7;
        let oy = read_i32(bytes, base + 4) & !7;
        let oz = read_i32(bytes, base + 8) & !7;
        let vals_base = base + 96;
        for lx in 0..8usize {
            for ly in 0..8usize {
                for lz in 0..8usize {
                    let linear = (lx << 6) | (ly << 3) | lz;
                    let v = read_f32(bytes, vals_base + linear * 4).max(0.0);
                    if v <= 0.0 {
                        continue;
                    }
                    let gx = ((ox - imin[0]) as usize + lx) / stride;
                    let gy = ((oy - imin[1]) as usize + ly) / stride;
                    let gz = ((oz - imin[2]) as usize + lz) / stride;
                    if gx < dims[0] && gy < dims[1] && gz < dims[2] {
                        let dst = &mut density[gx + dims[0] * (gy + dims[1] * gz)];
                        if v > *dst {
                            *dst = v;
                        }
                    }
                }
            }
        }
    }

    let grid_dims = [dims[0] as u32, dims[1] as u32, dims[2] as u32];
    VolumeGrid::new(grid_dims, bmin, bmax, density, None).map_err(VolumeIoError::from)
}

fn read_u32(b: &[u8], off: usize) -> u32 {
    u32::from_le_bytes(b[off..off + 4].try_into().unwrap())
}

fn read_i32(b: &[u8], off: usize) -> i32 {
    i32::from_le_bytes(b[off..off + 4].try_into().unwrap())
}

fn read_u64(b: &[u8], off: usize) -> u64 {
    u64::from_le_bytes(b[off..off + 8].try_into().unwrap())
}

fn read_f32(b: &[u8], off: usize) -> f32 {
    f32::from_le_bytes(b[off..off + 4].try_into().unwrap())
}

fn read_f64(b: &[u8], off: usize) -> f64 {
    f64::from_le_bytes(b[off..off + 8].try_into().unwrap())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn vvol_roundtrip_preserves_density_and_emission() {
        let plume = VolumeGrid::procedural_plume(
            [8, 10, 8],
            [-1.0, 0.0, -1.0],
            [1.0, 2.5, 1.0],
            4.5,
            8.0,
            5,
        )
        .unwrap();
        let tmp = std::env::temp_dir().join("verion_test_roundtrip.vvol");
        write_vvol(&tmp, &plume).unwrap();
        let loaded = load_volume(&tmp).unwrap();
        let _ = std::fs::remove_file(&tmp);
        assert_eq!(loaded, plume);
    }
}
