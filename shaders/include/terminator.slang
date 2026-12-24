// Shadow terminator fix (Hanika 2021, "Hacking the Shadow Terminator"), shared by Verion and Aerion.
//
// A coarse triangle with smooth vertex normals shades as a curved surface but traces rays from its flat
// plane, so shadow and bounce rays the shading normal accepts hit the facet itself or its neighbours and
// leave dark triangle-shaped patches. This moves the flat hit point `p` (barycentrics b1, b2 of p1, p2)
// toward the curved surface the vertex normals imply: p is projected onto each vertex's tangent plane, only
// when it lies below that plane, and the three projections are interpolated. All inputs are world space;
// n0..n2 need not be unit length, and zero normals (a mesh without normals) leave `p` unchanged. `ng` is the
// geometric normal on the side the rays leave from; the point only ever moves to that side. Use the result
// as a ray origin only, still adding the usual epsilon along `ng`.
float3 terminatorLift(float3 d, float3 n)
{
    float l = dot(n, n);
    if (l < 1.0e-20)
        return float3(0.0);
    n *= rsqrt(l);
    return -min(dot(d, n), 0.0) * n;
}

float3 shadingPointOffset(float3 p, float3 p0, float3 p1, float3 p2, float3 n0, float3 n1, float3 n2, float b1, float b2, float3 ng)
{
    float b0 = 1.0 - b1 - b2;
    // Turn all three normals to `ng`'s side together, as the interpolated shading normal is.
    float s = dot(b0 * n0 + b1 * n1 + b2 * n2, ng) < 0.0 ? -1.0 : 1.0;
    return p + b0 * terminatorLift(p - p0, s * n0) + b1 * terminatorLift(p - p1, s * n1) + b2 * terminatorLift(p - p2, s * n2);
}

// Scale-invariant ray origin offset (Wachter & Binder 2019, Ray Tracing Gems Ch. 6).
// Steps the IEEE-754 float32 mantissa along geometric normal `ng` so macro (mm) and
// landscape (km) scenes alike avoid self-intersection and shadow detachment.
float3 offsetRay(float3 p, float3 ng)
{
    static const float ORIGIN = 1.0 / 32.0;
    static const float FLOAT_SCALE = 1.0 / 65536.0;
    static const float INT_SCALE = 256.0;
    int3 of_i = int3(int(INT_SCALE * ng.x), int(INT_SCALE * ng.y), int(INT_SCALE * ng.z));
    float3 p_i = float3(
        asfloat(asint(p.x) + (p.x < 0.0 ? -of_i.x : of_i.x)),
        asfloat(asint(p.y) + (p.y < 0.0 ? -of_i.y : of_i.y)),
        asfloat(asint(p.z) + (p.z < 0.0 ? -of_i.z : of_i.z)));
    return float3(
        abs(p.x) < ORIGIN ? p.x + FLOAT_SCALE * ng.x : p_i.x,
        abs(p.y) < ORIGIN ? p.y + FLOAT_SCALE * ng.y : p_i.y,
        abs(p.z) < ORIGIN ? p.z + FLOAT_SCALE * ng.z : p_i.z);
}

// Scale-invariant ray origin offset accounting for both world-coordinate magnitude and
// `org + dir * rayT` floating-point cancellation across macro (mm) to landscape (km) scales.
float3 offsetRayT(float3 p, float3 ng, float rayT)
{
    float mag = max(max(abs(p.x), abs(p.y)), max(abs(p.z), rayT));
    return p + ng * max(mag * 2.0e-5, 1.0e-6);
}
