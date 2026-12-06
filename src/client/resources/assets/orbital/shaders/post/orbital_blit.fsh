#version 330
#extension GL_ARB_separate_shader_objects : require

// A copy of the picture at another size (the lasers' passes drawn at a lower resolution: PostPass).
uniform sampler2D OrbSource;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

void main() {
    vec2 uv = _vs2fs_location0;
    _fs2p_location0 = vec4(texture(OrbSource, vec2(uv.x, 1.0 - uv.y)).rgb, 1.0);
}
