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
    float device* uvs_0;
    float device* vnormals_0;
    float device* materials_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* vfaceSdf_0;
};


#line 34
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 34
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 78
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 80
    float _S2 = pf_0(17U, kernelContext_1);

#line 80
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 81
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 83
    uint r_0 = 0U;
    for(;;)
    {

#line 84
        if(r_0 < 3U)
        {
        }
        else
        {

#line 84
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 86
        uint _S5 = r_0;

#line 86
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 87
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 87
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 87
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 87
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 84
        r_0 = r_0 + 1U;

#line 84
    }

#line 89
    return normalize(worldDir_0);
}


#line 35
float3 vertexPos_0(uint v_0, KernelContext_0 thread* kernelContext_2)
{

#line 35
    uint _S11 = 3U * v_0;

#line 35
    return float3(kernelContext_2->positions_0[_S11], kernelContext_2->positions_0[_S11 + 1U], kernelContext_2->positions_0[_S11 + 2U]);
}


float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_3)
{
    thread float3 r_1;

#line 41
    uint row_0 = 0U;
    for(;;)
    {

#line 42
        if(row_0 < 3U)
        {
        }
        else
        {

#line 42
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_3->instances_0[o_1]))) * p_0.x + (as_type<float>((kernelContext_3->instances_0[o_1 + 1U]))) * p_0.y + (as_type<float>((kernelContext_3->instances_0[o_1 + 2U]))) * p_0.z + (as_type<float>((kernelContext_3->instances_0[o_1 + 3U])));

#line 42
        row_0 = row_0 + 1U;

#line 42
    }

#line 50
    return r_1;
}


#line 128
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

#line 152
    float b1_0;

#line 152
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S13 / sum_0;

#line 156
        b1_0 = _S12 / sum_0;

#line 156
        b2_0 = b2_1;

#line 153
    }
    else
    {

#line 153
        b1_0 = _S12;

#line 153
        b2_0 = _S13;

#line 153
    }

#line 158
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


#line 68
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_5)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_5->instances_0[base_1]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_5->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_5->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_5->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 73
    float s_1;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 74
        s_1 = -1.0f;

#line 74
    }
    else
    {

#line 74
        s_1 = 1.0f;

#line 74
    }
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 163
[[kernel]] void resolve_gbuffer(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(10)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* normalsOut_1 [[buffer(11)]], float device* albedoDepth_1 [[buffer(12)]], uint device* objectIds_1 [[buffer(13)]], uint device* materialIds_1 [[buffer(14)]], float device* coverage_1 [[buffer(15)]], float device* uvSdfOut_1 [[buffer(17)]], float device* tangentOut_1 [[buffer(18)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(1)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(2)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(1)]], float device* uvs_1 [[buffer(7)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(9)]])
{

#line 163
    thread KernelContext_0 kernelContext_6;

#line 163
    (&kernelContext_6)->params_0 = params_1;

#line 163
    (&kernelContext_6)->vbuffer_0 = vbuffer_1;

#line 163
    (&kernelContext_6)->normalsOut_0 = normalsOut_1;

#line 163
    (&kernelContext_6)->albedoDepth_0 = albedoDepth_1;

#line 163
    (&kernelContext_6)->objectIds_0 = objectIds_1;

#line 163
    (&kernelContext_6)->materialIds_0 = materialIds_1;

#line 163
    (&kernelContext_6)->coverage_0 = coverage_1;

#line 163
    (&kernelContext_6)->uvSdfOut_0 = uvSdfOut_1;

#line 163
    (&kernelContext_6)->tangentOut_0 = tangentOut_1;

#line 163
    (&kernelContext_6)->texGuideOut_0 = texGuideOut_1;

#line 163
    (&kernelContext_6)->texIdsOut_0 = texIdsOut_1;

#line 163
    (&kernelContext_6)->instances_0 = instances_1;

#line 163
    (&kernelContext_6)->indices_0 = indices_1;

#line 163
    (&kernelContext_6)->positions_0 = positions_1;

#line 163
    (&kernelContext_6)->uvs_0 = uvs_1;

#line 163
    (&kernelContext_6)->vnormals_0 = vnormals_1;

#line 163
    (&kernelContext_6)->materials_0 = materials_1;

#line 163
    (&kernelContext_6)->texHeap_0 = texHeap_1;

#line 163
    (&kernelContext_6)->vfaceSdf_0 = vfaceSdf_1;

    uint w_1 = params_1[0U];
    uint h_2 = params_1[1U];
    uint _S15 = tid_0.x;

#line 167
    bool _S16;

#line 167
    if(_S15 >= w_1)
    {

#line 167
        _S16 = true;

#line 167
    }
    else
    {

#line 167
        _S16 = (tid_0.y) >= h_2;

#line 167
    }

#line 167
    if(_S16)
    {

#line 168
        return;
    }
    uint _S17 = tid_0.y;

#line 170
    uint pixel_0 = _S17 * w_1 + _S15;

#line 170
    float _S18 = pf_0(2U, &kernelContext_6);

    float aspect_1 = float(w_1) / float(h_2);

#line 172
    float _S19 = pf_0(50U, &kernelContext_6);

#line 172
    float _S20 = pf_0(51U, &kernelContext_6);

    float2 pxRay_0 = float2(float(_S15) + 0.5f - _S19, float(_S17) + 0.5f - _S20);

#line 174
    float _S21 = pf_0(24U, &kernelContext_6);

#line 174
    float _S22 = pf_0(28U, &kernelContext_6);

#line 174
    float _S23 = pf_0(32U, &kernelContext_6);

    float3 org_1 = float3(_S21, _S22, _S23);
    thread float3 camDir_1;

#line 177
    float3 _S24 = pixelRayDir_0(pxRay_0, w_1, h_2, _S18, aspect_1, &camDir_1, &kernelContext_6);


    uint2 _S25 = tid_0.xy;

#line 180
    int3 _S26 = int3(int2(_S25), int(0));

#line 180
    uint2 vis_0 = (((&kernelContext_6)->vbuffer_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)).xy);
    uint _S27 = vis_0.x;

#line 181
    if(_S27 == 4294967295U)
    {
        uint _S28 = 3U * pixel_0;

#line 183
        *((&kernelContext_6)->normalsOut_0+_S28) = 0.0f;
        uint _S29 = _S28 + 1U;

#line 184
        *((&kernelContext_6)->normalsOut_0+_S29) = 0.0f;
        uint _S30 = _S28 + 2U;

#line 185
        *((&kernelContext_6)->normalsOut_0+_S30) = 0.0f;
        uint _S31 = 4U * pixel_0;

#line 186
        *((&kernelContext_6)->albedoDepth_0+_S31) = 0.0f;
        *((&kernelContext_6)->albedoDepth_0+(_S31 + 1U)) = 0.0f;
        *((&kernelContext_6)->albedoDepth_0+(_S31 + 2U)) = 0.0f;
        *((&kernelContext_6)->albedoDepth_0+(_S31 + 3U)) = 0.0f;
        *((&kernelContext_6)->objectIds_0+pixel_0) = 0U;
        *((&kernelContext_6)->materialIds_0+pixel_0) = 0U;
        *((&kernelContext_6)->coverage_0+pixel_0) = 0.0f;
        *((&kernelContext_6)->uvSdfOut_0+_S28) = 0.0f;
        *((&kernelContext_6)->uvSdfOut_0+_S29) = 0.0f;
        *((&kernelContext_6)->uvSdfOut_0+_S30) = -1.0f;
        *((&kernelContext_6)->tangentOut_0+_S28) = 0.0f;
        *((&kernelContext_6)->tangentOut_0+_S29) = 0.0f;
        *((&kernelContext_6)->tangentOut_0+_S30) = 0.0f;
        (&kernelContext_6)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S25);
        (&kernelContext_6)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S25);
        return;
    }



    uint inst_0 = _S27 * 16U;
    uint vo_0 = (&kernelContext_6)->instances_0[inst_0];
    uint tri_0 = (&kernelContext_6)->instances_0[inst_0 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_6)->instances_0[inst_0 + 2U];
    uint mi_0 = matIdx_0 * 32U;

    uint i0_0 = (&kernelContext_6)->indices_0[tri_0] + vo_0;
    uint i1_0 = (&kernelContext_6)->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = (&kernelContext_6)->indices_0[tri_0 + 2U] + vo_0;

    uint _S32 = inst_0 + 4U;

#line 216
    float3 _S33 = vertexPos_0(i0_0, &kernelContext_6);

#line 216
    float3 _S34 = transformPoint_0(_S32, _S33, &kernelContext_6);

#line 216
    float3 _S35 = vertexPos_0(i1_0, &kernelContext_6);

#line 216
    float3 _S36 = transformPoint_0(_S32, _S35, &kernelContext_6);

#line 216
    float3 _S37 = vertexPos_0(i2_0, &kernelContext_6);

#line 216
    float3 _S38 = transformPoint_0(_S32, _S37, &kernelContext_6);


    float3 e1_1 = _S36 - _S34;
    float3 e2_1 = _S38 - _S34;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S39 = intersectTriPlane_0(org_1, _S24, _S34, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_1 = clampBary_0(rawBary_0);
    float b1_1 = bary_1.x;
    float b2_2 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_2;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint _S40 = 2U * i0_0;

#line 231
    float2 uv0_0 = float2((&kernelContext_6)->uvs_0[_S40], (&kernelContext_6)->uvs_0[_S40 + 1U]);
    uint _S41 = 2U * i1_0;
    uint _S42 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_6)->uvs_0[_S41], (&kernelContext_6)->uvs_0[_S41 + 1U]) - uv0_0;
    float2 d2_0 = float2((&kernelContext_6)->uvs_0[_S42], (&kernelContext_6)->uvs_0[_S42 + 1U]) - uv0_0;
    float2 uv_0 = uv0_0 + float2(b1_1)  * d1_0 + float2(b2_2)  * d2_0;

    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S24)) <= 0.0f;

#line 239
    float3 _S43 = vertexNormal_0(i0_0, &kernelContext_6);

    float3 _S44 = float3(b0_0)  * _S43;

#line 241
    float3 _S45 = vertexNormal_0(i1_0, &kernelContext_6);

#line 241
    float3 _S46 = _S44 + float3(b1_1)  * _S45;

#line 241
    float3 _S47 = vertexNormal_0(i2_0, &kernelContext_6);

#line 241
    float3 nsObj_0 = _S46 + float3(b2_2)  * _S47;

#line 241
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 242
        float3 _S48 = transformNormal_0(_S32, nsObj_0, &kernelContext_6);

        float3 ns_1 = normalize(_S48);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 245
            ns_0 = - ns_1;

#line 245
        }
        else
        {

#line 245
            ns_0 = ns_1;

#line 245
        }

#line 242
    }
    else
    {

#line 242
        ns_0 = ng_0;

#line 242
    }

#line 242
    float3 gbufNormal_0;

#line 248
    if(outside_0)
    {

#line 248
        gbufNormal_0 = ns_0;

#line 248
    }
    else
    {

#line 248
        gbufNormal_0 = - ns_0;

#line 248
    }

    float3 albedo_0 = float3((&kernelContext_6)->materials_0[mi_0], (&kernelContext_6)->materials_0[mi_0 + 1U], (&kernelContext_6)->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint((&kernelContext_6)->materials_0[mi_0 + 10U]);
    uint texNm_0 = uint((&kernelContext_6)->materials_0[mi_0 + 13U]);
    bool _S49 = texBase_0 > 0U;

#line 253
    if(_S49)
    {

#line 253
        _S16 = true;

#line 253
    }
    else
    {

#line 253
        _S16 = texNm_0 > 0U;

#line 253
    }

#line 253
    float3 albedo_1;

#line 253
    if(_S16)
    {
        thread float3 camDirX_0;

#line 255
        float3 _S50 = pixelRayDir_0(pxRay_0 + float2(1.0f, 0.0f), w_1, h_2, _S18, aspect_1, &camDirX_0, &kernelContext_6);

#line 255
        thread float3 camDirY_0;

#line 255
        float3 _S51 = pixelRayDir_0(pxRay_0 + float2(0.0f, 1.0f), w_1, h_2, _S18, aspect_1, &camDirY_0, &kernelContext_6);


        thread float tX_0;
        thread float2 baryX_0;
        bool okX_0 = intersectTriPlane_0(org_1, _S50, _S34, e1_1, e2_1, &tX_0, &baryX_0);

#line 258
        thread float tY_0;
        thread float2 baryY_0;

        bool okY_0 = intersectTriPlane_0(org_1, _S51, _S34, e1_1, e2_1, &tY_0, &baryY_0);

#line 261
        float2 dUVdx_0;
        if(okX_0)
        {

#line 262
            dUVdx_0 = uv0_0 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_0;

#line 262
        }
        else
        {

#line 262
            dUVdx_0 = float2(0.0f) ;

#line 262
        }

#line 262
        float2 dUVdy_0;
        if(okY_0)
        {

#line 263
            dUVdy_0 = uv0_0 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_0;

#line 263
        }
        else
        {

#line 263
            dUVdy_0 = float2(0.0f) ;

#line 263
        }
        float lx_0 = length(dUVdx_0);
        if(lx_0 > 0.5f)
        {

#line 265
            dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 265
        }
        float ly_0 = length(dUVdy_0);
        if(ly_0 > 0.5f)
        {

#line 267
            dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 267
        }
        if(_S49)
        {

#line 268
            albedo_1 = albedo_0 * (((&(&kernelContext_6)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_6)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 268
        }
        else
        {

#line 268
            albedo_1 = albedo_0;

#line 268
        }

#line 274
        if(texNm_0 > 0U)
        {
            float _S52 = d1_0.x;

#line 276
            float _S53 = d2_0.y;

#line 276
            float _S54 = d2_0.x;

#line 276
            float _S55 = d1_0.y;

#line 276
            float det_0 = _S52 * _S53 - _S54 * _S55;

#line 276
            float3 _S56 = float3(det_0) ;
            float3 dPdu_0 = (e1_1 * float3(_S53)  - e2_1 * float3(_S55) ) / _S56;
            float3 dPdv_0 = (e2_1 * float3(_S52)  - e1_1 * float3(_S54) ) / _S56;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 280
                _S16 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 280
            }
            else
            {

#line 280
                _S16 = false;

#line 280
            }

#line 280
            if(_S16)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(ns_0, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 284
                    gbufNormal_0 = - bt_0;

#line 284
                }
                else
                {

#line 284
                    gbufNormal_0 = bt_0;

#line 284
                }



                float3 nt_0 = (((&(&kernelContext_6)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_6)->texHeap_0->linearSampler_0), (uv_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                uint _S57 = mi_0 + 14U;

#line 289
                float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_6)->materials_0[_S57]))  * tg_1 + float3((nt_0.y * (&kernelContext_6)->materials_0[_S57]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
                if(outside_0)
                {

#line 290
                    ns_0 = ns_2;

#line 290
                }
                else
                {

#line 290
                    ns_0 = - ns_2;

#line 290
                }

#line 290
                gbufNormal_0 = ns_0;

#line 280
            }

#line 274
        }

#line 253
    }
    else
    {

#line 253
        albedo_1 = albedo_0;

#line 253
    }

#line 296
    float s0_0 = (&kernelContext_6)->vfaceSdf_0[i0_0];
    float s1_0 = (&kernelContext_6)->vfaceSdf_0[i1_0];
    float s2_0 = (&kernelContext_6)->vfaceSdf_0[i2_0];
    if(s0_0 >= 0.0f)
    {

#line 299
        _S16 = s1_0 >= 0.0f;

#line 299
    }
    else
    {

#line 299
        _S16 = false;

#line 299
    }

#line 299
    if(_S16)
    {

#line 299
        _S16 = s2_0 >= 0.0f;

#line 299
    }
    else
    {

#line 299
        _S16 = false;

#line 299
    }

#line 299
    float faceSdf_0;

#line 299
    if(_S16)
    {

#line 299
        faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_0;

#line 299
    }
    else
    {

#line 299
        faceSdf_0 = -1.0f;

#line 299
    }


    float _S58 = d1_0.x;

#line 302
    float _S59 = d2_0.x;

#line 302
    float detT_0 = _S58 * d2_0.y - d1_0.y * _S59;
    float3 _S60 = float3(0.0f) ;

#line 303
    float3 tCand_0;
    if((abs(detT_0)) > 9.999999960041972e-13f)
    {

#line 304
        tCand_0 = (float3(_S58)  * e2_1 - float3(_S59)  * e1_1) / float3(detT_0) ;

#line 304
    }
    else
    {

#line 304
        tCand_0 = _S60;

#line 304
    }

    float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;
    if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
    {

#line 307
        float3 fb_0;

        if((abs(gbufNormal_0.y)) < 0.89999997615814209f)
        {

#line 309
            fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 309
        }
        else
        {

#line 309
            fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 309
        }

#line 309
        tCand_0 = fb_0 - gbufNormal_0 * float3(dot(fb_0, gbufNormal_0)) ;

#line 307
    }
    else
    {

#line 307
        tCand_0 = tCand_1;

#line 307
    }

#line 312
    float3 strandTangent_0 = normalize(tCand_0);

    uint _S61 = 3U * pixel_0;

#line 314
    *((&kernelContext_6)->normalsOut_0+_S61) = gbufNormal_0.x;
    uint _S62 = _S61 + 1U;

#line 315
    *((&kernelContext_6)->normalsOut_0+_S62) = gbufNormal_0.y;
    uint _S63 = _S61 + 2U;

#line 316
    *((&kernelContext_6)->normalsOut_0+_S63) = gbufNormal_0.z;
    uint _S64 = 4U * pixel_0;

#line 317
    *((&kernelContext_6)->albedoDepth_0+_S64) = albedo_1.x;
    *((&kernelContext_6)->albedoDepth_0+(_S64 + 1U)) = albedo_1.y;
    *((&kernelContext_6)->albedoDepth_0+(_S64 + 2U)) = albedo_1.z;
    *((&kernelContext_6)->albedoDepth_0+(_S64 + 3U)) = depth_0;
    uint _S65 = _S27 + 1U;

#line 321
    *((&kernelContext_6)->objectIds_0+pixel_0) = _S65;
    uint _S66 = matIdx_0 + 1U;

#line 322
    *((&kernelContext_6)->materialIds_0+pixel_0) = _S66;
    *((&kernelContext_6)->coverage_0+pixel_0) = 1.0f;
    *((&kernelContext_6)->uvSdfOut_0+_S61) = uv_0.x;
    *((&kernelContext_6)->uvSdfOut_0+_S62) = uv_0.y;
    *((&kernelContext_6)->uvSdfOut_0+_S63) = faceSdf_0;
    *((&kernelContext_6)->tangentOut_0+_S61) = strandTangent_0.x;
    *((&kernelContext_6)->tangentOut_0+_S62) = strandTangent_0.y;
    *((&kernelContext_6)->tangentOut_0+_S63) = strandTangent_0.z;
    (&kernelContext_6)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S25);
    (&kernelContext_6)->texIdsOut_0.write(uint4(_S65, _S66, int(0), int(0)),_S25);
    return;
}

