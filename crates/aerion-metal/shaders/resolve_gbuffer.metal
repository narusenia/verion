#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 12 "shaders/include/tex_heap.slang"
struct _Array_default_Texture2D1024_0
{
    array<texture2d<float, access::sample>, int(1024)> data_0;
};


#line 12
struct TexHeap_default_0
{
    _Array_default_Texture2D1024_0 textures_0;
    sampler linearSampler_0;
};


#line 19 "shaders/aerion/resolve_gbuffer.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> vbuffer_0;
    float device* normalsOut_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
    float device* coverage_0;
    float device* uvSdfOut_0;
    float device* tangentOut_0;
    texture2d<float, access::read_write> texGuideOut_0;
    texture2d<uint, access::read_write> texIdsOut_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* vfaceSdf_0;
};


#line 34
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 34
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 70
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 72
    float _S2 = pf_0(17U, kernelContext_1);

#line 72
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 73
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 75
    uint r_0 = 0U;
    for(;;)
    {

#line 76
        if(r_0 < 3U)
        {
        }
        else
        {

#line 76
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 78
        uint _S5 = r_0;

#line 78
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 79
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 79
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 79
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 79
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 76
        r_0 = r_0 + 1U;

#line 76
    }

#line 81
    return normalize(worldDir_0);
}


#line 39
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};

InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_2)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_2->instances_0[base_0]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_2->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_2->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_2->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 35
float3 vertexPos_0(uint v_0, KernelContext_0 thread* kernelContext_3)
{

#line 35
    uint _S11 = 3U * v_0;

#line 35
    return float3(kernelContext_3->positions_0[_S11], kernelContext_3->positions_0[_S11 + 1U], kernelContext_3->positions_0[_S11 + 2U]);
}


#line 55
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 120
bool intersectTriPlane_0(float3 org_0, float3 dir_0, float3 p0_0, float3 e1_0, float3 e2_0, float thread* t_1, float2 thread* bary_0)
{
    float3 h_1 = cross(dir_0, e2_0);
    float a_0 = dot(e1_0, h_1);
    if((abs(a_0)) < 9.999999960041972e-13f)
    {
        *t_1 = 0.0f;
        *bary_0 = float2(0.3333333432674408f, 0.3333333432674408f);
        return false;
    }
    float f_0 = 1.0f / a_0;
    float3 s_0 = org_0 - p0_0;
    float u_1 = f_0 * dot(s_0, h_1);
    float3 q_0 = cross(s_0, e1_0);
    float v_1 = f_0 * dot(dir_0, q_0);
    *t_1 = f_0 * dot(e2_0, q_0);
    *bary_0 = float2(u_1, v_1);
    return true;
}

float2 clampBary_0(float2 b_0)
{
    float _S12 = max(b_0.x, 0.0f);
    float _S13 = max(b_0.y, 0.0f);
    float sum_0 = _S12 + _S13;

#line 144
    float b1_0;

#line 144
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S13 / sum_0;

#line 148
        b1_0 = _S12 / sum_0;

#line 148
        b2_0 = b2_1;

#line 145
    }
    else
    {

#line 145
        b1_0 = _S12;

#line 145
        b2_0 = _S13;

#line 145
    }

#line 150
    return float2(b1_0, b2_0);
}


#line 37
float3 vertexNormal_0(uint v_2, KernelContext_0 thread* kernelContext_4)
{

#line 37
    uint _S14 = 3U * v_2;

#line 37
    return float3(kernelContext_4->vnormals_0[_S14], kernelContext_4->vnormals_0[_S14 + 1U], kernelContext_4->vnormals_0[_S14 + 2U]);
}


#line 63
float3 xformNormal_0(const InstXform_0 thread* xf_2, float3 n_0)
{
    float3 _S15 = xf_2->r1_0.xyz;

#line 65
    float3 _S16 = xf_2->r2_0.xyz;

#line 65
    float3 c0_0 = cross(_S15, _S16);
    float3 _S17 = xf_2->r0_0.xyz;

#line 66
    float s_1;

#line 66
    if((dot(_S17, c0_0)) < 0.0f)
    {

#line 66
        s_1 = -1.0f;

#line 66
    }
    else
    {

#line 66
        s_1 = 1.0f;

#line 66
    }
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(_S16, _S17), n_0), dot(cross(_S17, _S15), n_0));
}


#line 155
[[kernel]] void resolve_gbuffer(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(10)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* normalsOut_1 [[buffer(11)]], float device* albedoDepth_1 [[buffer(12)]], uint device* objectIds_1 [[buffer(13)]], uint device* materialIds_1 [[buffer(14)]], float device* coverage_1 [[buffer(15)]], float device* uvSdfOut_1 [[buffer(17)]], float device* tangentOut_1 [[buffer(18)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(1)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(2)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(1)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(9)]])
{

#line 155
    thread KernelContext_0 kernelContext_5;

#line 155
    (&kernelContext_5)->params_0 = params_1;

#line 155
    (&kernelContext_5)->vbuffer_0 = vbuffer_1;

#line 155
    (&kernelContext_5)->normalsOut_0 = normalsOut_1;

#line 155
    (&kernelContext_5)->albedoDepth_0 = albedoDepth_1;

#line 155
    (&kernelContext_5)->objectIds_0 = objectIds_1;

#line 155
    (&kernelContext_5)->materialIds_0 = materialIds_1;

#line 155
    (&kernelContext_5)->coverage_0 = coverage_1;

#line 155
    (&kernelContext_5)->uvSdfOut_0 = uvSdfOut_1;

#line 155
    (&kernelContext_5)->tangentOut_0 = tangentOut_1;

#line 155
    (&kernelContext_5)->texGuideOut_0 = texGuideOut_1;

#line 155
    (&kernelContext_5)->texIdsOut_0 = texIdsOut_1;

#line 155
    (&kernelContext_5)->instances_0 = instances_1;

#line 155
    (&kernelContext_5)->indices_0 = indices_1;

#line 155
    (&kernelContext_5)->positions_0 = positions_1;

#line 155
    (&kernelContext_5)->vnormals_0 = vnormals_1;

#line 155
    (&kernelContext_5)->materials_0 = materials_1;

#line 155
    (&kernelContext_5)->uvs_0 = uvs_1;

#line 155
    (&kernelContext_5)->texHeap_0 = texHeap_1;

#line 155
    (&kernelContext_5)->vfaceSdf_0 = vfaceSdf_1;

    uint w_1 = params_1[0U];
    uint h_2 = params_1[1U];
    uint _S18 = tid_0.x;

#line 159
    bool _S19;

#line 159
    if(_S18 >= w_1)
    {

#line 159
        _S19 = true;

#line 159
    }
    else
    {

#line 159
        _S19 = (tid_0.y) >= h_2;

#line 159
    }

#line 159
    if(_S19)
    {

#line 160
        return;
    }
    uint _S20 = tid_0.y;

#line 162
    uint pixel_0 = _S20 * w_1 + _S18;
    bool needExtra_0 = ((&kernelContext_5)->params_0[47U] & 2U) != 0U;
    uint2 _S21 = tid_0.xy;

#line 164
    int3 _S22 = int3(int2(_S21), int(0));

#line 164
    uint2 vis_0 = (((&kernelContext_5)->vbuffer_0).read(vec<uint,2>(((_S22)).xy), uint(((_S22)).z)).xy);
    uint _S23 = vis_0.x;

#line 165
    if(_S23 == 4294967295U)
    {
        uint _S24 = 3U * pixel_0;

#line 167
        *((&kernelContext_5)->normalsOut_0+_S24) = 0.0f;
        uint _S25 = _S24 + 1U;

#line 168
        *((&kernelContext_5)->normalsOut_0+_S25) = 0.0f;
        uint _S26 = _S24 + 2U;

#line 169
        *((&kernelContext_5)->normalsOut_0+_S26) = 0.0f;
        uint _S27 = 4U * pixel_0;

#line 170
        *((&kernelContext_5)->albedoDepth_0+_S27) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S27 + 1U)) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S27 + 2U)) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S27 + 3U)) = 0.0f;
        *((&kernelContext_5)->objectIds_0+pixel_0) = 0U;
        *((&kernelContext_5)->materialIds_0+pixel_0) = 0U;
        *((&kernelContext_5)->coverage_0+pixel_0) = 0.0f;
        if(needExtra_0)
        {
            *((&kernelContext_5)->uvSdfOut_0+_S24) = 0.0f;
            *((&kernelContext_5)->uvSdfOut_0+_S25) = 0.0f;
            *((&kernelContext_5)->uvSdfOut_0+_S26) = -1.0f;
            *((&kernelContext_5)->tangentOut_0+_S24) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S25) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S26) = 0.0f;

#line 177
        }

#line 186
        (&kernelContext_5)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S21);
        (&kernelContext_5)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S21);
        return;
    }

#line 188
    float _S28 = pf_0(2U, &kernelContext_5);



    float aspect_1 = float(w_1) / float(h_2);

#line 192
    float _S29 = pf_0(50U, &kernelContext_5);

#line 192
    float _S30 = pf_0(51U, &kernelContext_5);

    float2 pxRay_0 = float2(float(_S18) + 0.5f - _S29, float(_S20) + 0.5f - _S30);

#line 194
    float _S31 = pf_0(24U, &kernelContext_5);

#line 194
    float _S32 = pf_0(28U, &kernelContext_5);

#line 194
    float _S33 = pf_0(32U, &kernelContext_5);
    float3 org_1 = float3(_S31, _S32, _S33);
    thread float3 camDir_1;

#line 196
    float3 _S34 = pixelRayDir_0(pxRay_0, w_1, h_2, _S28, aspect_1, &camDir_1, &kernelContext_5);

#line 201
    uint inst_0 = _S23 * 16U;
    uint vo_0 = (&kernelContext_5)->instances_0[inst_0];
    uint tri_0 = (&kernelContext_5)->instances_0[inst_0 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_5)->instances_0[inst_0 + 2U];
    uint mi_0 = matIdx_0 * 36U;

    uint i0_0 = (&kernelContext_5)->indices_0[tri_0] + vo_0;
    uint i1_0 = (&kernelContext_5)->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = (&kernelContext_5)->indices_0[tri_0 + 2U] + vo_0;

#line 209
    InstXform_0 _S35 = loadInstXform_0(inst_0 + 4U, &kernelContext_5);

#line 209
    float3 _S36 = vertexPos_0(i0_0, &kernelContext_5);

#line 209
    thread InstXform_0 _S37 = _S35;

#line 209
    float3 _S38 = xformPoint_0(&_S37, _S36);

#line 209
    float3 _S39 = vertexPos_0(i1_0, &kernelContext_5);

#line 209
    thread InstXform_0 _S40 = _S35;

#line 209
    float3 _S41 = xformPoint_0(&_S40, _S39);

#line 209
    float3 _S42 = vertexPos_0(i2_0, &kernelContext_5);

#line 209
    thread InstXform_0 _S43 = _S35;

#line 209
    float3 _S44 = xformPoint_0(&_S43, _S42);

#line 215
    float3 e1_1 = _S41 - _S38;
    float3 e2_1 = _S44 - _S38;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S45 = intersectTriPlane_0(org_1, _S34, _S38, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_1 = clampBary_0(rawBary_0);
    float b1_1 = bary_1.x;
    float b2_2 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_2;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S34)) <= 0.0f;

#line 228
    float3 _S46 = vertexNormal_0(i0_0, &kernelContext_5);

    float3 _S47 = float3(b0_0)  * _S46;

#line 230
    float3 _S48 = vertexNormal_0(i1_0, &kernelContext_5);

#line 230
    float3 _S49 = _S47 + float3(b1_1)  * _S48;

#line 230
    float3 _S50 = vertexNormal_0(i2_0, &kernelContext_5);

#line 230
    float3 nsObj_0 = _S49 + float3(b2_2)  * _S50;

#line 230
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 231
        thread InstXform_0 _S51 = _S35;

#line 231
        float3 _S52 = xformNormal_0(&_S51, nsObj_0);

        float3 ns_1 = normalize(_S52);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 234
            ns_0 = - ns_1;

#line 234
        }
        else
        {

#line 234
            ns_0 = ns_1;

#line 234
        }

#line 231
    }
    else
    {

#line 231
        ns_0 = ng_0;

#line 231
    }

#line 231
    float3 gbufNormal_0;

#line 237
    if(outside_0)
    {

#line 237
        gbufNormal_0 = ns_0;

#line 237
    }
    else
    {

#line 237
        gbufNormal_0 = - ns_0;

#line 237
    }

    float3 albedo_0 = float3((&kernelContext_5)->materials_0[mi_0], (&kernelContext_5)->materials_0[mi_0 + 1U], (&kernelContext_5)->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint((&kernelContext_5)->materials_0[mi_0 + 10U]);
    uint texNm_0 = uint((&kernelContext_5)->materials_0[mi_0 + 13U]);
    float2 _S53 = float2(0.0f) ;



    bool _S54 = texBase_0 > 0U;

#line 246
    if(_S54)
    {

#line 246
        _S19 = true;

#line 246
    }
    else
    {

#line 246
        _S19 = texNm_0 > 0U;

#line 246
    }

#line 246
    if(_S19)
    {

#line 246
        _S19 = true;

#line 246
    }
    else
    {

#line 246
        _S19 = needExtra_0;

#line 246
    }

#line 246
    float2 uv0_0;

#line 246
    float2 d1_0;

#line 246
    float2 d2_0;

#line 246
    float2 uv_0;

#line 246
    if(_S19)
    {
        uint _S55 = 2U * i0_0;

#line 248
        float2 uv0_1 = float2((&kernelContext_5)->uvs_0[_S55], (&kernelContext_5)->uvs_0[_S55 + 1U]);
        uint _S56 = 2U * i1_0;
        uint _S57 = 2U * i2_0;
        float2 d1_1 = float2((&kernelContext_5)->uvs_0[_S56], (&kernelContext_5)->uvs_0[_S56 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_5)->uvs_0[_S57], (&kernelContext_5)->uvs_0[_S57 + 1U]) - uv0_1;
        float2 _S58 = uv0_1 + float2(b1_1)  * d1_1 + float2(b2_2)  * d2_1;

#line 253
        uv0_0 = uv0_1;

#line 253
        d1_0 = d1_1;

#line 253
        d2_0 = d2_1;

#line 253
        uv_0 = _S58;

#line 246
    }
    else
    {

#line 246
        uv0_0 = _S53;

#line 246
        d1_0 = _S53;

#line 246
        d2_0 = _S53;

#line 246
        uv_0 = _S53;

#line 246
    }

#line 255
    if(_S54)
    {

#line 255
        _S19 = true;

#line 255
    }
    else
    {

#line 255
        _S19 = texNm_0 > 0U;

#line 255
    }

#line 255
    float3 albedo_1;

#line 255
    if(_S19)
    {
        thread float3 camDirX_0;

#line 257
        float3 _S59 = pixelRayDir_0(pxRay_0 + float2(1.0f, 0.0f), w_1, h_2, _S28, aspect_1, &camDirX_0, &kernelContext_5);

#line 257
        thread float3 camDirY_0;

#line 257
        float3 _S60 = pixelRayDir_0(pxRay_0 + float2(0.0f, 1.0f), w_1, h_2, _S28, aspect_1, &camDirY_0, &kernelContext_5);


        thread float tX_0;
        thread float2 baryX_0;
        bool okX_0 = intersectTriPlane_0(org_1, _S59, _S38, e1_1, e2_1, &tX_0, &baryX_0);

#line 260
        thread float tY_0;
        thread float2 baryY_0;

        bool okY_0 = intersectTriPlane_0(org_1, _S60, _S38, e1_1, e2_1, &tY_0, &baryY_0);

#line 263
        float2 dUVdx_0;
        if(okX_0)
        {

#line 264
            dUVdx_0 = uv0_0 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_0;

#line 264
        }
        else
        {

#line 264
            dUVdx_0 = _S53;

#line 264
        }

#line 264
        float2 dUVdy_0;
        if(okY_0)
        {

#line 265
            dUVdy_0 = uv0_0 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_0;

#line 265
        }
        else
        {

#line 265
            dUVdy_0 = _S53;

#line 265
        }
        float lx_0 = length(dUVdx_0);
        if(lx_0 > 0.5f)
        {

#line 267
            dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 267
        }
        float ly_0 = length(dUVdy_0);
        if(ly_0 > 0.5f)
        {

#line 269
            dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 269
        }
        if(_S54)
        {

#line 270
            albedo_1 = albedo_0 * (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 270
        }
        else
        {

#line 270
            albedo_1 = albedo_0;

#line 270
        }

#line 276
        if(texNm_0 > 0U)
        {
            float _S61 = d1_0.x;

#line 278
            float _S62 = d2_0.y;

#line 278
            float _S63 = d2_0.x;

#line 278
            float _S64 = d1_0.y;

#line 278
            float det_0 = _S61 * _S62 - _S63 * _S64;

#line 278
            float3 _S65 = float3(det_0) ;
            float3 dPdu_0 = (e1_1 * float3(_S62)  - e2_1 * float3(_S64) ) / _S65;
            float3 dPdv_0 = (e2_1 * float3(_S61)  - e1_1 * float3(_S63) ) / _S65;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 282
                _S19 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 282
            }
            else
            {

#line 282
                _S19 = false;

#line 282
            }

#line 282
            if(_S19)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(ns_0, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 286
                    gbufNormal_0 = - bt_0;

#line 286
                }
                else
                {

#line 286
                    gbufNormal_0 = bt_0;

#line 286
                }



                float3 nt_0 = (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                uint _S66 = mi_0 + 14U;

#line 291
                float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_5)->materials_0[_S66]))  * tg_1 + float3((nt_0.y * (&kernelContext_5)->materials_0[_S66]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
                if(outside_0)
                {

#line 292
                    ns_0 = ns_2;

#line 292
                }
                else
                {

#line 292
                    ns_0 = - ns_2;

#line 292
                }

#line 292
                gbufNormal_0 = ns_0;

#line 282
            }

#line 276
        }

#line 255
    }
    else
    {

#line 255
        albedo_1 = albedo_0;

#line 255
    }

#line 297
    uint _S67 = 3U * pixel_0;

#line 297
    *((&kernelContext_5)->normalsOut_0+_S67) = gbufNormal_0.x;
    uint _S68 = _S67 + 1U;

#line 298
    float _S69 = gbufNormal_0.y;

#line 298
    *((&kernelContext_5)->normalsOut_0+_S68) = _S69;
    uint _S70 = _S67 + 2U;

#line 299
    *((&kernelContext_5)->normalsOut_0+_S70) = gbufNormal_0.z;
    uint _S71 = 4U * pixel_0;

#line 300
    *((&kernelContext_5)->albedoDepth_0+_S71) = albedo_1.x;
    *((&kernelContext_5)->albedoDepth_0+(_S71 + 1U)) = albedo_1.y;
    *((&kernelContext_5)->albedoDepth_0+(_S71 + 2U)) = albedo_1.z;
    *((&kernelContext_5)->albedoDepth_0+(_S71 + 3U)) = depth_0;
    uint _S72 = _S23 + 1U;

#line 304
    *((&kernelContext_5)->objectIds_0+pixel_0) = _S72;
    uint _S73 = matIdx_0 + 1U;

#line 305
    *((&kernelContext_5)->materialIds_0+pixel_0) = _S73;
    *((&kernelContext_5)->coverage_0+pixel_0) = 1.0f;
    (&kernelContext_5)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S21);
    (&kernelContext_5)->texIdsOut_0.write(uint4(_S72, _S73, int(0), int(0)),_S21);

    if(needExtra_0)
    {

        float s0_0 = (&kernelContext_5)->vfaceSdf_0[i0_0];
        float s1_0 = (&kernelContext_5)->vfaceSdf_0[i1_0];
        float s2_0 = (&kernelContext_5)->vfaceSdf_0[i2_0];
        if(s0_0 >= 0.0f)
        {

#line 316
            _S19 = s1_0 >= 0.0f;

#line 316
        }
        else
        {

#line 316
            _S19 = false;

#line 316
        }

#line 316
        if(_S19)
        {

#line 316
            _S19 = s2_0 >= 0.0f;

#line 316
        }
        else
        {

#line 316
            _S19 = false;

#line 316
        }

#line 316
        float faceSdf_0;

#line 316
        if(_S19)
        {

#line 316
            faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_0;

#line 316
        }
        else
        {

#line 316
            faceSdf_0 = -1.0f;

#line 316
        }


        float _S74 = d1_0.x;

#line 319
        float _S75 = d2_0.x;

#line 319
        float detT_0 = _S74 * d2_0.y - d1_0.y * _S75;
        float3 _S76 = float3(0.0f) ;

#line 320
        float3 tCand_0;
        if((abs(detT_0)) > 9.999999960041972e-13f)
        {

#line 321
            tCand_0 = (float3(_S74)  * e2_1 - float3(_S75)  * e1_1) / float3(detT_0) ;

#line 321
        }
        else
        {

#line 321
            tCand_0 = _S76;

#line 321
        }

        float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;
        if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
        {

#line 324
            float3 fb_0;

            if((abs(_S69)) < 0.89999997615814209f)
            {

#line 326
                fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 326
            }
            else
            {

#line 326
                fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 326
            }

#line 326
            tCand_0 = fb_0 - gbufNormal_0 * float3(dot(fb_0, gbufNormal_0)) ;

#line 324
        }
        else
        {

#line 324
            tCand_0 = tCand_1;

#line 324
        }

#line 329
        float3 strandTangent_0 = normalize(tCand_0);

        *((&kernelContext_5)->uvSdfOut_0+_S67) = uv_0.x;
        *((&kernelContext_5)->uvSdfOut_0+_S68) = uv_0.y;
        *((&kernelContext_5)->uvSdfOut_0+_S70) = faceSdf_0;
        *((&kernelContext_5)->tangentOut_0+_S67) = strandTangent_0.x;
        *((&kernelContext_5)->tangentOut_0+_S68) = strandTangent_0.y;
        *((&kernelContext_5)->tangentOut_0+_S70) = strandTangent_0.z;

#line 310
    }

#line 338
    return;
}

