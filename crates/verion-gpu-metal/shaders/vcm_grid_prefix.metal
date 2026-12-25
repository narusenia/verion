#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 78 "shaders/vcm_grid_prefix.slang"
struct KernelContext_0
{
    uint device* vcmParams_0;
    uint device* vcmGridCounts_0;
    uint device* vcmGuideHist_0;
    array<uint, int(512)> threadgroup* sdata_0;
};


#line 30
void blellochScan512_0(uint lid_0, uint thread* total_0, KernelContext_0 thread* kernelContext_0)
{

#line 30
    uint d_0 = 256U;

#line 30
    uint offset_0 = 1U;


    for(;;)
    {

#line 33
        if(d_0 > 0U)
        {
        }
        else
        {

#line 33
            break;
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if(lid_0 < d_0)
        {
            uint _S1 = 2U * lid_0;

            (*kernelContext_0->sdata_0)[offset_0 * (_S1 + 2U) - 1U] = (*kernelContext_0->sdata_0)[offset_0 * (_S1 + 2U) - 1U] + (*kernelContext_0->sdata_0)[offset_0 * (_S1 + 1U) - 1U];

#line 36
        }

#line 42
        uint offset_1 = offset_0 << 1U;

#line 33
        d_0 = d_0 >> 1U;

#line 33
        offset_0 = offset_1;

#line 33
    }

#line 44
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 44
    array<uint, int(512)> threadgroup* _S2 = kernelContext_0->sdata_0;
    *total_0 = (*_S2)[int(511)];
    if(lid_0 == 0U)
    {

#line 47
        (*_S2)[int(511)] = 0U;

#line 46
    }

#line 46
    d_0 = 1U;

    for(;;)
    {

#line 48
        if(d_0 < 512U)
        {
        }
        else
        {

#line 48
            break;
        }
        uint offset_2 = offset_0 >> 1U;
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if(lid_0 < d_0)
        {
            uint _S3 = 2U * lid_0;
            uint bi_0 = offset_2 * (_S3 + 2U) - 1U;
            uint t_0 = (*kernelContext_0->sdata_0)[offset_2 * (_S3 + 1U) - 1U];

#line 56
            array<uint, int(512)> threadgroup* _S4 = kernelContext_0->sdata_0;
            (*kernelContext_0->sdata_0)[offset_2 * (_S3 + 1U) - 1U] = (*_S4)[bi_0];
            (*_S4)[bi_0] = (*_S4)[bi_0] + t_0;

#line 52
        }

#line 48
        d_0 = d_0 << 1U;

#line 48
        offset_0 = offset_2;

#line 48
    }

#line 61
    threadgroup_barrier(mem_flags::mem_threadgroup);
    return;
}


[[kernel]] void vcm_grid_prefix(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* vcmParams_1 [[buffer(0)]], uint device* vcmGridCounts_1 [[buffer(1)]], uint device* vcmGuideHist_1 [[buffer(2)]])
{

#line 66
    thread KernelContext_0 kernelContext_1;

#line 66
    (&kernelContext_1)->vcmParams_0 = vcmParams_1;

#line 66
    (&kernelContext_1)->vcmGridCounts_0 = vcmGridCounts_1;

#line 66
    (&kernelContext_1)->vcmGuideHist_0 = vcmGuideHist_1;

#line 66
    threadgroup array<uint, int(512)> sdata_1;

#line 66
    (&kernelContext_1)->sdata_0 = &sdata_1;

    uint mode_0 = vcmParams_1[int(27)];
    uint lid_1 = ltid_0.x;
    uint grp_0 = gid_0.x;

    if(mode_0 == 0U)
    {


        uint _S5 = 2U * lid_1;

#line 76
        uint i0_0 = grp_0 * 512U + _S5;
        uint i1_0 = i0_0 + 1U;

#line 77
        array<uint, int(512)> threadgroup* _S6 = (&kernelContext_1)->sdata_0;
        (*_S6)[_S5] = *((&kernelContext_1)->vcmGridCounts_0+i0_0);
        uint _S7 = _S5 + 1U;

#line 79
        array<uint, int(512)> threadgroup* _S8 = (&kernelContext_1)->sdata_0;

#line 79
        (*_S8)[_S7] = *((&kernelContext_1)->vcmGridCounts_0+i1_0);
        *((&kernelContext_1)->vcmGridCounts_0+i0_0) = 0U;
        *((&kernelContext_1)->vcmGridCounts_0+i1_0) = 0U;

        thread uint blockTotal_0;

#line 83
        blellochScan512_0(lid_1, &blockTotal_0, &kernelContext_1);


        *((&kernelContext_1)->vcmGridCounts_0+(262144U + i0_0)) = (*_S6)[_S5];
        *((&kernelContext_1)->vcmGridCounts_0+(262144U + i1_0)) = (*_S8)[_S7];
        if(lid_1 == 0U)
        {

#line 89
            *((&kernelContext_1)->vcmGridCounts_0+(524289U + grp_0)) = blockTotal_0;

#line 88
        }

#line 72
    }
    else
    {

#line 91
        if(mode_0 == 1U)
        {

            uint _S9 = 2U * lid_1;

#line 94
            array<uint, int(512)> threadgroup* _S10 = (&kernelContext_1)->sdata_0;

#line 94
            uint _S11 = 524289U + _S9;

#line 94
            (*_S10)[_S9] = *((&kernelContext_1)->vcmGridCounts_0+_S11);
            uint _S12 = _S9 + 1U;

#line 95
            array<uint, int(512)> threadgroup* _S13 = (&kernelContext_1)->sdata_0;

#line 95
            uint _S14 = _S11 + 1U;

#line 95
            (*_S13)[_S12] = *((&kernelContext_1)->vcmGridCounts_0+_S14);

            thread uint grandTotal_0;

#line 97
            blellochScan512_0(lid_1, &grandTotal_0, &kernelContext_1);


            *((&kernelContext_1)->vcmGridCounts_0+_S11) = (*_S10)[_S9];
            *((&kernelContext_1)->vcmGridCounts_0+_S14) = (*_S13)[_S12];
            if(lid_1 == 0U)
            {

#line 103
                *((&kernelContext_1)->vcmGridCounts_0+524288U) = grandTotal_0;

#line 102
            }

#line 91
        }
        else
        {

#line 105
            if(mode_0 == 2U)
            {

                uint device* _S15 = (&kernelContext_1)->vcmGridCounts_0+(524289U + grp_0);

#line 108
                uint blockOff_0 = *_S15;
                if((*_S15) > 0U)
                {

                    uint i0_1 = grp_0 * 512U + 2U * lid_1;
                    uint i1_1 = i0_1 + 1U;
                    uint device* _S16 = (&kernelContext_1)->vcmGridCounts_0+(262144U + i0_1);

#line 114
                    *_S16 = *_S16 + blockOff_0;
                    uint device* _S17 = (&kernelContext_1)->vcmGridCounts_0+(262144U + i1_1);

#line 115
                    *_S17 = *_S17 + blockOff_0;

#line 109
                }

#line 105
            }
            else
            {

#line 118
                if(mode_0 == 3U)
                {



                    uint i0_2 = grp_0 * 512U + 2U * lid_1;
                    uint i1_2 = i0_2 + 1U;
                    *((&kernelContext_1)->vcmGridCounts_0+i0_2) = 0U;
                    *((&kernelContext_1)->vcmGridCounts_0+i1_2) = 0U;



                    if(grp_0 < 16U)
                    {
                        uint iter_0 = (&kernelContext_1)->vcmParams_0[int(2)];
                        uint readBase_0 = (iter_0 & 1U) * 4112U;
                        uint writeBase_0 = ((iter_0 + 1U) & 1U) * 4112U;


                        uint _S18 = grp_0 * 256U;

#line 137
                        uint _S19 = readBase_0 + _S18 + lid_1;

#line 137
                        uint prevVal_0 = *((&kernelContext_1)->vcmGuideHist_0+_S19);
                        uint _S20 = writeBase_0 + _S18 + lid_1;

#line 138
                        uint newVal_0 = *((&kernelContext_1)->vcmGuideHist_0+_S20);

#line 138
                        uint merged_0;


                        if(iter_0 >= 32U)
                        {

#line 141
                            merged_0 = prevVal_0;

#line 141
                        }
                        else
                        {

#line 141
                            merged_0 = prevVal_0 * 7U / 8U + newVal_0;

#line 141
                        }

                        uint _S21 = min(merged_0, 4194303U);
                        *((&kernelContext_1)->vcmGuideHist_0+_S20) = _S21;

                        *((&kernelContext_1)->vcmGuideHist_0+_S19) = 0U;

#line 146
                        array<uint, int(512)> threadgroup* _S22 = (&kernelContext_1)->sdata_0;

                        (*_S22)[lid_1] = _S21;

#line 148
                        uint s_0 = 128U;
                        for(;;)
                        {

#line 149
                            if(s_0 > 0U)
                            {
                            }
                            else
                            {

#line 149
                                break;
                            }
                            threadgroup_barrier(mem_flags::mem_threadgroup);
                            if(lid_1 < s_0)
                            {

#line 153
                                (*_S22)[lid_1] = (*_S22)[lid_1] + (*(&kernelContext_1)->sdata_0)[lid_1 + s_0];

#line 152
                            }

#line 149
                            s_0 = s_0 >> 1U;

#line 149
                        }

#line 155
                        threadgroup_barrier(mem_flags::mem_threadgroup);
                        if(lid_1 == 0U)
                        {
                            *((&kernelContext_1)->vcmGuideHist_0+(writeBase_0 + 4096U + grp_0)) = (*(&kernelContext_1)->sdata_0)[int(0)];
                            *((&kernelContext_1)->vcmGuideHist_0+(readBase_0 + 4096U + grp_0)) = 0U;

#line 156
                        }

#line 130
                    }

#line 118
                }

#line 105
            }

#line 91
        }

#line 72
    }

#line 163
    return;
}

