//! Aerion core: GPU-API-independent Render Graph (pass DAG, resource lifetimes, timings) and
//! GPU-driven `RenderScene` camera/draw contracts shared across Metal and Vulkan backends.

pub mod graph;
pub mod scene;

pub use graph::{
    CompiledGraph, FrameTimings, GraphError, PassDesc, PassId, PassKind, PassTiming, RenderGraph,
    ResourceDesc, ResourceId, ResourceKind, ResourceLifetime, TextureFormat,
};
pub use scene::{
    AdaptiveQualityOptions, AdaptiveQualityScheduler, CameraMatrices, CullStats, DrawItem,
    FrameBudget, GiAlgorithm, GiOptions, InstanceBounds, RadianceCacheOptions, RenderOptions,
    SceneSyncReport, TemporalOptions, halton_jitter,
};
