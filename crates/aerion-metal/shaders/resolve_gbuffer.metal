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
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 72
    float _S2 = pf_0(17U, kernelContext_1);

#line 72
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 73
    float _S4 = pf_0(18U, kernelContext_1);

#line 73
    float v_0 = (_S3 + _S4) * t_0;

#line 73
    float3 _S5;
    if(isOrtho_0)
    {

#line 74
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 74
    }
    else
    {

#line 74
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 74
    }

#line 74
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 75
        _S5 = float3(u_0, v_0, 0.0f);

#line 75
    }
    else
    {

#line 75
        _S5 = float3(0.0f) ;

#line 75
    }
    thread float3 worldDir_0;

#line 76
    uint r_0 = 0U;
    for(;;)
    {

#line 77
        if(r_0 < 3U)
        {
        }
        else
        {

#line 77
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 79
        uint _S6 = r_0;

#line 79
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 80
        uint _S9 = o_0 + 1U;

#line 80
        float _S10 = pf_0(_S9, kernelContext_1);

#line 80
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 80
        uint _S12 = o_0 + 2U;

#line 80
        float _S13 = pf_0(_S12, kernelContext_1);

#line 80
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 80
        uint _S14 = r_0;

#line 80
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 81
        float _S17 = pf_0(_S9, kernelContext_1);

#line 81
        float _S18 = _S16 + _S17 * _S5.y;

#line 81
        float _S19 = pf_0(_S12, kernelContext_1);

#line 81
        float _S20 = _S18 + _S19 * _S5.z;

#line 81
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 81
        (*org_0)[_S14] = _S20 + _S21;

#line 77
        r_0 = r_0 + 1U;

#line 77
    }

#line 83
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
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_3)
{

#line 35
    uint _S22 = 3U * v_1;

#line 35
    return float3(kernelContext_3->positions_0[_S22], kernelContext_3->positions_0[_S22 + 1U], kernelContext_3->positions_0[_S22 + 2U]);
}


#line 55
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 125
bool intersectTriPlane_0(float3 org_1, float3 dir_0, float3 p0_0, float3 e1_0, float3 e2_0, float thread* t_1, float2 thread* bary_0)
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
    float3 s_0 = org_1 - p0_0;
    float u_1 = f_0 * dot(s_0, h_1);
    float3 q_0 = cross(s_0, e1_0);
    float v_2 = f_0 * dot(dir_0, q_0);
    *t_1 = f_0 * dot(e2_0, q_0);
    *bary_0 = float2(u_1, v_2);
    return true;
}

float2 clampBary_0(float2 b_0)
{
    float _S23 = max(b_0.x, 0.0f);
    float _S24 = max(b_0.y, 0.0f);
    float sum_0 = _S23 + _S24;

#line 149
    float b1_0;

#line 149
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S24 / sum_0;

#line 153
        b1_0 = _S23 / sum_0;

#line 153
        b2_0 = b2_1;

#line 150
    }
    else
    {

#line 150
        b1_0 = _S23;

#line 150
        b2_0 = _S24;

#line 150
    }

#line 155
    return float2(b1_0, b2_0);
}


#line 37
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_4)
{

#line 37
    uint _S25 = 3U * v_3;

#line 37
    return float3(kernelContext_4->vnormals_0[_S25], kernelContext_4->vnormals_0[_S25 + 1U], kernelContext_4->vnormals_0[_S25 + 2U]);
}


#line 63
float3 xformNormal_0(const InstXform_0 thread* xf_2, float3 n_0)
{
    float3 _S26 = xf_2->r1_0.xyz;

#line 65
    float3 _S27 = xf_2->r2_0.xyz;

#line 65
    float3 c0_0 = cross(_S26, _S27);
    float3 _S28 = xf_2->r0_0.xyz;

#line 66
    float s_1;

#line 66
    if((dot(_S28, c0_0)) < 0.0f)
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
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(_S27, _S28), n_0), dot(cross(_S28, _S26), n_0));
}


#line 160
[[kernel]] void resolve_gbuffer(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(10)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* normalsOut_1 [[buffer(11)]], float device* albedoDepth_1 [[buffer(12)]], uint device* objectIds_1 [[buffer(13)]], uint device* materialIds_1 [[buffer(14)]], float device* coverage_1 [[buffer(15)]], float device* uvSdfOut_1 [[buffer(17)]], float device* tangentOut_1 [[buffer(18)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(1)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(2)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(1)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(9)]])
{

#line 160
    thread KernelContext_0 kernelContext_5;

#line 160
    (&kernelContext_5)->params_0 = params_1;

#line 160
    (&kernelContext_5)->vbuffer_0 = vbuffer_1;

#line 160
    (&kernelContext_5)->normalsOut_0 = normalsOut_1;

#line 160
    (&kernelContext_5)->albedoDepth_0 = albedoDepth_1;

#line 160
    (&kernelContext_5)->objectIds_0 = objectIds_1;

#line 160
    (&kernelContext_5)->materialIds_0 = materialIds_1;

#line 160
    (&kernelContext_5)->coverage_0 = coverage_1;

#line 160
    (&kernelContext_5)->uvSdfOut_0 = uvSdfOut_1;

#line 160
    (&kernelContext_5)->tangentOut_0 = tangentOut_1;

#line 160
    (&kernelContext_5)->texGuideOut_0 = texGuideOut_1;

#line 160
    (&kernelContext_5)->texIdsOut_0 = texIdsOut_1;

#line 160
    (&kernelContext_5)->instances_0 = instances_1;

#line 160
    (&kernelContext_5)->indices_0 = indices_1;

#line 160
    (&kernelContext_5)->positions_0 = positions_1;

#line 160
    (&kernelContext_5)->vnormals_0 = vnormals_1;

#line 160
    (&kernelContext_5)->materials_0 = materials_1;

#line 160
    (&kernelContext_5)->uvs_0 = uvs_1;

#line 160
    (&kernelContext_5)->texHeap_0 = texHeap_1;

#line 160
    (&kernelContext_5)->vfaceSdf_0 = vfaceSdf_1;

    uint w_1 = params_1[0U];
    uint h_2 = params_1[1U];
    uint _S29 = tid_0.x;

#line 164
    bool _S30;

#line 164
    if(_S29 >= w_1)
    {

#line 164
        _S30 = true;

#line 164
    }
    else
    {

#line 164
        _S30 = (tid_0.y) >= h_2;

#line 164
    }

#line 164
    if(_S30)
    {

#line 165
        return;
    }
    uint _S31 = tid_0.y;

#line 167
    uint pixel_0 = _S31 * w_1 + _S29;
    bool needExtra_0 = ((&kernelContext_5)->params_0[47U] & 2U) != 0U;
    uint2 _S32 = tid_0.xy;

#line 169
    int3 _S33 = int3(int2(_S32), int(0));

#line 169
    uint2 vis_0 = (((&kernelContext_5)->vbuffer_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy);
    uint _S34 = vis_0.x;

#line 170
    if(_S34 == 4294967295U)
    {
        uint _S35 = 3U * pixel_0;

#line 172
        *((&kernelContext_5)->normalsOut_0+_S35) = 0.0f;
        uint _S36 = _S35 + 1U;

#line 173
        *((&kernelContext_5)->normalsOut_0+_S36) = 0.0f;
        uint _S37 = _S35 + 2U;

#line 174
        *((&kernelContext_5)->normalsOut_0+_S37) = 0.0f;
        uint _S38 = 4U * pixel_0;

#line 175
        *((&kernelContext_5)->albedoDepth_0+_S38) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S38 + 1U)) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S38 + 2U)) = 0.0f;
        *((&kernelContext_5)->albedoDepth_0+(_S38 + 3U)) = 0.0f;
        *((&kernelContext_5)->objectIds_0+pixel_0) = 0U;
        *((&kernelContext_5)->materialIds_0+pixel_0) = 0U;
        *((&kernelContext_5)->coverage_0+pixel_0) = 0.0f;
        if(needExtra_0)
        {
            *((&kernelContext_5)->uvSdfOut_0+_S35) = 0.0f;
            *((&kernelContext_5)->uvSdfOut_0+_S36) = 0.0f;
            *((&kernelContext_5)->uvSdfOut_0+_S37) = -1.0f;
            *((&kernelContext_5)->tangentOut_0+_S35) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S36) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S37) = 0.0f;

#line 182
        }

#line 191
        (&kernelContext_5)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S32);
        (&kernelContext_5)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S32);
        return;
    }

#line 193
    float _S39 = pf_0(2U, &kernelContext_5);



    bool isOrtho_1 = ((&kernelContext_5)->params_0[58U] & 1U) != 0U;

#line 197
    float _S40 = pf_0(59U, &kernelContext_5);

#line 197
    float pixelAspect_0;
    if(_S40 > 0.0f)
    {

#line 198
        float _S41 = pf_0(59U, &kernelContext_5);

#line 198
        pixelAspect_0 = _S41;

#line 198
    }
    else
    {

#line 198
        pixelAspect_0 = 1.0f;

#line 198
    }
    float aspect_1 = float(w_1) / float(h_2) * pixelAspect_0;

#line 199
    float _S42 = pf_0(50U, &kernelContext_5);

#line 199
    float _S43 = pf_0(51U, &kernelContext_5);

    float2 pxRay_0 = float2(float(_S29) + 0.5f - _S42, float(_S31) + 0.5f - _S43);
    thread float3 org_2;

#line 202
    thread float3 camDir_1;

#line 202
    float3 _S44 = pixelRay_0(pxRay_0, w_1, h_2, _S39, aspect_1, isOrtho_1, &org_2, &camDir_1, &kernelContext_5);

#line 207
    uint inst_0 = _S34 * 16U;
    uint vo_0 = (&kernelContext_5)->instances_0[inst_0];
    uint tri_0 = (&kernelContext_5)->instances_0[inst_0 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_5)->instances_0[inst_0 + 2U];
    uint mi_0 = matIdx_0 * 36U;

    uint i0_0 = (&kernelContext_5)->indices_0[tri_0] + vo_0;
    uint i1_0 = (&kernelContext_5)->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = (&kernelContext_5)->indices_0[tri_0 + 2U] + vo_0;

#line 215
    InstXform_0 _S45 = loadInstXform_0(inst_0 + 4U, &kernelContext_5);

#line 215
    float3 _S46 = vertexPos_0(i0_0, &kernelContext_5);

#line 215
    thread InstXform_0 _S47 = _S45;

#line 215
    float3 _S48 = xformPoint_0(&_S47, _S46);

#line 215
    float3 _S49 = vertexPos_0(i1_0, &kernelContext_5);

#line 215
    thread InstXform_0 _S50 = _S45;

#line 215
    float3 _S51 = xformPoint_0(&_S50, _S49);

#line 215
    float3 _S52 = vertexPos_0(i2_0, &kernelContext_5);

#line 215
    thread InstXform_0 _S53 = _S45;

#line 215
    float3 _S54 = xformPoint_0(&_S53, _S52);

#line 221
    float3 e1_1 = _S51 - _S48;
    float3 e2_1 = _S54 - _S48;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S55 = intersectTriPlane_0(org_2, _S44, _S48, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_1 = clampBary_0(rawBary_0);
    float b1_1 = bary_1.x;
    float b2_2 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_2;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S44)) <= 0.0f;

#line 234
    float3 _S56 = vertexNormal_0(i0_0, &kernelContext_5);

    float3 _S57 = float3(b0_0)  * _S56;

#line 236
    float3 _S58 = vertexNormal_0(i1_0, &kernelContext_5);

#line 236
    float3 _S59 = _S57 + float3(b1_1)  * _S58;

#line 236
    float3 _S60 = vertexNormal_0(i2_0, &kernelContext_5);

#line 236
    float3 nsObj_0 = _S59 + float3(b2_2)  * _S60;

#line 236
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 237
        thread InstXform_0 _S61 = _S45;

#line 237
        float3 _S62 = xformNormal_0(&_S61, nsObj_0);

        float3 ns_1 = normalize(_S62);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 240
            ns_0 = - ns_1;

#line 240
        }
        else
        {

#line 240
            ns_0 = ns_1;

#line 240
        }

#line 237
    }
    else
    {

#line 237
        ns_0 = ng_0;

#line 237
    }

#line 237
    float3 gbufNormal_0;

#line 243
    if(outside_0)
    {

#line 243
        gbufNormal_0 = ns_0;

#line 243
    }
    else
    {

#line 243
        gbufNormal_0 = - ns_0;

#line 243
    }

    float3 albedo_0 = float3((&kernelContext_5)->materials_0[mi_0], (&kernelContext_5)->materials_0[mi_0 + 1U], (&kernelContext_5)->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint((&kernelContext_5)->materials_0[mi_0 + 10U]);
    uint texNm_0 = uint((&kernelContext_5)->materials_0[mi_0 + 13U]);
    float2 _S63 = float2(0.0f) ;



    bool _S64 = texBase_0 > 0U;

#line 252
    if(_S64)
    {

#line 252
        _S30 = true;

#line 252
    }
    else
    {

#line 252
        _S30 = texNm_0 > 0U;

#line 252
    }

#line 252
    if(_S30)
    {

#line 252
        _S30 = true;

#line 252
    }
    else
    {

#line 252
        _S30 = needExtra_0;

#line 252
    }

#line 252
    float2 uv0_0;

#line 252
    float2 d1_0;

#line 252
    float2 d2_0;

#line 252
    float2 uv_0;

#line 252
    if(_S30)
    {
        uint _S65 = 2U * i0_0;

#line 254
        float2 uv0_1 = float2((&kernelContext_5)->uvs_0[_S65], (&kernelContext_5)->uvs_0[_S65 + 1U]);
        uint _S66 = 2U * i1_0;
        uint _S67 = 2U * i2_0;
        float2 d1_1 = float2((&kernelContext_5)->uvs_0[_S66], (&kernelContext_5)->uvs_0[_S66 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_5)->uvs_0[_S67], (&kernelContext_5)->uvs_0[_S67 + 1U]) - uv0_1;
        float2 _S68 = uv0_1 + float2(b1_1)  * d1_1 + float2(b2_2)  * d2_1;

#line 259
        uv0_0 = uv0_1;

#line 259
        d1_0 = d1_1;

#line 259
        d2_0 = d2_1;

#line 259
        uv_0 = _S68;

#line 252
    }
    else
    {

#line 252
        uv0_0 = _S63;

#line 252
        d1_0 = _S63;

#line 252
        d2_0 = _S63;

#line 252
        uv_0 = _S63;

#line 252
    }

#line 261
    if(_S64)
    {

#line 261
        _S30 = true;

#line 261
    }
    else
    {

#line 261
        _S30 = texNm_0 > 0U;

#line 261
    }

#line 261
    float3 albedo_1;

#line 261
    if(_S30)
    {
        thread float3 orgX_0;

#line 263
        thread float3 camDirX_0;

#line 263
        float3 _S69 = pixelRay_0(pxRay_0 + float2(1.0f, 0.0f), w_1, h_2, _S39, aspect_1, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_5);

#line 263
        thread float3 orgY_0;

#line 263
        thread float3 camDirY_0;

#line 263
        float3 _S70 = pixelRay_0(pxRay_0 + float2(0.0f, 1.0f), w_1, h_2, _S39, aspect_1, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_5);


        thread float tX_0;
        thread float2 baryX_0;
        bool okX_0 = intersectTriPlane_0(orgX_0, _S69, _S48, e1_1, e2_1, &tX_0, &baryX_0);

#line 266
        thread float tY_0;
        thread float2 baryY_0;

        bool okY_0 = intersectTriPlane_0(orgY_0, _S70, _S48, e1_1, e2_1, &tY_0, &baryY_0);

#line 269
        float2 dUVdx_0;
        if(okX_0)
        {

#line 270
            dUVdx_0 = uv0_0 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_0;

#line 270
        }
        else
        {

#line 270
            dUVdx_0 = _S63;

#line 270
        }

#line 270
        float2 dUVdy_0;
        if(okY_0)
        {

#line 271
            dUVdy_0 = uv0_0 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_0;

#line 271
        }
        else
        {

#line 271
            dUVdy_0 = _S63;

#line 271
        }
        float lx_0 = length(dUVdx_0);
        if(lx_0 > 0.5f)
        {

#line 273
            dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 273
        }
        float ly_0 = length(dUVdy_0);
        if(ly_0 > 0.5f)
        {

#line 275
            dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 275
        }
        if(_S64)
        {

#line 276
            albedo_1 = albedo_0 * (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 276
        }
        else
        {

#line 276
            albedo_1 = albedo_0;

#line 276
        }

#line 282
        if(texNm_0 > 0U)
        {
            float _S71 = d1_0.x;

#line 284
            float _S72 = d2_0.y;

#line 284
            float _S73 = d2_0.x;

#line 284
            float _S74 = d1_0.y;

#line 284
            float det_0 = _S71 * _S72 - _S73 * _S74;

#line 284
            float3 _S75 = float3(det_0) ;
            float3 dPdu_0 = (e1_1 * float3(_S72)  - e2_1 * float3(_S74) ) / _S75;
            float3 dPdv_0 = (e2_1 * float3(_S71)  - e1_1 * float3(_S73) ) / _S75;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 288
                _S30 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 288
            }
            else
            {

#line 288
                _S30 = false;

#line 288
            }

#line 288
            if(_S30)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(ns_0, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 292
                    gbufNormal_0 = - bt_0;

#line 292
                }
                else
                {

#line 292
                    gbufNormal_0 = bt_0;

#line 292
                }



                float3 nt_0 = (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                uint _S76 = mi_0 + 14U;

#line 297
                float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_5)->materials_0[_S76]))  * tg_1 + float3((nt_0.y * (&kernelContext_5)->materials_0[_S76]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
                if(outside_0)
                {

#line 298
                    ns_0 = ns_2;

#line 298
                }
                else
                {

#line 298
                    ns_0 = - ns_2;

#line 298
                }

#line 298
                gbufNormal_0 = ns_0;

#line 288
            }

#line 282
        }

#line 261
    }
    else
    {

#line 261
        albedo_1 = albedo_0;

#line 261
    }

#line 303
    uint _S77 = 3U * pixel_0;

#line 303
    *((&kernelContext_5)->normalsOut_0+_S77) = gbufNormal_0.x;
    uint _S78 = _S77 + 1U;

#line 304
    float _S79 = gbufNormal_0.y;

#line 304
    *((&kernelContext_5)->normalsOut_0+_S78) = _S79;
    uint _S80 = _S77 + 2U;

#line 305
    *((&kernelContext_5)->normalsOut_0+_S80) = gbufNormal_0.z;
    uint _S81 = 4U * pixel_0;

#line 306
    *((&kernelContext_5)->albedoDepth_0+_S81) = albedo_1.x;
    *((&kernelContext_5)->albedoDepth_0+(_S81 + 1U)) = albedo_1.y;
    *((&kernelContext_5)->albedoDepth_0+(_S81 + 2U)) = albedo_1.z;
    *((&kernelContext_5)->albedoDepth_0+(_S81 + 3U)) = depth_0;
    uint _S82 = _S34 + 1U;

#line 310
    *((&kernelContext_5)->objectIds_0+pixel_0) = _S82;
    uint _S83 = matIdx_0 + 1U;

#line 311
    *((&kernelContext_5)->materialIds_0+pixel_0) = _S83;
    *((&kernelContext_5)->coverage_0+pixel_0) = 1.0f;
    (&kernelContext_5)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S32);
    (&kernelContext_5)->texIdsOut_0.write(uint4(_S82, _S83, int(0), int(0)),_S32);

    if(needExtra_0)
    {

        float s0_0 = (&kernelContext_5)->vfaceSdf_0[i0_0];
        float s1_0 = (&kernelContext_5)->vfaceSdf_0[i1_0];
        float s2_0 = (&kernelContext_5)->vfaceSdf_0[i2_0];
        if(s0_0 >= 0.0f)
        {

#line 322
            _S30 = s1_0 >= 0.0f;

#line 322
        }
        else
        {

#line 322
            _S30 = false;

#line 322
        }

#line 322
        if(_S30)
        {

#line 322
            _S30 = s2_0 >= 0.0f;

#line 322
        }
        else
        {

#line 322
            _S30 = false;

#line 322
        }

#line 322
        float faceSdf_0;

#line 322
        if(_S30)
        {

#line 322
            faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_0;

#line 322
        }
        else
        {

#line 322
            faceSdf_0 = -1.0f;

#line 322
        }


        float _S84 = d1_0.x;

#line 325
        float _S85 = d2_0.x;

#line 325
        float detT_0 = _S84 * d2_0.y - d1_0.y * _S85;
        float3 _S86 = float3(0.0f) ;

#line 326
        float3 tCand_0;
        if((abs(detT_0)) > 9.999999960041972e-13f)
        {

#line 327
            tCand_0 = (float3(_S84)  * e2_1 - float3(_S85)  * e1_1) / float3(detT_0) ;

#line 327
        }
        else
        {

#line 327
            tCand_0 = _S86;

#line 327
        }

        float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;
        if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
        {

#line 330
            float3 fb_0;

            if((abs(_S79)) < 0.89999997615814209f)
            {

#line 332
                fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 332
            }
            else
            {

#line 332
                fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 332
            }

#line 332
            tCand_0 = fb_0 - gbufNormal_0 * float3(dot(fb_0, gbufNormal_0)) ;

#line 330
        }
        else
        {

#line 330
            tCand_0 = tCand_1;

#line 330
        }

#line 335
        float3 strandTangent_0 = normalize(tCand_0);

        *((&kernelContext_5)->uvSdfOut_0+_S77) = uv_0.x;
        *((&kernelContext_5)->uvSdfOut_0+_S78) = uv_0.y;
        *((&kernelContext_5)->uvSdfOut_0+_S80) = faceSdf_0;
        *((&kernelContext_5)->tangentOut_0+_S77) = strandTangent_0.x;
        *((&kernelContext_5)->tangentOut_0+_S78) = strandTangent_0.y;
        *((&kernelContext_5)->tangentOut_0+_S80) = strandTangent_0.z;

#line 316
    }

#line 344
    return;
}

