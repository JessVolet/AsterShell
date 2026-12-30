#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;
    vec2 resolution;
    float progress;
    float strength;
    vec4 tint;
} u;

void main() {
    float shortest = max(1.0, min(u.resolution.x, u.resolution.y));
    vec2 aspect = u.resolution / shortest;
    float d = length((qt_TexCoord0 - u.origin) * aspect);
    vec2 farthest = max(u.origin, vec2(1.0) - u.origin);
    float radius = u.progress * length(farthest * aspect);
    float band = (d - radius) / 0.12;
    float envelope = exp(-band * band * 0.8) * (1.0 - u.progress);
    float wave = sin(band * 8.0);
    float alpha = envelope * abs(wave) * u.strength * 0.24 * u.qt_Opacity;
    vec3 color = wave > 0.0 ? u.tint.rgb : vec3(0.0);
    fragColor = vec4(color * alpha, alpha);
}
