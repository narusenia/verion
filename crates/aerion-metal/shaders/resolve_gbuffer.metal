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
    packed_float4 device* albedoDepth_0;
    float device* normalsOut_0;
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
[[kernel]] void resolve_gbuffer(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(10)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], packed_float4 device* albedoDepth_1 [[buffer(12)]], float device* normalsOut_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(13)]], uint device* materialIds_1 [[buffer(14)]], float device* coverage_1 [[buffer(15)]], float device* uvSdfOut_1 [[buffer(17)]], float device* tangentOut_1 [[buffer(18)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(1)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(2)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(1)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(9)]])
{

#line 160
    thread KernelContext_0 kernelContext_5;

#line 160
    (&kernelContext_5)->params_0 = params_1;

#line 160
    (&kernelContext_5)->vbuffer_0 = vbuffer_1;

#line 160
    (&kernelContext_5)->albedoDepth_0 = albedoDepth_1;

#line 160
    (&kernelContext_5)->normalsOut_0 = normalsOut_1;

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
    bool writeAuxGbuf_0 = ((&kernelContext_5)->params_0[47U] & 8U) == 0U;
    uint2 _S32 = tid_0.xy;

#line 170
    int3 _S33 = int3(int2(_S32), int(0));

#line 170
    uint2 vis_0 = (((&kernelContext_5)->vbuffer_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy);
    uint _S34 = vis_0.x;

#line 171
    if(_S34 == 4294967295U)
    {
        float4 _S35 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 173
        *((&kernelContext_5)->albedoDepth_0+pixel_0) = packed_float4(_S35) ;
        if(writeAuxGbuf_0)
        {
            uint _S36 = 3U * pixel_0;

#line 176
            *((&kernelContext_5)->normalsOut_0+_S36) = 0.0f;
            *((&kernelContext_5)->normalsOut_0+(_S36 + 1U)) = 0.0f;
            *((&kernelContext_5)->normalsOut_0+(_S36 + 2U)) = 0.0f;
            *((&kernelContext_5)->objectIds_0+pixel_0) = 0U;
            *((&kernelContext_5)->materialIds_0+pixel_0) = 0U;
            *((&kernelContext_5)->coverage_0+pixel_0) = 0.0f;

#line 174
        }

#line 183
        if(needExtra_0)
        {
            uint _S37 = 3U * pixel_0;

#line 185
            *((&kernelContext_5)->uvSdfOut_0+_S37) = 0.0f;
            uint _S38 = _S37 + 1U;

#line 186
            *((&kernelContext_5)->uvSdfOut_0+_S38) = 0.0f;
            uint _S39 = _S37 + 2U;

#line 187
            *((&kernelContext_5)->uvSdfOut_0+_S39) = -1.0f;
            *((&kernelContext_5)->tangentOut_0+_S37) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S38) = 0.0f;
            *((&kernelContext_5)->tangentOut_0+_S39) = 0.0f;

#line 183
        }

#line 192
        (&kernelContext_5)->texGuideOut_0.write(_S35,_S32);
        (&kernelContext_5)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S32);
        return;
    }

#line 194
    float _S40 = pf_0(2U, &kernelContext_5);



    bool isOrtho_1 = ((&kernelContext_5)->params_0[58U] & 1U) != 0U;

#line 198
    float _S41 = pf_0(59U, &kernelContext_5);

#line 198
    float pixelAspect_0;
    if(_S41 > 0.0f)
    {

#line 199
        float _S42 = pf_0(59U, &kernelContext_5);

#line 199
        pixelAspect_0 = _S42;

#line 199
    }
    else
    {

#line 199
        pixelAspect_0 = 1.0f;

#line 199
    }
    float aspect_1 = float(w_1) / float(h_2) * pixelAspect_0;

#line 200
    float _S43 = pf_0(50U, &kernelContext_5);

#line 200
    float _S44 = pf_0(51U, &kernelContext_5);

    float2 pxRay_0 = float2(float(_S29) + 0.5f - _S43, float(_S31) + 0.5f - _S44);
    thread float3 org_2;

#line 203
    thread float3 camDir_1;

#line 203
    float3 _S45 = pixelRay_0(pxRay_0, w_1, h_2, _S40, aspect_1, isOrtho_1, &org_2, &camDir_1, &kernelContext_5);



    uint prim_0 = vis_0.y;
    uint inst_0 = _S34 * 16U;
    if((((&kernelContext_5)->instances_0[inst_0 + 3U] >> 24U) & 32U) != 0U)
    {
        float4 _S46 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 211
        *((&kernelContext_5)->albedoDepth_0+pixel_0) = packed_float4(_S46) ;
        if(writeAuxGbuf_0)
        {
            uint _S47 = 3U * pixel_0;

#line 214
            *((&kernelContext_5)->normalsOut_0+_S47) = 0.0f;
            *((&kernelContext_5)->normalsOut_0+(_S47 + 1U)) = 0.0f;
            *((&kernelContext_5)->normalsOut_0+(_S47 + 2U)) = 0.0f;
            *((&kernelContext_5)->objectIds_0+pixel_0) = 0U;
            *((&kernelContext_5)->materialIds_0+pixel_0) = 0U;
            *((&kernelContext_5)->coverage_0+pixel_0) = 0.0f;

#line 212
        }

#line 221
        (&kernelContext_5)->texGuideOut_0.write(_S46,_S32);
        (&kernelContext_5)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S32);
        return;
    }
    uint vo_0 = (&kernelContext_5)->instances_0[inst_0];
    uint tri_0 = (&kernelContext_5)->instances_0[inst_0 + 1U] + 3U * prim_0;
    uint matIdx_0 = (&kernelContext_5)->instances_0[inst_0 + 2U];
    uint mi_0 = matIdx_0 * 48U;

    uint i0_0 = (&kernelContext_5)->indices_0[tri_0] + vo_0;
    uint i1_0 = (&kernelContext_5)->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = (&kernelContext_5)->indices_0[tri_0 + 2U] + vo_0;

#line 232
    InstXform_0 _S48 = loadInstXform_0(inst_0 + 4U, &kernelContext_5);

#line 232
    float3 _S49 = vertexPos_0(i0_0, &kernelContext_5);

#line 232
    thread InstXform_0 _S50 = _S48;

#line 232
    float3 _S51 = xformPoint_0(&_S50, _S49);

#line 232
    float3 _S52 = vertexPos_0(i1_0, &kernelContext_5);

#line 232
    thread InstXform_0 _S53 = _S48;

#line 232
    float3 _S54 = xformPoint_0(&_S53, _S52);

#line 232
    float3 _S55 = vertexPos_0(i2_0, &kernelContext_5);

#line 232
    thread InstXform_0 _S56 = _S48;

#line 232
    float3 _S57 = xformPoint_0(&_S56, _S55);

#line 238
    float3 e1_1 = _S54 - _S51;
    float3 e2_1 = _S57 - _S51;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S58 = intersectTriPlane_0(org_2, _S45, _S51, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_1 = clampBary_0(rawBary_0);
    float b1_1 = bary_1.x;
    float b2_2 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_2;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S45)) <= 0.0f;

#line 251
    float3 _S59 = vertexNormal_0(i0_0, &kernelContext_5);

#line 251
    float3 _S60 = float3(b0_0) ;

    float3 _S61 = _S60 * _S59;

#line 253
    float3 _S62 = vertexNormal_0(i1_0, &kernelContext_5);

#line 253
    float3 _S63 = float3(b1_1) ;

#line 253
    float3 _S64 = _S61 + _S63 * _S62;

#line 253
    float3 _S65 = vertexNormal_0(i2_0, &kernelContext_5);

#line 253
    float3 _S66 = float3(b2_2) ;

#line 253
    float3 nsObj_0 = _S64 + _S66 * _S65;

#line 253
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 254
        thread InstXform_0 _S67 = _S48;

#line 254
        float3 _S68 = xformNormal_0(&_S67, nsObj_0);

        float3 ns_1 = normalize(_S68);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 257
            ns_0 = - ns_1;

#line 257
        }
        else
        {

#line 257
            ns_0 = ns_1;

#line 257
        }

#line 254
    }
    else
    {

#line 254
        ns_0 = ng_0;

#line 254
    }

#line 254
    float3 gbufNormal_0;

#line 260
    if(outside_0)
    {

#line 260
        gbufNormal_0 = ns_0;

#line 260
    }
    else
    {

#line 260
        gbufNormal_0 = - ns_0;

#line 260
    }


    float3 albedo_0 = float3((&kernelContext_5)->materials_0[mi_0], (&kernelContext_5)->materials_0[mi_0 + 1U], (&kernelContext_5)->materials_0[mi_0 + 2U]);

#line 263
    float3 albedo_1;
    if(((as_type<uint>(((&kernelContext_5)->materials_0[mi_0 + 35U]))) & 1U) != 0U)
    {
        uint _S69 = 8U * i0_0;
        uint _S70 = 8U * i1_0;
        uint _S71 = 8U * i2_0;

#line 268
        albedo_1 = albedo_0 * (_S60 * float3((&kernelContext_5)->uvs_0[_S69 + 4U], (&kernelContext_5)->uvs_0[_S69 + 5U], (&kernelContext_5)->uvs_0[_S69 + 6U]) + _S63 * float3((&kernelContext_5)->uvs_0[_S70 + 4U], (&kernelContext_5)->uvs_0[_S70 + 5U], (&kernelContext_5)->uvs_0[_S70 + 6U]) + _S66 * float3((&kernelContext_5)->uvs_0[_S71 + 4U], (&kernelContext_5)->uvs_0[_S71 + 5U], (&kernelContext_5)->uvs_0[_S71 + 6U]));

#line 264
    }
    else
    {

#line 264
        albedo_1 = albedo_0;

#line 264
    }

#line 271
    uint texBase_0 = uint((&kernelContext_5)->materials_0[mi_0 + 10U]);
    uint texNm_0 = uint((&kernelContext_5)->materials_0[mi_0 + 13U]);
    float2 _S72 = float2(0.0f) ;



    bool _S73 = texBase_0 > 0U;

#line 277
    if(_S73)
    {

#line 277
        _S30 = true;

#line 277
    }
    else
    {

#line 277
        _S30 = texNm_0 > 0U;

#line 277
    }

#line 277
    if(_S30)
    {

#line 277
        _S30 = true;

#line 277
    }
    else
    {

#line 277
        _S30 = needExtra_0;

#line 277
    }

#line 277
    float2 uv0_0;

#line 277
    float2 d1_0;

#line 277
    float2 d2_0;

#line 277
    float2 uv_0;

#line 277
    if(_S30)
    {
        uint _S74 = 8U * i0_0;

#line 279
        float2 uv0_1 = float2((&kernelContext_5)->uvs_0[_S74], (&kernelContext_5)->uvs_0[_S74 + 1U]);
        uint _S75 = 8U * i1_0;
        uint _S76 = 8U * i2_0;
        float2 d1_1 = float2((&kernelContext_5)->uvs_0[_S75], (&kernelContext_5)->uvs_0[_S75 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_5)->uvs_0[_S76], (&kernelContext_5)->uvs_0[_S76 + 1U]) - uv0_1;
        float2 _S77 = uv0_1 + float2(b1_1)  * d1_1 + float2(b2_2)  * d2_1;

#line 284
        uv0_0 = uv0_1;

#line 284
        d1_0 = d1_1;

#line 284
        d2_0 = d2_1;

#line 284
        uv_0 = _S77;

#line 277
    }
    else
    {

#line 277
        uv0_0 = _S72;

#line 277
        d1_0 = _S72;

#line 277
        d2_0 = _S72;

#line 277
        uv_0 = _S72;

#line 277
    }

#line 286
    if(_S73)
    {

#line 286
        _S30 = true;

#line 286
    }
    else
    {

#line 286
        _S30 = texNm_0 > 0U;

#line 286
    }

#line 286
    if(_S30)
    {
        thread float3 orgX_0;

#line 288
        thread float3 camDirX_0;

#line 288
        float3 _S78 = pixelRay_0(pxRay_0 + float2(1.0f, 0.0f), w_1, h_2, _S40, aspect_1, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_5);

#line 288
        thread float3 orgY_0;

#line 288
        thread float3 camDirY_0;

#line 288
        float3 _S79 = pixelRay_0(pxRay_0 + float2(0.0f, 1.0f), w_1, h_2, _S40, aspect_1, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_5);


        thread float tX_0;
        thread float2 baryX_0;
        bool okX_0 = intersectTriPlane_0(orgX_0, _S78, _S51, e1_1, e2_1, &tX_0, &baryX_0);

#line 291
        thread float tY_0;
        thread float2 baryY_0;

        bool okY_0 = intersectTriPlane_0(orgY_0, _S79, _S51, e1_1, e2_1, &tY_0, &baryY_0);

#line 294
        float2 dUVdx_0;
        if(okX_0)
        {

#line 295
            dUVdx_0 = uv0_0 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_0;

#line 295
        }
        else
        {

#line 295
            dUVdx_0 = _S72;

#line 295
        }

#line 295
        float2 dUVdy_0;
        if(okY_0)
        {

#line 296
            dUVdy_0 = uv0_0 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_0;

#line 296
        }
        else
        {

#line 296
            dUVdy_0 = _S72;

#line 296
        }
        float lx_0 = length(dUVdx_0);
        if(lx_0 > 0.5f)
        {

#line 298
            dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 298
        }
        float ly_0 = length(dUVdy_0);
        if(ly_0 > 0.5f)
        {

#line 300
            dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 300
        }
        if(_S73)
        {

#line 301
            albedo_1 = albedo_1 * (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 301
        }

#line 307
        if(texNm_0 > 0U)
        {
            float _S80 = d1_0.x;

#line 309
            float _S81 = d2_0.y;

#line 309
            float _S82 = d2_0.x;

#line 309
            float _S83 = d1_0.y;

#line 309
            float det_0 = _S80 * _S81 - _S82 * _S83;

#line 309
            float3 _S84 = float3(det_0) ;
            float3 dPdu_0 = (e1_1 * float3(_S81)  - e2_1 * float3(_S83) ) / _S84;
            float3 dPdv_0 = (e2_1 * float3(_S80)  - e1_1 * float3(_S82) ) / _S84;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 313
                _S30 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 313
            }
            else
            {

#line 313
                _S30 = false;

#line 313
            }

#line 313
            if(_S30)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(ns_0, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 317
                    gbufNormal_0 = - bt_0;

#line 317
                }
                else
                {

#line 317
                    gbufNormal_0 = bt_0;

#line 317
                }



                float3 nt_0 = (((&(&kernelContext_5)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_5)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                uint _S85 = mi_0 + 14U;

#line 322
                float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_5)->materials_0[_S85]))  * tg_1 + float3((nt_0.y * (&kernelContext_5)->materials_0[_S85]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
                if(outside_0)
                {

#line 323
                    ns_0 = ns_2;

#line 323
                }
                else
                {

#line 323
                    ns_0 = - ns_2;

#line 323
                }

#line 323
                gbufNormal_0 = ns_0;

#line 313
            }

#line 307
        }

#line 286
    }

#line 286
    *((&kernelContext_5)->albedoDepth_0+pixel_0) = packed_float4(float4(albedo_1, depth_0)) ;

#line 329
    (&kernelContext_5)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S32);
    uint _S86 = _S34 + 1U;

#line 330
    uint _S87 = matIdx_0 + 1U;

#line 330
    (&kernelContext_5)->texIdsOut_0.write(uint4(_S86, _S87, int(0), int(0)),_S32);
    if(writeAuxGbuf_0)
    {
        uint _S88 = 3U * pixel_0;

#line 333
        *((&kernelContext_5)->normalsOut_0+_S88) = gbufNormal_0.x;
        *((&kernelContext_5)->normalsOut_0+(_S88 + 1U)) = gbufNormal_0.y;
        *((&kernelContext_5)->normalsOut_0+(_S88 + 2U)) = gbufNormal_0.z;
        *((&kernelContext_5)->objectIds_0+pixel_0) = _S86;
        *((&kernelContext_5)->materialIds_0+pixel_0) = _S87;
        *((&kernelContext_5)->coverage_0+pixel_0) = 1.0f;

#line 331
    }

#line 341
    if(needExtra_0)
    {

        float s0_0 = (&kernelContext_5)->vfaceSdf_0[i0_0];
        float s1_0 = (&kernelContext_5)->vfaceSdf_0[i1_0];
        float s2_0 = (&kernelContext_5)->vfaceSdf_0[i2_0];
        if(s0_0 >= 0.0f)
        {

#line 347
            _S30 = s1_0 >= 0.0f;

#line 347
        }
        else
        {

#line 347
            _S30 = false;

#line 347
        }

#line 347
        if(_S30)
        {

#line 347
            _S30 = s2_0 >= 0.0f;

#line 347
        }
        else
        {

#line 347
            _S30 = false;

#line 347
        }

#line 347
        float faceSdf_0;

#line 347
        if(_S30)
        {

#line 347
            faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_0;

#line 347
        }
        else
        {

#line 347
            faceSdf_0 = -1.0f;

#line 347
        }


        float _S89 = d1_0.x;

#line 350
        float _S90 = d2_0.x;

#line 350
        float detT_0 = _S89 * d2_0.y - d1_0.y * _S90;
        float3 _S91 = float3(0.0f) ;

#line 351
        float3 tCand_0;
        if((abs(detT_0)) > 9.999999960041972e-13f)
        {

#line 352
            tCand_0 = (float3(_S89)  * e2_1 - float3(_S90)  * e1_1) / float3(detT_0) ;

#line 352
        }
        else
        {

#line 352
            tCand_0 = _S91;

#line 352
        }

        float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;
        if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
        {

#line 355
            float3 fb_0;

            if((abs(gbufNormal_0.y)) < 0.89999997615814209f)
            {

#line 357
                fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 357
            }
            else
            {

#line 357
                fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 357
            }

#line 357
            tCand_0 = fb_0 - gbufNormal_0 * float3(dot(fb_0, gbufNormal_0)) ;

#line 355
        }
        else
        {

#line 355
            tCand_0 = tCand_1;

#line 355
        }

#line 360
        float3 strandTangent_0 = normalize(tCand_0);

        uint _S92 = 3U * pixel_0;

#line 362
        *((&kernelContext_5)->uvSdfOut_0+_S92) = uv_0.x;
        uint _S93 = _S92 + 1U;

#line 363
        *((&kernelContext_5)->uvSdfOut_0+_S93) = uv_0.y;
        uint _S94 = _S92 + 2U;

#line 364
        *((&kernelContext_5)->uvSdfOut_0+_S94) = faceSdf_0;
        *((&kernelContext_5)->tangentOut_0+_S92) = strandTangent_0.x;
        *((&kernelContext_5)->tangentOut_0+_S93) = strandTangent_0.y;
        *((&kernelContext_5)->tangentOut_0+_S94) = strandTangent_0.z;

#line 341
    }

#line 369
    return;
}

