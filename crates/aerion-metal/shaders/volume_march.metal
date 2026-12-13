#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 150 "shaders/aerion/volume_march.slang"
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


#line 18
float3 volToGrid_0(uint h_0, float3 p_0, float w_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 g_0;

#line 20
    uint r_0 = 0U;
    for(;;)
    {

#line 21
        if(r_0 < 3U)
        {
        }
        else
        {

#line 21
            break;
        }

#line 21
        uint _S1 = r_0;
        uint _S2 = h_0 + 4U * r_0;

#line 22
        float _S3 = volF_0(_S2, kernelContext_2);

#line 22
        float _S4 = _S3 * p_0.x;

#line 22
        float _S5 = volF_0(_S2 + 1U, kernelContext_2);

#line 22
        float _S6 = _S4 + _S5 * p_0.y;

#line 22
        float _S7 = volF_0(_S2 + 2U, kernelContext_2);

#line 22
        float _S8 = _S6 + _S7 * p_0.z;

#line 22
        float _S9 = volF_0(_S2 + 3U, kernelContext_2);

#line 22
        g_0[_S1] = _S8 + _S9 * w_0;

#line 21
        r_0 = r_0 + 1U;

#line 21
    }

    return g_0;
}

uint3 volRes_0(uint h_1, KernelContext_0 thread* kernelContext_3)
{

#line 26
    return uint3(kernelContext_3->lights_0[h_1 + 12U], kernelContext_3->lights_0[h_1 + 13U], kernelContext_3->lights_0[h_1 + 14U]);
}


bool volInterval_0(uint h_2, float3 o_0, float3 d_0, float tMin_0, float tMax_0, float thread* t0_0, float thread* t1_0, KernelContext_0 thread* kernelContext_4)
{

#line 30
    float3 _S10 = volToGrid_0(h_2, o_0, 1.0f, kernelContext_4);

#line 30
    float3 _S11 = volToGrid_0(h_2, d_0, 0.0f, kernelContext_4);

#line 35
    float3 inv_0 = float3(1.0f)  / select(_S11, float3(9.999999960041972e-13f) , (abs(_S11)) < (float3(9.999999960041972e-13f) ));
    float3 ta_0 = (float3(-0.5f)  - _S10) * inv_0;

#line 36
    uint3 _S12 = volRes_0(h_2, kernelContext_4);
    float3 tb_0 = (float3(_S12) - float3(0.5f)  - _S10) * inv_0;
    float3 _S13 = min(ta_0, tb_0);
    float3 _S14 = max(ta_0, tb_0);
    *t0_0 = max(tMin_0, max(_S13.x, max(_S13.y, _S13.z)));
    float _S15 = min(tMax_0, min(_S14.x, min(_S14.y, _S14.z)));

#line 41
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
        bool _S16 = volInterval_0(kernelContext_5->params_0[int(18)] + 48U * i_2, o_1, d_1, 0.0f, tMax_1, &t0_1, &t1_1, kernelContext_5);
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


#line 83 "shaders/include/volume.slang"
float volVoxel_0(uint off_0, uint brickOff_0, uint3 res_0, uint3 nb_0, uint3 p_1, uint stride_0, uint c_0, float emptyVal_0, KernelContext_0 thread* kernelContext_6)
{
    if(brickOff_0 == 0U)
    {

#line 85
        float _S17 = volF_0(off_0 + stride_0 * (p_1.x + res_0.x * (p_1.y + res_0.y * p_1.z)) + c_0, kernelContext_6);

        return _S17;
    }
    uint3 b_0 = p_1 >> (uint3(3U) );
    uint slot_0 = kernelContext_6->lights_0[brickOff_0 - 1U + b_0.x + nb_0.x * (b_0.y + nb_0.y * b_0.z)];
    if(slot_0 == 4294967295U)
    {
        return emptyVal_0;
    }

#line 93
    float _S18 = volF_0(off_0 + stride_0 * ((slot_0 << 9U) + ((((p_1.x) & 7U) | (((p_1.y) & 7U) << 3U)) | (((p_1.z) & 7U) << 6U))) + c_0, kernelContext_6);


    return _S18;
}


float volGrid_0(uint off_1, uint brickOff_1, uint3 res_1, float3 g_1, uint stride_1, uint c_1, float emptyVal_1, KernelContext_0 thread* kernelContext_7)
{

#line 100
    uint3 _S19 = uint3(1U) ;

    uint3 _S20 = res_1 - _S19;

#line 102
    float3 _S21 = clamp(g_1, float3(0.0f) , float3(_S20));
    uint3 _S22 = min(uint3(_S21), _S20);
    uint3 _S23 = min(_S22 + _S19, _S20);
    float3 f_0 = _S21 - float3(_S22);

#line 105
    uint3 _S24 = uint3(8U) ;
    uint3 nb_1 = (res_1 + _S24 - _S19) / _S24;
    uint _S25 = _S22.x;

#line 107
    uint _S26 = _S22.y;

#line 107
    uint _S27 = _S22.z;

#line 107
    float _S28 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S25, _S26, _S27), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 107
    uint _S29 = _S23.x;

#line 107
    float _S30 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S29, _S26, _S27), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 107
    float _S31 = f_0.x;

#line 107
    float c00_0 = mix(_S28, _S30, _S31);
    uint _S32 = _S23.y;

#line 108
    float _S33 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S25, _S32, _S27), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 108
    float _S34 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S29, _S32, _S27), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 108
    float c10_0 = mix(_S33, _S34, _S31);
    uint _S35 = _S23.z;

#line 109
    float _S36 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S25, _S26, _S35), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 109
    float _S37 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S29, _S26, _S35), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 109
    float c01_0 = mix(_S36, _S37, _S31);

#line 109
    float _S38 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S25, _S32, _S35), stride_1, c_1, emptyVal_1, kernelContext_7);

#line 109
    float _S39 = volVoxel_0(off_1, brickOff_1, res_1, nb_1, uint3(_S29, _S32, _S35), stride_1, c_1, emptyVal_1, kernelContext_7);

    float _S40 = f_0.y;

#line 111
    return mix(mix(c00_0, c10_0, _S40), mix(c01_0, mix(_S38, _S39, _S31), _S40), f_0.z);
}


#line 9
float volRemap_0(float x_0, float4 r_1)
{
    float _S41 = r_1.x;

#line 11
    bool _S42;

#line 11
    if(_S41 == 0.0f)
    {

#line 11
        _S42 = (r_1.y) == 1.0f;

#line 11
    }
    else
    {

#line 11
        _S42 = false;

#line 11
    }

#line 11
    if(_S42)
    {

#line 11
        _S42 = (r_1.z) == 1.0f;

#line 11
    }
    else
    {

#line 11
        _S42 = false;

#line 11
    }

#line 11
    if(_S42)
    {

#line 11
        _S42 = (r_1.w) == 0.0f;

#line 11
    }
    else
    {

#line 11
        _S42 = false;

#line 11
    }

#line 11
    if(_S42)
    {

#line 12
        return x_0;
    }

    return pow(max(x_0 - _S41, 0.0f) / max(r_1.y - _S41, 9.99999997475242708e-07f), max(r_1.z, 0.0010000000474974513f)) + r_1.w;
}


#line 136
float avg3_0(float3 v_0)
{

#line 136
    return (v_0.x + v_0.y + v_0.z) * 0.3333333432674408f;
}


#line 124
struct VolPoint_0
{
    float3 sigS_0;
    float3 sigA_0;
    float3 emit_0;
    float gW_0;
    float gBackW_0;
    float blendW_0;
    float msW_0;
    float sW_0;
};


#line 152
VolPoint_0 volAt_0(uint base_0, uint count_0, float3 p_2, bool withEmission_0, KernelContext_0 thread* kernelContext_8)
{
    float3 _S43 = float3(0.0f) ;

#line 154
    thread VolPoint_0 v_1;

#line 154
    (&v_1)->sigS_0 = _S43;

#line 154
    (&v_1)->sigA_0 = _S43;

#line 154
    (&v_1)->emit_0 = _S43;

#line 154
    (&v_1)->gW_0 = 0.0f;

#line 154
    (&v_1)->gBackW_0 = 0.0f;

#line 154
    (&v_1)->blendW_0 = 0.0f;

#line 154
    (&v_1)->msW_0 = 0.0f;

#line 154
    (&v_1)->sW_0 = 0.0f;

#line 154
    uint i_3 = 0U;
    for(;;)
    {

#line 155
        if(i_3 < count_0)
        {
        }
        else
        {

#line 155
            break;
        }
        uint h_3 = base_0 + 48U * i_3;

#line 157
        float3 _S44 = volToGrid_0(h_3, p_2, 1.0f, kernelContext_8);

#line 157
        uint3 _S45 = volRes_0(h_3, kernelContext_8);

#line 157
        bool _S46;


        if(any(_S44 < (float3(-0.5f) )))
        {

#line 160
            _S46 = true;

#line 160
        }
        else
        {

#line 160
            _S46 = any(_S44 > (float3(_S45) - float3(0.5f) ));

#line 160
        }

#line 160
        if(_S46)
        {

#line 161
            i_3 = i_3 + 1U;

#line 155
            continue;
        }

#line 162
        uint brickOff_2 = kernelContext_8->lights_0[h_3 + 42U];

#line 162
        float _S47 = volF_0(h_3 + 31U, kernelContext_8);

#line 162
        float _S48 = volF_0(h_3 + 32U, kernelContext_8);

#line 162
        float _S49 = volF_0(h_3 + 33U, kernelContext_8);

#line 162
        float _S50 = volF_0(h_3 + 34U, kernelContext_8);
        float4 dRemap_0 = float4(_S47, _S48, _S49, _S50);

#line 163
        float _S51 = volGrid_0(kernelContext_8->lights_0[h_3 + 15U], brickOff_2, _S45, _S44, 1U, 0U, 0.0f, kernelContext_8);
        float d_2 = volRemap_0(_S51, dRemap_0);
        float3 _S52 = float3(1.0f) ;
        uint _S53 = h_3 + 30U;

#line 166
        float3 scCol_0;

#line 166
        if(kernelContext_8->lights_0[_S53] != 0U)
        {
            uint sco_0 = kernelContext_8->lights_0[_S53] - 1U;

#line 168
            float _S54 = volGrid_0(sco_0, brickOff_2, _S45, _S44, 3U, 0U, 1.0f, kernelContext_8);

#line 168
            float _S55 = volGrid_0(sco_0, brickOff_2, _S45, _S44, 3U, 1U, 1.0f, kernelContext_8);

#line 168
            float _S56 = volGrid_0(sco_0, brickOff_2, _S45, _S44, 3U, 2U, 1.0f, kernelContext_8);

#line 168
            scCol_0 = float3(_S54, _S55, _S56);

#line 166
        }
        else
        {

#line 166
            scCol_0 = _S52;

#line 166
        }

#line 166
        float _S57 = volF_0(h_3 + 18U, kernelContext_8);

#line 166
        float _S58 = volF_0(h_3 + 19U, kernelContext_8);

#line 166
        float _S59 = volF_0(h_3 + 20U, kernelContext_8);

#line 166
        float3 _S60 = float3(d_2) ;

#line 174
        float3 sS_0 = _S60 * float3(_S57, _S58, _S59) * scCol_0;
        float w_1 = avg3_0(sS_0);
        (&v_1)->sigS_0 = (&v_1)->sigS_0 + sS_0;

#line 176
        float _S61 = volF_0(h_3 + 21U, kernelContext_8);

#line 176
        float _S62 = volF_0(h_3 + 22U, kernelContext_8);

#line 176
        float _S63 = volF_0(h_3 + 23U, kernelContext_8);
        (&v_1)->sigA_0 = (&v_1)->sigA_0 + _S60 * float3(_S61, _S62, _S63);

#line 177
        float _S64 = volF_0(h_3 + 24U, kernelContext_8);
        (&v_1)->gW_0 = (&v_1)->gW_0 + w_1 * _S64;

#line 178
        float _S65 = volF_0(h_3 + 39U, kernelContext_8);
        (&v_1)->gBackW_0 = (&v_1)->gBackW_0 + w_1 * _S65;

#line 179
        float _S66 = volF_0(h_3 + 40U, kernelContext_8);
        (&v_1)->blendW_0 = (&v_1)->blendW_0 + w_1 * _S66;

#line 180
        float _S67 = volF_0(h_3 + 41U, kernelContext_8);
        (&v_1)->msW_0 = (&v_1)->msW_0 + w_1 * _S67;
        (&v_1)->sW_0 = (&v_1)->sW_0 + w_1;
        if(!withEmission_0)
        {

#line 184
            i_3 = i_3 + 1U;

#line 155
            continue;
        }

#line 185
        uint _S68 = h_3 + 16U;

#line 185
        if(kernelContext_8->lights_0[_S68] != 0U)
        {

#line 185
            float _S69 = volF_0(h_3 + 27U, kernelContext_8);

#line 185
            float _S70 = volGrid_0(kernelContext_8->lights_0[_S68] - 1U, brickOff_2, _S45, _S44, 1U, 0U, 0.0f, kernelContext_8);


            float x_1 = clamp(_S70 / max(_S69, 9.99999968265522539e-21f), 0.0f, 1.0f) * 63.0f;
            uint _S71 = min(uint(x_1), 62U);
            uint tb_1 = kernelContext_8->lights_0[h_3 + 26U] - 1U + 3U * _S71;

#line 190
            float _S72 = volF_0(tb_1, kernelContext_8);

#line 190
            float _S73 = volF_0(tb_1 + 1U, kernelContext_8);

#line 190
            float _S74 = volF_0(tb_1 + 2U, kernelContext_8);
            float3 a_0 = float3(_S72, _S73, _S74);

#line 191
            float _S75 = volF_0(tb_1 + 3U, kernelContext_8);

#line 191
            float _S76 = volF_0(tb_1 + 4U, kernelContext_8);

#line 191
            float _S77 = volF_0(tb_1 + 5U, kernelContext_8);

            (&v_1)->emit_0 = (&v_1)->emit_0 + mix(a_0, float3(_S75, _S76, _S77), float3((x_1 - float(_S71))) );

#line 185
        }

#line 195
        uint _S78 = h_3 + 17U;

#line 195
        if(kernelContext_8->lights_0[_S78] != 0U)
        {
            uint eo_0 = kernelContext_8->lights_0[_S78] - 1U;

#line 197
            float _S79 = volF_0(h_3 + 35U, kernelContext_8);

#line 197
            float _S80 = volF_0(h_3 + 36U, kernelContext_8);

#line 197
            float _S81 = volF_0(h_3 + 37U, kernelContext_8);

#line 197
            float _S82 = volF_0(h_3 + 38U, kernelContext_8);
            float4 eRemap_0 = float4(_S79, _S80, _S81, _S82);

#line 198
            float _S83 = volGrid_0(eo_0, brickOff_2, _S45, _S44, 3U, 0U, 0.0f, kernelContext_8);

            float _S84 = volRemap_0(_S83, eRemap_0);

#line 200
            float _S85 = volGrid_0(eo_0, brickOff_2, _S45, _S44, 3U, 1U, 0.0f, kernelContext_8);
            float _S86 = volRemap_0(_S85, eRemap_0);

#line 201
            float _S87 = volGrid_0(eo_0, brickOff_2, _S45, _S44, 3U, 2U, 0.0f, kernelContext_8);

#line 199
            float3 er_0 = float3(_S84, _S86, volRemap_0(_S87, eRemap_0));

#line 199
            float _S88 = volF_0(h_3 + 28U, kernelContext_8);



            (&v_1)->emit_0 = (&v_1)->emit_0 + float3(_S88)  * er_0;

#line 195
        }

#line 155
        i_3 = i_3 + 1U;

#line 155
    }

#line 206
    return v_1;
}


#line 115
struct VolPhase_0
{
    float g_2;
    float gBack_0;
    float blend_0;
    float msBoost_0;
};


#line 138
VolPhase_0 volPhaseOf_0(const VolPoint_0 thread* v_2)
{
    thread VolPhase_0 p_3;

#line 140
    (&p_3)->g_2 = 0.0f;

#line 140
    (&p_3)->gBack_0 = 0.0f;

#line 140
    (&p_3)->blend_0 = 0.0f;

#line 140
    (&p_3)->msBoost_0 = 0.0f;

#line 140
    float _S89 = v_2->sW_0;
    if((v_2->sW_0) > 0.0f)
    {
        float inv_1 = 1.0f / _S89;
        (&p_3)->g_2 = v_2->gW_0 * inv_1;
        (&p_3)->gBack_0 = v_2->gBackW_0 * inv_1;
        (&p_3)->blend_0 = clamp(v_2->blendW_0 * inv_1, 0.0f, 1.0f);
        (&p_3)->msBoost_0 = clamp(v_2->msW_0 * inv_1, 0.0f, 2.0f);

#line 141
    }

#line 149
    return p_3;
}


#line 39 "shaders/aerion/volume_march.slang"
float3 shadowTr_0(float3 x_2, float3 wi_0, float dist_0, KernelContext_0 thread* kernelContext_9)
{
    thread float tA_1;

#line 41
    thread float tB_1;

#line 41
    bool _S90 = volSpan_0(x_2, wi_0, dist_0, &tA_1, &tB_1, kernelContext_9);
    if(!_S90)
    {

#line 43
        return float3(1.0f) ;
    }

#line 44
    uint n_0 = kernelContext_9->params_0[int(24)];
    float _S91 = (tB_1 - tA_1) / float(n_0);
    float3 _S92 = float3(0.0f) ;

#line 46
    uint k_0 = 0U;

#line 46
    float3 tau_0 = _S92;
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
        VolPoint_0 _S93 = volAt_0(kernelContext_9->params_0[int(18)], kernelContext_9->params_0[int(19)], x_2 + wi_0 * float3((tA_1 + (float(k_0) + 0.5f) * _S91)) , false, kernelContext_9);


        float3 tau_1 = tau_0 + (_S93.sigS_0 + _S93.sigA_0) * float3(_S91) ;

#line 47
        k_0 = k_0 + 1U;

#line 47
        tau_0 = tau_1;

#line 47
    }

#line 52
    return exp(- tau_0);
}


#line 211 "shaders/include/volume.slang"
float hgPhase_0(float g_3, float c_2)
{
    float _S94 = g_3 * g_3;

#line 213
    float den_0 = 1.0f + _S94 - 2.0f * g_3 * c_2;
    return (1.0f - _S94) / (12.566370964050293f * den_0 * sqrt(max(den_0, 9.999999960041972e-13f)));
}


float dualHgPhase_0(const VolPhase_0 thread* ph_0, float c_3)
{

#line 218
    float _S95 = ph_0->blend_0;

    if((ph_0->blend_0) <= 0.0f)
    {

#line 221
        return hgPhase_0(ph_0->g_2, c_3);
    }

#line 222
    return mix(hgPhase_0(ph_0->g_2, c_3), hgPhase_0(ph_0->gBack_0, c_3), _S95);
}


#line 57 "shaders/aerion/volume_march.slang"
[[kernel]] void volume_march(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(2)]], uint device* lights_1 [[buffer(1)]], float device* color_1 [[buffer(3)]])
{

#line 57
    thread KernelContext_0 kernelContext_10;

#line 57
    (&kernelContext_10)->params_0 = params_1;

#line 57
    (&kernelContext_10)->albedoDepth_0 = albedoDepth_1;

#line 57
    (&kernelContext_10)->lights_0 = lights_1;

#line 57
    (&kernelContext_10)->color_0 = color_1;

    uint w_2 = params_1[int(0)];
    uint h_4 = params_1[int(1)];
    uint _S96 = tid_0.x;

#line 61
    bool _S97;

#line 61
    if(_S96 >= w_2)
    {

#line 61
        _S97 = true;

#line 61
    }
    else
    {

#line 61
        _S97 = (tid_0.y) >= h_4;

#line 61
    }

#line 61
    if(_S97)
    {

#line 62
        return;
    }

#line 63
    uint _S98 = tid_0.y;

#line 63
    uint pixel_0 = _S98 * w_2 + _S96;

#line 63
    float _S99 = pf_0(2U, &kernelContext_10);

    float _S100 = float(w_2);

#line 65
    float _S101 = float(h_4);

#line 65
    float aspect_0 = _S100 / _S101;
    float _S102 = float(_S96);

#line 66
    float _S103 = 2.0f * (_S102 + 0.5f) / _S100 - 1.0f;

#line 66
    float _S104 = pf_0(3U, &kernelContext_10);

#line 66
    float _S105 = (_S103 + _S104) * aspect_0 * _S99;

#line 66
    float _S106 = float(_S98);

#line 66
    float _S107 = 1.0f - 2.0f * (_S106 + 0.5f) / _S101;

#line 66
    float _S108 = pf_0(4U, &kernelContext_10);

#line 66
    float3 cd_0 = normalize(float3(_S105, (_S107 + _S108) * _S99, -1.0f));
    thread float3 org_0;

#line 67
    thread float3 dir_0;

#line 67
    uint r_2 = 0U;
    for(;;)
    {

#line 68
        if(r_2 < 3U)
        {
        }
        else
        {

#line 68
            break;
        }

#line 68
        uint _S109 = r_2;

        uint _S110 = 4U * r_2;

#line 70
        float _S111 = pf_0(8U + _S110, &kernelContext_10);

#line 70
        org_0[_S109] = _S111;

#line 70
        uint _S112 = r_2;

#line 70
        float _S113 = pf_0(5U + _S110, &kernelContext_10);
        float _S114 = _S113 * cd_0.x;

#line 71
        float _S115 = pf_0(6U + _S110, &kernelContext_10);

#line 71
        float _S116 = _S114 + _S115 * cd_0.y;

#line 71
        float _S117 = pf_0(7U + _S110, &kernelContext_10);

#line 71
        dir_0[_S112] = _S116 + _S117 * cd_0.z;

#line 68
        r_2 = r_2 + 1U;

#line 68
    }

#line 73
    dir_0 = normalize(dir_0);
    float depth_0 = (&kernelContext_10)->albedoDepth_0[4U * pixel_0 + 3U];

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
    bool _S118 = volSpan_0(org_0, dir_0, tEnd_0, &tA_2, &tB_2, &kernelContext_10);
    if(!_S118)
    {

#line 78
        return;
    }
    uint n_1 = (&kernelContext_10)->params_0[int(23)];
    float _S119 = (tB_2 - tA_2) / float(n_1);

    float _S120 = fract(52.982917785644531f * fract(0.067110560834407806f * _S102 + 0.0058371499180793762f * _S106));

#line 83
    float _S121 = pf_0(20U, &kernelContext_10);

#line 83
    float _S122 = pf_0(21U, &kernelContext_10);

#line 83
    float _S123 = pf_0(22U, &kernelContext_10);
    float3 _S124 = float3(_S121, _S122, _S123);
    float3 _S125 = float3(1.0f) ;
    float3 _S126 = float3(0.0f) ;

#line 86
    uint k_1 = 0U;

#line 86
    float3 tr_0 = _S125;

#line 86
    float3 radiance_0 = _S126;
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
        float3 x_3 = org_0 + dir_0 * float3((tA_2 + (float(k_1) + _S120) * _S119)) ;

#line 89
        VolPoint_0 _S127 = volAt_0((&kernelContext_10)->params_0[int(18)], (&kernelContext_10)->params_0[int(19)], x_3, true, &kernelContext_10);

        float3 sigT_0 = _S127.sigS_0 + _S127.sigA_0;

#line 91
        float3 _S128 = float3(0.0f) ;
        if(all(sigT_0 <= _S128))
        {

#line 92
            _S97 = all((_S127.emit_0) <= _S128);

#line 92
        }
        else
        {

#line 92
            _S97 = false;

#line 92
        }

#line 92
        if(_S97)
        {

#line 93
            k_1 = k_1 + 1U;

#line 87
            continue;
        }

#line 87
        thread VolPoint_0 _S129 = _S127;

#line 87
        VolPhase_0 _S130 = volPhaseOf_0(&_S129);

#line 95
        float3 _S131 = _S127.emit_0 + _S127.sigS_0 * _S124 * float3((1.0f + _S130.msBoost_0 * 0.25f)) ;

#line 95
        uint li_0 = 0U;

#line 95
        float3 src_0 = _S131;
        for(;;)
        {

#line 96
            if(li_0 < ((&kernelContext_10)->params_0)[int(17)])
            {
            }
            else
            {

#line 96
                break;
            }
            uint o_2 = 16U * li_0;
            uint kind_0 = (&kernelContext_10)->lights_0[o_2];
            if(kind_0 == 3U)
            {

#line 101
                li_0 = li_0 + 1U;

#line 96
                continue;
            }

#line 102
            float3 col_0 = float3((as_type<float>(((&kernelContext_10)->lights_0[o_2 + 1U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 2U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 3U])))) * float3((as_type<float>(((&kernelContext_10)->lights_0[o_2 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>(((&kernelContext_10)->lights_0[o_2 + 5U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 6U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 7U]))));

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
                float3 toL_0 = vec_0 - x_3;
                float _S132 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                float dist_2 = sqrt(_S132);
                float3 wi_2 = toL_0 / float3(dist_2) ;
                float3 col_2 = col_0 / float3(_S132) ;
                if(kind_0 == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_10)->lights_0[o_2 + 8U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 9U]))), (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 11U]))) + (as_type<float>(((&kernelContext_10)->lights_0[o_2 + 12U]))));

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
                float3 _S133 = wi_1;

#line 102
                wi_1 = wi_2;

#line 102
                dist_1 = dist_2;

#line 102
                col_1 = _S133;



            }

#line 106
            float3 src_1;

#line 125
            if(any(col_1 > _S128))
            {
                float c_4 = dot(dir_0, wi_1);

#line 127
                float3 _S134 = shadowTr_0(x_3, wi_1, dist_1, &kernelContext_10);

#line 127
                thread VolPhase_0 _S135 = _S130;

#line 127
                float _S136 = dualHgPhase_0(&_S135, c_4);

                float3 scatter_0 = float3(_S136)  * _S134;
                if((_S130.msBoost_0) > 0.0f)
                {

#line 130
                    src_1 = scatter_0 + float3((_S130.msBoost_0 * 0.44999998807907104f * hgPhase_0(_S130.g_2 * 0.34999999403953552f, c_4)))  * pow(max(_S134, _S126), float3(0.34999999403953552f) );

#line 130
                }
                else
                {

#line 130
                    src_1 = scatter_0;

#line 130
                }

#line 130
                src_1 = src_0 + _S127.sigS_0 * src_1 * col_1;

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
        float3 _S137 = float3(_S119) ;

#line 140
        float3 stepTr_0 = exp(- sigT_0 * _S137);

        float3 radiance_1 = radiance_0 + tr_0 * src_0 * select(_S137, (_S125 - stepTr_0) / max(sigT_0, float3(9.99999997475242708e-07f) ), sigT_0 > (float3(9.99999997475242708e-07f) ));
        float3 tr_1 = tr_0 * stepTr_0;
        if((max(tr_1.x, max(tr_1.y, tr_1.z))) < 0.0010000000474974513f)
        {

#line 144
            tr_0 = _S126;

#line 144
            radiance_0 = radiance_1;


            break;
        }

#line 147
        tr_0 = tr_1;

#line 147
        radiance_0 = radiance_1;

#line 87
        k_1 = k_1 + 1U;

#line 87
    }

#line 150
    uint _S138 = 3U * pixel_0;

#line 150
    uint _S139 = _S138 + 1U;

#line 150
    uint _S140 = _S138 + 2U;

#line 150
    float3 c_5 = float3(*((&kernelContext_10)->color_0+_S138), *((&kernelContext_10)->color_0+_S139), *((&kernelContext_10)->color_0+_S140)) * tr_0 + radiance_0;
    *((&kernelContext_10)->color_0+_S138) = c_5.x;
    *((&kernelContext_10)->color_0+_S139) = c_5.y;
    *((&kernelContext_10)->color_0+_S140) = c_5.z;
    return;
}

