#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 17 "shaders/aerion/vbuffer.slang"
struct _MatrixStorage_float4x4_ColMajornatural_0
{
    array<float4, int(4)> data_0;
};


#line 17
struct VBufCamera_natural_0
{
    _MatrixStorage_float4x4_ColMajornatural_0 viewProj_0;
    uint hasTranslucent_0;
    uint _pad0_0;
    uint _pad1_0;
    uint _pad2_0;
};


#line 12 "shaders/include/tex_heap.slang"
struct _Array_default_Texture2D1024_0
{
    array<texture2d<float, access::sample>, int(1024)> data_1;
};


#line 12
struct TexHeap_default_0
{
    _Array_default_Texture2D1024_0 textures_0;
    sampler linearSampler_0;
};


#line 12
struct KernelContext_0
{
    uint device* instances_0;
    float device* positions_0;
    VBufCamera_natural_0 constant* cam_0;
    float device* uvs_0;
    float device* materials_0;
    TexHeap_default_0 constant* texHeap_0;
};


#line 30 "shaders/aerion/vbuffer.slang"
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_0)
{
    thread float3 r_0;

#line 32
    uint row_0 = 0U;
    for(;;)
    {

#line 33
        if(row_0 < 3U)
        {
        }
        else
        {

#line 33
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_0[row_0] = (as_type<float>((kernelContext_0->instances_0[o_0]))) * p_0.x + (as_type<float>((kernelContext_0->instances_0[o_0 + 1U]))) * p_0.y + (as_type<float>((kernelContext_0->instances_0[o_0 + 2U]))) * p_0.z + (as_type<float>((kernelContext_0->instances_0[o_0 + 3U])));

#line 33
        row_0 = row_0 + 1U;

#line 33
    }

#line 41
    return r_0;
}


#line 2908 "core.meta.slang"
struct pixelOutput_0
{
    uint2 output_0 [[color(0)]];
};


#line 2908
struct pixelInput_0
{
    [[flat]] uint instanceId_0 [[user(INSTANCE_ID)]];
    float2 uv_0 [[user(TEXCOORD)]];
};


#line 64 "shaders/aerion/vbuffer.slang"
[[fragment]] pixelOutput_0 fsMain(pixelInput_0 _S1 [[stage_in]], uint primId_0 [[primitive_id]], float4 clipPos_0 [[position]], uint device* instances_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], VBufCamera_natural_0 constant* cam_1 [[buffer(1)]], float device* uvs_1 [[buffer(3)]], float device* materials_1 [[buffer(5)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]])
{

#line 64
    thread KernelContext_0 kernelContext_1;

#line 64
    (&kernelContext_1)->instances_0 = instances_1;

#line 64
    (&kernelContext_1)->positions_0 = positions_1;

#line 64
    (&kernelContext_1)->cam_0 = cam_1;

#line 64
    (&kernelContext_1)->uvs_0 = uvs_1;

#line 64
    (&kernelContext_1)->materials_0 = materials_1;

#line 64
    (&kernelContext_1)->texHeap_0 = texHeap_1;

    if((cam_1->hasTranslucent_0) != 0U)
    {
        uint mi_0 = (&kernelContext_1)->instances_0[_S1.instanceId_0 * 16U + 2U] * 32U;
        float op_0 = (&kernelContext_1)->materials_0[mi_0 + 22U];
        uint tex_0 = uint((&kernelContext_1)->materials_0[mi_0 + 23U]);

#line 70
        bool _S2;
        if(tex_0 > 0U)
        {

#line 71
            _S2 = op_0 > 0.0f;

#line 71
        }
        else
        {

#line 71
            _S2 = false;

#line 71
        }

#line 71
        float op_1;

#line 71
        if(_S2)
        {

#line 71
            op_1 = op_0 * (((&(&kernelContext_1)->texHeap_0->textures_0)->data_1[tex_0 - 1U]).sample(((&kernelContext_1)->texHeap_0->linearSampler_0), (_S1.uv_0))).x;

#line 71
        }
        else
        {

#line 71
            op_1 = op_0;

#line 71
        }

#line 77
        if(op_1 < 0.004999999888241291f)
        {

#line 78
            discard_fragment();

#line 77
        }

#line 66
    }

#line 66
    pixelOutput_0 _S3 = { uint2(_S1.instanceId_0, primId_0) };

#line 80
    return _S3;
}


#line 80
struct vsMain_Result_0
{
    float4 clipPos_1 [[position]];
    uint instanceId_1 [[user(INSTANCE_ID)]];
    float2 uv_1 [[user(TEXCOORD)]];
};


#line 23
struct VsOut_0
{
    float4 clipPos_2;
    [[flat]] uint instanceId_2;
    float2 uv_2;
};


#line 23
[[vertex]] vsMain_Result_0 vsMain(uint rawVid_0 [[vertex_id]], uint relIid_0 [[instance_id]], uint baseIid_0 [[base_instance]], uint device* instances_2 [[buffer(4)]], float device* positions_2 [[buffer(2)]], VBufCamera_natural_0 constant* cam_2 [[buffer(1)]], float device* uvs_2 [[buffer(3)]], float device* materials_2 [[buffer(5)]], TexHeap_default_0 constant* texHeap_2 [[buffer(0)]])
{

#line 23
    thread KernelContext_0 kernelContext_2;

#line 23
    (&kernelContext_2)->instances_0 = instances_2;

#line 23
    (&kernelContext_2)->positions_0 = positions_2;

#line 23
    (&kernelContext_2)->cam_0 = cam_2;

#line 23
    (&kernelContext_2)->uvs_0 = uvs_2;

#line 23
    (&kernelContext_2)->materials_0 = materials_2;

#line 23
    (&kernelContext_2)->texHeap_0 = texHeap_2;

#line 50
    uint iid_0 = baseIid_0 + (relIid_0 - baseIid_0);
    uint _S4 = iid_0 * 16U;
    uint vid_0 = rawVid_0 + instances_2[_S4];
    uint _S5 = 3U * vid_0;

#line 53
    float3 _S6 = transformPoint_0(_S4 + 4U, float3(positions_2[_S5], positions_2[_S5 + 1U], positions_2[_S5 + 2U]), &kernelContext_2);


    thread VsOut_0 o_1;
    (&o_1)->clipPos_2 = (((float4(_S6, 1.0f)) * (matrix<float,int(4),int(4)> ((&kernelContext_2)->cam_0->viewProj_0.data_0[int(0)][int(0)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(1)][int(0)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(2)][int(0)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(3)][int(0)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(0)][int(1)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(1)][int(1)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(2)][int(1)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(3)][int(1)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(0)][int(2)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(1)][int(2)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(2)][int(2)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(3)][int(2)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(0)][int(3)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(1)][int(3)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(2)][int(3)], (&kernelContext_2)->cam_0->viewProj_0.data_0[int(3)][int(3)]))));
    (&o_1)->instanceId_2 = iid_0;
    uint _S7 = 2U * vid_0;

#line 59
    (&o_1)->uv_2 = float2((&kernelContext_2)->uvs_0[_S7], (&kernelContext_2)->uvs_0[_S7 + 1U]);

#line 59
    thread vsMain_Result_0 _S8;

#line 59
    (&_S8)->clipPos_1 = o_1.clipPos_2;

#line 59
    (&_S8)->instanceId_1 = o_1.instanceId_2;

#line 59
    (&_S8)->uv_1 = o_1.uv_2;

#line 59
    return _S8;
}

