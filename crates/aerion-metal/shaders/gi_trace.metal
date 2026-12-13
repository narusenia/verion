#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

            raytracing::intersection_params _slang_ray_flags_to_intersection_params(uint flags){
                raytracing::intersection_params params;
                if (flags & 0x01) /* RAY_FLAG_FORCE_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::opaque);
                if (flags & 0x02) /* RAY_FLAG_FORCE_NON_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::non_opaque);
                if (flags & 0x10) /* RAY_FLAG_CULL_BACK_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::back);
                if (flags & 0x20) /* RAY_FLAG_CULL_FRONT_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::front);
                if (flags & 0x40) /* RAY_FLAG_CULL_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::opaque);
                if (flags & 0x80) /* RAY_FLAG_CULL_NON_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::non_opaque);
                if (flags & 0x100) /* RAY_FLAG_SKIP_TRIANGLES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::triangle);
                if (flags & 0x200) /* RAY_FLAG_SKIP_PROCEDURAL_PRIMITIVES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::bounding_box);
                return params;
            }
        

                uint _slang_committed_intersection_type_to_uint(raytracing::intersection_type type){
                    switch(type){
                        case raytracing::intersection_type::none:
                            return 0; /* COMMITTED_NOTHING */
                        case raytracing::intersection_type::triangle:
                            return 1; /* COMMITTED_TRIANGLE_HIT */
                        case raytracing::intersection_type::bounding_box:
                            return 2; /* COMMITTED_PROCEDURAL_PRIMITIVE_HIT */
                        default:
                            return 0xFFFFFFFF; // Invalid value to indicate error case, should never be returned by the API
                    }
                }
            

#line 944 "shaders/aerion/gi_trace.slang"
constant array<float, int(3)> STEP_FRACS_0 = { { 0.2199999988079071f, 0.55000001192092896f, 1.0f } };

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


#line 60 "shaders/aerion/gi_trace.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    float device* albedoDepth_0;
    float device* materials_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    texture2d<float, access::sample> prevSpec_0;
    texture2d<float, access::sample> prevEmissive_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* lights_0;
    float device* envPixels_0;
    float device* positions_0;
    float device* vnormals_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashAccum_0;
    texture2d<float, access::read_write> texSpecOut_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 62
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 62
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 215
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 217
    float _S2 = pf_0(17U, kernelContext_1);

#line 217
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 218
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 220
    uint r_0 = 0U;
    for(;;)
    {

#line 221
        if(r_0 < 3U)
        {
        }
        else
        {

#line 221
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 223
        uint _S5 = r_0;

#line 223
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 224
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 224
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 224
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 224
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 221
        r_0 = r_0 + 1U;

#line 221
    }

#line 226
    return normalize(worldDir_0);
}


#line 197
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 201
        return 1.0f;
    }

#line 202
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S11 = eta_0 * cost_0;

#line 203
    float rs_0 = (cosi_0 - _S11) / (cosi_0 + _S11);
    float _S12 = eta_0 * cosi_0;

#line 204
    float rp_0 = (_S12 - cost_0) / (_S12 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 67
uint pcgHash_0(uint v_0)
{
    uint state_0 = v_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}

float hash01_0(uint seed_0)
{
    return float((pcgHash_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 159
void basis_0(float3 n_0, float3 thread* t_1, float3 thread* b_0)
{
    float _S13 = n_0.z;

#line 161
    float s_0;

#line 161
    if(_S13 >= 0.0f)
    {

#line 161
        s_0 = 1.0f;

#line 161
    }
    else
    {

#line 161
        s_0 = -1.0f;

#line 161
    }
    float a_0 = -1.0f / (s_0 + _S13);
    float _S14 = n_0.x;

#line 163
    float _S15 = n_0.y;

#line 163
    float k_0 = _S14 * _S15 * a_0;
    *t_1 = float3(1.0f + s_0 * _S14 * _S14 * a_0, s_0 * k_0, - s_0 * _S14);
    *b_0 = float3(k_0, s_0 + _S15 * _S15 * a_0, - _S15);
    return;
}


#line 168
float3 cosineHemisphere_0(float u1_0, float u2_0, float3 n_1)
{
    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float x_0 = r_1 * cos(phi_0);
    float y_0 = r_1 * sin(phi_0);
    float z_0 = sqrt(max(1.0f - u1_0, 0.0f));
    thread float3 t_2;

#line 175
    thread float3 b_1;
    basis_0(n_1, &t_2, &b_1);
    return normalize(t_2 * float3(x_0)  + b_1 * float3(y_0)  + n_1 * float3(z_0) );
}


#line 230
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_1, float thread* linZ_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 232
    uint r_2 = 0U;
    for(;;)
    {

#line 233
        if(r_2 < 3U)
        {
        }
        else
        {

#line 233
            break;
        }
        uint o_1 = 33U + 4U * r_2;

#line 235
        uint _S16 = r_2;

#line 235
        float _S17 = pf_0(o_1, kernelContext_2);
        float _S18 = _S17 * pWorld_0.x;

#line 236
        float _S19 = pf_0(o_1 + 1U, kernelContext_2);

#line 236
        float _S20 = _S18 + _S19 * pWorld_0.y;

#line 236
        float _S21 = pf_0(o_1 + 2U, kernelContext_2);

#line 236
        float _S22 = _S20 + _S21 * pWorld_0.z;

#line 236
        float _S23 = pf_0(o_1 + 3U, kernelContext_2);

#line 236
        pc_0[_S16] = _S22 + _S23;

#line 233
        r_2 = r_2 + 1U;

#line 233
    }

#line 238
    float _S24 = - pc_0.z;

#line 238
    *linZ_0 = _S24;
    if(_S24 <= 9.9999997473787516e-05f)
    {
        *px_1 = float2(-1.0f) ;
        return false;
    }

    float v_1 = pc_0.y / *linZ_0;
    float _S25 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 246
    float _S26 = pf_0(17U, kernelContext_2);

#line 246
    float ndcX_0 = _S25 - _S26;
    float _S27 = v_1 / tanHalf_0;

#line 247
    float _S28 = pf_0(18U, kernelContext_2);
    float _S29 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 248
    *px_1 = float2(_S29, 0.5f * (1.0f - (_S27 - _S28)) * h_1);

#line 248
    bool _S30;
    if(_S29 >= 0.0f)
    {

#line 249
        _S30 = ((*px_1).x) < w_1;

#line 249
    }
    else
    {

#line 249
        _S30 = false;

#line 249
    }

#line 249
    if(_S30)
    {

#line 249
        _S30 = ((*px_1).y) >= 0.0f;

#line 249
    }
    else
    {

#line 249
        _S30 = false;

#line 249
    }

#line 249
    if(_S30)
    {

#line 249
        _S30 = ((*px_1).y) < h_1;

#line 249
    }
    else
    {

#line 249
        _S30 = false;

#line 249
    }

#line 249
    return _S30;
}


#line 393
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 405
    *outRad_0 = float3(0.0f) ;
    float _S31 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 406
    uint s_1 = 0U;

#line 406
    float t_3 = _S31;

    for(;;)
    {

#line 408
        if(s_1 < 8U)
        {
        }
        else
        {

#line 408
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 412
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S32)
        {

#line 414
            return false;
        }
        int3 _S33 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 422
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 423
                _S35 = dz_0 < _S34;

#line 423
            }
            else
            {

#line 423
                _S35 = false;

#line 423
            }

#line 423
            bool _S36;

#line 423
            if(_S35)
            {

#line 423
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 423
            }
            else
            {

#line 423
                _S36 = false;

#line 423
            }

#line 423
            if(_S36)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz;

#line 425
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 426
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz);

#line 426
                }
                else
                {

#line 426
                    rad_1 = rad_0;

#line 426
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 417
        }

#line 432
        float t_4 = t_3 * 1.5499999523162842f;

#line 408
        s_1 = s_1 + 1U;

#line 408
        t_3 = t_4;

#line 408
    }

#line 434
    return false;
}


#line 330
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_4)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_4->instances_0[inst_0 + 2U] * 32U;
    float op_0 = kernelContext_4->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_4->materials_0[mi_0 + 23U]);

#line 335
    bool _S37;
    if(tex_0 > 0U)
    {

#line 336
        _S37 = op_0 > 0.0f;

#line 336
    }
    else
    {

#line 336
        _S37 = false;

#line 336
    }

#line 336
    float op_1;

#line 336
    if(_S37)
    {
        uint tri_0 = kernelContext_4->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_4->instances_0[inst_0];



        uint _S38 = 2U * (kernelContext_4->indices_0[tri_0] + vo_0);

#line 343
        float2 uv0_0 = float2(kernelContext_4->uvs_0[_S38], kernelContext_4->uvs_0[_S38 + 1U]);
        uint _S39 = 2U * (kernelContext_4->indices_0[tri_0 + 1U] + vo_0);
        uint _S40 = 2U * (kernelContext_4->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_4->uvs_0[_S39], kernelContext_4->uvs_0[_S39 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_4->uvs_0[_S40], kernelContext_4->uvs_0[_S40 + 1U]) - uv0_0);

#line 346
        op_1 = op_0 * (((&kernelContext_4->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_4->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 336
    }
    else
    {

#line 336
        op_1 = op_0;

#line 336
    }

#line 351
    if(kernelContext_4->params_0[58U] != 0U)
    {
        uint po_0 = kernelContext_4->lights_0[kernelContext_4->params_0[58U] - 1U + instIdx_0];
        if(po_0 != 0U)
        {

#line 354
            op_1 = op_1 * (as_type<float>((kernelContext_4->lights_0[po_0 + 3U])));

#line 354
        }

#line 351
    }

#line 357
    return clamp(op_1, 0.0f, 1.0f);
}


#line 92
float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_3 = kernelContext_5->params_0[7U];
    uint h_3 = kernelContext_5->params_0[8U];

#line 100
    uint o_2 = 3U * (min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3)), h_3 - 1U) * w_3 + min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3)), w_3 - 1U));
    return float3(kernelContext_5->envPixels_0[o_2], kernelContext_5->envPixels_0[o_2 + 1U], kernelContext_5->envPixels_0[o_2 + 2U]);
}


#line 112
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 126
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_6)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 64
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_7)
{

#line 64
    uint _S41 = 3U * v_2;

#line 64
    return float3(kernelContext_7->positions_0[_S41], kernelContext_7->positions_0[_S41 + 1U], kernelContext_7->positions_0[_S41 + 2U]);
}


#line 135
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 65
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 65
    uint _S42 = 3U * v_3;

#line 65
    return float3(kernelContext_8->vnormals_0[_S42], kernelContext_8->vnormals_0[_S42 + 1U], kernelContext_8->vnormals_0[_S42 + 2U]);
}


#line 119
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 143
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S43 = xf_2->r1_0.xyz;

#line 145
    float3 _S44 = xf_2->r2_0.xyz;

#line 145
    float3 c0_1 = cross(_S43, _S44);
    float3 _S45 = xf_2->r0_0.xyz;

#line 146
    float s_2;

#line 146
    if((dot(_S45, c0_1)) < 0.0f)
    {

#line 146
        s_2 = -1.0f;

#line 146
    }
    else
    {

#line 146
        s_2 = 1.0f;

#line 146
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S44, _S45);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S45, _S43);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return float3(dot(nx_1->c0_0, n_2), dot(nx_1->c1_0, n_2), dot(nx_1->c2_0, n_2));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_1, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S46 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S46), 0.0f))  * _S46;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S47 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S48 = float3(b1_0) ;

#line 20
    float3 _S49 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S47 * n0_0 + _S48 * n1_0 + _S49 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_3 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_3 = 1.0f;

#line 24
    }
    return p_1 + _S47 * terminatorLift_0(p_1 - p0_0, float3(s_3)  * n0_0) + _S48 * terminatorLift_0(p_1 - p1_0, float3(s_3)  * n1_0) + _S49 * terminatorLift_0(p_1 - p2_0, float3(s_3)  * n2_0);
}


#line 253 "shaders/aerion/gi_trace.slang"
uint hashCell_0(float3 pos_0, float3 n_4, float3 camOrg_0, float baseCell_1, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S50 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_4);
    float _S51 = an_0.x;

#line 261
    float _S52 = an_0.y;

#line 261
    bool _S53;

#line 261
    if(_S51 >= _S52)
    {

#line 261
        _S53 = _S51 >= (an_0.z);

#line 261
    }
    else
    {

#line 261
        _S53 = false;

#line 261
    }

#line 261
    uint nq_0;

#line 261
    if(_S53)
    {

#line 261
        if((n_4.x) >= 0.0f)
        {

#line 261
            nq_0 = 0U;

#line 261
        }
        else
        {

#line 261
            nq_0 = 1U;

#line 261
        }

#line 261
    }
    else
    {

#line 262
        if(_S52 >= (an_0.z))
        {

#line 262
            if((n_4.y) >= 0.0f)
            {

#line 262
                nq_0 = 2U;

#line 262
            }
            else
            {

#line 262
                nq_0 = 3U;

#line 262
            }

#line 262
        }
        else
        {

#line 263
            if((n_4.z) >= 0.0f)
            {

#line 263
                nq_0 = 4U;

#line 263
            }
            else
            {

#line 263
                nq_0 = 5U;

#line 263
            }

#line 262
        }

#line 261
    }


    uint _S54 = (as_type<uint>((_S50.x)));

#line 264
    uint _S55 = (as_type<uint>((_S50.y)));

#line 264
    uint _S56 = (as_type<uint>((_S50.z)));

#line 264
    uint h1_0 = pcgHash_0(((((_S54 * 73856093U) ^ (_S55 * 19349663U)) ^ (_S56 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S54 * 2246822519U + _S55 * 3266489917U + _S56 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint sig_1;
    uint _S57 = hashCell_0(pos_1, n_5, camOrg_1, baseCell_2, &sig_1);

#line 275
    uint probe_0 = 0U;
    for(;;)
    {

#line 276
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 276
            break;
        }
        uint idx_0 = (_S57 + probe_0) & 262143U;
        uint device* _S58 = kernelContext_9->hashKeys_0+idx_0;

#line 279
        uint k_1 = *_S58;
        if((*_S58) == sig_1)
        {
            uint b_2 = idx_0 * 4U;
            if(kernelContext_9->hashRadiance_0[b_2 + 3U] > 0.05000000074505806f)
            {
                *outRad_1 = float3(kernelContext_9->hashRadiance_0[b_2], kernelContext_9->hashRadiance_0[b_2 + 1U], kernelContext_9->hashRadiance_0[b_2 + 2U]);
                return true;
            }
            *outRad_1 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {
            *outRad_1 = float3(0.0f) ;
            return false;
        }

#line 276
        probe_0 = probe_0 + 1U;

#line 276
    }

#line 297
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 79
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_10)
{

#line 79
    return kernelContext_10->lights_0[kernelContext_10->params_0[5U] * 16U + 5888U + 2U * inst_1];
}


#line 81
float iesFactor_0(uint po_1, float3 d_2, KernelContext_0 thread* kernelContext_11)
{
    uint n_6 = kernelContext_11->lights_0[po_1];
    if(n_6 == 0U)
    {

#line 85
        return 1.0f;
    }

#line 86
    float x_1 = clamp(acos(clamp(- d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_6 - 1U);
    uint _S59 = min(uint(x_1), n_6 - 2U);

    return mix((as_type<float>((kernelContext_11->lights_0[po_1 + 1U + _S59]))), (as_type<float>((kernelContext_11->lights_0[po_1 + 2U + _S59]))), x_1 - float(_S59));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 360 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_3, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_12)
{
    bool _S60 = kernelContext_12->params_0[9U] == 0U;

#line 362
    uint layer_0 = 0U;

#line 362
    float3 _S61 = o_3;

#line 362
    float _S62 = tmax_0;

#line 362
    float trans_0 = 1.0f;

    for(;;)
    {

#line 364
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 364
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S61;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S62;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_12->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 373
            bool _S63 = ((&q_0)->next());

#line 373
            if(_S63)
            {
            }
            else
            {

#line 373
                break;
            }

#line 373
        }
        uint _S64 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 374
        if(_S64 != 1U)
        {

#line 375
            return trans_0;
        }

#line 376
        if(_S60)
        {

#line 377
            return 0.0f;
        }

#line 378
        uint _S65 = ((&q_0)->get_committed_instance_id());

#line 378
        uint _S66 = ((&q_0)->get_committed_primitive_id());

#line 378
        float2 _S67 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 378
        float _S68 = opacityAtGi_0(_S65, _S66, _S67, kernelContext_12);
        float trans_1 = trans_0 * (1.0f - _S68);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 381
            return 0.0f;
        }

#line 382
        float _S69 = ((&q_0)->get_committed_distance());

#line 382
        float adv_0 = _S69 + 9.9999997473787516e-05f;
        float3 _S70 = _S61 + d_3 * float3(adv_0) ;
        float _S71 = _S62 - adv_0;
        if(_S71 <= 0.0f)
        {

#line 386
            return trans_1;
        }

#line 364
        layer_0 = layer_0 + 1U;

#line 364
        _S61 = _S70;

#line 364
        _S62 = _S71;

#line 364
        trans_0 = trans_1;

#line 364
    }

#line 388
    return 0.0f;
}


#line 104
uint sampleAlias_0(float device* table_0, uint base_1, uint n_7, float u_1)
{
    float x_2 = u_1 * float(n_7);
    uint _S72 = min(uint(x_2), n_7 - 1U);

    uint _S73 = base_1 + 2U * _S72;

#line 109
    uint _S74;

#line 109
    if((x_2 - float(_S72)) < table_0[_S73])
    {

#line 109
        _S74 = _S72;

#line 109
    }
    else
    {

#line 109
        _S74 = (as_type<uint>((table_0[_S73 + 1U])));

#line 109
    }

#line 109
    return _S74;
}


#line 439
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 451
    float3 _S75 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 452
    uint _S76 = recvMask_0(instIdx_1, kernelContext_13);



    uint _S77 = kernelContext_13->params_0[5U];

#line 456
    uint li_0 = 0U;

#line 456
    float3 directIrrOverPi_0 = _S75;
    for(;;)
    {

#line 457
        if(li_0 < _S77)
        {
        }
        else
        {

#line 457
            break;
        }
        uint o_4 = li_0 * 16U;
        uint kind_0 = kernelContext_13->lights_0[o_4];
        if(kind_0 == 3U)
        {

#line 462
            li_0 = li_0 + 1U;

#line 457
            continue;
        }

#line 463
        if((kernelContext_13->lights_0[o_4 + 14U] & _S76) == 0U)
        {

#line 464
            li_0 = li_0 + 1U;

#line 457
            continue;
        }

#line 465
        float3 col_0 = float3((as_type<float>((kernelContext_13->lights_0[o_4 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_4 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_4 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 7U]))));

#line 466
        float3 wi_0;

#line 466
        float3 liRad_0;

#line 466
        float dist_0;



        if(kind_0 == 1U)
        {

#line 470
            wi_0 = - normalize(vec_0);

#line 470
            dist_0 = 1.00000001504746622e+30f;

#line 470
            liRad_0 = col_0;

#line 470
        }
        else
        {

#line 478
            float3 toL_0 = vec_0 - hitP_0;
            float _S78 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S78);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S78) ;
            uint _S79 = o_4 + 15U;

#line 483
            if(kernelContext_13->lights_0[_S79] != 0U)
            {

#line 483
                float _S80 = iesFactor_0(kernelContext_13->lights_0[_S79] - 1U, - wi_1, kernelContext_13);

#line 483
                wi_0 = liRad_1 * float3(_S80) ;

#line 483
            }
            else
            {

#line 483
                wi_0 = liRad_1;

#line 483
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_4 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_4 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_4 + 12U]))));

#line 488
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 485
            }
            else
            {

#line 485
                liRad_0 = wi_0;

#line 485
            }

#line 485
            wi_0 = wi_1;

#line 485
            dist_0 = dist_1;

#line 470
        }

#line 492
        float c_0 = dot(hitN_0, wi_0);

#line 492
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 493
            float _S81 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S81 > 0.0f)
            {

#line 496
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S81 / 3.1415927410125732f)) ;

#line 496
            }
            else
            {

#line 496
                directIrrOverPi_1 = directIrrOverPi_0;

#line 496
            }

#line 493
        }
        else
        {

#line 493
            directIrrOverPi_1 = directIrrOverPi_0;

#line 493
        }

#line 493
        directIrrOverPi_0 = directIrrOverPi_1;

#line 457
        li_0 = li_0 + 1U;

#line 457
    }

#line 502
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_13->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_13->emitters_0[e_0 + 14U]))) & _S76) != 0U)
        {
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            float _S82 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S83 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S83);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_1, cTri_0 - a_1)), wi_2));

#line 526
            bool _S84;
            if(cosi_1 > 0.0f)
            {

#line 527
                _S84 = cosl_0 > 9.9999997473787516e-06f;

#line 527
            }
            else
            {

#line 527
                _S84 = false;

#line 527
            }

#line 527
            if(_S84)
            {

#line 527
                float _S85 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);


                if(_S85 > 0.0f)
                {

#line 530
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S85 / (_S83 * _S82 * 3.1415927410125732f))) ;

#line 530
                }

#line 527
            }

#line 510
        }

#line 503
    }

#line 537
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 538
        directIrrOverPi_0 = hitEm_0;

#line 538
    }
    else
    {

#line 538
        directIrrOverPi_0 = _S75;

#line 538
    }

#line 538
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_14)
{

#line 555
    thread float3 cachedIndirect_1 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 556
        bool _S86 = hashQuery_0(hitP_1, hitN_1, camOrg_2, baseCell_3, &cachedIndirect_1, kernelContext_14);

#line 556
    }

#line 556
    float3 _S87 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_14);

    return _S87;
}


#line 565
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_3, float baseCell_4, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_15)
{

#line 572
    bool hit_0;

    bool _S88 = kernelContext_15->params_0[9U] != 0U;



    float2 _S89 = float2(0.0f) ;

#line 578
    uint instIdx_3 = 0U;

#line 578
    uint prim_1 = 0U;

#line 578
    float2 bary_1 = _S89;

#line 578
    uint skip_0 = 0U;

#line 578
    float3 curO_0 = origin_1;

    for(;;)
    {

#line 580
        if(skip_0 < 6U)
        {
        }
        else
        {

#line 580
            hit_0 = false;

#line 580
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = curO_0;
        (&ray_1)->Direction_0 = dir_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_15->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 589
            bool _S90 = ((&q_1)->next());

#line 589
            if(_S90)
            {
            }
            else
            {

#line 589
                break;
            }

#line 589
        }
        uint _S91 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 590
        if(_S91 != 1U)
        {

#line 590
            hit_0 = false;
            break;
        }

#line 592
        uint instIdx_4 = ((&q_1)->get_committed_instance_id());
        uint prim_2 = ((&q_1)->get_committed_primitive_id());
        float2 bary_2 = ((&q_1)->get_committed_triangle_barycentric_coord());
        if(_S88)
        {

#line 595
            float _S92 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_15);


            if(_S92 < 0.05000000074505806f)
            {

#line 598
                hit_0 = true;

#line 598
            }
            else
            {

#line 598
                if(_S92 < 0.99000000953674316f)
                {

#line 598
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S92;

#line 598
                }
                else
                {

#line 598
                    hit_0 = false;

#line 598
                }

#line 598
            }

#line 598
            if(hit_0)
            {
                float _S93 = ((&q_1)->get_committed_distance());

#line 600
                float3 curO_1 = curO_0 + dir_1 * float3((_S93 + 0.0010000000474974513f)) ;

#line 580
                uint _S94 = skip_0 + 1U;

#line 580
                instIdx_3 = instIdx_4;

#line 580
                prim_1 = prim_2;

#line 580
                bary_1 = bary_2;

#line 580
                skip_0 = _S94;

#line 580
                curO_0 = curO_1;

#line 580
                continue;
            }

#line 595
        }

#line 595
        hit_0 = true;

#line 595
        instIdx_3 = instIdx_4;

#line 595
        prim_1 = prim_2;

#line 595
        bary_1 = bary_2;

#line 605
        break;
    }

    if(!hit_0)
    {

#line 608
        bool hasEnv_0;

        if(kernelContext_15->params_0[7U] > 0U)
        {

#line 610
            hasEnv_0 = kernelContext_15->params_0[8U] > 0U;

#line 610
        }
        else
        {

#line 610
            hasEnv_0 = false;

#line 610
        }
        if(hasEnv_0)
        {

#line 611
            float3 _S95 = envRadiance_0(dir_1, kernelContext_15);

#line 611
            curO_0 = _S95;

#line 611
        }
        else
        {

#line 611
            float _S96 = pf_0(14U, kernelContext_15);

#line 611
            float _S97 = pf_0(15U, kernelContext_15);

#line 611
            float _S98 = pf_0(16U, kernelContext_15);

#line 611
            curO_0 = float3(_S96, _S97, _S98);

#line 611
        }

#line 611
        return curO_0;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_15->instances_0[inst_2];
    uint tri_1 = kernelContext_15->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_15->instances_0[inst_2 + 2U] * 32U;

    uint i0_0 = kernelContext_15->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_15->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_15->indices_0[tri_1 + 2U] + vo_1;

#line 620
    InstXform_0 _S99 = loadInstXform_0(inst_2 + 4U, kernelContext_15);

#line 620
    float3 _S100 = vertexPos_0(i0_0, kernelContext_15);

#line 620
    thread InstXform_0 _S101 = _S99;

#line 620
    float3 _S102 = xformPoint_0(&_S101, _S100);

#line 620
    float3 _S103 = vertexPos_0(i1_0, kernelContext_15);

#line 620
    thread InstXform_0 _S104 = _S99;

#line 620
    float3 _S105 = xformPoint_0(&_S104, _S103);

#line 620
    float3 _S106 = vertexPos_0(i2_0, kernelContext_15);

#line 620
    thread InstXform_0 _S107 = _S99;

#line 620
    float3 _S108 = xformPoint_0(&_S107, _S106);

#line 625
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 627
    float3 _S109 = float3(b0_0) ;

#line 627
    float3 _S110 = float3(b1_1) ;

#line 627
    float3 _S111 = float3(b2_1) ;
    float3 hitP_2 = _S109 * _S102 + _S110 * _S105 + _S111 * _S108;

    float3 ng_1 = normalize(cross(_S105 - _S102, _S108 - _S102));
    bool outside_0 = (dot(ng_1, dir_1)) <= 0.0f;

#line 631
    float3 nOut_2;
    if(outside_0)
    {

#line 632
        nOut_2 = ng_1;

#line 632
    }
    else
    {

#line 632
        nOut_2 = - ng_1;

#line 632
    }

#line 632
    float3 _S112 = vertexNormal_0(i0_0, kernelContext_15);

#line 632
    float3 _S113 = vertexNormal_0(i1_0, kernelContext_15);

#line 632
    float3 _S114 = vertexNormal_0(i2_0, kernelContext_15);

#line 637
    float3 nsObj_0 = _S109 * _S112 + _S110 * _S113 + _S111 * _S114;

#line 637
    float3 ns_0;

#line 637
    float3 hitP_3;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 638
        thread InstXform_0 _S115 = _S99;

#line 638
        NormalXform_0 _S116 = makeNormalXform_0(&_S115);

#line 638
        thread NormalXform_0 _S117 = _S116;

#line 638
        float3 _S118 = xformNormal_0(&_S117, _S112);

#line 638
        thread NormalXform_0 _S119 = _S116;

#line 638
        float3 _S120 = xformNormal_0(&_S119, _S113);

#line 638
        thread NormalXform_0 _S121 = _S116;

#line 638
        float3 _S122 = xformNormal_0(&_S121, _S114);

#line 644
        float3 ns_1 = normalize(_S109 * _S118 + _S110 * _S120 + _S111 * _S122);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 645
            ns_0 = - ns_1;

#line 645
        }
        else
        {

#line 645
            ns_0 = ns_1;

#line 645
        }

#line 645
        hitP_3 = shadingPointOffset_0(hitP_2, _S102, _S105, _S108, _S118, _S120, _S122, b1_1, b2_1, nOut_2);

#line 638
    }
    else
    {

#line 638
        ns_0 = ng_1;

#line 638
        hitP_3 = hitP_2;

#line 638
    }

#line 638
    float3 hitN_2;

#line 650
    if(outside_0)
    {

#line 650
        hitN_2 = ns_0;

#line 650
    }
    else
    {

#line 650
        hitN_2 = - ns_0;

#line 650
    }

    float3 hitAlb_2 = float3(kernelContext_15->materials_0[mi_1], kernelContext_15->materials_0[mi_1 + 1U], kernelContext_15->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint(kernelContext_15->materials_0[mi_1 + 10U]);

#line 653
    float3 hitAlb_3;
    if(texBase_0 > 0U)
    {
        uint _S123 = 2U * i0_0;
        uint _S124 = 2U * i1_0;
        uint _S125 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_15->uvs_0[_S123], kernelContext_15->uvs_0[_S123 + 1U]) + float2(b1_1)  * float2(kernelContext_15->uvs_0[_S124], kernelContext_15->uvs_0[_S124 + 1U]) + float2(b2_1)  * float2(kernelContext_15->uvs_0[_S125], kernelContext_15->uvs_0[_S125 + 1U]);

#line 659
        hitAlb_3 = hitAlb_2 * (((&kernelContext_15->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_15->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 654
    }
    else
    {

#line 654
        hitAlb_3 = hitAlb_2;

#line 654
    }

#line 664
    float3 hitEm_2 = float3(kernelContext_15->materials_0[mi_1 + 3U], kernelContext_15->materials_0[mi_1 + 4U], kernelContext_15->materials_0[mi_1 + 5U]);

#line 664
    float3 hitEm_3;
    if(kernelContext_15->params_0[58U] != 0U)
    {
        uint po_2 = kernelContext_15->lights_0[kernelContext_15->params_0[58U] - 1U + instIdx_3];
        if(po_2 != 0U)
        {

            float3 hitEm_4 = hitEm_2 + float3((as_type<float>((kernelContext_15->lights_0[po_2 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_2 + 5U]))), (as_type<float>((kernelContext_15->lights_0[po_2 + 6U]))));

#line 671
            hitAlb_3 = hitAlb_3 * float3((as_type<float>((kernelContext_15->lights_0[po_2]))), (as_type<float>((kernelContext_15->lights_0[po_2 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_2 + 2U]))));

#line 671
            hitEm_3 = hitEm_4;

#line 668
        }
        else
        {

#line 668
            hitEm_3 = hitEm_2;

#line 668
        }

#line 665
    }
    else
    {

#line 665
        hitEm_3 = hitEm_2;

#line 665
    }

#line 665
    float3 _S126 = shadeOpaqueHit_0(instIdx_3, hitP_3, nOut_2, hitN_2, hitAlb_3, hitEm_3, kernelContext_15->materials_0[mi_1 + 6U], camOrg_3, baseCell_4, useHashCache_1, includeEmission_2, seed_3, kernelContext_15);

#line 676
    return _S126;
}


#line 63
float lum_0(float3 c_1)
{

#line 63
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 886
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 889
        return c_2;
    }

#line 890
    float l_1 = lum_0(c_2);

#line 890
    float3 _S127;
    if(l_1 > maxRad_0)
    {

#line 891
        _S127 = c_2 * float3((maxRad_0 / l_1)) ;

#line 891
    }
    else
    {

#line 891
        _S127 = c_2;

#line 891
    }

#line 891
    return _S127;
}


#line 301
void hashDeposit_0(float3 pos_2, float3 n_8, float3 camOrg_4, float baseCell_5, float3 rad_2, KernelContext_0 thread* kernelContext_16)
{

#line 301
    bool _S128;

    if(any(isnan(rad_2)))
    {

#line 303
        _S128 = true;

#line 303
    }
    else
    {

#line 303
        _S128 = any(isinf(rad_2));

#line 303
    }

#line 303
    if(_S128)
    {

#line 304
        return;
    }

#line 305
    thread uint sig_2;
    uint _S129 = hashCell_0(pos_2, n_8, camOrg_4, baseCell_5, &sig_2);

#line 306
    uint probe_1 = 0U;
    for(;;)
    {

#line 307
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 307
            break;
        }
        uint idx_1 = (_S129 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_16->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 312
        if(prev_0 == 0U)
        {

#line 312
            _S128 = true;

#line 312
        }
        else
        {

#line 312
            _S128 = prev_0 == sig_2;

#line 312
        }

#line 312
        if(_S128)
        {
            uint b_4 = idx_1 * 4U;
            uint _S130 = b_4 + 3U;
            if((*(kernelContext_16->hashAccum_0+_S130)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S131 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S132 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S133 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S134 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+_S130)), 1U, memory_order_relaxed);

#line 316
            }

#line 325
            return;
        }

#line 307
        probe_1 = probe_1 + 1U;

#line 307
    }

#line 328
    return;
}


#line 905
float evalGtao_0(uint2 tid_0, float3 p_2, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_5, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_17)
{

#line 917
    bool _S135;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 919
        _S135 = true;

#line 919
    }
    else
    {

#line 919
        _S135 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 919
    }

#line 919
    if(_S135)
    {

#line 920
        return 1.0f;
    }

#line 921
    float _S136 = float(h_4);

#line 921
    float pxRadius_0 = clamp(aoRadius_0 * _S136 / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 923
        return 1.0f;
    }
    float _S137 = 1.0f / (aoRadius_0 * aoRadius_0);
    float _S138 = hash01_0(seed_4 + 503U);
    float _S139 = 0.64999997615814209f + 0.34999999403953552f * hash01_0(seed_4 + 547U);

#line 927
    float _S140 = pf_0(21U, kernelContext_17);

#line 927
    float _S141 = pf_0(25U, kernelContext_17);

#line 927
    float _S142 = pf_0(29U, kernelContext_17);

#line 933
    float3 camR_0 = float3(_S140, _S141, _S142);

#line 933
    float _S143 = pf_0(22U, kernelContext_17);

#line 933
    float _S144 = pf_0(26U, kernelContext_17);

#line 933
    float _S145 = pf_0(30U, kernelContext_17);
    float3 camU_0 = float3(_S143, _S144, _S145);

#line 934
    float _S146 = pf_0(23U, kernelContext_17);

#line 934
    float _S147 = pf_0(27U, kernelContext_17);

#line 934
    float _S148 = pf_0(31U, kernelContext_17);
    float3 camF_0 = float3(_S146, _S147, _S148);
    float sx_0 = 2.0f * aspect_3 * tanHalf_2 / float(w_4);
    float sy_0 = -2.0f * tanHalf_2 / _S136;
    float3 _S149 = camR_0 * float3(sx_0) ;
    float3 _S150 = camU_0 * float3(sy_0) ;

#line 939
    float _S151 = pf_0(17U, kernelContext_17);
    float3 _S152 = camR_0 * float3(((-1.0f + _S151) * aspect_3 * tanHalf_2 + 0.5f * sx_0)) ;

#line 940
    float _S153 = pf_0(18U, kernelContext_17);

    float3 _S154 = _S152 + camU_0 * float3(((1.0f + _S153) * tanHalf_2 + 0.5f * sy_0))  - camF_0;

#line 942
    uint s_4 = 0U;

#line 942
    float occSum_0 = 0.0f;



    for(;;)
    {

#line 946
        if(s_4 < 4U)
        {
        }
        else
        {

#line 946
            break;
        }
        float phi_1 = (float(s_4) + _S138) * 0.78539818525314331f;
        float2 _S155 = float2(cos(phi_1), sin(phi_1));

#line 949
        float maxOccPos_0 = 0.0f;

#line 949
        float maxOccNeg_0 = 0.0f;

#line 949
        uint k_2 = 0U;



        for(;;)
        {

#line 953
            if(k_2 < 3U)
            {
            }
            else
            {

#line 953
                break;
            }


            float2 _S156 = float2(tid_0);

#line 957
            float2 _S157 = _S155 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S139, 1.0f)) ;

#line 957
            int2 _S158 = int2(round(_S156 + _S157));
            int _S159 = _S158.x;

#line 958
            if(_S159 >= int(0))
            {

#line 958
                _S135 = _S159 < int(w_4);

#line 958
            }
            else
            {

#line 958
                _S135 = false;

#line 958
            }

#line 958
            bool _S160;

#line 958
            if(_S135)
            {

#line 958
                _S160 = (_S158.y) >= int(0);

#line 958
            }
            else
            {

#line 958
                _S160 = false;

#line 958
            }

#line 958
            bool _S161;

#line 958
            if(_S160)
            {

#line 958
                _S161 = (_S158.y) < int(h_4);

#line 958
            }
            else
            {

#line 958
                _S161 = false;

#line 958
            }

#line 958
            bool _S162;

#line 958
            float maxOccPos_1;

#line 958
            if(_S161)
            {
                int3 _S163 = int3(_S158, int(0));

#line 960
                float qZ_0 = ((kernelContext_17->curGuide_0).read(vec<uint,2>(((_S163)).xy), uint(((_S163)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {

                    float3 d_4 = camOrg_5 + float3(qZ_0)  * (_S154 + float3(float(_S159))  * _S149 + float3(float(_S158.y))  * _S150) - p_2;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S137);
                    if(falloff_0 > 0.0f)
                    {

#line 967
                        _S162 = d2_0 > 9.99999993922529029e-09f;

#line 967
                    }
                    else
                    {

#line 967
                        _S162 = false;

#line 967
                    }

#line 967
                    if(_S162)
                    {

#line 967
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 967
                    }
                    else
                    {

#line 967
                        maxOccPos_1 = maxOccPos_0;

#line 967
                    }

#line 961
                }
                else
                {

#line 961
                    maxOccPos_1 = maxOccPos_0;

#line 961
                }

#line 958
            }
            else
            {

#line 958
                maxOccPos_1 = maxOccPos_0;

#line 958
            }

#line 975
            int2 _S164 = int2(round(_S156 - _S157));
            int _S165 = _S164.x;

#line 976
            if(_S165 >= int(0))
            {

#line 976
                _S162 = _S165 < int(w_4);

#line 976
            }
            else
            {

#line 976
                _S162 = false;

#line 976
            }

#line 976
            bool _S166;

#line 976
            if(_S162)
            {

#line 976
                _S166 = (_S164.y) >= int(0);

#line 976
            }
            else
            {

#line 976
                _S166 = false;

#line 976
            }

#line 976
            bool _S167;

#line 976
            if(_S166)
            {

#line 976
                _S167 = (_S164.y) < int(h_4);

#line 976
            }
            else
            {

#line 976
                _S167 = false;

#line 976
            }

#line 976
            float maxOccNeg_1;

#line 976
            if(_S167)
            {
                int3 _S168 = int3(_S164, int(0));

#line 978
                float qZ_1 = ((kernelContext_17->curGuide_0).read(vec<uint,2>(((_S168)).xy), uint(((_S168)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {

                    float3 d_5 = camOrg_5 + float3(qZ_1)  * (_S154 + float3(float(_S165))  * _S149 + float3(float(_S164.y))  * _S150) - p_2;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S137);

#line 984
                    bool _S169;
                    if(falloff_1 > 0.0f)
                    {

#line 985
                        _S169 = d2_1 > 9.99999993922529029e-09f;

#line 985
                    }
                    else
                    {

#line 985
                        _S169 = false;

#line 985
                    }

#line 985
                    if(_S169)
                    {

#line 985
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 985
                    }
                    else
                    {

#line 985
                        maxOccNeg_1 = maxOccNeg_0;

#line 985
                    }

#line 979
                }
                else
                {

#line 979
                    maxOccNeg_1 = maxOccNeg_0;

#line 979
                }

#line 976
            }
            else
            {

#line 976
                maxOccNeg_1 = maxOccNeg_0;

#line 976
            }

#line 953
            uint _S170 = k_2 + 1U;

#line 953
            maxOccPos_0 = maxOccPos_1;

#line 953
            maxOccNeg_0 = maxOccNeg_1;

#line 953
            k_2 = _S170;

#line 953
        }

#line 993
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 946
        s_4 = s_4 + 1U;

#line 946
        occSum_0 = occSum_1;

#line 946
    }

#line 997
    return pow(saturate(1.0f - occSum_0 * 0.18999999761581421f), aoStrength_0);
}


#line 895
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S171 = float3(ao_0) ;

#line 900
    return max(_S171, ((_S171 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S171 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S171);
}


#line 180
float3 sampleGgxHalf_0(float3 n_10, float alpha_0, float u1_2, float u2_2)
{
    thread float3 t_5;

#line 182
    thread float3 b_5;
    basis_0(n_10, &t_5, &b_5);

    float cosTheta_0 = sqrt(max((1.0f - u1_2) / max(1.0f + (alpha_0 * alpha_0 - 1.0f) * u1_2, 9.9999997473787516e-06f), 0.0f));
    float sinTheta_0 = sqrt(max(1.0f - cosTheta_0 * cosTheta_0, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_2;
    return normalize(t_5 * float3((sinTheta_0 * cos(phi_2)))  + b_5 * float3((sinTheta_0 * sin(phi_2)))  + n_10 * float3(cosTheta_0) );
}

float3 sampleGgxReflection_0(float3 wo_0, float3 n_11, float alpha_1, float u1_3, float u2_3)
{

    return normalize(reflect(- wo_0, sampleGgxHalf_0(n_11, alpha_1, u1_3, u2_3)));
}


#line 208
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 683
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_6, float baseCell_6, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_18)
{

#line 690
    bool cacheHit_0;

    if(kernelContext_18->params_0[7U] > 0U)
    {

#line 692
        cacheHit_0 = kernelContext_18->params_0[8U] > 0U;

#line 692
    }
    else
    {

#line 692
        cacheHit_0 = false;

#line 692
    }

#line 692
    float _S172 = pf_0(14U, kernelContext_18);

#line 692
    float _S173 = pf_0(15U, kernelContext_18);

#line 692
    float _S174 = pf_0(16U, kernelContext_18);
    float3 _S175 = float3(_S172, _S173, _S174);

    bool _S176 = kernelContext_18->params_0[9U] != 0U;

#line 695
    float3 hitP_4 = curDir_0;

#line 695
    uint bounce_0 = 0U;

#line 695
    float3 bgInc_0 = curOrg_0;

#line 695
    float3 _S177 = thr_0;
    for(;;)
    {

#line 696
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 696
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = bgInc_0;
        (&ray_2)->Direction_0 = hitP_4;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 705
            bool _S178 = ((&q_2)->next());

#line 705
            if(_S178)
            {
            }
            else
            {

#line 705
                break;
            }

#line 705
        }

        uint _S179 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 707
        if(_S179 != 1U)
        {

#line 708
            if(cacheHit_0)
            {

#line 708
                float3 _S180 = envRadiance_0(hitP_4, kernelContext_18);

#line 708
                hitP_4 = _S180;

#line 708
            }
            else
            {

#line 708
                hitP_4 = _S175;

#line 708
            }

#line 708
            return _S177 * hitP_4;
        }
        uint instIdx_5 = ((&q_2)->get_committed_instance_id());
        uint prim_3 = ((&q_2)->get_committed_primitive_id());
        float2 bary_3 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 712
        bool _S181;
        if(_S176)
        {

#line 713
            float _S182 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_18);


            if(_S182 < 0.05000000074505806f)
            {

#line 716
                _S181 = true;

#line 716
            }
            else
            {

#line 716
                if(_S182 < 0.99000000953674316f)
                {

#line 716
                    _S181 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S182;

#line 716
                }
                else
                {

#line 716
                    _S181 = false;

#line 716
                }

#line 716
            }

#line 716
            if(_S181)
            {
                float _S183 = ((&q_2)->get_committed_distance());

#line 718
                bgInc_0 = bgInc_0 + hitP_4 * float3((_S183 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 696
                continue;
            }

#line 713
        }

#line 722
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_18->instances_0[inst_3];
        uint tri_2 = kernelContext_18->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_18->instances_0[inst_3 + 2U] * 32U;

        uint i0_1 = kernelContext_18->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_18->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_18->indices_0[tri_2 + 2U] + vo_2;

#line 729
        InstXform_0 _S184 = loadInstXform_0(inst_3 + 4U, kernelContext_18);

#line 729
        float3 _S185 = vertexPos_0(i0_1, kernelContext_18);

#line 729
        thread InstXform_0 _S186 = _S184;

#line 729
        float3 _S187 = xformPoint_0(&_S186, _S185);

#line 729
        float3 _S188 = vertexPos_0(i1_1, kernelContext_18);

#line 729
        thread InstXform_0 _S189 = _S184;

#line 729
        float3 _S190 = xformPoint_0(&_S189, _S188);

#line 729
        float3 _S191 = vertexPos_0(i2_1, kernelContext_18);

#line 729
        thread InstXform_0 _S192 = _S184;

#line 729
        float3 _S193 = xformPoint_0(&_S192, _S191);

#line 734
        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 736
        float3 _S194 = float3(b0_1) ;

#line 736
        float3 _S195 = float3(b1_2) ;

#line 736
        float3 _S196 = float3(b2_2) ;
        float3 hitP_5 = _S194 * _S187 + _S195 * _S190 + _S196 * _S193;

        float3 ng_2 = normalize(cross(_S190 - _S187, _S193 - _S187));
        bool outside_1 = (dot(ng_2, hitP_4)) <= 0.0f;

#line 740
        float3 ngFace_0;
        if(outside_1)
        {

#line 741
            ngFace_0 = ng_2;

#line 741
        }
        else
        {

#line 741
            ngFace_0 = - ng_2;

#line 741
        }

#line 741
        float3 _S197 = vertexNormal_0(i0_1, kernelContext_18);

#line 741
        float3 _S198 = vertexNormal_0(i1_1, kernelContext_18);

#line 741
        float3 _S199 = vertexNormal_0(i2_1, kernelContext_18);

#line 746
        float3 nsObj_1 = _S194 * _S197 + _S195 * _S198 + _S196 * _S199;
        float3 _S200 = float3(0.0f) ;


        bool hasSmooth_0 = (dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f;

#line 750
        float3 ns_2;

#line 750
        float3 wn0_0;

#line 750
        float3 wn1_0;

#line 750
        float3 wn2_0;
        if(hasSmooth_0)
        {

#line 751
            thread InstXform_0 _S201 = _S184;

#line 751
            NormalXform_0 _S202 = makeNormalXform_0(&_S201);

#line 751
            thread NormalXform_0 _S203 = _S202;

#line 751
            float3 _S204 = xformNormal_0(&_S203, _S197);

#line 751
            thread NormalXform_0 _S205 = _S202;

#line 751
            float3 _S206 = xformNormal_0(&_S205, _S198);

#line 751
            thread NormalXform_0 _S207 = _S202;

#line 751
            float3 _S208 = xformNormal_0(&_S207, _S199);

#line 757
            float3 ns_3 = normalize(_S194 * _S204 + _S195 * _S206 + _S196 * _S208);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 758
                ns_2 = - ns_3;

#line 758
            }
            else
            {

#line 758
                ns_2 = ns_3;

#line 758
            }

#line 758
            wn0_0 = _S204;

#line 758
            wn1_0 = _S206;

#line 758
            wn2_0 = _S208;

#line 751
        }
        else
        {

#line 751
            ns_2 = ng_2;

#line 751
            wn0_0 = _S200;

#line 751
            wn1_0 = _S200;

#line 751
            wn2_0 = _S200;

#line 751
        }

#line 751
        float3 nFace_0;

#line 761
        if(outside_1)
        {

#line 761
            nFace_0 = ns_2;

#line 761
        }
        else
        {

#line 761
            nFace_0 = - ns_2;

#line 761
        }

        float3 hitAlb_4 = float3(kernelContext_18->materials_0[mi_2], kernelContext_18->materials_0[mi_2 + 1U], kernelContext_18->materials_0[mi_2 + 2U]);
        uint texBase_1 = uint(kernelContext_18->materials_0[mi_2 + 10U]);

#line 764
        float3 hitAlb_5;
        if(texBase_1 > 0U)
        {
            uint _S209 = 2U * i0_1;
            uint _S210 = 2U * i1_1;
            uint _S211 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_18->uvs_0[_S209], kernelContext_18->uvs_0[_S209 + 1U]) + float2(b1_2)  * float2(kernelContext_18->uvs_0[_S210], kernelContext_18->uvs_0[_S210 + 1U]) + float2(b2_2)  * float2(kernelContext_18->uvs_0[_S211], kernelContext_18->uvs_0[_S211 + 1U]);

#line 770
            hitAlb_5 = hitAlb_4 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 765
        }
        else
        {

#line 765
            hitAlb_5 = hitAlb_4;

#line 765
        }

#line 775
        float3 hitEm_5 = float3(kernelContext_18->materials_0[mi_2 + 3U], kernelContext_18->materials_0[mi_2 + 4U], kernelContext_18->materials_0[mi_2 + 5U]);

#line 775
        float3 hitAlb_6;

#line 775
        float3 hitEm_6;
        if(kernelContext_18->params_0[58U] != 0U)
        {
            uint po_3 = kernelContext_18->lights_0[kernelContext_18->params_0[58U] - 1U + instIdx_5];
            if(po_3 != 0U)
            {

                float3 hitEm_7 = hitEm_5 + float3((as_type<float>((kernelContext_18->lights_0[po_3 + 4U]))), (as_type<float>((kernelContext_18->lights_0[po_3 + 5U]))), (as_type<float>((kernelContext_18->lights_0[po_3 + 6U]))));

#line 782
                hitAlb_6 = hitAlb_5 * float3((as_type<float>((kernelContext_18->lights_0[po_3]))), (as_type<float>((kernelContext_18->lights_0[po_3 + 1U]))), (as_type<float>((kernelContext_18->lights_0[po_3 + 2U]))));

#line 782
                hitEm_6 = hitEm_7;

#line 779
            }
            else
            {

#line 779
                hitAlb_6 = hitAlb_5;

#line 779
                hitEm_6 = hitEm_5;

#line 779
            }

#line 776
        }
        else
        {

#line 776
            hitAlb_6 = hitAlb_5;

#line 776
            hitEm_6 = hitEm_5;

#line 776
        }

#line 785
        float hitMetal_2 = kernelContext_18->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_18->materials_0[mi_2 + 7U];
        float hitTrans_0 = kernelContext_18->materials_0[mi_2 + 8U];
        float _S212 = max(kernelContext_18->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 792
            _S181 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_2));

#line 792
        }
        else
        {

#line 792
            _S181 = false;

#line 792
        }

#line 792
        bool _S213;

#line 792
        float3 hHit_0;

#line 792
        float3 hHit_1;

#line 792
        if(_S181)
        {

#line 792
            float eta_1;

            if(outside_1)
            {

#line 794
                eta_1 = _S212;

#line 794
            }
            else
            {

#line 794
                eta_1 = 1.0f / _S212;

#line 794
            }
            float3 woHit_0 = - hitP_4;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 797
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 797
            }
            else
            {

#line 797
                hHit_0 = nFace_0;

#line 797
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 799
                hHit_1 = nFace_0;

#line 799
            }
            else
            {

#line 799
                hHit_1 = hHit_0;

#line 799
            }

            float _S214 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S214, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S215 = rHit_0 * rHit_0;

#line 804
            float kHit_0 = 1.0f - _S215 * (1.0f - _S214 * _S214);

            if(kHit_0 <= 0.0f)
            {

#line 806
                _S213 = true;

#line 806
            }
            else
            {

#line 806
                _S213 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 806
            }

#line 806
            float3 refl_0;

#line 806
            float3 _S216;

#line 806
            float3 _S217;

#line 806
            if(_S213)
            {
                float3 refl_1 = normalize(reflect(hitP_4, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 809
                    refl_0 = normalize(reflect(hitP_4, ngFace_0));

#line 809
                }
                else
                {

#line 809
                    refl_0 = refl_1;

#line 809
                }

#line 809
                _S216 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 809
                _S217 = _S177;

#line 806
            }
            else
            {

#line 816
                float3 _S218 = - woHit_0 * float3(rHit_0) ;

#line 816
                float3 refr_0 = normalize(_S218 + float3((rHit_0 * _S214 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S219 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S215 * (1.0f - _S219 * _S219);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S220 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 824
                        hitP_4 = normalize(reflect(hitP_4, ngFace_0));

#line 824
                        bgInc_0 = _S220;
                        bounce_0 = bounce_0 + 1U;

#line 696
                        continue;
                    }

#line 696
                    refl_0 = normalize(_S218 + float3((rHit_0 * _S219 - sqrt(kG_0)))  * ngFace_0);

#line 817
                }
                else
                {

#line 817
                    refl_0 = refr_0;

#line 817
                }

#line 831
                float3 _S221 = _S177 * (hitAlb_6 * float3(_S215) );

#line 831
                _S216 = hitP_5 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 831
                _S217 = _S221;

#line 806
            }

#line 806
            hitP_4 = refl_0;

#line 806
            bgInc_0 = _S216;

#line 806
            _S177 = _S217;

#line 833
            bounce_0 = bounce_0 + 1U;

#line 696
            continue;
        }

#line 837
        if(hitMetal_2 > 0.69999998807907104f)
        {

#line 837
            _S213 = hitRough_0 < 0.34999999403953552f;

#line 837
        }
        else
        {

#line 837
            _S213 = false;

#line 837
        }

#line 837
        bool _S222;

#line 837
        if(_S213)
        {

#line 837
            _S222 = bounce_0 < 7U;

#line 837
        }
        else
        {

#line 837
            _S222 = false;

#line 837
        }

#line 837
        if(_S222)
        {
            float3 woHit_1 = - hitP_4;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 841
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 841
            }
            else
            {

#line 841
                hHit_0 = nFace_0;

#line 841
            }

            float3 refl_2 = normalize(reflect(hitP_4, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 844
                hHit_1 = normalize(reflect(hitP_4, ngFace_0));

#line 844
            }
            else
            {

#line 844
                hHit_1 = refl_2;

#line 844
            }

            float3 _S223 = _S177 * schlick_0(hitAlb_6, max(dot(woHit_1, hHit_0), 0.0f));

            float3 _S224 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 848
            hitP_4 = hHit_1;

#line 848
            bgInc_0 = _S224;

#line 848
            _S177 = _S223;
            bounce_0 = bounce_0 + 1U;

#line 696
            continue;
        }

#line 854
        if(hasSmooth_0)
        {

#line 854
            hitP_4 = shadingPointOffset_0(hitP_5, _S187, _S190, _S193, wn0_0, wn1_0, wn2_0, b1_2, b2_2, ngFace_0);

#line 854
        }
        else
        {

#line 854
            hitP_4 = hitP_5;

#line 854
        }



        thread float3 cachedIndirect_2 = _S200;
        if(useHashCache_2)
        {

#line 859
            bool _S225 = hashQuery_0(hitP_4, nFace_0, camOrg_6, baseCell_6, &cachedIndirect_2, kernelContext_18);

#line 859
            cacheHit_0 = _S225;

#line 859
        }
        else
        {

#line 859
            cacheHit_0 = false;

#line 859
        }
        bool _S226 = !cacheHit_0;

#line 860
        if(_S226)
        {

#line 860
            cacheHit_0 = true;

#line 860
        }
        else
        {

#line 860
            if(useHashCache_2)
            {

#line 860
                cacheHit_0 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 860
            }
            else
            {

#line 860
                cacheHit_0 = false;

#line 860
            }

#line 860
        }

#line 860
        if(cacheHit_0)
        {

#line 860
            float3 _S227 = traceRtBounce_0(hitP_4 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_6, baseCell_6, useHashCache_2, false, bSeed_0 + 89U, kernelContext_18);

#line 860
            float _S228 = pf_0(54U, kernelContext_18);

#line 866
            if(_S228 > 0.0f)
            {
                float l_2 = lum_0(_S227);
                if(l_2 > _S228)
                {

#line 869
                    bgInc_0 = _S227 * float3((_S228 / l_2)) ;

#line 869
                }
                else
                {

#line 869
                    bgInc_0 = _S227;

#line 869
                }

#line 866
            }
            else
            {

#line 866
                bgInc_0 = _S227;

#line 866
            }

#line 872
            float3 _S229 = max(bgInc_0, _S200);
            if(useHashCache_2)
            {

#line 873
                hashDeposit_0(hitP_4, nFace_0, camOrg_6, baseCell_6, _S229, kernelContext_18);

#line 873
            }

            if(_S226)
            {

#line 876
                cachedIndirect_2 = _S229;

#line 875
            }

#line 860
        }

#line 860
        float3 _S230 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_4, ngFace_0, nFace_0, hitAlb_6, hitEm_6, hitMetal_2, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_18);

#line 878
        return _S177 * _S230;
    }



    return float3(0.0f) ;
}


#line 1002
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 1002
    thread KernelContext_0 kernelContext_19;

#line 1002
    (&kernelContext_19)->params_0 = params_1;

#line 1002
    (&kernelContext_19)->curIds_0 = curIds_1;

#line 1002
    (&kernelContext_19)->curGuide_0 = curGuide_1;

#line 1002
    (&kernelContext_19)->albedoDepth_0 = albedoDepth_1;

#line 1002
    (&kernelContext_19)->materials_0 = materials_1;

#line 1002
    (&kernelContext_19)->texIndirectOut_0 = texIndirectOut_1;

#line 1002
    (&kernelContext_19)->prevDirect_0 = prevDirect_1;

#line 1002
    (&kernelContext_19)->prevIndirect_0 = prevIndirect_1;

#line 1002
    (&kernelContext_19)->prevSpec_0 = prevSpec_1;

#line 1002
    (&kernelContext_19)->prevEmissive_0 = prevEmissive_1;

#line 1002
    (&kernelContext_19)->scene_0 = scene_1;

#line 1002
    (&kernelContext_19)->instances_0 = instances_1;

#line 1002
    (&kernelContext_19)->indices_0 = indices_1;

#line 1002
    (&kernelContext_19)->uvs_0 = uvs_1;

#line 1002
    (&kernelContext_19)->texHeap_0 = texHeap_1;

#line 1002
    (&kernelContext_19)->lights_0 = lights_1;

#line 1002
    (&kernelContext_19)->envPixels_0 = envPixels_1;

#line 1002
    (&kernelContext_19)->positions_0 = positions_1;

#line 1002
    (&kernelContext_19)->vnormals_0 = vnormals_1;

#line 1002
    (&kernelContext_19)->hashKeys_0 = hashKeys_1;

#line 1002
    (&kernelContext_19)->hashRadiance_0 = hashRadiance_1;

#line 1002
    (&kernelContext_19)->emitCdf_0 = emitCdf_1;

#line 1002
    (&kernelContext_19)->emitters_0 = emitters_1;

#line 1002
    (&kernelContext_19)->hashAccum_0 = hashAccum_1;

#line 1002
    (&kernelContext_19)->texSpecOut_0 = texSpecOut_1;

#line 1002
    (&kernelContext_19)->beautyOut_0 = beautyOut_1;

#line 1002
    (&kernelContext_19)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S231 = tid_1.x;

#line 1006
    bool useSS_0;

#line 1006
    if(_S231 >= w_5)
    {

#line 1006
        useSS_0 = true;

#line 1006
    }
    else
    {

#line 1006
        useSS_0 = (tid_1.y) >= h_5;

#line 1006
    }

#line 1006
    if(useSS_0)
    {

#line 1007
        return;
    }
    uint2 _S232 = tid_1.xy;

#line 1009
    int2 _S233 = int2(_S232);
    int3 _S234 = int3(_S233, int(0));

#line 1010
    uint2 hid_0 = (((&kernelContext_19)->curIds_0).read(vec<uint,2>(((_S234)).xy), uint(((_S234)).z)).xy);
    uint _S235 = hid_0.x;

#line 1011
    if(_S235 == 0U)
    {

#line 1012
        return;
    }
    uint _S236 = tid_1.y;

#line 1014
    uint pixel_0 = _S236 * w_5 + _S231;
    float4 guide_0 = (((&kernelContext_19)->curGuide_0).read(vec<uint,2>(((_S234)).xy), uint(((_S234)).z)));


    uint _S237 = 4U * pixel_0;

#line 1018
    float depth_1 = (&kernelContext_19)->albedoDepth_0[_S237 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 1020
        return;
    }
    uint _S238 = max((&kernelContext_19)->params_0[48U], 1U);
    uint _S239 = max((&kernelContext_19)->params_0[49U], 1U);

#line 1023
    float _S240 = pf_0(2U, &kernelContext_19);

    float aspect_4 = float(_S238) / float(_S239);

#line 1025
    float _S241 = pf_0(50U, &kernelContext_19);

#line 1025
    float _S242 = pf_0(51U, &kernelContext_19);

    if(_S238 == w_5)
    {

#line 1027
        useSS_0 = _S239 == h_5;

#line 1027
    }
    else
    {

#line 1027
        useSS_0 = false;

#line 1027
    }

#line 1027
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 1028
        vbufCoord_0 = _S232;

#line 1028
    }
    else
    {

#line 1030
        uint _S243 = (_S231 * 2U + 1U) * _S238 / (2U * w_5);

#line 1030
        uint _S244 = min(_S243, _S238 - 1U);
        uint _S245 = (_S236 * 2U + 1U) * _S239 / (2U * h_5);

#line 1031
        vbufCoord_0 = uint2(_S244, min(_S245, _S239 - 1U));

#line 1028
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S241, float(vbufCoord_0.y) + 0.5f - _S242);

#line 1032
    float _S246 = pf_0(24U, &kernelContext_19);

#line 1032
    float _S247 = pf_0(28U, &kernelContext_19);

#line 1032
    float _S248 = pf_0(32U, &kernelContext_19);
    float3 camOrg_7 = float3(_S246, _S247, _S248);
    thread float3 camDir_1;

#line 1034
    float3 _S249 = pixelRayDir_0(pxRay_0, _S238, _S239, _S240, aspect_4, &camDir_1, &kernelContext_19);


    float3 p_3 = camOrg_7 + _S249 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S249;
    float3 n_12 = normalize(guide_0.xyz);

#line 1039
    float3 n_13;
    if((dot(wo_1, n_12)) < 0.0f)
    {

#line 1040
        n_13 = - n_12;

#line 1040
    }
    else
    {

#line 1040
        n_13 = n_12;

#line 1040
    }


    float3 albedo_1 = float3((&kernelContext_19)->albedoDepth_0[_S237], (&kernelContext_19)->albedoDepth_0[_S237 + 1U], (&kernelContext_19)->albedoDepth_0[_S237 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 32U;
    float metallic_0 = (&kernelContext_19)->materials_0[mi_3 + 6U];
    float rough_0 = (&kernelContext_19)->materials_0[mi_3 + 7U];
    float transmission_0 = (&kernelContext_19)->materials_0[mi_3 + 8U];
    float _S250 = max((&kernelContext_19)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_19)->materials_0[mi_3 + 15U];
    float volDensity_0 = (&kernelContext_19)->materials_0[mi_3 + 31U];
    float4 _S251 = (((&kernelContext_19)->texIndirectOut_0).read(vec<uint,2>(((_S233)).xy)));
    float giW_0 = _S251.w;

    uint giFlags_0 = (&kernelContext_19)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 1056
        useSS_0 = (&kernelContext_19)->params_0[55U] != 0U;

#line 1056
    }
    else
    {

#line 1056
        useSS_0 = false;

#line 1056
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 1059
    float _S252 = pf_0(53U, &kernelContext_19);
    float _S253 = max(_S252, 0.019999999552965164f);

#line 1060
    float _S254 = pf_0(54U, &kernelContext_19);

#line 1060
    float _S255 = pf_0(56U, &kernelContext_19);

    float _S256 = max(_S255, 0.05000000074505806f);

#line 1062
    float _S257 = pf_0(57U, &kernelContext_19);
    float aoStrength_1 = clamp(_S257, 0.0f, 2.0f);

    uint seed_6 = ((pixel_0 * 747796405U) ^ ((&kernelContext_19)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_3 + n_13 * float3(max(_S253 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S258 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S258, _S250);
    float _S259 = 1.0f - metallic_0;

#line 1070
    float kD_0 = _S259 * (1.0f - transmission_0) * (1.0f - fSel_0);



    float3 _S260 = float3(0.0f) ;
    bool _S261 = kD_0 > 0.0010000000474974513f;

#line 1075
    bool ssrHit_0;

#line 1075
    if(_S261)
    {

#line 1075
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1075
    }
    else
    {

#line 1075
        ssrHit_0 = false;

#line 1075
    }

#line 1075
    if(ssrHit_0)
    {

#line 1075
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1075
    }
    else
    {

#line 1075
        ssrHit_0 = false;

#line 1075
    }

#line 1075
    float3 indirectDiffuse_0;

#line 1075
    if(ssrHit_0)
    {


        float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_6 + 1U), hash01_0(seed_6 + 7U), n_13);

        thread float3 incomingDiff_0 = _S260;

        if(useSS_0)
        {

#line 1083
            bool _S262 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S240, _S253, false, hash01_0(seed_6 + 3U), &incomingDiff_0, &kernelContext_19);

#line 1083
            ssrHit_0 = _S262;

#line 1083
        }
        else
        {

#line 1083
            ssrHit_0 = false;

#line 1083
        }

#line 1088
        if(!ssrHit_0)
        {

#line 1088
            float3 _S263 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_7, _S253, useCache_0, false, seed_6 + 17U, &kernelContext_19);

            incomingDiff_0 = _S263;

#line 1088
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S260), _S254);



        if(useCache_0)
        {

#line 1096
            hashDeposit_0(p_3, n_13, camOrg_7, _S253, incomingDiff_0, &kernelContext_19);

#line 1096
        }

#line 1096
        indirectDiffuse_0 = float3(kD_0)  * albedo_1 * incomingDiff_0;

#line 1075
    }
    else
    {

#line 1075
        indirectDiffuse_0 = _S260;

#line 1075
    }

#line 1101
    float sssMat_0 = (&kernelContext_19)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1103
        ssrHit_0 = _S261;

#line 1103
    }
    else
    {

#line 1103
        ssrHit_0 = false;

#line 1103
    }

#line 1103
    if(ssrHit_0)
    {

#line 1103
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1103
    }
    else
    {

#line 1103
        ssrHit_0 = false;

#line 1103
    }

#line 1103
    if(ssrHit_0)
    {

#line 1103
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1103
    }
    else
    {

#line 1103
        ssrHit_0 = false;

#line 1103
    }

#line 1103
    float3 hT_0;

#line 1103
    float3 addedSpec_0;

#line 1103
    float3 indirectDiffuse_1;

#line 1103
    float gtao_0;

#line 1103
    if(ssrHit_0)
    {

        float3 _S264 = float3(0.0010000000474974513f) ;

#line 1106
        float3 aSss_0 = clamp(albedo_1, _S264, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_19)->materials_0[mi_3 + 25U], (&kernelContext_19)->materials_0[mi_3 + 26U], (&kernelContext_19)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S265 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S265 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S235 - 1U;

#line 1112
            uint _S266 = recvMask_0(targetInst_0, &kernelContext_19);

            uint _S267 = (&kernelContext_19)->params_0[5U];

#line 1114
            uint li_1 = 0U;
            for(;;)
            {

#line 1115
                if(li_1 < _S267)
                {
                }
                else
                {

#line 1115
                    break;
                }
                uint o_5 = li_1 * 16U;
                uint kind_1 = (&kernelContext_19)->lights_0[o_5];
                if(kind_1 == 3U)
                {

#line 1119
                    ssrHit_0 = true;

#line 1119
                }
                else
                {

#line 1119
                    ssrHit_0 = ((&kernelContext_19)->lights_0[o_5 + 14U] & _S266) == 0U;

#line 1119
                }

#line 1119
                if(ssrHit_0)
                {

#line 1119
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1120
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1115
                    continue;
                }

#line 1121
                float3 col_1 = float3((as_type<float>(((&kernelContext_19)->lights_0[o_5 + 1U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 2U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 3U])))) * float3((as_type<float>(((&kernelContext_19)->lights_0[o_5 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_19)->lights_0[o_5 + 5U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 6U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1126
                    hT_0 = - normalize(vec_1);

#line 1126
                    gtao_0 = 1.00000001504746622e+30f;

#line 1126
                    addedSpec_0 = col_1;

#line 1126
                }
                else
                {

#line 1134
                    float3 toL_2 = vec_1 - p_3;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_19)->lights_0[o_5 + 8U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 9U]))), (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 11U]))) + (as_type<float>(((&kernelContext_19)->lights_0[o_5 + 12U]))));

#line 1142
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1139
                    }
                    else
                    {

#line 1139
                        hT_0 = liRad_2;

#line 1139
                    }

#line 1125
                    float3 _S268 = hT_0;

#line 1125
                    hT_0 = wi_3;

#line 1125
                    gtao_0 = dist_3;

#line 1125
                    addedSpec_0 = _S268;
                }

#line 1146
                if((dot(n_13, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_0;
                    (&sr_0)->Origin_0 = p_3 - n_13 * float3(0.0040000001899898052f) ;
                    (&sr_0)->Direction_0 = hT_0;
                    (&sr_0)->TMin_0 = 0.0f;
                    (&sr_0)->TMax_0 = _S265 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_19)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1156
                        bool _S269 = ((&sq_0)->next());

#line 1156
                        if(_S269)
                        {
                        }
                        else
                        {

#line 1156
                            break;
                        }

#line 1156
                    }
                    uint _S270 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1157
                    bool _S271;

#line 1157
                    if(_S270 == 1U)
                    {

#line 1157
                        uint _S272 = ((&sq_0)->get_committed_instance_id());

#line 1157
                        _S271 = _S272 == targetInst_0;

#line 1157
                    }
                    else
                    {

#line 1157
                        _S271 = false;

#line 1157
                    }

#line 1157
                    if(_S271)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S273 = (&kernelContext_19)->instances_0[ei_0 + 1U];

#line 1163
                            uint _S274 = ((&sq_0)->get_committed_primitive_id());

#line 1163
                            uint etri_0 = _S273 + 3U * _S274;
                            uint evo_0 = (&kernelContext_19)->instances_0[ei_0];

#line 1164
                            InstXform_0 _S275 = loadInstXform_0(ei_0 + 4U, &kernelContext_19);

#line 1164
                            float3 _S276 = vertexPos_0((&kernelContext_19)->indices_0[etri_0] + evo_0, &kernelContext_19);

#line 1164
                            thread InstXform_0 _S277 = _S275;

#line 1164
                            float3 _S278 = xformPoint_0(&_S277, _S276);

#line 1164
                            float3 _S279 = vertexPos_0((&kernelContext_19)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_19);

#line 1164
                            thread InstXform_0 _S280 = _S275;

#line 1164
                            float3 _S281 = xformPoint_0(&_S280, _S279);

#line 1164
                            float3 _S282 = vertexPos_0((&kernelContext_19)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_19);

#line 1164
                            thread InstXform_0 _S283 = _S275;

#line 1164
                            float3 _S284 = xformPoint_0(&_S283, _S282);

#line 1169
                            float3 nExit_0 = normalize(cross(_S281 - _S278, _S284 - _S278));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1170
                                float _S285 = shadowTransmittanceGi_0((&sr_0)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_19);



                                if(_S285 > 0.0f)
                                {

#line 1174
                                    indirectDiffuse_1 = indirectDiffuse_0 + float3(kD_0)  * albedo_1 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S264)) * float3(_S285)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1174
                                }
                                else
                                {

#line 1174
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1174
                                }

#line 1170
                            }
                            else
                            {

#line 1170
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1170
                            }

#line 1160
                        }
                        else
                        {

#line 1160
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1160
                        }

#line 1157
                    }
                    else
                    {

#line 1157
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1157
                    }

#line 1146
                }
                else
                {

#line 1146
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1146
                }

#line 1115
                li_1 = li_1 + 1U;

#line 1115
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1115
            }

#line 1115
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1110
        }
        else
        {

#line 1110
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1110
        }

#line 1103
    }
    else
    {

#line 1103
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1103
    }

#line 1187
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1188
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1188
    }
    else
    {

#line 1188
        ssrHit_0 = false;

#line 1188
    }

#line 1188
    if(ssrHit_0)
    {

#line 1188
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1188
    }
    else
    {

#line 1188
        ssrHit_0 = false;

#line 1188
    }

#line 1188
    if(ssrHit_0)
    {

#line 1188
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1188
    }
    else
    {

#line 1188
        ssrHit_0 = false;

#line 1188
    }
    if(ssrHit_0)
    {

#line 1189
        float _S286 = evalGtao_0(_S232, p_3, n_13, depth_1, w_5, h_5, aspect_4, _S240, camOrg_7, _S256, effAoStrength_0, seed_6, &kernelContext_19);

#line 1189
        gtao_0 = _S286;

#line 1189
    }
    else
    {

#line 1189
        gtao_0 = 1.0f;

#line 1189
    }

    bool _S287 = gtao_0 < 0.99900001287460327f;

#line 1191
    if(_S287)
    {

#line 1191
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1191
    }

#line 1191
    float3 _S288 = float3(giW_0) ;



    float3 finalInd_0 = _S251.xyz + _S288 * indirectDiffuse_1;
    (&kernelContext_19)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S232);



    float coatRough_0 = (&kernelContext_19)->materials_0[mi_3 + 16U];

#line 1200
    float effRough_0;
    if(coat_0 > 0.34999999403953552f)
    {

#line 1201
        effRough_0 = min(rough_0, coatRough_0);

#line 1201
    }
    else
    {

#line 1201
        effRough_0 = rough_0;

#line 1201
    }
    float _S289 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
    if(useSpec_0)
    {

#line 1203
        if(rough_0 < 0.44999998807907104f)
        {

#line 1203
            ssrHit_0 = true;

#line 1203
        }
        else
        {

#line 1203
            ssrHit_0 = metallic_0 > 0.25f;

#line 1203
        }

#line 1203
        if(ssrHit_0)
        {

#line 1203
            ssrHit_0 = true;

#line 1203
        }
        else
        {

#line 1203
            ssrHit_0 = coat_0 > 0.10000000149011612f;

#line 1203
        }

#line 1203
        if(ssrHit_0)
        {

#line 1203
            ssrHit_0 = true;

#line 1203
        }
        else
        {

#line 1203
            ssrHit_0 = transmission_0 > 0.0099999997764825821f;

#line 1203
        }

#line 1203
    }
    else
    {

#line 1203
        ssrHit_0 = false;

#line 1203
    }

#line 1203
    if(ssrHit_0)
    {

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1206
            hT_0 = normalize(reflect(- wo_1, n_13));

#line 1206
        }
        else
        {

#line 1206
            hT_0 = sampleGgxReflection_0(wo_1, n_13, _S289, hash01_0(seed_6 + 41U), hash01_0(seed_6 + 73U));

#line 1206
        }

        if((dot(hT_0, n_13)) > 0.0f)
        {
            thread float3 specRad_0 = _S260;

            if(useSS_0)
            {

#line 1212
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1212
            }
            else
            {

#line 1212
                useSS_0 = false;

#line 1212
            }

#line 1212
            if(useSS_0)
            {

#line 1212
                bool _S290 = screenSpaceTrace_0(giOrigin_0, hT_0, float(w_5), float(h_5), aspect_4, _S240, _S253, true, hash01_0(seed_6 + 59U), &specRad_0, &kernelContext_19);

#line 1212
                ssrHit_0 = _S290;

#line 1212
            }
            else
            {

#line 1212
                ssrHit_0 = false;

#line 1212
            }

#line 1217
            if(!ssrHit_0)
            {

#line 1217
                float3 _S291 = traceSpecularChain_0(giOrigin_0, hT_0, float3(1.0f) , camOrg_7, _S253, useCache_0, seed_6 + 89U, &kernelContext_19);

                specRad_0 = _S291;

#line 1217
            }

#line 1222
            specRad_0 = clampFirefly_0(max(specRad_0, _S260), _S254);


            float3 F_0 = clamp(mix(float3(fSel_0) , schlick_0(albedo_1, _S258), float3(metallic_0) ) * float3((1.0f - rough_0 * 0.44999998807907104f))  + float3((coat_0 * fresnelDielectric_0(_S258, 1.5f) * (1.0f - coatRough_0 * 0.44999998807907104f))) , _S260, float3(1.0f) );

#line 1225
            float specAo_0;


            if(_S287)
            {

#line 1228
                specAo_0 = mix(1.0f, saturate(pow(_S258 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1228
            }
            else
            {

#line 1228
                specAo_0 = 1.0f;

#line 1228
            }

#line 1228
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1208
        }
        else
        {

#line 1208
            addedSpec_0 = _S260;

#line 1208
        }

#line 1203
    }
    else
    {

#line 1203
        addedSpec_0 = _S260;

#line 1203
    }

#line 1235
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1235
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1235
    }
    else
    {

#line 1235
        useSS_0 = false;

#line 1235
    }

#line 1235
    if(useSS_0)
    {

        if(rough_0 > 0.019999999552965164f)
        {

#line 1238
            hT_0 = sampleGgxHalf_0(n_13, _S289, hash01_0(seed_6 + 101U), hash01_0(seed_6 + 137U));

#line 1238
        }
        else
        {

#line 1238
            hT_0 = n_13;

#line 1238
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1240
            hT_0 = n_13;

#line 1240
        }

        float _S292 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S292, _S250);
        float r_3 = 1.0f / _S250;
        float _S293 = r_3 * r_3;

#line 1245
        float k_3 = 1.0f - _S293 * (1.0f - _S292 * _S292);
        if(k_3 > 0.0f)
        {
            float3 _S294 = - wo_1 * float3(r_3) ;

#line 1248
            float3 wiTrans_0 = normalize(_S294 + float3((r_3 * _S292 - sqrt(k_3)))  * hT_0);

#line 1248
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_13)) >= 0.0f)
            {

#line 1249
                wiTrans_1 = normalize(_S294 + float3((r_3 * _S258 - sqrt(max(1.0f - _S293 * (1.0f - _S258 * _S258), 0.0f))))  * n_13);

#line 1249
            }
            else
            {

#line 1249
                wiTrans_1 = wiTrans_0;

#line 1249
            }

#line 1249
            float3 _S295 = traceSpecularChain_0(p_3 - n_13 * float3(max(_S253 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S259)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S293) , camOrg_7, _S253, useCache_0, seed_6 + 193U, &kernelContext_19);

#line 1249
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S295, _S260), _S254);

#line 1246
        }

#line 1235
    }

#line 1263
    float3 finalSpecAdd_0 = _S288 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S260))
    {
        float4 _S296 = (((&kernelContext_19)->texSpecOut_0).read(vec<uint,2>(((_S233)).xy)));
        (&kernelContext_19)->texSpecOut_0.write(float4(_S296.xyz + finalSpecAdd_0, _S296.w),_S232);

#line 1264
    }

#line 1271
    if((&kernelContext_19)->params_0[47U] == 0U)
    {
        uint _S297 = 3U * pixel_0;

#line 1273
        float device* _S298 = (&kernelContext_19)->beautyOut_0+_S297;

#line 1273
        float _S299 = finalSpecAdd_0.x;

#line 1273
        *_S298 = *_S298 + (giW_0 * indirectDiffuse_1.x + _S299);
        float device* _S300 = (&kernelContext_19)->beautyOut_0+(_S297 + 1U);

#line 1274
        float _S301 = finalSpecAdd_0.y;

#line 1274
        *_S300 = *_S300 + (giW_0 * indirectDiffuse_1.y + _S301);
        float device* _S302 = (&kernelContext_19)->beautyOut_0+(_S297 + 2U);

#line 1275
        float _S303 = finalSpecAdd_0.z;

#line 1275
        *_S302 = *_S302 + (giW_0 * indirectDiffuse_1.z + _S303);
        if((&kernelContext_19)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 3U)) = finalInd_0.x;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 4U)) = finalInd_0.y;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 5U)) = finalInd_0.z;
            float device* _S304 = (&kernelContext_19)->lightingOut_0+(lo_0 + 6U);

#line 1282
            *_S304 = *_S304 + _S299;
            float device* _S305 = (&kernelContext_19)->lightingOut_0+(lo_0 + 7U);

#line 1283
            *_S305 = *_S305 + _S301;
            float device* _S306 = (&kernelContext_19)->lightingOut_0+(lo_0 + 8U);

#line 1284
            *_S306 = *_S306 + _S303;

#line 1276
        }

#line 1271
    }

#line 1287
    return;
}

