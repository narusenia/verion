// Shared hardware 2D texture heap (`ParameterBlock<TexHeap>`), compiled to a Metal argument buffer
// and Vulkan descriptor set 1 (`bindings 0 = textures[1024], 1 = linearSampler`).

static const uint MAX_TEXTURES = 1024;

struct TexHeap
{
    Texture2D<float4> textures[MAX_TEXTURES];
    SamplerState linearSampler;
};

ParameterBlock<TexHeap> texHeap;
