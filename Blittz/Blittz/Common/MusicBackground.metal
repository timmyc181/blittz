#include <metal_stdlib>
using namespace metal;

// Radial falloff keeps the rotation continuous at the edge of each swirl.
static float2 swirl(float2 point, float2 center, float radius, float angle) {
    float2 delta = point - center;
    float weight = max(0.0f, 1.0f - length(delta) / radius);
    float rotation = angle * weight * weight;
    float s = sin(rotation);
    float c = cos(rotation);
    return center + float2(c * delta.x - s * delta.y, s * delta.x + c * delta.y);
}

[[ stitchable ]] float2 musicBackgroundTwist(float2 position, float2 size, float time) {
    float scale = max(size.x, size.y);
    float2 point = position / scale;
    float2 bounds = size / scale;
    point = swirl(point, bounds * float2(0.35f, 0.4f), 0.65f,
                  3.0f + sin(time * 0.13f) * 1.5f);
    point = swirl(point, bounds * float2(0.7f, 0.65f), 0.55f,
                  -2.5f + cos(time * 0.11f));
    // Reflect samples at the edges so the background never reveals transparent gaps.
    float2 uv = point / bounds;
    uv = 1.0f - abs(fract(uv * 0.5f) * 2.0f - 1.0f);
    return clamp(uv * size, float2(0.5f), size - 0.5f);
}
