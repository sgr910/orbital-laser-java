#version 330
#extension GL_ARB_separate_shader_objects : require

// A laser's pass drawn at a lower resolution, put back over the full picture: where the pass changed the picture its
// result is used (scaled up), and elsewhere the world stays as sharp as it was drawn.
uniform sampler2D OrbFull;
uniform sampler2D OrbLowScene;
uniform sampler2D OrbLowOut;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

void main() {
    vec2 uv = vec2(_vs2fs_location0.x, 1.0 - _vs2fs_location0.y);
    vec3 full = texture(OrbFull, uv).rgb;
    vec3 lowScene = texture(OrbLowScene, uv).rgb;
    vec3 lowOut = texture(OrbLowOut, uv).rgb;
    vec3 d = abs(lowOut - lowScene);
    float changed = smoothstep(0.004, 0.05, max(d.r, max(d.g, d.b)));
    // (faint changes, a tint or a glow, are added to the sharp picture; strong ones replace it)
    vec3 tinted = clamp(full + (lowOut - lowScene), 0.0, 64.0);
    _fs2p_location0 = vec4(mix(tinted, lowOut, changed * changed), 1.0);
}
