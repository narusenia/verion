//! The descriptor bindings a SPIR-V module declares. Slang drops the globals a kernel never
//! touches, so each kernel's set layout comes from its own module instead of a table that could
//! drift from the shader.

/// What a binding holds.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    AccelerationStructure,
    UniformBuffer,
    StorageBuffer,
    SampledImage,
    StorageImage,
    Sampler,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Binding {
    pub set: u32,
    pub binding: u32,
    pub count: u32,
    pub kind: Kind,
}

const OP_TYPE_IMAGE: u32 = 25;
const OP_TYPE_SAMPLER: u32 = 26;
const OP_TYPE_ARRAY: u32 = 28;
const OP_TYPE_POINTER: u32 = 32;
const OP_CONSTANT: u32 = 43;
const OP_VARIABLE: u32 = 59;
const OP_DECORATE: u32 = 71;
const OP_TYPE_ACCEL: u32 = 5341;
const DECORATION_BINDING: u32 = 33;
const DECORATION_SET: u32 = 34;
const STORAGE_CLASS_UNIFORM: u32 = 2;
const STORAGE_CLASS_STORAGE_BUFFER: u32 = 12;

/// The little-endian words of a SPIR-V module (its length is a multiple of 4).
pub fn words(spv: &[u8]) -> Vec<u32> {
    spv.as_chunks::<4>()
        .0
        .iter()
        .map(|b| u32::from_le_bytes(*b))
        .collect()
}

/// Bindings of descriptor sets 0 and 1, sorted by `(set, binding)`. Errors on any other set or
/// unknown resource kind.
pub fn bindings(spv: &[u8]) -> Result<Vec<Binding>, String> {
    if !spv.len().is_multiple_of(4) || spv.len() < 20 {
        return Err("not a SPIR-V module".into());
    }
    let words = words(spv);
    let (mut binding_of, mut set_of) = (Vec::new(), Vec::new());
    let (mut pointers, mut accel_types, mut variables) = (Vec::new(), Vec::new(), Vec::new());
    let (mut image_types, mut storage_image_types, mut sampler_types) =
        (Vec::new(), Vec::new(), Vec::new());
    let (mut array_types, mut constants) = (Vec::new(), Vec::new());
    let mut i = 5;
    while i < words.len() {
        let (len, op) = ((words[i] >> 16) as usize, words[i] & 0xffff);
        if len == 0 || i + len > words.len() {
            return Err("truncated SPIR-V".into());
        }
        let a = &words[i + 1..i + len];
        match op {
            OP_DECORATE if a[1] == DECORATION_BINDING => binding_of.push((a[0], a[2])),
            OP_DECORATE if a[1] == DECORATION_SET => set_of.push((a[0], a[2])),
            OP_TYPE_IMAGE => {
                // OpTypeImage: result_id, sampled_type, dim, depth, arrayed, ms, sampled, format.
                // `sampled == 2` is a storage image (`RWTexture2D`); `1` (or `0`) is a sampled image.
                if a.get(6).copied() == Some(2) {
                    storage_image_types.push(a[0]);
                } else {
                    image_types.push(a[0]);
                }
            }
            OP_TYPE_SAMPLER => sampler_types.push(a[0]),
            OP_TYPE_ARRAY => array_types.push((a[0], a[1], a[2])), // id, element type, length id
            OP_TYPE_POINTER => pointers.push((a[0], a[1], a[2])),  // id, storage class, pointee
            OP_CONSTANT if a.len() >= 3 => constants.push((a[1], a[2])), // id, scalar value
            OP_TYPE_ACCEL => accel_types.push(a[0]),
            OP_VARIABLE => variables.push((a[1], a[0])), // id, pointer type
            _ => {}
        }
        i += len;
    }
    let find = |v: &[(u32, u32)], id| v.iter().find(|x| x.0 == id).map(|x| x.1);
    let mut out = Vec::new();
    for (id, ptr) in variables {
        let (Some(binding), Some(set)) = (find(&binding_of, id), find(&set_of, id)) else {
            continue; // not a descriptor resource
        };
        if set > 1 {
            return Err(format!(
                "binding {binding} is in unsupported descriptor set {set}"
            ));
        }
        let &(_, class, pointee) = pointers
            .iter()
            .find(|p| p.0 == ptr)
            .ok_or("variable without a pointer type")?;
        let (kind, count) = if accel_types.contains(&pointee) {
            (Kind::AccelerationStructure, 1)
        } else if class == STORAGE_CLASS_STORAGE_BUFFER {
            (Kind::StorageBuffer, 1)
        } else if class == STORAGE_CLASS_UNIFORM {
            (Kind::UniformBuffer, 1)
        } else if storage_image_types.contains(&pointee) {
            (Kind::StorageImage, 1)
        } else if image_types.contains(&pointee) {
            (Kind::SampledImage, 1)
        } else if sampler_types.contains(&pointee) {
            (Kind::Sampler, 1)
        } else if let Some(&(_, elem, len_id)) = array_types.iter().find(|t| t.0 == pointee) {
            let count = find(&constants, len_id)
                .ok_or_else(|| format!("binding {binding} array has non-constant length"))?;
            if storage_image_types.contains(&elem) {
                (Kind::StorageImage, count)
            } else if image_types.contains(&elem) {
                (Kind::SampledImage, count)
            } else if sampler_types.contains(&elem) {
                (Kind::Sampler, count)
            } else {
                return Err(format!(
                    "binding {binding} has unsupported array element type"
                ));
            }
        } else {
            return Err(format!("binding {binding} has unsupported descriptor type"));
        };
        out.push(Binding {
            set,
            binding,
            count,
            kind,
        });
    }
    out.sort_by_key(|b| (b.set, b.binding));
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::SHADERS;

    fn of(name: &str) -> Vec<Binding> {
        let (_, spv) = SHADERS.iter().find(|(n, _)| *n == name).unwrap();
        bindings(spv).unwrap()
    }

    #[test]
    fn megakernel_binds_the_scene_first_and_buffers_after() {
        let b = of("pathtrace");
        let set0: Vec<_> = b.iter().filter(|x| x.set == 0).collect();
        let set1: Vec<_> = b.iter().filter(|x| x.set == 1).collect();
        assert_eq!(set0.len(), 19);
        assert_eq!(
            (set0[0].binding, set0[0].kind),
            (0, Kind::AccelerationStructure)
        );
        assert!(set0[1..].iter().all(|x| x.kind == Kind::StorageBuffer));
        assert_eq!(set1.len(), 2);
        assert_eq!(
            (set1[0].binding, set1[0].kind, set1[0].count),
            (0, Kind::SampledImage, verion_gpu::pack::MAX_TEXTURES as u32)
        );
        assert_eq!(
            (set1[1].binding, set1[1].kind, set1[1].count),
            (1, Kind::Sampler, 1)
        );
    }

    #[test]
    fn unused_globals_are_dropped_from_the_layout() {
        let nums: Vec<u32> = of("wf_args")
            .into_iter()
            .filter(|b| b.set == 0)
            .map(|b| b.binding)
            .collect();
        assert_eq!(nums, [6, 23, 24]);
        let nums: Vec<u32> = of("wf_extend")
            .into_iter()
            .filter(|b| b.set == 0)
            .map(|b| b.binding)
            .collect();
        assert_eq!(nums, [0, 6, 19, 20, 21, 23]);
    }

    #[test]
    fn every_shader_reflects() {
        for (name, spv) in SHADERS {
            assert!(!bindings(spv).unwrap().is_empty(), "{name}");
        }
    }
}
