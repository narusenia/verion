#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 139 "shaders/aerion/volume_march.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* albedoDepth_0;
    uint device* lights_0;
    float device* color_0;
};


#line 20
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 20
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 7 "shaders/include/volume.slang"
float volF_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 7
    return (as_type<float>((kernelContext_1->lights_0[i_1])));
}


#line 9
float3 volToGrid_0(uint h_0, float3 p_0, float w_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 g_0;

#line 11
    uint r_0 = 0U;
    for(;;)
    {

#line 12
        if(r_0 < 3U)
        {
        }
        else
        {

#line 12
            break;
        }

#line 12
        uint _S1 = r_0;
        uint _S2 = h_0 + 4U * r_0;

#line 13
        float _S3 = volF_0(_S2, kernelContext_2);

#line 13
        float _S4 = _S3 * p_0.x;

#line 13
        float _S5 = volF_0(_S2 + 1U, kernelContext_2);

#line 13
        float _S6 = _S4 + _S5 * p_0.y;

#line 13
        float _S7 = volF_0(_S2 + 2U, kernelContext_2);

#line 13
        float _S8 = _S6 + _S7 * p_0.z;

#line 13
        float _S9 = volF_0(_S2 + 3U, kernelContext_2);

#line 13
        g_0[_S1] = _S8 + _S9 * w_0;

#line 12
        r_0 = r_0 + 1U;

#line 12
    }

    return g_0;
}

uint3 volRes_0(uint h_1, KernelContext_0 thread* kernelContext_3)
{

#line 17
    return uint3(kernelContext_3->lights_0[h_1 + 12U], kernelContext_3->lights_0[h_1 + 13U], kernelContext_3->lights_0[h_1 + 14U]);
}


bool volInterval_0(uint h_2, float3 o_0, float3 d_0, float tMin_0, float tMax_0, float thread* t0_0, float thread* t1_0, KernelContext_0 thread* kernelContext_4)
{

#line 21
    float3 _S10 = volToGrid_0(h_2, o_0, 1.0f, kernelContext_4);

#line 21
    float3 _S11 = volToGrid_0(h_2, d_0, 0.0f, kernelContext_4);

#line 26
    float3 inv_0 = float3(1.0f)  / select(_S11, float3(9.999999960041972e-13f) , (abs(_S11)) < (float3(9.999999960041972e-13f) ));
    float3 ta_0 = (float3(-0.5f)  - _S10) * inv_0;

#line 27
    uint3 _S12 = volRes_0(h_2, kernelContext_4);
    float3 tb_0 = (float3(_S12) - float3(0.5f)  - _S10) * inv_0;
    float3 _S13 = min(ta_0, tb_0);
    float3 _S14 = max(ta_0, tb_0);
    *t0_0 = max(tMin_0, max(_S13.x, max(_S13.y, _S13.z)));
    float _S15 = min(tMax_0, min(_S14.x, min(_S14.y, _S14.z)));

#line 32
    *t1_0 = _S15;
    return (*t0_0) < _S15;
}


#line 23 "shaders/aerion/volume_march.slang"
bool volSpan_0(float3 o_1, float3 d_1, float tMax_1, float thread* tA_0, float thread* tB_0, KernelContext_0 thread* kernelContext_5)
{
    *tA_0 = tMax_1;
    *tB_0 = 0.0f;

#line 26
    uint i_2 = 0U;
    for(;;)
    {

#line 27
        if(i_2 < (kernelContext_5->params_0)[int(19)])
        {
        }
        else
        {

#line 27
            break;
        }
        thread float t0_1;

#line 29
        thread float t1_1;

#line 29
        bool _S16 = volInterval_0(kernelContext_5->params_0[int(18)] + 32U * i_2, o_1, d_1, 0.0f, tMax_1, &t0_1, &t1_1, kernelContext_5);
        if(_S16)
        {
            *tA_0 = min(*tA_0, t0_1);
            *tB_0 = max(*tB_0, t1_1);

#line 30
        }

#line 27
        i_2 = i_2 + 1U;

#line 27
    }

#line 36
    return (*tA_0) < (*tB_0);
}


#line 75 "shaders/include/volume.slang"
float volGrid_0(uint off_0, uint3 res_0, float3 g_1, uint stride_0, uint c_0, KernelContext_0 thread* kernelContext_6)
{

#line 75
    uint3 _S17 = uint3(1U) ;

    uint3 _S18 = res_0 - _S17;

#line 77
    float3 _S19 = clamp(g_1, float3(0.0f) , float3(_S18));
    uint3 _S20 = min(uint3(_S19), _S18);
    uint3 _S21 = min(_S20 + _S17, _S18);
    float3 f_0 = _S19 - float3(_S20);
    uint sy_0 = res_0.x;
    uint sz_0 = sy_0 * res_0.y;
    uint _S22 = _S20.x;

#line 83
    uint _S23 = _S20.y * sy_0;

#line 83
    uint _S24 = _S22 + _S23;

#line 83
    uint _S25 = _S20.z * sz_0;

#line 83
    float _S26 = volF_0(off_0 + stride_0 * (_S24 + _S25) + c_0, kernelContext_6);

#line 83
    uint _S27 = _S21.x;

#line 83
    uint _S28 = _S27 + _S23;

#line 83
    float _S29 = volF_0(off_0 + stride_0 * (_S28 + _S25) + c_0, kernelContext_6);

#line 83
    float _S30 = f_0.x;

#line 83
    float c00_0 = mix(_S26, _S29, _S30);
    uint _S31 = _S21.y * sy_0;

#line 84
    uint _S32 = _S22 + _S31;

#line 84
    float _S33 = volF_0(off_0 + stride_0 * (_S32 + _S25) + c_0, kernelContext_6);

#line 84
    uint _S34 = _S27 + _S31;

#line 84
    float _S35 = volF_0(off_0 + stride_0 * (_S34 + _S25) + c_0, kernelContext_6);

#line 84
    float c10_0 = mix(_S33, _S35, _S30);
    uint _S36 = _S21.z * sz_0;

#line 85
    float _S37 = volF_0(off_0 + stride_0 * (_S24 + _S36) + c_0, kernelContext_6);

#line 85
    float _S38 = volF_0(off_0 + stride_0 * (_S28 + _S36) + c_0, kernelContext_6);

#line 85
    float c01_0 = mix(_S37, _S38, _S30);

#line 85
    float _S39 = volF_0(off_0 + stride_0 * (_S32 + _S36) + c_0, kernelContext_6);

#line 85
    float _S40 = volF_0(off_0 + stride_0 * (_S34 + _S36) + c_0, kernelContext_6);

    float _S41 = f_0.y;

#line 87
    return mix(mix(c00_0, c10_0, _S41), mix(c01_0, mix(_S39, _S40, _S30), _S41), f_0.z);
}


#line 100
float avg3_0(float3 v_0)
{

#line 100
    return (v_0.x + v_0.y + v_0.z) * 0.3333333432674408f;
}


#line 91
struct VolPoint_0
{
    float3 sigS_0;
    float3 sigA_0;
    float3 emit_0;
    float gW_0;
    float sW_0;
};



VolPoint_0 volAt_0(uint base_0, uint count_0, float3 p_1, bool withEmission_0, KernelContext_0 thread* kernelContext_7)
{
    float3 _S42 = float3(0.0f) ;

#line 104
    thread VolPoint_0 v_1;

#line 104
    (&v_1)->sigS_0 = _S42;

#line 104
    (&v_1)->sigA_0 = _S42;

#line 104
    (&v_1)->emit_0 = _S42;

#line 104
    (&v_1)->gW_0 = 0.0f;

#line 104
    (&v_1)->sW_0 = 0.0f;

#line 104
    uint i_3 = 0U;
    for(;;)
    {

#line 105
        if(i_3 < count_0)
        {
        }
        else
        {

#line 105
            break;
        }
        uint h_3 = base_0 + 32U * i_3;

#line 107
        float3 _S43 = volToGrid_0(h_3, p_1, 1.0f, kernelContext_7);

#line 107
        uint3 _S44 = volRes_0(h_3, kernelContext_7);

#line 107
        bool _S45;


        if(any(_S43 < (float3(-0.5f) )))
        {

#line 110
            _S45 = true;

#line 110
        }
        else
        {

#line 110
            _S45 = any(_S43 > (float3(_S44) - float3(0.5f) ));

#line 110
        }

#line 110
        if(_S45)
        {

#line 111
            i_3 = i_3 + 1U;

#line 105
            continue;
        }

#line 105
        float _S46 = volGrid_0(kernelContext_7->lights_0[h_3 + 15U], _S44, _S43, 1U, 0U, kernelContext_7);

#line 105
        float _S47 = volF_0(h_3 + 18U, kernelContext_7);

#line 105
        float _S48 = volF_0(h_3 + 19U, kernelContext_7);

#line 105
        float _S49 = volF_0(h_3 + 20U, kernelContext_7);

#line 105
        float3 _S50 = float3(_S46) ;

#line 113
        float3 sS_0 = _S50 * float3(_S47, _S48, _S49);
        (&v_1)->sigS_0 = (&v_1)->sigS_0 + sS_0;

#line 114
        float _S51 = volF_0(h_3 + 21U, kernelContext_7);

#line 114
        float _S52 = volF_0(h_3 + 22U, kernelContext_7);

#line 114
        float _S53 = volF_0(h_3 + 23U, kernelContext_7);
        (&v_1)->sigA_0 = (&v_1)->sigA_0 + _S50 * float3(_S51, _S52, _S53);
        float _S54 = avg3_0(sS_0);

#line 116
        float _S55 = volF_0(h_3 + 24U, kernelContext_7);

#line 116
        (&v_1)->gW_0 = (&v_1)->gW_0 + _S54 * _S55;
        (&v_1)->sW_0 = (&v_1)->sW_0 + _S54;
        if(!withEmission_0)
        {

#line 119
            i_3 = i_3 + 1U;

#line 105
            continue;
        }

#line 120
        uint _S56 = h_3 + 16U;

#line 120
        if(kernelContext_7->lights_0[_S56] != 0U)
        {

#line 120
            float _S57 = volF_0(h_3 + 27U, kernelContext_7);

#line 120
            float _S58 = volGrid_0(kernelContext_7->lights_0[_S56] - 1U, _S44, _S43, 1U, 0U, kernelContext_7);


            float x_0 = clamp(_S58 / max(_S57, 9.99999968265522539e-21f), 0.0f, 1.0f) * 63.0f;
            uint _S59 = min(uint(x_0), 62U);
            uint tb_1 = kernelContext_7->lights_0[h_3 + 26U] - 1U + 3U * _S59;

#line 125
            float _S60 = volF_0(tb_1, kernelContext_7);

#line 125
            float _S61 = volF_0(tb_1 + 1U, kernelContext_7);

#line 125
            float _S62 = volF_0(tb_1 + 2U, kernelContext_7);
            float3 a_0 = float3(_S60, _S61, _S62);

#line 126
            float _S63 = volF_0(tb_1 + 3U, kernelContext_7);

#line 126
            float _S64 = volF_0(tb_1 + 4U, kernelContext_7);

#line 126
            float _S65 = volF_0(tb_1 + 5U, kernelContext_7);

            (&v_1)->emit_0 = (&v_1)->emit_0 + mix(a_0, float3(_S63, _S64, _S65), float3((x_0 - float(_S59))) );

#line 120
        }

#line 130
        uint _S66 = h_3 + 17U;

#line 130
        if(kernelContext_7->lights_0[_S66] != 0U)
        {
            uint eo_0 = kernelContext_7->lights_0[_S66] - 1U;

#line 132
            float _S67 = volF_0(h_3 + 28U, kernelContext_7);

#line 132
            float _S68 = volGrid_0(eo_0, _S44, _S43, 3U, 0U, kernelContext_7);

#line 132
            float _S69 = volGrid_0(eo_0, _S44, _S43, 3U, 1U, kernelContext_7);

#line 132
            float _S70 = volGrid_0(eo_0, _S44, _S43, 3U, 2U, kernelContext_7);
            (&v_1)->emit_0 = (&v_1)->emit_0 + float3(_S67)  * float3(_S68, _S69, _S70);

#line 130
        }

#line 105
        i_3 = i_3 + 1U;

#line 105
    }

#line 136
    return v_1;
}



float hgPhase_0(float g_2, float c_1)
{
    float _S71 = g_2 * g_2;

#line 143
    float den_0 = 1.0f + _S71 - 2.0f * g_2 * c_1;
    return (1.0f - _S71) / (12.566370964050293f * den_0 * sqrt(max(den_0, 9.999999960041972e-13f)));
}


#line 39 "shaders/aerion/volume_march.slang"
float3 shadowTr_0(float3 x_1, float3 wi_0, float dist_0, KernelContext_0 thread* kernelContext_8)
{
    thread float tA_1;

#line 41
    thread float tB_1;

#line 41
    bool _S72 = volSpan_0(x_1, wi_0, dist_0, &tA_1, &tB_1, kernelContext_8);
    if(!_S72)
    {

#line 43
        return float3(1.0f) ;
    }

#line 44
    uint n_0 = kernelContext_8->params_0[int(24)];
    float _S73 = (tB_1 - tA_1) / float(n_0);
    float3 _S74 = float3(0.0f) ;

#line 46
    uint k_0 = 0U;

#line 46
    float3 tau_0 = _S74;
    for(;;)
    {

#line 47
        if(k_0 < n_0)
        {
        }
        else
        {

#line 47
            break;
        }

#line 47
        VolPoint_0 _S75 = volAt_0(kernelContext_8->params_0[int(18)], kernelContext_8->params_0[int(19)], x_1 + wi_0 * float3((tA_1 + (float(k_0) + 0.5f) * _S73)) , false, kernelContext_8);


        float3 tau_1 = tau_0 + (_S75.sigS_0 + _S75.sigA_0) * float3(_S73) ;

#line 47
        k_0 = k_0 + 1U;

#line 47
        tau_0 = tau_1;

#line 47
    }

#line 52
    return exp(- tau_0);
}



[[kernel]] void volume_march(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(2)]], uint device* lights_1 [[buffer(1)]], float device* color_1 [[buffer(3)]])
{

#line 57
    thread KernelContext_0 kernelContext_9;

#line 57
    (&kernelContext_9)->params_0 = params_1;

#line 57
    (&kernelContext_9)->albedoDepth_0 = albedoDepth_1;

#line 57
    (&kernelContext_9)->lights_0 = lights_1;

#line 57
    (&kernelContext_9)->color_0 = color_1;

    uint w_1 = params_1[int(0)];
    uint h_4 = params_1[int(1)];
    uint _S76 = tid_0.x;

#line 61
    bool _S77;

#line 61
    if(_S76 >= w_1)
    {

#line 61
        _S77 = true;

#line 61
    }
    else
    {

#line 61
        _S77 = (tid_0.y) >= h_4;

#line 61
    }

#line 61
    if(_S77)
    {

#line 62
        return;
    }

#line 63
    uint _S78 = tid_0.y;

#line 63
    uint pixel_0 = _S78 * w_1 + _S76;

#line 63
    float _S79 = pf_0(2U, &kernelContext_9);

    float _S80 = float(w_1);

#line 65
    float _S81 = float(h_4);

#line 65
    float aspect_0 = _S80 / _S81;
    float _S82 = float(_S76);

#line 66
    float _S83 = 2.0f * (_S82 + 0.5f) / _S80 - 1.0f;

#line 66
    float _S84 = pf_0(3U, &kernelContext_9);

#line 66
    float _S85 = (_S83 + _S84) * aspect_0 * _S79;

#line 66
    float _S86 = float(_S78);

#line 66
    float _S87 = 1.0f - 2.0f * (_S86 + 0.5f) / _S81;

#line 66
    float _S88 = pf_0(4U, &kernelContext_9);

#line 66
    float3 cd_0 = normalize(float3(_S85, (_S87 + _S88) * _S79, -1.0f));
    thread float3 org_0;

#line 67
    thread float3 dir_0;

#line 67
    uint r_1 = 0U;
    for(;;)
    {

#line 68
        if(r_1 < 3U)
        {
        }
        else
        {

#line 68
            break;
        }

#line 68
        uint _S89 = r_1;

        uint _S90 = 4U * r_1;

#line 70
        float _S91 = pf_0(8U + _S90, &kernelContext_9);

#line 70
        org_0[_S89] = _S91;

#line 70
        uint _S92 = r_1;

#line 70
        float _S93 = pf_0(5U + _S90, &kernelContext_9);
        float _S94 = _S93 * cd_0.x;

#line 71
        float _S95 = pf_0(6U + _S90, &kernelContext_9);

#line 71
        float _S96 = _S94 + _S95 * cd_0.y;

#line 71
        float _S97 = pf_0(7U + _S90, &kernelContext_9);

#line 71
        dir_0[_S92] = _S96 + _S97 * cd_0.z;

#line 68
        r_1 = r_1 + 1U;

#line 68
    }

#line 73
    dir_0 = normalize(dir_0);
    float depth_0 = (&kernelContext_9)->albedoDepth_0[4U * pixel_0 + 3U];

#line 74
    float tEnd_0;
    if(depth_0 > 9.9999997473787516e-06f)
    {

#line 75
        tEnd_0 = depth_0 / max(- cd_0.z, 9.9999997473787516e-05f);

#line 75
    }
    else
    {

#line 75
        tEnd_0 = 1.00000001504746622e+30f;

#line 75
    }
    thread float tA_2;

#line 76
    thread float tB_2;

#line 76
    bool _S98 = volSpan_0(org_0, dir_0, tEnd_0, &tA_2, &tB_2, &kernelContext_9);
    if(!_S98)
    {

#line 78
        return;
    }
    uint n_1 = (&kernelContext_9)->params_0[int(23)];
    float _S99 = (tB_2 - tA_2) / float(n_1);

    float _S100 = fract(52.982917785644531f * fract(0.067110560834407806f * _S82 + 0.0058371499180793762f * _S86));

#line 83
    float _S101 = pf_0(20U, &kernelContext_9);

#line 83
    float _S102 = pf_0(21U, &kernelContext_9);

#line 83
    float _S103 = pf_0(22U, &kernelContext_9);
    float3 _S104 = float3(_S101, _S102, _S103);
    float3 _S105 = float3(1.0f) ;
    float3 _S106 = float3(0.0f) ;

#line 86
    uint k_1 = 0U;

#line 86
    float3 tr_0 = _S105;

#line 86
    float3 radiance_0 = _S106;
    for(;;)
    {

#line 87
        if(k_1 < n_1)
        {
        }
        else
        {

#line 87
            break;
        }
        float3 x_2 = org_0 + dir_0 * float3((tA_2 + (float(k_1) + _S100) * _S99)) ;

#line 89
        VolPoint_0 _S107 = volAt_0((&kernelContext_9)->params_0[int(18)], (&kernelContext_9)->params_0[int(19)], x_2, true, &kernelContext_9);

        float3 sigT_0 = _S107.sigS_0 + _S107.sigA_0;

#line 91
        float3 _S108 = float3(0.0f) ;
        if(all(sigT_0 <= _S108))
        {

#line 92
            _S77 = all((_S107.emit_0) <= _S108);

#line 92
        }
        else
        {

#line 92
            _S77 = false;

#line 92
        }

#line 92
        if(_S77)
        {

#line 93
            k_1 = k_1 + 1U;

#line 87
            continue;
        }

#line 94
        if((_S107.sW_0) > 0.0f)
        {

#line 94
            tEnd_0 = _S107.gW_0 / _S107.sW_0;

#line 94
        }
        else
        {

#line 94
            tEnd_0 = 0.0f;

#line 94
        }
        float3 _S109 = _S107.emit_0 + _S107.sigS_0 * _S104;

#line 95
        uint li_0 = 0U;

#line 95
        float3 src_0 = _S109;
        for(;;)
        {

#line 96
            if(li_0 < ((&kernelContext_9)->params_0)[int(17)])
            {
            }
            else
            {

#line 96
                break;
            }
            uint o_2 = 16U * li_0;
            uint kind_0 = (&kernelContext_9)->lights_0[o_2];
            if(kind_0 == 3U)
            {

#line 101
                li_0 = li_0 + 1U;

#line 96
                continue;
            }

#line 102
            float3 col_0 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 1U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 2U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 3U])))) * float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 5U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 6U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 7U]))));

#line 103
            float dist_1;

#line 103
            float3 wi_1;

#line 103
            float3 col_1;


            if(kind_0 == 1U)
            {

#line 106
                wi_1 = - normalize(vec_0);

#line 106
                dist_1 = 1.00000001504746622e+30f;

#line 106
                col_1 = col_0;

#line 106
            }
            else
            {

#line 113
                float3 toL_0 = vec_0 - x_2;
                float _S110 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                float dist_2 = sqrt(_S110);
                float3 wi_2 = toL_0 / float3(dist_2) ;
                float3 col_2 = col_0 / float3(_S110) ;
                if(kind_0 == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 8U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 9U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 11U]))) + (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 12U]))));

#line 121
                    wi_1 = col_2 * float3((att_0 * att_0)) ;

#line 118
                }
                else
                {

#line 118
                    wi_1 = col_2;

#line 118
                }

#line 102
                float3 _S111 = wi_1;

#line 102
                wi_1 = wi_2;

#line 102
                dist_1 = dist_2;

#line 102
                col_1 = _S111;



            }

#line 106
            float3 src_1;

#line 125
            if(any(col_1 > _S108))
            {

#line 126
                float3 _S112 = _S107.sigS_0 * float3(hgPhase_0(tEnd_0, dot(dir_0, wi_1)))  * col_1;

#line 126
                float3 _S113 = shadowTr_0(x_2, wi_1, dist_1, &kernelContext_9);

#line 126
                src_1 = src_0 + _S112 * _S113;

#line 125
            }
            else
            {

#line 125
                src_1 = src_0;

#line 125
            }

#line 125
            src_0 = src_1;

#line 96
            li_0 = li_0 + 1U;

#line 96
        }

#line 96
        float3 _S114 = float3(_S99) ;

#line 129
        float3 stepTr_0 = exp(- sigT_0 * _S114);

        float3 radiance_1 = radiance_0 + tr_0 * src_0 * select(_S114, (_S105 - stepTr_0) / max(sigT_0, float3(9.99999997475242708e-07f) ), sigT_0 > (float3(9.99999997475242708e-07f) ));
        float3 tr_1 = tr_0 * stepTr_0;
        if((max(tr_1.x, max(tr_1.y, tr_1.z))) < 0.0010000000474974513f)
        {

#line 133
            tr_0 = _S106;

#line 133
            radiance_0 = radiance_1;


            break;
        }

#line 136
        tr_0 = tr_1;

#line 136
        radiance_0 = radiance_1;

#line 87
        k_1 = k_1 + 1U;

#line 87
    }

#line 139
    uint _S115 = 3U * pixel_0;

#line 139
    uint _S116 = _S115 + 1U;

#line 139
    uint _S117 = _S115 + 2U;

#line 139
    float3 c_2 = float3(*((&kernelContext_9)->color_0+_S115), *((&kernelContext_9)->color_0+_S116), *((&kernelContext_9)->color_0+_S117)) * tr_0 + radiance_0;
    *((&kernelContext_9)->color_0+_S115) = c_2.x;
    *((&kernelContext_9)->color_0+_S116) = c_2.y;
    *((&kernelContext_9)->color_0+_S117) = c_2.z;
    return;
}

