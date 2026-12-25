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

RcDiReservoir_0 rcLoadReservoir_0(uint device* buf_0, uint pixel_0)
{
    uint o_0 = pixel_0 * 4U;
    thread RcDiReservoir_0 r_0;
    uint _S1 = buf_0[o_0];

#line 22
    (&r_0)->lightIdx_0 = _S1;
    (&r_0)->W_0 = (as_type<float>((buf_0[o_0 + 1U])));
    (&r_0)->M_0 = buf_0[o_0 + 2U];
    (&r_0)->pHat_0 = (as_type<float>((buf_0[o_0 + 3U])));

#line 25
    bool _S2;
    if(_S1 == 4294967295U)
    {

#line 26
        _S2 = true;

#line 26
    }
    else
    {

#line 26
        _S2 = ((&r_0)->M_0) == 0U;

#line 26
    }

#line 26
    if(_S2)
    {

#line 26
        _S2 = true;

#line 26
    }
    else
    {

#line 26
        _S2 = isnan((&r_0)->W_0);

#line 26
    }

#line 26
    if(_S2)
    {

#line 26
        _S2 = true;

#line 26
    }
    else
    {

#line 26
        _S2 = isinf((&r_0)->W_0);

#line 26
    }

#line 26
    if(_S2)
    {

#line 26
        _S2 = true;

#line 26
    }
    else
    {

#line 26
        _S2 = ((&r_0)->W_0) <= 0.0f;

#line 26
    }

#line 26
    if(_S2)
    {
        (&r_0)->lightIdx_0 = 4294967295U;
        (&r_0)->W_0 = 0.0f;
        (&r_0)->M_0 = 0U;
        (&r_0)->pHat_0 = 0.0f;

#line 26
    }

#line 33
    return r_0;
}

void rcStoreReservoir_0(uint device* buf_1, uint pixel_1, const RcDiReservoir_0 thread* r_1)
{
    uint o_1 = pixel_1 * 4U;
    *(buf_1+o_1) = r_1->lightIdx_0;
    *(buf_1+(o_1 + 1U)) = (as_type<uint>((r_1->W_0)));
    *(buf_1+(o_1 + 2U)) = r_1->M_0;
    *(buf_1+(o_1 + 3U)) = (as_type<uint>((r_1->pHat_0)));
    return;
}


#line 26 "shaders/aerion/rc_restir_spatial.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* tempReservoirs_0;
    texture2d<uint, access::sample> curIds_0;
    float device* albedoDepth_0;
    uint device* curReservoirsOut_0;
    texture2d<float, access::sample> curGuide_0;
    float device* materials_0;
    texture2d<float, access::read_write> texSpecOut_0;
    uint device* lights_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    texture2d<float, access::read_write> texDirectOut_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 28
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 28
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}

float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S3 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 33
    float _S4 = pf_0(17U, kernelContext_1);

#line 33
    float u_0 = (_S3 + _S4) * aspect_0 * t_0;
    float _S5 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 34
    float _S6 = pf_0(18U, kernelContext_1);

#line 34
    float v_0 = (_S5 + _S6) * t_0;

#line 34
    float3 _S7;
    if(isOrtho_0)
    {

#line 35
        _S7 = float3(0.0f, 0.0f, -1.0f);

#line 35
    }
    else
    {

#line 35
        _S7 = normalize(float3(u_0, v_0, -1.0f));

#line 35
    }

#line 35
    *camDir_0 = _S7;
    if(isOrtho_0)
    {

#line 36
        _S7 = float3(u_0, v_0, 0.0f);

#line 36
    }
    else
    {

#line 36
        _S7 = float3(0.0f) ;

#line 36
    }
    thread float3 worldDir_0;

#line 37
    uint r_2 = 0U;
    for(;;)
    {

#line 38
        if(r_2 < 3U)
        {
        }
        else
        {

#line 38
            break;
        }
        uint o_2 = 21U + 4U * r_2;

#line 40
        uint _S8 = r_2;

#line 40
        float _S9 = pf_0(o_2, kernelContext_1);
        float _S10 = _S9 * (*camDir_0).x;

#line 41
        uint _S11 = o_2 + 1U;

#line 41
        float _S12 = pf_0(_S11, kernelContext_1);

#line 41
        float _S13 = _S10 + _S12 * (*camDir_0).y;

#line 41
        uint _S14 = o_2 + 2U;

#line 41
        float _S15 = pf_0(_S14, kernelContext_1);

#line 41
        worldDir_0[_S8] = _S13 + _S15 * (*camDir_0).z;

#line 41
        uint _S16 = r_2;

#line 41
        float _S17 = pf_0(o_2, kernelContext_1);
        float _S18 = _S17 * _S7.x;

#line 42
        float _S19 = pf_0(_S11, kernelContext_1);

#line 42
        float _S20 = _S18 + _S19 * _S7.y;

#line 42
        float _S21 = pf_0(_S14, kernelContext_1);

#line 42
        float _S22 = _S20 + _S21 * _S7.z;

#line 42
        float _S23 = pf_0(o_2 + 3U, kernelContext_1);

#line 42
        (*org_0)[_S16] = _S22 + _S23;

#line 38
        r_2 = r_2 + 1U;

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


#line 221 "shaders/include/rc_common.slang"
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S24 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S24 * 17.0f, _S24 * 31.0f)) + n_0 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S24 * 43.0f + 11.0f, _S24 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 47 "shaders/include/rc_restir_common.slang"
float rcRestirIesFactor_0(uint device* lights_1, uint po_0, float3 d_0)
{

    float _S25 = d_0.x;

#line 50
    float _S26 = d_0.y;

#line 50
    float _S27 = d_0.z;


    float theta_0 = acos(clamp(- ((as_type<float>((lights_1[po_0 + 6U]))) * _S25 + (as_type<float>((lights_1[po_0 + 7U]))) * _S26 + (as_type<float>((lights_1[po_0 + 8U]))) * _S27), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((lights_1[po_0 + 3U]))) * _S25 + (as_type<float>((lights_1[po_0 + 4U]))) * _S26 + (as_type<float>((lights_1[po_0 + 5U]))) * _S27, (as_type<float>((lights_1[po_0]))) * _S25 + (as_type<float>((lights_1[po_0 + 1U]))) * _S26 + (as_type<float>((lights_1[po_0 + 2U]))) * _S27) * 57.2957763671875f;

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

    uint _S28 = min(uint(theta_0), 179U);
    uint _S29 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S28);

    uint t_1 = po_0 + 9U;
    uint _S30 = t_1 + _S29 * 181U + _S28;
    uint _S31 = t_1 + (_S29 + 1U) * 181U + _S28;
    return mix(mix((as_type<float>((lights_1[_S30]))), (as_type<float>((lights_1[_S30 + 1U]))), ft_0), mix((as_type<float>((lights_1[_S31]))), (as_type<float>((lights_1[_S31 + 1U]))), ft_0), phi_1 - float(_S29));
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
    float _S32 = ior_0 * cost_0;

#line 73
    float rs_0 = (cosi_0 - _S32) / (cosi_0 + _S32);
    float _S33 = ior_0 * cosi_0;

#line 74
    float rp_0 = (_S33 - cost_0) / (_S33 + cost_0);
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
void rcEvalDirectLight_0(uint device* lights_2, uint li_0, uint recvMask_1, float3 p_1, float3 n_1, float3 wo_0, float3 albedo_0, float metallic_0, float rough_0, float transmission_0, float ior_1, float coat_0, float3 thread* outDiff_0, float3 thread* outSpec_0, float3 thread* outWi_0, float thread* outDist_0, float thread* outPHat_0)
{

#line 106
    float3 _S34 = float3(0.0f) ;

#line 106
    *outDiff_0 = _S34;
    *outSpec_0 = _S34;
    *outWi_0 = float3(0.0f, 1.0f, 0.0f);
    *outDist_0 = 0.0f;
    *outPHat_0 = 0.0f;

    uint o_3 = li_0 * 20U;
    uint kind_0 = lights_2[o_3];

#line 113
    bool _S35;
    if(kind_0 == 3U)
    {

#line 114
        _S35 = true;

#line 114
    }
    else
    {

#line 114
        _S35 = (lights_2[o_3 + 14U] & recvMask_1) == 0U;

#line 114
    }

#line 114
    if(_S35)
    {

#line 115
        return;
    }
    float3 col_0 = float3((as_type<float>((lights_2[o_3 + 1U]))), (as_type<float>((lights_2[o_3 + 2U]))), (as_type<float>((lights_2[o_3 + 3U])))) * float3((as_type<float>((lights_2[o_3 + 4U])))) ;
    float3 vec_0 = float3((as_type<float>((lights_2[o_3 + 5U]))), (as_type<float>((lights_2[o_3 + 6U]))), (as_type<float>((lights_2[o_3 + 7U]))));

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
        float3 toL_0 = vec_0 - p_1;
        float _S36 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
        float dist_1 = sqrt(_S36);
        float3 wi_1 = toL_0 / float3(dist_1) ;
        float3 liRad_1 = col_0 / float3(_S36) ;
        uint _S37 = o_3 + 15U;

#line 135
        if(lights_2[_S37] != 0U)
        {

#line 135
            wi_0 = liRad_1 * float3(rcRestirIesFactor_0(lights_2, lights_2[_S37] - 1U, - wi_1)) ;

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

            float att_0 = saturate(dot(float3((as_type<float>((lights_2[o_3 + 8U]))), (as_type<float>((lights_2[o_3 + 9U]))), (as_type<float>((lights_2[o_3 + 10U])))), - wi_1) * (as_type<float>((lights_2[o_3 + 11U]))) + (as_type<float>((lights_2[o_3 + 12U]))));

#line 140
            wi_0 = wi_0 * float3((att_0 * att_0)) ;

#line 137
        }

#line 121
        float3 _S38 = wi_0;

#line 121
        wi_0 = wi_1;

#line 121
        dist_0 = dist_1;

#line 121
        liRad_0 = _S38;
    }

#line 145
    float nDotL_0 = dot(n_1, wi_0);
    if(nDotL_0 <= 9.9999997473787516e-06f)
    {

#line 147
        return;
    }
    float _S39 = max(dot(n_1, wo_0), 9.9999997473787516e-05f);
    float _S40 = max(ior_1, 1.0010000467300415f);

    float _S41 = 1.0f - coat_0 * rcRestirFresnel_0(_S39, 1.5f);
    *outDiff_0 = float3(((1.0f - metallic_0) * (1.0f - transmission_0) * (1.0f - rcRestirFresnel_0(_S39, _S40)) * _S41))  * albedo_0 / float3(3.1415927410125732f)  * liRad_0 * float3(nDotL_0) ;


    float _S42 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float a2_0 = _S42 * _S42;
    float3 h_1 = normalize(wo_0 + wi_0);
    float _S43 = max(dot(n_1, h_1), 0.0f);

    float denom_0 = _S43 * _S43 * (a2_0 - 1.0f) + 1.0f;

    float _S44 = 1.0f - a2_0;

#line 168
    *outSpec_0 = rcRestirSchlick_0(mix(float3(pow((_S40 - 1.0f) / (_S40 + 1.0f), 2.0f)) , albedo_0, float3(metallic_0) ), max(dot(wo_0, h_1), 9.9999997473787516e-05f)) * float3(_S41)  * float3((a2_0 / max(3.1415927410125732f * denom_0 * denom_0, 1.00000001168609742e-07f) * (0.5f / max(nDotL_0 * sqrt(a2_0 + _S44 * _S39 * _S39) + _S39 * sqrt(a2_0 + _S44 * nDotL_0 * nDotL_0), 9.99999997475242708e-07f)) * nDotL_0))  * liRad_0;

    *outWi_0 = wi_0;
    *outDist_0 = dist_0;
    *outPHat_0 = rcRestirLum_0(*outDiff_0 + *outSpec_0);
    return;
}


#line 214 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 47 "shaders/aerion/rc_restir_spatial.slang"
float shadowSimple_0(float3 org_1, float3 dir_0, float maxT_0, KernelContext_0 thread* kernelContext_3)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_0;
    (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
    (&ray_0)->TMax_0 = maxT_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_3->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
    bool _S45 = ((&q_0)->next());
    uint _S46 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 57
    float _S47;

#line 57
    if(_S46 == 1U)
    {

#line 57
        _S47 = 0.0f;

#line 57
    }
    else
    {

#line 57
        _S47 = 1.0f;

#line 57
    }

#line 57
    return _S47;
}



[[kernel]] void rc_restir_spatial(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(4)]], uint device* tempReservoirs_1 [[buffer(5)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], float device* albedoDepth_1 [[buffer(3)]], uint device* curReservoirsOut_1 [[buffer(6)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* materials_1 [[buffer(1)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], uint device* lights_3 [[buffer(2)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(0)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(2)]], float device* beautyOut_1 [[buffer(7)]], float device* lightingOut_1 [[buffer(8)]])
{

#line 62
    thread KernelContext_0 kernelContext_4;

#line 62
    (&kernelContext_4)->params_0 = params_1;

#line 62
    (&kernelContext_4)->tempReservoirs_0 = tempReservoirs_1;

#line 62
    (&kernelContext_4)->curIds_0 = curIds_1;

#line 62
    (&kernelContext_4)->albedoDepth_0 = albedoDepth_1;

#line 62
    (&kernelContext_4)->curReservoirsOut_0 = curReservoirsOut_1;

#line 62
    (&kernelContext_4)->curGuide_0 = curGuide_1;

#line 62
    (&kernelContext_4)->materials_0 = materials_1;

#line 62
    (&kernelContext_4)->texSpecOut_0 = texSpecOut_1;

#line 62
    (&kernelContext_4)->lights_0 = lights_3;

#line 62
    (&kernelContext_4)->scene_0 = scene_1;

#line 62
    (&kernelContext_4)->texDirectOut_0 = texDirectOut_1;

#line 62
    (&kernelContext_4)->beautyOut_0 = beautyOut_1;

#line 62
    (&kernelContext_4)->lightingOut_0 = lightingOut_1;

    uint w_1 = params_1[0U];
    uint h_2 = params_1[1U];
    uint _S48 = tid_0.x;

#line 66
    bool _S49;

#line 66
    if(_S48 >= w_1)
    {

#line 66
        _S49 = true;

#line 66
    }
    else
    {

#line 66
        _S49 = (tid_0.y) >= h_2;

#line 66
    }

#line 66
    if(_S49)
    {

#line 67
        return;
    }
    uint _S50 = tid_0.y;

#line 69
    uint pixel_2 = _S50 * w_1 + _S48;
    uint lightCount_0 = (&kernelContext_4)->params_0[5U];
    RcDiReservoir_0 centerR_0 = rcLoadReservoir_0((&kernelContext_4)->tempReservoirs_0, pixel_2);

    uint2 _S51 = tid_0.xy;

#line 73
    int3 _S52 = int3(uint3(_S51, 0U));

#line 73
    uint2 _S53 = (((&kernelContext_4)->curIds_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z)).xy);
    uint _S54 = 4U * pixel_2;

#line 74
    float depth_0 = (&kernelContext_4)->albedoDepth_0[_S54 + 3U];
    uint _S55 = _S53.x;

#line 75
    if(_S55 == 0U)
    {

#line 75
        _S49 = true;

#line 75
    }
    else
    {

#line 75
        _S49 = depth_0 <= 0.0f;

#line 75
    }

#line 75
    if(_S49)
    {

#line 75
        _S49 = true;

#line 75
    }
    else
    {

#line 75
        _S49 = lightCount_0 == 0U;

#line 75
    }

#line 75
    if(_S49)
    {

#line 75
        thread RcDiReservoir_0 _S56 = centerR_0;

#line 75
        rcStoreReservoir_0((&kernelContext_4)->curReservoirsOut_0, pixel_2, &_S56);


        return;
    }

    float3 n_2 = normalize((((&kernelContext_4)->curGuide_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z))).xyz);
    float3 albedo_1 = float3((&kernelContext_4)->albedoDepth_0[_S54], (&kernelContext_4)->albedoDepth_0[_S54 + 1U], (&kernelContext_4)->albedoDepth_0[_S54 + 2U]);
    uint mi_0 = (_S53.y - 1U) * 44U;
    float _S57 = (&kernelContext_4)->materials_0[mi_0 + 6U];
    float _S58 = (&kernelContext_4)->materials_0[mi_0 + 7U];
    int2 _S59 = int2(_S51);

#line 86
    float4 _S60 = (((&kernelContext_4)->texSpecOut_0).read(vec<uint,2>(((_S59)).xy)));
    float _S61 = _S60.w;

#line 87
    float metallic_1;

#line 87
    float rough_1;

#line 87
    if(_S61 >= 0.0f)
    {
        uint packedRM_0 = uint(round(_S61));
        float _S62 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 90
        metallic_1 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 90
        rough_1 = _S62;

#line 87
    }
    else
    {

#line 87
        metallic_1 = _S57;

#line 87
        rough_1 = _S58;

#line 87
    }

#line 93
    float transmission_1 = (&kernelContext_4)->materials_0[mi_0 + 8U];
    float _S63 = max((&kernelContext_4)->materials_0[mi_0 + 9U], 1.0010000467300415f);
    float coat_1 = (&kernelContext_4)->materials_0[mi_0 + 15U];

#line 95
    float _S64 = pf_0(2U, &kernelContext_4);

#line 95
    float _S65 = pf_0(59U, &kernelContext_4);

#line 102
    float2 _S66 = float2(_S51);

#line 101
    thread float3 rayOrg_0;

#line 101
    thread float3 camDir_1;

#line 101
    float3 _S67 = pixelRay_0(_S66 + float2(0.5f) , w_1, h_2, _S64, float(w_1) / float(h_2) * max(_S65, 9.9999997473787516e-05f), ((&kernelContext_4)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_4);


    float3 p_2 = rayOrg_0 + _S67 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S67;

#line 105
    uint _S68 = recvMask_0(_S55 - 1U, &kernelContext_4);


    uint frameIdx_0 = (&kernelContext_4)->params_0[4U];

#line 114
    float2 bn_0 = rcBlueNoise2_0(_S51, frameIdx_0, 7U);
    float _S69 = bn_0.x * 6.2831854820251465f;

#line 115
    uint seed_0 = pixel_2 * 2246822519U + frameIdx_0 * 3266489917U + 668265263U;

#line 115
    uint selLi_0 = centerR_0.lightIdx_0;

#line 115
    float selPHat_0 = centerR_0.pHat_0;

#line 115
    uint k_0 = 0U;

#line 115
    uint validNeighbors_0 = 0U;

#line 115
    uint totalM_0 = centerR_0.M_0;

#line 115
    float canonicalMis_0 = 1.0f;

#line 115
    float wSum_0 = 0.0f;

#line 124
    for(;;)
    {

#line 124
        if(k_0 < 4U)
        {
        }
        else
        {

#line 124
            break;
        }
        float _S70 = float(k_0);

#line 126
        float ang_0 = _S69 + _S70 * 1.5707963705062866f;

        int2 _S71 = int2(round(_S66 + float2(cos(ang_0), sin(ang_0)) * float2((14.0f * sqrt(fract(bn_0.y + _S70 * 0.25f)))) ));
        int _S72 = _S71.x;

#line 129
        if(_S72 < int(0))
        {

#line 129
            _S49 = true;

#line 129
        }
        else
        {

#line 129
            _S49 = (_S71.y) < int(0);

#line 129
        }

#line 129
        bool _S73;

#line 129
        if(_S49)
        {

#line 129
            _S73 = true;

#line 129
        }
        else
        {

#line 129
            _S73 = _S72 >= int(w_1);

#line 129
        }

#line 129
        bool _S74;

#line 129
        if(_S73)
        {

#line 129
            _S74 = true;

#line 129
        }
        else
        {

#line 129
            _S74 = (_S71.y) >= int(h_2);

#line 129
        }

#line 129
        if(_S74)
        {

#line 130
            k_0 = k_0 + 1U;

#line 124
            continue;
        }

#line 124
        bool _S75;

#line 131
        if(_S72 == int(_S48))
        {

#line 131
            _S75 = (_S71.y) == int(_S50);

#line 131
        }
        else
        {

#line 131
            _S75 = false;

#line 131
        }

#line 131
        if(_S75)
        {

#line 132
            k_0 = k_0 + 1U;

#line 124
            continue;
        }

#line 134
        int3 _S76 = int3(_S71, int(0));
        if(((((&kernelContext_4)->curIds_0).read(vec<uint,2>(((_S76)).xy), uint(((_S76)).z)).xy).x) != _S55)
        {

#line 136
            k_0 = k_0 + 1U;

#line 124
            continue;
        }

#line 137
        float4 nG_0 = (((&kernelContext_4)->curGuide_0).read(vec<uint,2>(((_S76)).xy), uint(((_S76)).z)));
        float _S77 = nG_0.w;

#line 138
        bool _S78;

#line 138
        if(_S77 <= 0.0f)
        {

#line 138
            _S78 = true;

#line 138
        }
        else
        {

#line 138
            _S78 = (abs(_S77 - depth_0)) > (max(0.059999998658895493f * depth_0, 0.039999999105930328f));

#line 138
        }

#line 138
        bool _S79;

#line 138
        if(_S78)
        {

#line 138
            _S79 = true;

#line 138
        }
        else
        {

#line 138
            _S79 = (dot(normalize(nG_0.xyz), n_2)) < 0.87999999523162842f;

#line 138
        }

#line 138
        if(_S79)
        {

#line 139
            k_0 = k_0 + 1U;

#line 124
            continue;
        }

#line 142
        RcDiReservoir_0 nr_0 = rcLoadReservoir_0((&kernelContext_4)->tempReservoirs_0, uint(_S71.y) * w_1 + uint(_S72));
        if((nr_0.M_0) == 0U)
        {

#line 144
            k_0 = k_0 + 1U;

#line 124
            continue;
        }

#line 146
        uint _S80 = min(nr_0.M_0, 20U);
        uint _S81 = validNeighbors_0 + 1U;
        uint totalM_1 = totalM_0 + _S80;

        thread float pHatC_of_n_0 = 0.0f;

#line 150
        bool _S82;
        if((nr_0.lightIdx_0) < lightCount_0)
        {

#line 151
            _S82 = (nr_0.W_0) > 0.0f;

#line 151
        }
        else
        {

#line 151
            _S82 = false;

#line 151
        }

#line 151
        if(_S82)
        {
            thread float3 cd_0;

#line 153
            thread float3 cs_0;

#line 153
            thread float3 wi_2;
            thread float dist_2;
            rcEvalDirectLight_0((&kernelContext_4)->lights_0, nr_0.lightIdx_0, _S68, p_2, n_2, wo_1, albedo_1, metallic_1, rough_1, transmission_1, _S63, coat_1, &cd_0, &cs_0, &wi_2, &dist_2, &pHatC_of_n_0);

#line 151
        }

#line 159
        float _S83 = max(float(centerR_0.M_0), 1.0f);
        float fNM_0 = float(_S80);

#line 160
        float mNeighbor_0;

        if(pHatC_of_n_0 > 1.00000001168609742e-07f)
        {

#line 162
            float _S84 = fNM_0 * nr_0.pHat_0;

#line 162
            mNeighbor_0 = _S84 / max(_S84 + _S83 * pHatC_of_n_0, 1.00000001168609742e-07f);

#line 162
        }
        else
        {

#line 162
            mNeighbor_0 = 0.0f;

#line 162
        }

#line 162
        float canonicalMis_1;


        if((centerR_0.pHat_0) > 1.00000001168609742e-07f)
        {
            float _S85 = _S83 * centerR_0.pHat_0;

#line 167
            canonicalMis_1 = canonicalMis_0 + _S85 / max(_S85 + fNM_0 * nr_0.pHat_0, 1.00000001168609742e-07f);

#line 165
        }
        else
        {

#line 165
            canonicalMis_1 = canonicalMis_0;

#line 165
        }

#line 171
        float wN_0 = mNeighbor_0 * pHatC_of_n_0 * nr_0.W_0;
        float wSum_1 = wSum_0 + wN_0;
        uint seed_1 = rcPcg_0(seed_0 + k_0 * 997U);
        float uS_0 = float(seed_1 >> 8U) * 5.9604644775390625e-08f;

#line 174
        bool _S86;
        if(wN_0 > 0.0f)
        {

#line 175
            _S86 = (uS_0 * wSum_1) < wN_0;

#line 175
        }
        else
        {

#line 175
            _S86 = false;

#line 175
        }

#line 175
        float selPHat_1;

#line 175
        uint selLi_1;

#line 175
        if(_S86)
        {

#line 175
            selLi_1 = nr_0.lightIdx_0;

#line 175
            selPHat_1 = pHatC_of_n_0;

#line 175
        }
        else
        {

#line 175
            selLi_1 = selLi_0;

#line 175
            selPHat_1 = selPHat_0;

#line 175
        }

#line 175
        seed_0 = seed_1;

#line 175
        selLi_0 = selLi_1;

#line 175
        selPHat_0 = selPHat_1;

#line 175
        validNeighbors_0 = _S81;

#line 175
        totalM_0 = totalM_1;

#line 175
        canonicalMis_0 = canonicalMis_1;

#line 175
        wSum_0 = wSum_1;

#line 124
        k_0 = k_0 + 1U;

#line 124
    }

#line 183
    float wCanon_0 = canonicalMis_0 * centerR_0.pHat_0 * centerR_0.W_0;
    float wSum_2 = wSum_0 + wCanon_0;

    float uC_0 = float((rcPcg_0(seed_0 + 524287U)) >> 8U) * 5.9604644775390625e-08f;
    if(wCanon_0 > 0.0f)
    {

#line 187
        _S49 = (uC_0 * wSum_2) < wCanon_0;

#line 187
    }
    else
    {

#line 187
        _S49 = false;

#line 187
    }

#line 187
    if(_S49)
    {

#line 187
        selLi_0 = centerR_0.lightIdx_0;

#line 187
        selPHat_0 = centerR_0.pHat_0;

#line 187
    }

#line 193
    float normDiv_0 = float(validNeighbors_0 + 1U);
    thread RcDiReservoir_0 finalR_0;
    (&finalR_0)->lightIdx_0 = selLi_0;
    (&finalR_0)->pHat_0 = selPHat_0;
    (&finalR_0)->M_0 = min(totalM_0, 20U);
    if(selPHat_0 > 1.00000001168609742e-07f)
    {

#line 198
        _S49 = wSum_2 > 0.0f;

#line 198
    }
    else
    {

#line 198
        _S49 = false;

#line 198
    }

#line 198
    if(_S49)
    {

#line 198
        selPHat_0 = wSum_2 / (normDiv_0 * selPHat_0);

#line 198
    }
    else
    {

#line 198
        selPHat_0 = 0.0f;

#line 198
    }

#line 198
    (&finalR_0)->W_0 = selPHat_0;


    float3 _S87 = float3(0.0f) ;

    if(((&finalR_0)->lightIdx_0) < lightCount_0)
    {

#line 203
        _S49 = ((&finalR_0)->W_0) > 0.0f;

#line 203
    }
    else
    {

#line 203
        _S49 = false;

#line 203
    }

#line 203
    float3 addDiff_0;

#line 203
    float3 addSpec_0;

#line 203
    if(_S49)
    {
        thread float3 cd_1;

#line 205
        thread float3 cs_1;

#line 205
        thread float3 wi_3;
        thread float dist_3;

#line 206
        thread float pH_0;
        rcEvalDirectLight_0((&kernelContext_4)->lights_0, (&finalR_0)->lightIdx_0, _S68, p_2, n_2, wo_1, albedo_1, metallic_1, rough_1, transmission_1, _S63, coat_1, &cd_1, &cs_1, &wi_3, &dist_3, &pH_0);
        if(pH_0 > 1.00000001168609742e-07f)
        {

#line 208
            float _S88 = shadowSimple_0(p_2 + n_2 * float3(max(depth_0 * 0.001500000013038516f, 0.001500000013038516f)) , wi_3, dist_3 * 0.99900001287460327f, &kernelContext_4);



            if(_S88 > 0.0f)
            {

                float3 _S89 = cs_1 * float3(((&finalR_0)->W_0 * _S88)) ;

#line 215
                addDiff_0 = cd_1 * float3(((&finalR_0)->W_0 * _S88)) ;

#line 215
                addSpec_0 = _S89;

#line 212
            }
            else
            {

#line 220
                (&finalR_0)->W_0 = 0.0f;

#line 220
                addDiff_0 = _S87;

#line 220
                addSpec_0 = _S87;

#line 212
            }

#line 208
        }
        else
        {

#line 208
            addDiff_0 = _S87;

#line 208
            addSpec_0 = _S87;

#line 208
        }

#line 203
    }
    else
    {

#line 203
        addDiff_0 = _S87;

#line 203
        addSpec_0 = _S87;

#line 203
    }

#line 203
    thread RcDiReservoir_0 _S90 = finalR_0;

#line 203
    rcStoreReservoir_0((&kernelContext_4)->curReservoirsOut_0, pixel_2, &_S90);

#line 227
    if(any(addDiff_0 > _S87))
    {
        float4 _S91 = (((&kernelContext_4)->texDirectOut_0).read(vec<uint,2>(((_S59)).xy)));
        (&kernelContext_4)->texDirectOut_0.write(float4(_S91.xyz + addDiff_0, _S91.w),_S51);

#line 227
    }

#line 232
    if(any(addSpec_0 > _S87))
    {
        (&kernelContext_4)->texSpecOut_0.write(float4(_S60.xyz + addSpec_0, _S61),_S51);

#line 232
    }

#line 237
    if((&kernelContext_4)->params_0[47U] == 0U)
    {
        uint _S92 = 3U * pixel_2;

#line 239
        float device* _S93 = (&kernelContext_4)->beautyOut_0+_S92;

#line 239
        float _S94 = addDiff_0.x;

#line 239
        float _S95 = addSpec_0.x;

#line 239
        *_S93 = *_S93 + (_S94 + _S95);
        float device* _S96 = (&kernelContext_4)->beautyOut_0+(_S92 + 1U);

#line 240
        float _S97 = addDiff_0.y;

#line 240
        float _S98 = addSpec_0.y;

#line 240
        *_S96 = *_S96 + (_S97 + _S98);
        float device* _S99 = (&kernelContext_4)->beautyOut_0+(_S92 + 2U);

#line 241
        float _S100 = addDiff_0.z;

#line 241
        float _S101 = addSpec_0.z;

#line 241
        *_S99 = *_S99 + (_S100 + _S101);
        if((&kernelContext_4)->params_0[12U] != 0U)
        {
            uint lo_0 = 89U * pixel_2;
            float device* _S102 = (&kernelContext_4)->lightingOut_0+lo_0;

#line 245
            *_S102 = *_S102 + _S94;
            float device* _S103 = (&kernelContext_4)->lightingOut_0+(lo_0 + 1U);

#line 246
            *_S103 = *_S103 + _S97;
            float device* _S104 = (&kernelContext_4)->lightingOut_0+(lo_0 + 2U);

#line 247
            *_S104 = *_S104 + _S100;
            float device* _S105 = (&kernelContext_4)->lightingOut_0+(lo_0 + 6U);

#line 248
            *_S105 = *_S105 + _S95;
            float device* _S106 = (&kernelContext_4)->lightingOut_0+(lo_0 + 7U);

#line 249
            *_S106 = *_S106 + _S98;
            float device* _S107 = (&kernelContext_4)->lightingOut_0+(lo_0 + 8U);

#line 250
            *_S107 = *_S107 + _S101;

#line 242
        }

#line 237
    }

#line 253
    return;
}

