//! Cryptomatte v1.2 (MurmurHash3_32, finite-exponent float32 packing, and JSON manifest)
//! shared across CLI, Python, C API, and native DCC plugins.

use std::collections::BTreeMap;

/// MurmurHash3 x86 32-bit hash of `data` with `seed`.
pub fn murmur3_32(data: &[u8], seed: u32) -> u32 {
    const C1: u32 = 0xCC9E_2D51;
    const C2: u32 = 0x1B87_3593;
    let mut h = seed;
    let chunks = data.chunks_exact(4);
    let tail = chunks.remainder();
    for chunk in chunks {
        let mut k = u32::from_le_bytes([chunk[0], chunk[1], chunk[2], chunk[3]]);
        k = k.wrapping_mul(C1).rotate_left(15).wrapping_mul(C2);
        h ^= k;
        h = h.rotate_left(13).wrapping_mul(5).wrapping_add(0xE654_6B64);
    }
    if !tail.is_empty() {
        let mut k = 0u32;
        for &b in tail.iter().rev() {
            k = (k << 8) | u32::from(b);
        }
        k = k.wrapping_mul(C1).rotate_left(15).wrapping_mul(C2);
        h ^= k;
    }
    h ^= data.len() as u32;
    h ^= h >> 16;
    h = h.wrapping_mul(0x85EB_CA6B);
    h ^= h >> 13;
    h = h.wrapping_mul(0xC2B2_AE35);
    h ^= h >> 16;
    h
}

/// Cryptomatte `uint32_to_float32` bit pattern: keeps the IEEE-754 exponent finite (`1..=254`).
pub fn hash_bits(name: &str) -> u32 {
    let mut h = murmur3_32(name.as_bytes(), 0);
    let exp = (h >> 23) & 0xFF;
    if exp == 0 || exp == 255 {
        h ^= 1 << 23;
    }
    h
}

/// Cryptomatte float32 ID for `name`.
pub fn hash_float(name: &str) -> f32 {
    f32::from_bits(hash_bits(name))
}

/// Builds a 4-channel Cryptomatte rank-0 layer (`[id, coverage, 0, 0]` per pixel) from 1-based
/// `ids` (`0` = background, `k` = `names[k - 1]`).
pub fn build_layer(ids: &[u32], names: &[&str]) -> Vec<[f32; 4]> {
    let mut table = Vec::with_capacity(names.len() + 1);
    table.push(0.0f32);
    table.extend(names.iter().map(|n| hash_float(n)));
    ids.iter()
        .map(|&id| {
            let idx = (id as usize).min(names.len());
            if id > 0 && idx > 0 {
                [table[idx], 1.0, 0.0, 0.0]
            } else {
                [0.0; 4]
            }
        })
        .collect()
}

fn push_json_escaped(out: &mut String, s: &str) {
    out.push('"');
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => {
                use std::fmt::Write;
                let _ = write!(out, "\\u{:04x}", c as u32);
            }
            c => out.push(c),
        }
    }
    out.push('"');
}

/// Compact JSON manifest mapping each unique name to its 8-hex-digit Cryptomatte ID.
pub fn manifest_json(names: &[&str]) -> String {
    let mut sorted = BTreeMap::new();
    for &n in names {
        sorted.insert(n, format!("{:08x}", hash_bits(n)));
    }
    let mut out = String::from("{");
    for (i, (k, v)) in sorted.iter().enumerate() {
        if i > 0 {
            out.push(',');
        }
        push_json_escaped(&mut out, k);
        out.push(':');
        push_json_escaped(&mut out, v);
    }
    out.push('}');
    out
}

/// Standard OpenEXR header metadata key/value entries for one Cryptomatte layer.
pub fn metadata(layer_name: &str, kind: &str, names: &[&str]) -> Vec<(String, String)> {
    let full = format!("{layer_name}.Crypto{kind}");
    let key = format!("{:07x}", murmur3_32(full.as_bytes(), 0) & 0x0FFF_FFFF);
    let prefix = format!("cryptomatte/{key}/");
    vec![
        (format!("{prefix}name"), full),
        (format!("{prefix}hash"), "MurmurHash3_32".into()),
        (format!("{prefix}conversion"), "uint32_to_float32".into()),
        (format!("{prefix}manifest"), manifest_json(names)),
    ]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hashes_and_builds_finite_layer_and_manifest() {
        let f = hash_float("Cube");
        assert!(f.is_finite());
        let layer = build_layer(&[0, 1, 2], &["Cube", "Sphere"]);
        assert_eq!(layer[0], [0.0; 4]);
        assert_eq!(layer[1][0].to_bits(), hash_bits("Cube"));
        assert_eq!(layer[1][1], 1.0);
        assert_eq!(layer[2][0].to_bits(), hash_bits("Sphere"));
        let manifest = manifest_json(&["Sphere", "Cube", "Cube"]);
        assert!(manifest.contains("\"Cube\":"));
        assert!(manifest.contains("\"Sphere\":"));
    }
}
