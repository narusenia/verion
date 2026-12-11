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
