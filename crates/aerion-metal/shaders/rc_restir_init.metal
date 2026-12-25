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
            

#line 10 "shaders/include/rc_restir_common.slang"
struct RcDiReservoir_0
{
    uint lightIdx_0;
    float W_0;
    uint M_0;
    float pHat_0;
};


#line 36
void rcStoreReservoir_0(uint device* buf_0, uint pixel_0, const RcDiReservoir_0 thread* r_0)
{
    uint o_0 = pixel_0 * 4U;
    *(buf_0+o_0) = r_0->lightIdx_0;
    *(buf_0+(o_0 + 1U)) = (as_type<uint>((r_0->W_0)));
    *(buf_0+(o_0 + 2U)) = r_0->M_0;
    *(buf_0+(o_0 + 3U)) = (as_type<uint>((r_0->pHat_0)));
    return;
}


#line 25 "shaders/aerion/rc_restir_init.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    float device* albedoDepth_0;
    uint device* tempReservoirsOut_0;
    texture2d<float, access::sample> curGuide_0;
    float device* materials_0;
    texture2d<float, access::sample> texSpec_0;
    uint device* lights_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* rcParams_0;
    float device* curMotion_0;
    texture2d<uint, access::sample> prevIds_0;
    texture2d<float, access::sample> prevGuide_0;
    uint device* prevReservoirs_0;
};


#line 28
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 28
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}

float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 33
    float _S2 = pf_0(17U, kernelContext_1);

#line 33
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 34
    float _S4 = pf_0(18U, kernelContext_1);

#line 34
    float v_0 = (_S3 + _S4) * t_0;

#line 34
    float3 _S5;
    if(isOrtho_0)
    {

#line 35
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 35
    }
    else
    {

#line 35
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 35
    }

#line 35
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 36
        _S5 = float3(u_0, v_0, 0.0f);

#line 36
    }
    else
    {

#line 36
        _S5 = float3(0.0f) ;

#line 36
    }
    thread float3 worldDir_0;

#line 37
    uint r_1 = 0U;
    for(;;)
    {

#line 38
        if(r_1 < 3U)
        {
        }
        else
        {

#line 38
            break;
        }
        uint o_1 = 21U + 4U * r_1;

#line 40
        uint _S6 = r_1;

#line 40
        float _S7 = pf_0(o_1, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 41
        uint _S9 = o_1 + 1U;

#line 41
        float _S10 = pf_0(_S9, kernelContext_1);

#line 41
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 41
        uint _S12 = o_1 + 2U;

#line 41
        float _S13 = pf_0(_S12, kernelContext_1);

#line 41
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 41
        uint _S14 = r_1;

#line 41
        float _S15 = pf_0(o_1, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 42
        float _S17 = pf_0(_S9, kernelContext_1);

#line 42
        float _S18 = _S16 + _S17 * _S5.y;

#line 42
        float _S19 = pf_0(_S12, kernelContext_1);

#line 42
        float _S20 = _S18 + _S19 * _S5.z;

#line 42
        float _S21 = pf_0(o_1 + 3U, kernelContext_1);

#line 42
        (*org_0)[_S14] = _S20 + _S21;

#line 38
        r_1 = r_1 + 1U;

#line 38
    }

#line 44
    return normalize(worldDir_0);
}


#line 29
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_2)
{

#line 29
    return kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 262 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 47 "shaders/include/rc_restir_common.slang"
float rcRestirIesFactor_0(uint device* lights_1, uint po_0, float3 d_0)
{

    float _S22 = d_0.x;

#line 50
    float _S23 = d_0.y;

#line 50
    float _S24 = d_0.z;


    float theta_0 = acos(clamp(- ((as_type<float>((lights_1[po_0 + 6U]))) * _S22 + (as_type<float>((lights_1[po_0 + 7U]))) * _S23 + (as_type<float>((lights_1[po_0 + 8U]))) * _S24), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((lights_1[po_0 + 3U]))) * _S22 + (as_type<float>((lights_1[po_0 + 4U]))) * _S23 + (as_type<float>((lights_1[po_0 + 5U]))) * _S24, (as_type<float>((lights_1[po_0]))) * _S22 + (as_type<float>((lights_1[po_0 + 1U]))) * _S23 + (as_type<float>((lights_1[po_0 + 2U]))) * _S24) * 57.2957763671875f;

#line 54
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 55
        phi_1 = phi_0 + 360.0f;

#line 55
    }
    else
    {

#line 55
        phi_1 = phi_0;

#line 55
    }

    uint _S25 = min(uint(theta_0), 179U);
    uint _S26 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S25);

    uint t_1 = po_0 + 9U;
    uint _S27 = t_1 + _S26 * 181U + _S25;
    uint _S28 = t_1 + (_S26 + 1U) * 181U + _S25;
    return mix(mix((as_type<float>((lights_1[_S27]))), (as_type<float>((lights_1[_S27 + 1U]))), ft_0), mix((as_type<float>((lights_1[_S28]))), (as_type<float>((lights_1[_S28 + 1U]))), ft_0), phi_1 - float(_S26));
}

float rcRestirFresnel_0(float cosi_0, float ior_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (ior_0 * ior_0);
    if(s2_0 >= 1.0f)
    {

#line 71
        return 1.0f;
    }

#line 72
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S29 = ior_0 * cost_0;

#line 73
    float rs_0 = (cosi_0 - _S29) / (cosi_0 + _S29);
    float _S30 = ior_0 * cosi_0;

#line 74
    float rp_0 = (_S30 - cost_0) / (_S30 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}

float3 rcRestirSchlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 45
float rcRestirLum_0(float3 c_1)
{

#line 45
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 87
void rcEvalDirectLight_0(uint device* lights_2, uint li_0, uint recvMask_1, float3 p_0, float3 n_0, float3 wo_0, float3 albedo_0, float metallic_0, float rough_0, float transmission_0, float ior_1, float coat_0, float3 thread* outDiff_0, float3 thread* outSpec_0, float3 thread* outWi_0, float thread* outDist_0, float thread* outPHat_0)
{

#line 106
    float3 _S31 = float3(0.0f) ;

#line 106
    *outDiff_0 = _S31;
    *outSpec_0 = _S31;
    *outWi_0 = float3(0.0f, 1.0f, 0.0f);
    *outDist_0 = 0.0f;
    *outPHat_0 = 0.0f;

    uint o_2 = li_0 * 20U;
    uint kind_0 = lights_2[o_2];

#line 113
    bool _S32;
    if(kind_0 == 3U)
    {

#line 114
        _S32 = true;

#line 114
    }
    else
    {

#line 114
        _S32 = (lights_2[o_2 + 14U] & recvMask_1) == 0U;

#line 114
    }

#line 114
    if(_S32)
    {

#line 115
        return;
    }
    float3 col_0 = float3((as_type<float>((lights_2[o_2 + 1U]))), (as_type<float>((lights_2[o_2 + 2U]))), (as_type<float>((lights_2[o_2 + 3U])))) * float3((as_type<float>((lights_2[o_2 + 4U])))) ;
    float3 vec_0 = float3((as_type<float>((lights_2[o_2 + 5U]))), (as_type<float>((lights_2[o_2 + 6U]))), (as_type<float>((lights_2[o_2 + 7U]))));

#line 118
    float3 wi_0;

#line 118
    float3 liRad_0;

#line 118
    float dist_0;



    if(kind_0 == 1U)
    {

#line 122
        wi_0 = - normalize(vec_0);

#line 122
        dist_0 = 1.00000001504746622e+30f;

#line 122
        liRad_0 = col_0;

#line 122
    }
    else
    {

#line 130
        float3 toL_0 = vec_0 - p_0;
        float _S33 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
        float dist_1 = sqrt(_S33);
        float3 wi_1 = toL_0 / float3(dist_1) ;
        float3 liRad_1 = col_0 / float3(_S33) ;
        uint _S34 = o_2 + 15U;

#line 135
        if(lights_2[_S34] != 0U)
        {

#line 135
            wi_0 = liRad_1 * float3(rcRestirIesFactor_0(lights_2, lights_2[_S34] - 1U, - wi_1)) ;

#line 135
        }
        else
        {

#line 135
            wi_0 = liRad_1;

#line 135
        }

        if(kind_0 == 2U)
        {

            float att_0 = saturate(dot(float3((as_type<float>((lights_2[o_2 + 8U]))), (as_type<float>((lights_2[o_2 + 9U]))), (as_type<float>((lights_2[o_2 + 10U])))), - wi_1) * (as_type<float>((lights_2[o_2 + 11U]))) + (as_type<float>((lights_2[o_2 + 12U]))));

#line 140
            wi_0 = wi_0 * float3((att_0 * att_0)) ;

#line 137
        }

#line 121
        float3 _S35 = wi_0;

#line 121
        wi_0 = wi_1;

#line 121
        dist_0 = dist_1;

#line 121
        liRad_0 = _S35;
    }

#line 145
    float nDotL_0 = dot(n_0, wi_0);
    if(nDotL_0 <= 9.9999997473787516e-06f)
    {

#line 147
        return;
    }
    float _S36 = max(dot(n_0, wo_0), 9.9999997473787516e-05f);
    float _S37 = max(ior_1, 1.0010000467300415f);

    float _S38 = 1.0f - coat_0 * rcRestirFresnel_0(_S36, 1.5f);
    *outDiff_0 = float3(((1.0f - metallic_0) * (1.0f - transmission_0) * (1.0f - rcRestirFresnel_0(_S36, _S37)) * _S38))  * albedo_0 / float3(3.1415927410125732f)  * liRad_0 * float3(nDotL_0) ;


    float _S39 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float a2_0 = _S39 * _S39;
    float3 h_1 = normalize(wo_0 + wi_0);
    float _S40 = max(dot(n_0, h_1), 0.0f);

    float denom_0 = _S40 * _S40 * (a2_0 - 1.0f) + 1.0f;

    float _S41 = 1.0f - a2_0;

#line 168
    *outSpec_0 = rcRestirSchlick_0(mix(float3(pow((_S37 - 1.0f) / (_S37 + 1.0f), 2.0f)) , albedo_0, float3(metallic_0) ), max(dot(wo_0, h_1), 9.9999997473787516e-05f)) * float3(_S38)  * float3((a2_0 / max(3.1415927410125732f * denom_0 * denom_0, 1.00000001168609742e-07f) * (0.5f / max(nDotL_0 * sqrt(a2_0 + _S41 * _S36 * _S36) + _S36 * sqrt(a2_0 + _S41 * nDotL_0 * nDotL_0), 9.99999997475242708e-07f)) * nDotL_0))  * liRad_0;

    *outWi_0 = wi_0;
    *outDist_0 = dist_0;
    *outPHat_0 = rcRestirLum_0(*outDiff_0 + *outSpec_0);
    return;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 47 "shaders/aerion/rc_restir_init.slang"
float shadowSimple_0(float3 org_1, float3 dir_0, float maxT_0, KernelContext_0 thread* kernelContext_3)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_0;
    (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
    (&ray_0)->TMax_0 = maxT_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_3->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
    bool _S42 = ((&q_0)->next());
    uint _S43 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 57
    float _S44;

#line 57
    if(_S43 == 1U)
    {

#line 57
        _S44 = 0.0f;

#line 57
    }
    else
    {

#line 57
        _S44 = 1.0f;

#line 57
    }

#line 57
    return _S44;
}


#line 18 "shaders/include/rc_restir_common.slang"
RcDiReservoir_0 rcLoadReservoir_0(uint device* buf_1, uint pixel_1)
{
    uint o_3 = pixel_1 * 4U;
    thread RcDiReservoir_0 r_2;
    uint _S45 = buf_1[o_3];

#line 22
    (&r_2)->lightIdx_0 = _S45;
    (&r_2)->W_0 = (as_type<float>((buf_1[o_3 + 1U])));
    (&r_2)->M_0 = buf_1[o_3 + 2U];
    (&r_2)->pHat_0 = (as_type<float>((buf_1[o_3 + 3U])));

#line 25
    bool _S46;
    if(_S45 == 4294967295U)
    {

#line 26
        _S46 = true;

#line 26
    }
    else
    {

#line 26
        _S46 = ((&r_2)->M_0) == 0U;

#line 26
    }

#line 26
    if(_S46)
    {

#line 26
        _S46 = true;

#line 26
    }
    else
    {

#line 26
        _S46 = isnan((&r_2)->W_0);

#line 26
    }

#line 26
    if(_S46)
    {

#line 26
        _S46 = true;

#line 26
    }
    else
    {

#line 26
        _S46 = isinf((&r_2)->W_0);

#line 26
    }

#line 26
    if(_S46)
    {

#line 26
        _S46 = true;

#line 26
    }
    else
    {

#line 26
        _S46 = ((&r_2)->W_0) <= 0.0f;

#line 26
    }

#line 26
    if(_S46)
    {
        (&r_2)->lightIdx_0 = 4294967295U;
        (&r_2)->W_0 = 0.0f;
        (&r_2)->M_0 = 0U;
        (&r_2)->pHat_0 = 0.0f;

#line 26
    }

#line 33
    return r_2;
}


#line 62 "shaders/aerion/rc_restir_init.slang"
[[kernel]] void rc_restir_init(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(4)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], float device* albedoDepth_1 [[buffer(3)]], uint device* tempReservoirsOut_1 [[buffer(8)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* materials_1 [[buffer(1)]], texture2d<float, access::sample> texSpec_1 [[texture(4)]], uint device* lights_3 [[buffer(2)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(0)]], uint device* rcParams_1 [[buffer(5)]], float device* curMotion_1 [[buffer(6)]], texture2d<uint, access::sample> prevIds_1 [[texture(3)]], texture2d<float, access::sample> prevGuide_1 [[texture(2)]], uint device* prevReservoirs_1 [[buffer(7)]])
{

#line 62
    thread KernelContext_0 kernelContext_4;

#line 62
    (&kernelContext_4)->params_0 = params_1;

#line 62
    (&kernelContext_4)->curIds_0 = curIds_1;

#line 62
    (&kernelContext_4)->albedoDepth_0 = albedoDepth_1;

#line 62
    (&kernelContext_4)->tempReservoirsOut_0 = tempReservoirsOut_1;

#line 62
    (&kernelContext_4)->curGuide_0 = curGuide_1;

#line 62
    (&kernelContext_4)->materials_0 = materials_1;

#line 62
    (&kernelContext_4)->texSpec_0 = texSpec_1;

#line 62
    (&kernelContext_4)->lights_0 = lights_3;

#line 62
    (&kernelContext_4)->scene_0 = scene_1;

#line 62
    (&kernelContext_4)->rcParams_0 = rcParams_1;

#line 62
    (&kernelContext_4)->curMotion_0 = curMotion_1;

#line 62
    (&kernelContext_4)->prevIds_0 = prevIds_1;

#line 62
    (&kernelContext_4)->prevGuide_0 = prevGuide_1;

#line 62
    (&kernelContext_4)->prevReservoirs_0 = prevReservoirs_1;

    uint w_1 = params_1[0U];
    uint h_2 = params_1[1U];
    uint _S47 = tid_0.x;

#line 66
    bool _S48;

#line 66
    if(_S47 >= w_1)
    {

#line 66
        _S48 = true;

#line 66
    }
    else
    {

#line 66
        _S48 = (tid_0.y) >= h_2;

#line 66
    }

#line 66
    if(_S48)
    {

#line 67
        return;
    }
    uint pixel_2 = tid_0.y * w_1 + _S47;
    uint lightCount_0 = (&kernelContext_4)->params_0[5U];

    thread RcDiReservoir_0 emptyR_0;
    (&emptyR_0)->lightIdx_0 = 4294967295U;
    (&emptyR_0)->W_0 = 0.0f;
    (&emptyR_0)->M_0 = 0U;
    (&emptyR_0)->pHat_0 = 0.0f;

    uint2 _S49 = tid_0.xy;

#line 78
    int3 _S50 = int3(uint3(_S49, 0U));

#line 78
    uint2 _S51 = (((&kernelContext_4)->curIds_0).read(vec<uint,2>(((_S50)).xy), uint(((_S50)).z)).xy);
    uint _S52 = 4U * pixel_2;

#line 79
    float depth_0 = (&kernelContext_4)->albedoDepth_0[_S52 + 3U];
    uint _S53 = _S51.x;

#line 80
    if(_S53 == 0U)
    {

#line 80
        _S48 = true;

#line 80
    }
    else
    {

#line 80
        _S48 = depth_0 <= 0.0f;

#line 80
    }

#line 80
    if(_S48)
    {

#line 80
        _S48 = true;

#line 80
    }
    else
    {

#line 80
        _S48 = lightCount_0 == 0U;

#line 80
    }

#line 80
    if(_S48)
    {

#line 80
        thread RcDiReservoir_0 _S54 = emptyR_0;

#line 80
        rcStoreReservoir_0((&kernelContext_4)->tempReservoirsOut_0, pixel_2, &_S54);


        return;
    }

    float3 n_1 = normalize((((&kernelContext_4)->curGuide_0).read(vec<uint,2>(((_S50)).xy), uint(((_S50)).z))).xyz);
    float3 albedo_1 = float3((&kernelContext_4)->albedoDepth_0[_S52], (&kernelContext_4)->albedoDepth_0[_S52 + 1U], (&kernelContext_4)->albedoDepth_0[_S52 + 2U]);
    uint mi_0 = (_S51.y - 1U) * 56U;
    float _S55 = (&kernelContext_4)->materials_0[mi_0 + 6U];
    float _S56 = (&kernelContext_4)->materials_0[mi_0 + 7U];
    float packedA_0 = (((&kernelContext_4)->texSpec_0).read(vec<uint,2>(((_S50)).xy), uint(((_S50)).z))).w;

#line 91
    float metallic_1;

#line 91
    float rough_1;
    if(packedA_0 >= 0.0f)
    {
        uint packedRM_0 = uint(round(packedA_0));
        float _S57 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 95
        metallic_1 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 95
        rough_1 = _S57;

#line 92
    }
    else
    {

#line 92
        metallic_1 = _S55;

#line 92
        rough_1 = _S56;

#line 92
    }

#line 98
    float transmission_1 = (&kernelContext_4)->materials_0[mi_0 + 8U];
    float _S58 = max((&kernelContext_4)->materials_0[mi_0 + 9U], 1.0010000467300415f);
    float coat_1 = (&kernelContext_4)->materials_0[mi_0 + 15U];

#line 100
    float _S59 = pf_0(2U, &kernelContext_4);

#line 100
    float _S60 = pf_0(59U, &kernelContext_4);

#line 107
    float2 _S61 = float2(_S49);

#line 106
    thread float3 rayOrg_0;

#line 106
    thread float3 camDir_1;

#line 106
    float3 _S62 = pixelRay_0(_S61 + float2(0.5f) , w_1, h_2, _S59, float(w_1) / float(h_2) * max(_S60, 9.9999997473787516e-05f), ((&kernelContext_4)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_4);


    float3 p_1 = rayOrg_0 + _S62 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S62;

#line 110
    uint _S63 = recvMask_0(_S53 - 1U, &kernelContext_4);

#line 117
    uint _S64 = min(lightCount_0, 16U);



    float3 _S65 = float3(0.0f, 1.0f, 0.0f);

#line 121
    uint seed_0 = pixel_2 * 1664525U + (&kernelContext_4)->params_0[4U] * 1013904223U + 374761393U;

#line 121
    uint selLi_0 = 4294967295U;

#line 121
    float selPHat_0 = 0.0f;

#line 121
    float3 selWi_0 = _S65;

#line 121
    float selDist_0 = 0.0f;

#line 121
    uint cand_0 = 0U;

#line 121
    float wSum_0 = 0.0f;


    for(;;)
    {

#line 124
        if(cand_0 < _S64)
        {
        }
        else
        {

#line 124
            break;
        }
        uint seed_1 = rcPcg_0(seed_0 + cand_0 * 7919U);
        uint li_1 = seed_1 % lightCount_0;
        thread float3 cd_0;

#line 128
        thread float3 cs_0;

#line 128
        thread float3 wi_2;
        thread float dist_2;

#line 129
        thread float pHat_1;
        rcEvalDirectLight_0((&kernelContext_4)->lights_0, li_1, _S63, p_1, n_1, wo_1, albedo_1, metallic_1, rough_1, transmission_1, _S58, coat_1, &cd_0, &cs_0, &wi_2, &dist_2, &pHat_1);
        float wCand_0 = pHat_1 * float(lightCount_0);
        float wSum_1 = wSum_0 + wCand_0;
        uint seed_2 = rcPcg_0(seed_1);
        float u_1 = float(seed_2 >> 8U) * 5.9604644775390625e-08f;
        if(wCand_0 > 0.0f)
        {

#line 135
            _S48 = (u_1 * wSum_1) < wCand_0;

#line 135
        }
        else
        {

#line 135
            _S48 = false;

#line 135
        }

#line 135
        if(_S48)
        {

#line 135
            selLi_0 = li_1;

#line 135
            selPHat_0 = pHat_1;

#line 135
            selWi_0 = wi_2;

#line 135
            selDist_0 = dist_2;

#line 135
        }

#line 124
        uint _S66 = cand_0 + 1U;

#line 124
        seed_0 = seed_2;

#line 124
        cand_0 = _S66;

#line 124
        wSum_0 = wSum_1;

#line 124
    }

#line 144
    thread RcDiReservoir_0 curR_0 = emptyR_0;
    (&curR_0)->M_0 = 1U;
    if(selLi_0 != 4294967295U)
    {

#line 146
        _S48 = selPHat_0 > 1.00000001168609742e-07f;

#line 146
    }
    else
    {

#line 146
        _S48 = false;

#line 146
    }

#line 146
    if(_S48)
    {

#line 146
        _S48 = wSum_0 > 0.0f;

#line 146
    }
    else
    {

#line 146
        _S48 = false;

#line 146
    }

#line 146
    if(_S48)
    {

#line 146
        float _S67 = shadowSimple_0(p_1 + n_1 * float3(max(depth_0 * 0.001500000013038516f, 0.001500000013038516f)) , selWi_0, selDist_0 * 0.99900001287460327f, &kernelContext_4);

#line 151
        if(_S67 > 0.0f)
        {
            (&curR_0)->lightIdx_0 = selLi_0;
            (&curR_0)->pHat_0 = selPHat_0;
            (&curR_0)->W_0 = wSum_0 / (float(_S64) * selPHat_0);

#line 151
        }

#line 146
    }

#line 160
    uint rcFlags_0 = (&kernelContext_4)->rcParams_0[8U];

    bool clearCache_0 = (rcFlags_0 & 32U) != 0U;
    if((rcFlags_0 & 16U) != 0U)
    {

#line 163
        _S48 = !clearCache_0;

#line 163
    }
    else
    {

#line 163
        _S48 = false;

#line 163
    }

#line 163
    if(_S48)
    {
        uint _S68 = 2U * pixel_2;
        int2 _S69 = int2(round(_S61 + float2((&kernelContext_4)->curMotion_0[_S68], (&kernelContext_4)->curMotion_0[_S68 + 1U])));
        int _S70 = _S69.x;

#line 167
        if(_S70 >= int(0))
        {

#line 167
            _S48 = (_S69.y) >= int(0);

#line 167
        }
        else
        {

#line 167
            _S48 = false;

#line 167
        }

#line 167
        if(_S48)
        {

#line 167
            _S48 = _S70 < int(w_1);

#line 167
        }
        else
        {

#line 167
            _S48 = false;

#line 167
        }

#line 167
        if(_S48)
        {

#line 167
            _S48 = (_S69.y) < int(h_2);

#line 167
        }
        else
        {

#line 167
            _S48 = false;

#line 167
        }

#line 167
        if(_S48)
        {
            int3 _S71 = int3(_S69, int(0));
            float4 pG_0 = (((&kernelContext_4)->prevGuide_0).read(vec<uint,2>(((_S71)).xy), uint(((_S71)).z)));
            if(((((&kernelContext_4)->prevIds_0).read(vec<uint,2>(((_S71)).xy), uint(((_S71)).z)).xy).x) == _S53)
            {

#line 171
                _S48 = (pG_0.w) > 0.0f;

#line 171
            }
            else
            {

#line 171
                _S48 = false;

#line 171
            }
            if(_S48)
            {

#line 172
                _S48 = (abs(pG_0.w - depth_0)) < (max(0.079999998211860657f * depth_0, 0.05000000074505806f));

#line 172
            }
            else
            {

#line 172
                _S48 = false;

#line 172
            }
            if(_S48)
            {

#line 173
                _S48 = (dot(normalize(pG_0.xyz), n_1)) > 0.85000002384185791f;

#line 173
            }
            else
            {

#line 173
                _S48 = false;

#line 173
            }

#line 171
            if(_S48)
            {



                RcDiReservoir_0 prevR_0 = rcLoadReservoir_0((&kernelContext_4)->prevReservoirs_0, uint(_S69.y) * w_1 + uint(_S70));
                if((prevR_0.M_0) > 0U)
                {
                    uint _S72 = min(prevR_0.M_0, 20U);
                    thread float prevPHatCur_0 = 0.0f;
                    if((prevR_0.lightIdx_0) < lightCount_0)
                    {
                        thread float3 cd_1;

#line 183
                        thread float3 cs_1;

#line 183
                        thread float3 wi_3;
                        thread float dist_3;
                        rcEvalDirectLight_0((&kernelContext_4)->lights_0, prevR_0.lightIdx_0, _S63, p_1, n_1, wo_1, albedo_1, metallic_1, rough_1, transmission_1, _S58, coat_1, &cd_1, &cs_1, &wi_3, &dist_3, &prevPHatCur_0);

#line 181
                    }

#line 188
                    float wPrev_0 = prevPHatCur_0 * prevR_0.W_0 * float(_S72);
                    float combW_0 = (&curR_0)->pHat_0 * (&curR_0)->W_0 * float((&curR_0)->M_0) + wPrev_0;
                    uint combM_0 = (&curR_0)->M_0 + _S72;


                    float uT_0 = float((rcPcg_0(seed_0 + 131071U)) >> 8U) * 5.9604644775390625e-08f;
                    if(wPrev_0 > 0.0f)
                    {

#line 194
                        _S48 = (uT_0 * combW_0) < wPrev_0;

#line 194
                    }
                    else
                    {

#line 194
                        _S48 = false;

#line 194
                    }

#line 194
                    if(_S48)
                    {
                        (&curR_0)->lightIdx_0 = prevR_0.lightIdx_0;
                        (&curR_0)->pHat_0 = prevPHatCur_0;

#line 194
                    }

#line 199
                    (&curR_0)->M_0 = combM_0;
                    if(((&curR_0)->pHat_0) > 1.00000001168609742e-07f)
                    {

#line 200
                        _S48 = combM_0 > 0U;

#line 200
                    }
                    else
                    {

#line 200
                        _S48 = false;

#line 200
                    }

#line 200
                    if(_S48)
                    {

#line 200
                        metallic_1 = combW_0 / (float(combM_0) * (&curR_0)->pHat_0);

#line 200
                    }
                    else
                    {

#line 200
                        metallic_1 = 0.0f;

#line 200
                    }

#line 200
                    (&curR_0)->W_0 = metallic_1;

#line 177
                }

#line 171
            }

#line 167
        }

#line 163
    }

#line 163
    thread RcDiReservoir_0 _S73 = curR_0;

#line 163
    rcStoreReservoir_0((&kernelContext_4)->tempReservoirsOut_0, pixel_2, &_S73);

#line 207
    return;
}

