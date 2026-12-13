use std::fmt;

use crate::{
    ColorSpace, CurveSet, Image, Material, Mesh, ParticleAttr, ParticleSet, ParticleShape, Volume,
    VolumeError, particle_transform,
};

/// Row-major 3x4 affine transform.
pub type Transform = [[f32; 4]; 3];

pub const IDENTITY: Transform = [
    [1.0, 0.0, 0.0, 0.0],
    [0.0, 1.0, 0.0, 0.0],
    [0.0, 0.0, 1.0, 0.0],
];

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct MeshId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct MaterialId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct InstanceId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct LightId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct ImageId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct VolumeId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct ParticleSetId(u32);
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct CurveSetId(u32);

macro_rules! id_index {
    ($($t:ty),*) => {$(impl $t { pub fn index(self) -> usize { self.0 as usize } })*};
}
id_index!(
    MeshId,
    MaterialId,
    InstanceId,
    LightId,
    ImageId,
    VolumeId,
    ParticleSetId,
    CurveSetId
);

/// A placed copy of a mesh with a material.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Instance {
    pub mesh: MeshId,
    pub material: MaterialId,
    pub transform: Transform,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Light {
    Point {
        position: [f32; 3],
        color: [f32; 3],
        intensity: f32,
    },
    Directional {
        direction: [f32; 3],
        color: [f32; 3],
        intensity: f32,
    },
    /// Cone light. `direction` is the axis the light shines along (need not be normalized);
    /// the cone angles are half-angles in radians with `inner < outer <= pi / 2`, and intensity
    /// falls off smoothly between them (glTF KHR_lights_punctual).
    Spot {
        position: [f32; 3],
        direction: [f32; 3],
        color: [f32; 3],
        intensity: f32,
        inner_cone: f32,
        outer_cone: f32,
    },
    /// Uniform sky.
    Environment { color: [f32; 3] },
    /// Latitude-longitude HDRI. +y is up and the image center faces -z. The image id must come from
    /// this scene; consumers report a dangling id as an error.
    EnvironmentMap { image: ImageId, scale: f32 },
}

/// Perspective thin-lens camera.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Camera {
    /// Camera-to-world, looking down -z.
    pub transform: Transform,
    pub vertical_fov: f32,
    pub focus_distance: f32,
    /// 0 = pinhole.
    pub aperture_radius: f32,
    /// Lens shift: the image center's offset from the optical axis, in half-image extents (x to the
    /// right, y up). The view direction through NDC point `(x, y)` is that of the unshifted camera
    /// through `(x + shift.x, y + shift.y)`, so a positive shift looks further right and up. 0 =
    /// centered. Blender's Shift X/Y (a fraction of the longer side) is twice that value.
    pub shift: [f32; 2],
}

impl Default for Camera {
    fn default() -> Self {
        Self {
            transform: IDENTITY,
            vertical_fov: 0.8,
            focus_distance: 1.0,
            aperture_radius: 0.0,
            shift: [0.0; 2],
        }
    }
}

/// Frame index, scene time in seconds, and shutter open/close offsets relative to `time`.
/// When `shutter_open == shutter_close` (the default), the frame is an instantaneous snapshot.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct FrameTime {
    pub frame: u32,
    pub time: f32,
    pub shutter_open: f32,
    pub shutter_close: f32,
}

impl FrameTime {
    pub fn at(frame: u32, time: f32) -> Self {
        Self {
            frame,
            time,
            shutter_open: 0.0,
            shutter_close: 0.0,
        }
    }

    pub fn with_shutter(mut self, open: f32, close: f32) -> Self {
        self.shutter_open = open;
        self.shutter_close = close;
        self
    }

    pub fn has_shutter(&self) -> bool {
        self.shutter_close > self.shutter_open
    }
}

/// Previous frame's motion state, captured by [`Scene::advance_frame`] for Motion Vector AOVs and
/// temporal reprojection (M8).
#[derive(Clone, Debug, PartialEq)]
pub struct PrevFrame {
    pub frame_time: FrameTime,
    pub camera: Camera,
    pub instance_transforms: Vec<Transform>,
}

/// Monotonic change counters. Consumers compare against a stored copy to decide what to rebuild.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Revisions {
    /// Meshes and instances (BLAS / TLAS inputs).
    pub geometry: u64,
    pub material: u64,
    /// Bumps only when a material's stylization layers change (ADR-0008, REQ-STY-008), so
    /// outputs and caches can tell stylized results apart from physical ones.
    pub stylization: u64,
    pub lighting: u64,
    pub camera: u64,
}

/// What changed since the last [`Scene::take_changes`], so a renderer updates only that
/// (REQ-ACC-003). One consumer takes them; revisions stay for anyone who only compares.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Changes {
    /// Meshes or instances were added or re-pointed, or a mesh changed shape: rebuild everything.
    pub geometry: bool,
    /// Meshes whose vertex data changed with the same triangles (Mesh Deformation), sorted.
    pub deformed: Vec<MeshId>,
    /// Instances whose transform or material changed, sorted.
    pub instances: Vec<InstanceId>,
    /// True when any instance was re-assigned to a different material.
    pub instance_materials: bool,
    /// Materials whose physical parameters changed (stylization layers are not GPU data), sorted.
    pub materials: Vec<MaterialId>,
    pub lights: bool,
    pub camera: bool,
}

impl Changes {
    pub fn is_empty(&self) -> bool {
        *self == Self::default()
    }

    /// True when the change can be carried across frames by motion reprojection rather than
    /// discarding temporal history (camera, rigid instance motion, or vertex deformation only).
    pub fn temporal_reprojectable(&self) -> bool {
        !self.geometry && !self.instance_materials && self.materials.is_empty() && !self.lights
    }

    /// Accumulates `other` into `self` so multiple backends sharing one `Scene` can each consume
    /// their own pending delta without losing edits made while another backend ran.
    pub fn merge(&mut self, other: &Self) {
        self.geometry |= other.geometry;
        for &m in &other.deformed {
            mark(&mut self.deformed, m);
        }
        for &i in &other.instances {
            mark(&mut self.instances, i);
        }
        self.instance_materials |= other.instance_materials;
        for &m in &other.materials {
            mark(&mut self.materials, m);
        }
        self.lights |= other.lights;
        self.camera |= other.camera;
    }
}

fn mark<T: Ord>(list: &mut Vec<T>, id: T) {
    if let Err(at) = list.binary_search(&id) {
        list.insert(at, id);
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum SceneError {
    /// An instance refers to a mesh or material that is not in this scene.
    DanglingReference(&'static str),
    InvalidVolume(VolumeError),
}

impl fmt::Display for SceneError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::DanglingReference(what) => {
                write!(f, "instance refers to a {what} that is not in the scene")
            }
            Self::InvalidVolume(e) => e.fmt(f),
        }
    }
}

impl std::error::Error for SceneError {}

/// The virtual main light that Toon bands take from the environment (ADR-0020). It feeds only the
/// Stylization light slot; the physical lighting is unchanged.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StylizationWorld {
    pub virtual_light: bool,
    /// World-space direction toward the light; `None` estimates it from the environment map.
    pub direction: Option<[f32; 3]>,
    /// Multiplies the estimated irradiance.
    pub strength: f32,
}

impl Default for StylizationWorld {
    fn default() -> Self {
        Self {
            virtual_light: true,
            direction: None,
            strength: 1.0,
        }
    }
}

/// What a light carries beyond its `Light` variant (light linking and an IES profile).
#[derive(Clone, Debug, PartialEq)]
pub struct LightExtra {
    /// The light shines on an instance when `link_mask & instance mask != 0`. All ones: every instance.
    pub link_mask: u32,
    /// An IES distribution for a point or spot light, with the light's frame in world space: three
    /// rows `x`, `y`, `z`. The profile's vertical angle 0 points along `-z`, horizontal angle 0 along `+x`.
    pub ies: Option<(std::sync::Arc<crate::IesProfile>, [[f32; 3]; 3])>,
}

impl Default for LightExtra {
    fn default() -> Self {
        Self {
            link_mask: !0,
            ies: None,
        }
    }
}

/// Ids come from the scene that issued them; using one on another scene panics.
#[derive(Clone, Debug, Default)]
pub struct Scene {
    meshes: Vec<Mesh>,
    materials: Vec<Material>,
    images: Vec<Image>,
    instances: Vec<Instance>,
    lights: Vec<Light>,
    volumes: Vec<Volume>,
    particle_sets: Vec<ParticleSet>,
    curve_sets: Vec<CurveSet>,
    instance_particle_attrs: Vec<Option<ParticleAttr>>,
    particle_sphere_mesh: Option<MeshId>,
    particle_capsule_mesh: Option<MeshId>,
    light_extras: Vec<LightExtra>,
    instance_masks: Vec<u32>,
    emit_masks: Vec<u32>,
    camera: Camera,
    stylization_world: StylizationWorld,
    transparent_background: bool,
    working_space: ColorSpace,
    frame_time: FrameTime,
    prev_frame: Option<PrevFrame>,
    revisions: Revisions,
    changes: Changes,
}

impl Scene {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn revisions(&self) -> Revisions {
        self.revisions
    }

    /// The changes since the previous call, and forgets them.
    pub fn take_changes(&mut self) -> Changes {
        std::mem::take(&mut self.changes)
    }

    pub fn meshes(&self) -> &[Mesh] {
        &self.meshes
    }

    pub fn materials(&self) -> &[Material] {
        &self.materials
    }

    pub fn images(&self) -> &[Image] {
        &self.images
    }

    /// Ids of every image, in `images()` order (for pickers that refer to one).
    pub fn image_ids(&self) -> Vec<ImageId> {
        (0..self.images.len() as u32).map(ImageId).collect()
    }

    pub fn instances(&self) -> &[Instance] {
        &self.instances
    }

    /// Corners of the box around every instance in world space, or `None` for a scene without geometry.
    pub fn bounds(&self) -> Option<([f32; 3], [f32; 3])> {
        let (mut lo, mut hi) = ([f32::MAX; 3], [f32::MIN; 3]);
        for inst in &self.instances {
            for p in self.meshes[inst.mesh.index()].positions() {
                for a in 0..3 {
                    let t = inst.transform[a];
                    let v = t[0] * p[0] + t[1] * p[1] + t[2] * p[2] + t[3];
                    lo[a] = lo[a].min(v);
                    hi[a] = hi[a].max(v);
                }
            }
        }
        (lo[0] <= hi[0]).then_some((lo, hi))
    }

    pub fn lights(&self) -> &[Light] {
        &self.lights
    }

    pub fn camera(&self) -> &Camera {
        &self.camera
    }

    /// The space every color value in this scene is expressed in.
    pub fn working_space(&self) -> ColorSpace {
        self.working_space
    }

    /// Current frame index, time (seconds), and shutter window.
    pub fn frame_time(&self) -> FrameTime {
        self.frame_time
    }

    /// Sets the current frame time without recording a previous-frame snapshot.
    pub fn set_frame_time(&mut self, time: FrameTime) {
        self.frame_time = time;
    }

    /// Motion snapshot captured at the previous [`Scene::advance_frame`], or `None` on frame 0 /
    /// after [`Scene::reset_temporal_history`].
    pub fn prev_frame(&self) -> Option<&PrevFrame> {
        self.prev_frame.as_ref()
    }

    /// Snapshots the current camera and instance transforms as the previous frame, then moves
    /// `frame_time` to `next`. Call before applying the next frame's edits.
    pub fn advance_frame(&mut self, next: FrameTime) {
        self.prev_frame = Some(PrevFrame {
            frame_time: self.frame_time,
            camera: self.camera,
            instance_transforms: self.instances.iter().map(|i| i.transform).collect(),
        });
        self.frame_time = next;
    }

    /// Drops the stored previous-frame snapshot (e.g., on a cut or non-contiguous seek).
    pub fn reset_temporal_history(&mut self) {
        self.prev_frame = None;
    }

    /// Declares the working space. It does not convert colors already added: set it before adding
    /// content, or convert the values yourself.
    pub fn set_working_space(&mut self, space: ColorSpace) {
        self.working_space = space;
    }

    pub fn add_mesh(&mut self, mesh: Mesh) -> MeshId {
        self.revisions.geometry += 1;
        self.changes.geometry = true;
        self.meshes.push(mesh);
        MeshId(self.meshes.len() as u32 - 1)
    }

    pub fn set_mesh(&mut self, id: MeshId, mesh: Mesh) {
        self.revisions.geometry += 1;
        let old = &self.meshes[id.index()];
        if old.indices() == mesh.indices() && old.positions().len() == mesh.positions().len() {
            mark(&mut self.changes.deformed, id);
        } else {
            self.changes.geometry = true;
        }
        self.meshes[id.index()] = mesh;
    }

    pub fn add_material(&mut self, material: Material) -> MaterialId {
        self.revisions.material += 1;
        self.changes.geometry = true;
        if !material.stylization.is_empty() {
            self.revisions.stylization += 1;
        }
        self.materials.push(material);
        MaterialId(self.materials.len() as u32 - 1)
    }

    /// The id of the `index`-th mesh, for tools that list meshes by position.
    pub fn mesh_id(&self, index: usize) -> Option<MeshId> {
        (index < self.meshes.len()).then_some(MeshId(index as u32))
    }

    /// The id of the `index`-th material, for tools that list materials by position.
    pub fn material_id(&self, index: usize) -> Option<MaterialId> {
        (index < self.materials.len()).then_some(MaterialId(index as u32))
    }

    pub fn set_material(&mut self, id: MaterialId, material: Material) {
        self.revisions.material += 1;
        if self.materials[id.index()].stylization != material.stylization {
            self.revisions.stylization += 1;
        }
        if self.materials[id.index()].base != material.base {
            mark(&mut self.changes.materials, id);
        }
        self.materials[id.index()] = material;
    }

    /// Images do not change any revision until a light or material refers to them.
    pub fn add_image(&mut self, image: Image) -> ImageId {
        self.images.push(image);
        ImageId(self.images.len() as u32 - 1)
    }

    pub fn add_instance(&mut self, instance: Instance) -> Result<InstanceId, SceneError> {
        self.check(&instance)?;
        self.revisions.geometry += 1;
        self.changes.geometry = true;
        self.instances.push(instance);
        self.instance_particle_attrs.push(None);
        Ok(InstanceId(self.instances.len() as u32 - 1))
    }

    /// Particle sets attached to this scene.
    pub fn particle_sets(&self) -> &[ParticleSet] {
        &self.particle_sets
    }

    /// Per-instance HDR particle attributes for `instance_index`, or `None` for regular mesh instances.
    pub fn instance_particle_attr(&self, instance_index: usize) -> Option<ParticleAttr> {
        self.instance_particle_attrs
            .get(instance_index)
            .copied()
            .flatten()
    }

    /// Updates per-instance HDR particle attributes in place (bumps `lights` only, avoiding a full rebuild).
    pub fn set_instance_particle_attr(&mut self, id: InstanceId, attr: Option<ParticleAttr>) {
        if let Some(slot) = self.instance_particle_attrs.get_mut(id.index())
            && *slot != attr
        {
            *slot = attr;
            self.changes.lights = true;
        }
    }

    /// True when any instance carries per-particle HDR shading attributes.
    pub fn has_particle_attrs(&self) -> bool {
        self.instance_particle_attrs.iter().any(Option::is_some)
    }

    /// True when any particle instance has opacity `< 1.0`.
    pub fn has_translucent_particles(&self) -> bool {
        self.instance_particle_attrs
            .iter()
            .flatten()
            .any(|a| a.opacity < 1.0)
    }

    /// Adds a native GPU particle set backed by a shared smooth unit sphere or velocity-stretched
    /// capsule prototype mesh and per-particle FP32 HDR shading attributes.
    pub fn add_particles(&mut self, set: ParticleSet) -> Result<ParticleSetId, SceneError> {
        if set.material.index() >= self.materials.len() {
            return Err(SceneError::DanglingReference("material"));
        }
        let mesh_id = match set.shape {
            ParticleShape::Sphere => match self.particle_sphere_mesh {
                Some(id) => id,
                None => {
                    let id = self.add_mesh(crate::particles::unit_sphere_mesh());
                    self.particle_sphere_mesh = Some(id);
                    id
                }
            },
            ParticleShape::Capsule => match self.particle_capsule_mesh {
                Some(id) => id,
                None => {
                    let id = self.add_mesh(crate::particles::unit_capsule_mesh());
                    self.particle_capsule_mesh = Some(id);
                    id
                }
            },
            ParticleShape::SoftSprite => match self.particle_sphere_mesh {
                Some(id) => id,
                None => {
                    let id = self.add_mesh(crate::particles::unit_sphere_mesh());
                    self.particle_sphere_mesh = Some(id);
                    id
                }
            },
        };
        let stretch = set.velocity_stretch;
        let shape = set.shape;
        let material = set.material;
        for p in &set.particles {
            let transform = particle_transform(p, shape, stretch);
            self.instances.push(Instance {
                mesh: mesh_id,
                material,
                transform,
            });
            let mut attr = ParticleAttr::from(p);
            if shape == ParticleShape::SoftSprite {
                // Soft volumetric smoke/cloud sprite attenuates base opacity for translucent layering.
                attr.opacity = (attr.opacity * 0.65).clamp(0.0, 0.99);
            }
            self.instance_particle_attrs.push(Some(attr));
        }
        self.revisions.geometry += 1;
        self.changes.geometry = true;
        self.changes.lights = true;
        self.particle_sets.push(set);
        Ok(ParticleSetId(self.particle_sets.len() as u32 - 1))
    }

    pub fn curve_sets(&self) -> &[CurveSet] {
        &self.curve_sets
    }

    /// Adds a native GPU curve/ribbon set (hair, spline trails, foliage) with per-strand HDR
    /// color, emission, and opacity attributes.
    pub fn add_curves(&mut self, set: CurveSet) -> Result<CurveSetId, SceneError> {
        if set.material.index() >= self.materials.len() {
            return Err(SceneError::DanglingReference("material"));
        }
        let shape = set.shape;
        let radial = set.radial_segments;
        let material = set.material;
        for strand in &set.strands {
            let Some(mesh) = crate::particles::curve_strand_mesh(strand, shape, radial) else {
                continue;
            };
            let mesh_id = self.add_mesh(mesh);
            self.instances.push(Instance {
                mesh: mesh_id,
                material,
                transform: crate::IDENTITY,
            });
            self.instance_particle_attrs.push(Some(ParticleAttr {
                color: strand
                    .color
                    .map(|c| if c.is_finite() { c.max(0.0) } else { 0.0 }),
                opacity: if strand.opacity.is_finite() {
                    strand.opacity.clamp(0.0, 1.0)
                } else {
                    1.0
                },
                emission: strand
                    .emission
                    .map(|c| if c.is_finite() { c.max(0.0) } else { 0.0 }),
                age_norm: 0.0,
            }));
        }
        self.revisions.geometry += 1;
        self.changes.geometry = true;
        self.changes.lights = true;
        self.curve_sets.push(set);
        Ok(CurveSetId(self.curve_sets.len() as u32 - 1))
    }

    pub fn set_instance(&mut self, id: InstanceId, instance: Instance) -> Result<(), SceneError> {
        self.check(&instance)?;
        self.revisions.geometry += 1;
        let old = self.instances[id.index()];
        if old.mesh != instance.mesh {
            self.changes.geometry = true;
        } else if old != instance {
            if old.material != instance.material {
                self.changes.instance_materials = true;
            }
            mark(&mut self.changes.instances, id);
        }
        self.instances[id.index()] = instance;
        Ok(())
    }

    /// The id of the `index`-th instance, for tools that list instances by position.
    pub fn instance_id(&self, index: usize) -> Option<InstanceId> {
        (index < self.instances.len()).then_some(InstanceId(index as u32))
    }

    pub fn add_light(&mut self, light: Light) -> LightId {
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.lights.push(light);
        LightId(self.lights.len() as u32 - 1)
    }

    /// The id of the `index`-th light, for tools that list lights by position.
    pub fn light_id(&self, index: usize) -> Option<LightId> {
        (index < self.lights.len()).then_some(LightId(index as u32))
    }

    pub fn set_light(&mut self, id: LightId, light: Light) {
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.lights[id.index()] = light;
    }

    pub fn volumes(&self) -> &[Volume] {
        &self.volumes
    }

    /// Adds a participating medium after [`Volume::validate`]. Volumes travel with the lights, so
    /// adding or replacing one is a lighting change.
    pub fn add_volume(&mut self, volume: Volume) -> Result<VolumeId, SceneError> {
        volume.validate().map_err(SceneError::InvalidVolume)?;
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.volumes.push(volume);
        Ok(VolumeId(self.volumes.len() as u32 - 1))
    }

    /// Replaces a volume (a new simulation frame, say). Set `density_scale` and emission to 0 to hide it.
    pub fn set_volume(&mut self, id: VolumeId, volume: Volume) -> Result<(), SceneError> {
        volume.validate().map_err(SceneError::InvalidVolume)?;
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.volumes[id.index()] = volume;
        Ok(())
    }

    /// Light linking and the IES profile of a light (the defaults when never set).
    pub fn light_extra(&self, id: LightId) -> LightExtra {
        self.light_extras
            .get(id.index())
            .cloned()
            .unwrap_or_default()
    }

    pub fn set_light_extra(&mut self, id: LightId, extra: LightExtra) {
        if self.light_extra(id) == extra {
            return;
        }
        if self.light_extras.len() <= id.index() {
            self.light_extras
                .resize(id.index() + 1, LightExtra::default());
        }
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.light_extras[id.index()] = extra;
    }

    /// Which light-link groups an instance receives (all ones by default); see `LightExtra::link_mask`.
    pub fn instance_light_mask(&self, index: usize) -> u32 {
        self.instance_masks.get(index).copied().unwrap_or(!0)
    }

    pub fn set_instance_light_mask(&mut self, id: InstanceId, mask: u32) {
        if self.instance_light_mask(id.index()) == mask {
            return;
        }
        if self.instance_masks.len() <= id.index() {
            self.instance_masks.resize(id.index() + 1, !0);
        }
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.instance_masks[id.index()] = mask;
    }

    /// The light-link bits an emissive instance (an area light) emits as; all ones by default.
    pub fn instance_emit_mask(&self, index: usize) -> u32 {
        self.emit_masks.get(index).copied().unwrap_or(!0)
    }

    /// Sets the light group of an emissive instance. Emitter records carry it, so a change rebuilds.
    pub fn set_instance_emit_mask(&mut self, id: InstanceId, mask: u32) {
        if self.instance_emit_mask(id.index()) == mask {
            return;
        }
        if self.emit_masks.len() <= id.index() {
            self.emit_masks.resize(id.index() + 1, !0);
        }
        self.revisions.lighting += 1;
        self.changes.geometry = true;
        self.emit_masks[id.index()] = mask;
    }

    pub fn stylization_world(&self) -> StylizationWorld {
        self.stylization_world
    }

    /// Camera rays that leave the scene return black instead of the sky (a transparent film). The
    /// sky still lights the scene.
    pub fn transparent_background(&self) -> bool {
        self.transparent_background
    }

    pub fn set_transparent_background(&mut self, on: bool) {
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.transparent_background = on;
    }

    pub fn set_stylization_world(&mut self, world: StylizationWorld) {
        self.revisions.lighting += 1;
        self.changes.lights = true;
        self.stylization_world = world;
    }

    pub fn set_camera(&mut self, camera: Camera) {
        self.revisions.camera += 1;
        self.changes.camera = true;
        self.camera = camera;
    }

    /// Looks at the scene's bounding sphere from +z (glTF's front) so the whole model is in view.
    /// Use it when the source had no camera. Does nothing for an empty scene.
    pub fn frame_camera(&mut self) {
        let (mut lo, mut hi) = ([f32::MAX; 3], [f32::MIN; 3]);
        for inst in &self.instances {
            for p in self.meshes[inst.mesh.index()].positions() {
                for a in 0..3 {
                    let t = inst.transform[a];
                    let v = t[0] * p[0] + t[1] * p[1] + t[2] * p[2] + t[3];
                    lo[a] = lo[a].min(v);
                    hi[a] = hi[a].max(v);
                }
            }
        }
        if lo[0] > hi[0] {
            return;
        }
        let c: [f32; 3] = std::array::from_fn(|a| (lo[a] + hi[a]) / 2.0);
        let r = (0..3).map(|a| (hi[a] - lo[a]).powi(2)).sum::<f32>().sqrt() / 2.0;
        let mut cam = Camera::default();
        let dist = r / (cam.vertical_fov / 2.0).sin() * 1.05;
        cam.transform[0][3] = c[0];
        cam.transform[1][3] = c[1];
        cam.transform[2][3] = c[2] + dist;
        cam.focus_distance = dist;
        self.set_camera(cam);
    }

    fn check(&self, i: &Instance) -> Result<(), SceneError> {
        if i.mesh.index() >= self.meshes.len() {
            return Err(SceneError::DanglingReference("mesh"));
        }
        if i.material.index() >= self.materials.len() {
            return Err(SceneError::DanglingReference("material"));
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{HybridSurface, StylizationLayer};

    fn tri() -> Mesh {
        Mesh::new(
            vec![[0.0; 3], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]],
            None,
            None,
            vec![0, 1, 2],
        )
        .unwrap()
    }

    /// Each mutation bumps exactly its own counter by one.
    #[test]
    fn mutations_bump_only_their_revision() {
        let mut s = Scene::new();
        let mut expect = Revisions::default();
        assert_eq!(s.revisions(), expect);

        let mesh = s.add_mesh(tri());
        expect.geometry += 1;
        assert_eq!(s.revisions(), expect);

        let material = s.add_material(Material::default());
        expect.material += 1;
        assert_eq!(s.revisions(), expect);

        let inst = Instance {
            mesh,
            material,
            transform: IDENTITY,
        };
        let id = s.add_instance(inst).unwrap();
        expect.geometry += 1;
        assert_eq!(s.revisions(), expect);

        s.set_instance(id, inst).unwrap();
        s.set_mesh(mesh, tri());
        expect.geometry += 2;
        assert_eq!(s.revisions(), expect);

        s.set_material(material, Material::default());
        expect.material += 1;
        assert_eq!(s.revisions(), expect);

        let toon = Material {
            stylization: vec![StylizationLayer::HybridSurface(HybridSurface::TOON)],
            ..Default::default()
        };
        s.set_material(material, toon.clone());
        expect.material += 1;
        expect.stylization += 1;
        assert_eq!(s.revisions(), expect);

        s.set_material(material, toon);
        expect.material += 1;
        assert_eq!(s.revisions(), expect);

        let light = s.add_light(Light::Environment { color: [1.0; 3] });
        s.set_light(light, Light::Environment { color: [0.5; 3] });
        expect.lighting += 2;
        assert_eq!(s.revisions(), expect);

        s.set_camera(Camera::default());
        expect.camera += 1;
        assert_eq!(s.revisions(), expect);
    }

    #[test]
    fn changes_name_what_to_update() {
        let mut s = Scene::new();
        let mesh = s.add_mesh(tri());
        let material = s.add_material(Material::default());
        let inst = Instance {
            mesh,
            material,
            transform: IDENTITY,
        };
        let id = s.add_instance(inst).unwrap();
        assert!(s.take_changes().geometry);
        assert!(s.take_changes().is_empty());

        let mut moved = inst;
        moved.transform[0][3] = 1.0;
        s.set_instance(id, moved).unwrap();
        s.set_instance(id, moved).unwrap();
        let c = s.take_changes();
        assert_eq!((c.geometry, c.instances.clone()), (false, vec![id]));

        let mut bent = tri();
        let mut p = bent.positions().to_vec();
        p[1][0] = 2.0;
        bent = Mesh::new(p, None, None, vec![0, 1, 2]).unwrap();
        s.set_mesh(mesh, bent);
        let c = s.take_changes();
        assert_eq!((c.geometry, c.deformed), (false, vec![mesh]));

        let m = Material {
            stylization: vec![StylizationLayer::HybridSurface(HybridSurface::TOON)],
            ..Default::default()
        };
        s.set_material(material, m);
        assert!(s.take_changes().is_empty(), "stylization is not GPU data");
        let mut m = Material::default();
        m.base.roughness = 0.1;
        s.set_material(material, m);
        assert_eq!(s.take_changes().materials, vec![material]);

        s.set_camera(Camera::default());
        let light = s.add_light(Light::Environment { color: [1.0; 3] });
        s.set_light(light, Light::Environment { color: [2.0; 3] });
        let c = s.take_changes();
        assert!(c.camera && c.lights && !c.geometry);
    }

    #[test]
    fn dangling_instance_is_rejected_without_a_revision_bump() {
        let mut s = Scene::new();
        let mesh = s.add_mesh(tri());
        let before = s.revisions();
        let inst = Instance {
            mesh,
            material: MaterialId(0),
            transform: IDENTITY,
        };
        assert_eq!(
            s.add_instance(inst),
            Err(SceneError::DanglingReference("material"))
        );
        assert_eq!(s.revisions(), before);
        assert!(s.instances().is_empty());
    }

    #[test]
    fn frame_time_and_temporal_reprojection_rules() {
        let mut s = Scene::new();
        let mesh = s.add_mesh(tri());
        let mat0 = s.add_material(Material::default());
        let mat1 = s.add_material(Material::default());
        let inst = Instance {
            mesh,
            material: mat0,
            transform: IDENTITY,
        };
        let id = s.add_instance(inst).unwrap();
        let _ = s.take_changes();
        assert!(s.prev_frame().is_none());

        s.set_frame_time(FrameTime::at(0, 0.0).with_shutter(-0.01, 0.01));
        assert!(s.frame_time().has_shutter());
        s.advance_frame(FrameTime::at(1, 1.0 / 24.0));
        let prev = s.prev_frame().unwrap();
        assert_eq!(prev.frame_time.frame, 0);
        assert_eq!(prev.instance_transforms, vec![IDENTITY]);
        assert_eq!(s.frame_time().frame, 1);

        // Camera and rigid instance motion are temporally reprojectable.
        let mut moved = inst;
        moved.transform[0][3] = 2.0;
        s.set_instance(id, moved).unwrap();
        s.set_camera(Camera::default());
        assert!(s.take_changes().temporal_reprojectable());

        // Re-assigning an instance's material invalidates temporal history.
        moved.material = mat1;
        s.set_instance(id, moved).unwrap();
        assert!(!s.take_changes().temporal_reprojectable());

        // Light edits also invalidate temporal history.
        s.add_light(Light::Environment { color: [1.0; 3] });
        assert!(!s.take_changes().temporal_reprojectable());

        s.reset_temporal_history();
        assert!(s.prev_frame().is_none());
    }
}
