#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 15 "shaders/vcm_grid_scatter.slang"
uint hashCell_0(int3 cell_0)
{

    return (((uint(cell_0.x) * 73856093U) ^ (uint(cell_0.y) * 19349663U)) ^ (uint(cell_0.z) * 83492791U)) & 262143U;
}


#line 9
struct KernelContext_0
{
    uint device* vcmParams_0;
    uint device* vcmCounters_0;
    uint device* vcmLightVerts_0;
    uint device* vcmGridCounts_0;
    uint device* vcmGridSorted_0;
};


#line 23
[[kernel]] void vcm_grid_scatter(uint3 tid_0 [[thread_position_in_grid]], uint device* vcmParams_1 [[buffer(0)]], uint device* vcmCounters_1 [[buffer(2)]], uint device* vcmLightVerts_1 [[buffer(1)]], uint device* vcmGridCounts_1 [[buffer(3)]], uint device* vcmGridSorted_1 [[buffer(4)]])
{

#line 23
    thread KernelContext_0 kernelContext_0;

#line 23
    (&kernelContext_0)->vcmParams_0 = vcmParams_1;

#line 23
    (&kernelContext_0)->vcmCounters_0 = vcmCounters_1;

#line 23
    (&kernelContext_0)->vcmLightVerts_0 = vcmLightVerts_1;

#line 23
    (&kernelContext_0)->vcmGridCounts_0 = vcmGridCounts_1;

#line 23
    (&kernelContext_0)->vcmGridSorted_0 = vcmGridSorted_1;

    uint idx_0 = tid_0.x;
    uint maxVerts_0 = vcmParams_1[int(1)];

    if(idx_0 >= (min(vcmCounters_1[int(0)], maxVerts_0)))
    {

#line 29
        return;
    }
    uint o_0 = idx_0 * 20U;

#line 39
    uint h_0 = hashCell_0(int3(floor(float3((as_type<float>(((&kernelContext_0)->vcmLightVerts_0[o_0]))), (as_type<float>(((&kernelContext_0)->vcmLightVerts_0[o_0 + 1U]))), (as_type<float>(((&kernelContext_0)->vcmLightVerts_0[o_0 + 2U])))) * float3((as_type<float>(((&kernelContext_0)->vcmParams_0[int(18)])))) )));


    uint localOff_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_0)->vcmGridCounts_0+h_0)), 1U, memory_order_relaxed);
    uint dst_0 = *((&kernelContext_0)->vcmGridCounts_0+(262144U + h_0)) + localOff_0;
    if(dst_0 < maxVerts_0)
    {

#line 45
        *((&kernelContext_0)->vcmGridSorted_0+dst_0) = idx_0;

#line 44
    }

    return;
}

