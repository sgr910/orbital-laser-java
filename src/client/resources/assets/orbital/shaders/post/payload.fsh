#version 330
#extension GL_ARB_separate_shader_objects : require
struct Frame {
    mat4x4 view;
    mat4x4 projection;
    mat4x4 inverse_view;
    mat4x4 inverse_projection;
    vec4 camera_position;
    vec4 resolution;
    vec4 time;
    vec4 sun;
    vec4 sky_color;
    vec4 fog_color;
    vec4 view_params;
    vec4 mod_params[4];
    vec4 camera_rest;
    mat4x4 previous_view;
    mat4x4 previous_projection;
    vec4 previous_camera_position;
};
struct StageIn {
    vec4 position;
    vec2 uv;
};
struct Piece {
    vec3 c;
    vec3 u;
    float k;
    float glow;
    float alive;
    vec4 tide;
    float r;
};
struct BhLens {
    bool on;
    bool captured;
    bool hit;
    vec3 bent;
    float trans;
    vec3 acc;
    float rmin;
    vec3 p;
    vec3 v;
    float w;
};
struct PlCol {
    int n;
    vec3 lo;
    vec3 hi;
    float grow;
    float a;
    vec3 C;
    vec4 q[18];
    vec4 s0_;
    vec4 s1_;
    vec4 sk;
};
struct PlChunk {
    vec3 p;
    vec3 v;
    float s;
    float live;
};
struct PlOut {
    vec4 c;
    vec4 e;
};
const float RAY_DEPTH = 2e-5;
const uint TUNE_SLOTS = 16u;
const float TAU = 6.2831855;
const float T_FIRE = 4.0;
const float PILLAR_R = 40.0;
const float PILLAR_A0_ = 0.5235988;
const float SIGIL_R1_ = 31.0;
const float HOLE_H = 28.0;
const float BH_END = 10.0;
const float BH_RS = 3.6;
const float DISK_IN = 2.6;
const float DISK_OUT = 9.0;
const float LENS_R = 12.0;
const int DEBRIS = 160;
const int MET_N = 72;
const float MET_SPAN = 120.0;
const float BIG_T = 13.5;
const float BIG_R = 16.0;
const float MET_V = 150.0;
const float MET_A = 45.0;
const float MET_ENTRY = 5.0;
const float BIG_V = 260.0;
const float MET_END = 34.0;
const float CLOUD_Y = 192.0;
const float PL_SEEN = 3.0;
const float PL_TURN = 10.6;
const float PL_HIT = 13.6;
const float PL_LEN = 70.0;
const float PL_FADE = 8.0;
const float PL_SOFT0_ = 21.0;
const float PL_SOFT1_ = 34.0;
const float PL_V = 343.0;
const uint PL_P = 16u;
const uint PL_PF = 400u;
const uint PL_PW = 8u;
const uint PL_HF = 1024u;
const uint PL_FR = 560u;
const uint PL_FW = 12u;
const int PL_NPUFF = 18;
const int PL_DEBRIS = 120;
const uint PL_DB = 10496u;
const uint PL_DW = 10u;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_16 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_16.x | (c_16.y << 8u)) | (c_16.z << 16u)) | (c_16.w << 24u));
}

uint md_len() {
    uvec2 d_6 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_6.x) - 1), (int(d_6.y) - 1)));
    return _e11;
}

uint md_at(uint i_1) {
    uint _e8 = md_word(ivec2(int((i_1 & 4095u)), int((i_1 >> 12u))));
    return _e8;
}

float depth_at(vec2 uv) {
    float _e4 = textureLod(_group_0_binding_1_fs, vec2(uv.x, 1.0 - uv.y), 0.0).r;
    return _e4;
}

float depth_px(ivec2 q_1) {
    vec4 _e7 = _group_0_binding_4_fs.resolution;
    float _e10 = depth_at(((vec2(q_1) + vec2(0.5)) * _e7.zw));
    return _e10;
}

bool is_sky(float depth) {
    return (depth <= 0.0);
}

float linear_depth(float depth_1) {
    float n_3 = _group_0_binding_4_fs.view_params.x;
    float f_1 = _group_0_binding_4_fs.view_params.y;
    return ((n_3 * f_1) / ((depth_1 * (f_1 - n_3)) + n_3));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_25 = (_e16 * ndc);
    return (p_25.xyz / vec3(p_25.w));
}

vec3 world_offset(vec2 uv_2, float depth_3) {
    mat4x4 _e4 = _group_0_binding_4_fs.inverse_view;
    vec3 _e5 = view_position(uv_2, depth_3);
    return (_e4 * vec4(_e5, 1.0)).xyz;
}

float luminance(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 srgb_to_linear(vec3 c_1) {
    vec3 lo_2 = (c_1 / vec3(12.92));
    vec3 hi_2 = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi_2, lo_2, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_3 = (c_2 * 12.92);
    vec3 hi_3 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_3, lo_3, lessThanEqual(c_2, vec3(0.0031308)));
}

float tune_knob(uint slot, float d) {
    bool local = false;
    bool local_1 = false;
    uint _e2 = md_len();
    if (!((_e2 < 17u))) {
        uint _e10 = md_at((_e2 - 1u));
        local = (_e10 != 1414876741u);
    } else {
        local = true;
    }
    bool _e14 = local;
    if (!(_e14)) {
        local_1 = (slot >= TUNE_SLOTS);
    } else {
        local_1 = true;
    }
    bool _e21 = local_1;
    if (_e21) {
        return d;
    }
    uint _e27 = md_at((((_e2 - 1u) - TUNE_SLOTS) + slot));
    return uintBitsToFloat(_e27);
}

float target_x() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].x;
    return _e4;
}

float target_y() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].y;
    return _e4;
}

float target_z() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].z;
    return _e4;
}

float anchor_x() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].x;
    return _e4;
}

float anchor_z() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].y;
    return _e4;
}

float wing_a() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].z;
    return _e4;
}

float laser() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].w;
    return _e4;
}

float seed_v() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].x;
    return _e4;
}

float intensity_v() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].y;
    return max(_e4, 0.05);
}

float capture() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].z;
    return _e4;
}

float block_y() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].w;
    return _e4;
}

int approach() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].x;
    return int((_e4 + 0.5));
}

vec3 ship_tint(vec3 c_3) {
    mat3x3 m = mat3x3(vec3(0.25, 0.25, 0.25), vec3(0.62, 0.65, 0.68), vec3(0.1, 0.1, 0.1));
    float _e5 = _group_0_binding_4_fs.mod_params[3].w;
    int i_24 = int((_e5 + 0.5));
    if ((i_24 <= 0)) {
        return c_3;
    }
    switch(i_24) {
        case 1: {
            m = mat3x3(vec3(0.2, 0.35, 0.0), vec3(1.0, 0.1, 0.03), vec3(0.0, 0.0, 0.2));
            break;
        }
        case 2: {
            m = mat3x3(vec3(0.2, 0.3, 0.0), vec3(1.0, 0.55, 0.05), vec3(0.0, 0.0, 0.15));
            break;
        }
        case 3: {
            m = mat3x3(vec3(0.1, 0.1, 0.2), vec3(0.12, 0.45, 1.0), vec3(0.0, 0.1, 0.3));
            break;
        }
        case 4: {
            m = mat3x3(vec3(0.2, 0.2, 0.1), vec3(0.7, 0.12, 1.0), vec3(0.0, 0.0, 0.3));
            break;
        }
        default: {
            break;
        }
    }
    mat3x3 _e77 = m;
    return (_e77 * c_3);
}

int arrival_style() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].y;
    return int((_e4 + 0.5));
}

float hash21_(vec2 p) {
    return fract((sin(dot(p, vec2(127.1, 311.7))) * 43758.547));
}

float hash31_(vec3 p_1) {
    return fract((sin(dot(p_1, vec3(127.1, 311.7, 74.7))) * 43758.547));
}

float vnoise(vec2 p_2) {
    vec2 i_25 = floor(p_2);
    vec2 f_2 = fract(p_2);
    vec2 u_6 = ((f_2 * f_2) * (vec2(3.0) - (2.0 * f_2)));
    float _e10 = hash21_(i_25);
    float _e15 = hash21_((i_25 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_25 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_25 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_6.x), mix(_e20, _e25, u_6.x), u_6.y);
}

float fbm(vec2 p_3) {
    vec2 o_4 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_4);
    vec2 q2_ = ((q1_ * 2.03) + o_4);
    vec2 q3_ = ((q2_ * 2.03) + o_4);
    vec2 q4_ = ((q3_ * 2.03) + o_4);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_26 = floor(p_4);
    vec3 f_3 = fract(p_4);
    vec3 u_7 = ((f_3 * f_3) * (vec3(3.0) - (2.0 * f_3)));
    float _e10 = hash31_(i_26);
    float _e16 = hash31_((i_26 + vec3(1.0, 0.0, 0.0)));
    float a_13 = mix(_e10, _e16, u_7.x);
    float _e24 = hash31_((i_26 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_26 + vec3(1.0, 1.0, 0.0)));
    float b_6 = mix(_e24, _e30, u_7.x);
    float _e38 = hash31_((i_26 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_26 + vec3(1.0, 0.0, 1.0)));
    float c_17 = mix(_e38, _e44, u_7.x);
    float _e52 = hash31_((i_26 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_26 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_7.x);
    return mix(mix(a_13, b_6, u_7.y), mix(c_17, d_7, u_7.y), u_7.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_5 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_5 = ((q_5 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_5);
    float _e22 = vnoise3_(r_5);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_5 = ((x * 747796405u) + 2891336453u);
    uint w_3 = (((s_5 >> ((s_5 >> 28u) + 4u)) ^ s_5) * 277803737u);
    return ((w_3 >> 22u) ^ w_3);
}

float fh21_(vec2 p_6) {
    uvec2 q_6 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_6.y);
    uint _e8 = pcg((q_6.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_7 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_7.z);
    uint _e9 = pcg((q_7.y ^ _e7));
    uint _e11 = pcg((q_7.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_27 = floor(p_8);
    vec2 f_4 = fract(p_8);
    vec2 u_8 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = fh21_(i_27);
    float _e15 = fh21_((i_27 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_27 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_27 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_8.x), mix(_e22, _e27, u_8.x), u_8.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_28 = floor(p_10);
    vec3 f_5 = fract(p_10);
    vec3 u_9 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = fh31_(i_28);
    float _e16 = fh31_((i_28 + vec3(1.0, 0.0, 0.0)));
    float a_14 = mix(_e10, _e16, u_9.x);
    float _e24 = fh31_((i_28 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_28 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_9.x);
    float _e38 = fh31_((i_28 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_28 + vec3(1.0, 0.0, 1.0)));
    float c_18 = mix(_e38, _e44, u_9.x);
    float _e52 = fh31_((i_28 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_28 + vec3(1.0, 1.0, 1.0)));
    float d_8 = mix(_e52, _e58, u_9.x);
    return mix(mix(a_14, b_7, u_9.y), mix(c_18, d_8, u_9.y), u_9.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_1 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_1));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_1));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_1));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_1));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_2 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_2));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_2));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_2));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_3 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_3));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_3));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_3));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_3));
    vec3 _e40 = c_6;
    return _e40;
}

float th_is(float i_2) {
    float _e1 = laser();
    return (1.0 - step(0.5, abs((_e1 - i_2))));
}

vec3 pick2_(vec3 a, vec3 b) {
    float _e3 = th_is(0.0);
    float _e6 = th_is(1.0);
    return ((a * _e3) + (b * _e6));
}

vec3 aces(vec3 x_4) {
    return clamp(((x_4 * ((2.51 * x_4) + vec3(0.03))) / ((x_4 * ((2.43 * x_4) + vec3(0.59))) + vec3(0.14))), vec3(0.0), vec3(1.0));
}

vec3 target_pos() {
    vec3 v_1 = vec3(0.0);
    float _e4 = target_x();
    v_1.x = _e4;
    float _e6 = target_y();
    v_1.y = _e6;
    float _e8 = target_z();
    v_1.z = _e8;
    vec3 _e9 = v_1;
    return _e9;
}

vec2 anchor_xz() {
    vec2 v_2 = vec2(0.0);
    float _e4 = anchor_x();
    v_2.x = _e4;
    float _e6 = anchor_z();
    v_2.y = _e6;
    vec2 _e7 = v_2;
    return _e7;
}

vec4 wing_dirs() {
    float _e0 = wing_a();
    float c_19 = cos(_e0);
    float s_6 = sin(_e0);
    return vec4(c_19, s_6, -(s_6), c_19);
}

float now() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].w;
    float _e8 = _group_0_binding_4_fs.time.w;
    return (_e4 + (_e8 * 0.05));
}

vec3 camera_rest() {
    vec4 _e2 = _group_0_binding_4_fs.camera_rest;
    return _e2.xyz;
}

float phase_time() {
    float _e0 = now();
    return _e0;
}

vec3 project_rel(vec3 p_12) {
    mat4x4 _e3 = _group_0_binding_4_fs.projection;
    mat4x4 _e6 = _group_0_binding_4_fs.view;
    vec4 clip = (_e3 * (_e6 * vec4(p_12, 1.0)));
    vec2 ndc_1 = (clip.xy / vec2(max(abs(clip.w), 0.0001)));
    return vec3(((ndc_1.x * 0.5) + 0.5), (0.5 - (ndc_1.y * 0.5)), ((clip.w > 0.0) ? 1.0 : -1.0));
}

float bolt_disp(float len, float u, float seed, float tq) {
    float amp = (len * 0.2);
    float _e10 = vnoise(vec2(((u * 4.0) + seed), tq));
    float n1_1 = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_1 = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_1 = ((_e36 - 0.5) * 2.0);
    return ((((n1_1 * amp) + ((n2_1 * amp) * 0.38)) + ((n3_1 * amp) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_1 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_1));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_10 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_10, seed_1, tq_1);
    float off = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_10 * len_1));
    float d_9 = length(vec2(off, along));
    float w_4 = (wid * (1.0 - (0.75 * u_10)));
    float core = exp(-(pow((d_9 / w_4), 2.0)));
    float g = (1.0 / (1.0 + pow((d_9 / (w_4 * 3.0)), 2.0)));
    return vec3(core, (g * g), u_10);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_11 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_10 = length((p_14 - (a_2 + (ab_1 * u_11))));
    float ww = (w * (1.0 - (0.65 * u_11)));
    return vec2(exp(-(pow((d_10 / ww), 2.0))), (1.0 / (1.0 + pow((d_10 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_15 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_11 = ((r * cos(a_15)) - (R * 0.5));
    return (exp(-(pow((d_11 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
}

vec3 axis_hit(vec2 c_7, vec2 v2_, float vv, float cam_y, float rdy) {
    float t = 0.0;
    float d_1 = 0.0;
    t = length(c_7);
    d_1 = length(c_7);
    if ((vv > 1e-5)) {
        t = (dot(c_7, v2_) / vv);
        float _e13 = t;
        d_1 = length((c_7 - (v2_ * _e13)));
    }
    float _e17 = t;
    float _e18 = d_1;
    float _e19 = t;
    return vec3(_e17, _e18, (cam_y + (rdy * _e19)));
}

vec3 bh_sky(vec3 d_2, float seed_2) {
    vec3 q_8 = (d_2 * 140.0);
    vec3 f_6 = (fract(q_8) - vec3(0.5));
    float _e11 = fh31_((floor(q_8) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_6, f_6)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_4 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_4));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_4));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_4));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_4));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_20 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_20, _e14, (sky_env * 0.94));
    }
    return c_20;
}

float debris_angle(float fi, float seed_4) {
    return (fract(((fi * 0.381966) + (seed_4 * 0.1137))) * TAU);
}

float debris_r0_(float fi_1, float seed_5) {
    return (35.0 + (15.0 * fract(((fi_1 * 0.618034) + (seed_5 * 0.1234)))));
}

float debris_t(float fi_2) {
    return ((0.4 + ((6.0 * fi_2) / 160.0)) + (0.3 * fract((fi_2 * 0.7548777))));
}

bool debris_big(float fi_3, float seed_6) {
    return (fract(((fi_3 * 0.2763932) + (seed_6 * 0.0517))) > 0.78);
}

vec3 rot_axis(vec3 v_3, vec3 a_3, float ang_1) {
    float c_21 = cos(ang_1);
    float s_7 = sin(ang_1);
    return (((v_3 * c_21) + (cross(a_3, v_3) * s_7)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_21)));
}

float bh_fall(float r0_, float u_1) {
    return (r0_ * pow(max((1.0 - (u_1 * u_1)), 0.0), 0.6667));
}

float bh_tide(float r0_1, float l0_, float r_1, float u_2, float lag) {
    float _e7 = bh_fall((r0_1 + l0_), (u_2 / lag));
    return clamp(((_e7 - r_1) / l0_), 1.0, 6.0);
}

float bh_tide_max(float r0_2, float l0_1, float r_2, float u_3, float lag_1) {
    float rt = ((((r0_2 + l0_1) / r0_2) * r_2) * (1.0 + ((((1.3333 * u_3) * u_3) * (1.0 - (1.0 / lag_1))) / max((1.0 - (u_3 * u_3)), 0.0001))));
    return ((u_3 > 0.97) ? 6.0 : clamp(((rt - r_2) / l0_1), 1.0, 6.0));
}

vec3 bh_redshift(float r_3, float rs) {
    float z = sqrt(clamp((1.0 - (rs / max(r_3, 0.001))), 0.0, 1.0));
    return vec3(pow(z, 0.7), pow(z, 1.6), pow(z, 2.6));
}

vec4 bh_chunk(vec3 c_9, vec3 rd, vec3 u_4, float k, float hs, vec3 ax, float ang_2, vec3 H, float rs_1) {
    bool local_2 = false;
    bool local_3 = false;
    float sk = sqrt(k);
    vec3 ro = -(c_9);
    vec3 ro_s = (((ro - (u_4 * dot(u_4, ro))) * sk) + ((u_4 * dot(u_4, ro)) / vec3(k)));
    vec3 rd_s = (((rd - (u_4 * dot(u_4, rd))) * sk) + ((u_4 * dot(u_4, rd)) / vec3(k)));
    vec3 _e30 = rot_axis(ro_s, ax, -(ang_2));
    vec3 ro_l = (_e30 / vec3(hs));
    vec3 _e34 = rot_axis(rd_s, ax, -(ang_2));
    vec3 rd_l = (_e34 / vec3(hs));
    vec3 inv = (vec3(1.0) / mix(rd_l, vec3(1e-6), lessThan(abs(rd_l), vec3(1e-6))));
    vec3 ta = ((vec3(-1.0) - ro_l) * inv);
    vec3 tb = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta, tb);
    vec3 thi = max(ta, tb);
    float tn = max(max(tlo.x, tlo.y), tlo.z);
    float tf = min(min(thi.x, thi.y), thi.z);
    if (!((tf < tn))) {
        local_2 = (tn < 0.0);
    } else {
        local_2 = true;
    }
    bool _e74 = local_2;
    if (!(_e74)) {
        local_3 = (length(((rd * tn) - H)) < rs_1);
    } else {
        local_3 = true;
    }
    bool _e83 = local_3;
    if (_e83) {
        return vec4(-1.0);
    }
    return vec4(tn, (ro_l + (rd_l * tn)));
}

vec3 bh_chunk_n(vec3 lp, vec3 u_5, float k_1, vec3 ax_1, float ang_3) {
    vec3 nl = vec3(0.0);
    bool local_4 = false;
    vec3 al = abs(lp);
    nl = vec3(0.0, sign(lp.y), 0.0);
    if ((al.x >= al.y)) {
        local_4 = (al.x >= al.z);
    } else {
        local_4 = false;
    }
    bool _e21 = local_4;
    if (_e21) {
        nl = vec3(sign(lp.x), 0.0, 0.0);
    } else {
        if ((al.z >= al.y)) {
            nl = vec3(0.0, 0.0, sign(lp.z));
        }
    }
    vec3 _e35 = nl;
    vec3 _e36 = rot_axis(_e35, ax_1, ang_3);
    return normalize((((_e36 - (u_5 * dot(u_5, _e36))) * sqrt(k_1)) + ((u_5 * dot(u_5, _e36)) / vec3(k_1))));
}

Piece debris_piece(int i_3, float ft, float seed_7, vec3 cam, vec3 tgt, vec3 H_1, vec3 n, float rs_2) {
    Piece pc = Piece(vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, vec4(0.0), 0.0);
    vec3 c_10 = vec3(0.0);
    float alive = 0.0;
    bool local_5 = false;
    float stretch = 0.0;
    bool local_6 = false;
    bool local_7 = false;
    pc.alive = 0.0;
    pc.k = 1.0;
    pc.glow = 0.0;
    pc.u = vec3(0.0, 1.0, 0.0);
    pc.c = vec3(0.0);
    float fi_9 = float(i_3);
    float _e24 = debris_t(fi_9);
    float s_8 = (min(ft, BH_END) - _e24);
    if ((s_8 <= 0.0)) {
        Piece _e30 = pc;
        return _e30;
    }
    float _e31 = debris_angle(fi_9, seed_7);
    float _e32 = debris_r0_(fi_9, seed_7);
    bool _e33 = debris_big(fi_9, seed_7);
    float _e37 = fh21_(vec2(fi_9, (seed_7 + 5.0)));
    float _e41 = fh21_(vec2(fi_9, (seed_7 + 9.0)));
    float T_in = (2.6 + (1.4 * _e41));
    bool flung = (_e37 < 0.28);
    float u_f = (0.5 + (0.2 * _e41));
    float ub = (s_8 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_12 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_12);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_12) * u_12));
    float lift = smoothstep(0.0, 0.45, u_12);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_12));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_8);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_12, lag_2);
    if (!(!(flung))) {
        local_5 = (ub < u_f);
    } else {
        local_5 = true;
    }
    bool _e171 = local_5;
    stretch = (_e171 ? -(_e163) : 1.0);
    if (flung) {
        local_6 = (ub > u_f);
    } else {
        local_6 = false;
    }
    bool _e179 = local_6;
    if (_e179) {
        float dt = ((ub - u_f) * T_in);
        vec3 tdir = ((E1_ * sin(th)) - (E2_ * cos(th)));
        vec3 _e187 = c_10;
        c_10 = (_e187 + (((tdir * 65.0) + (n * 16.0)) * dt));
        float _e195 = alive;
        alive = (_e195 * (1.0 - smoothstep(2.5, 4.0, dt)));
        stretch = 1.0;
    } else {
        if (!(flung)) {
            float _e204 = alive;
            alive = (_e204 * (1.0 - step(lag_2, ub)));
        }
    }
    if ((ft > BH_END)) {
        float ef = (ft - BH_END);
        vec3 _e213 = c_10;
        vec3 _e214 = c_10;
        c_10 = (_e213 + ((normalize((_e214 - H_1)) * ef) * 70.0));
        float _e221 = alive;
        alive = (_e221 * (1.0 - smoothstep(1.0, 2.5, ef)));
        stretch = 1.0;
    }
    vec3 _e230 = c_10;
    pc.u = normalize(((_e230 - H_1) + vec3(0.0001)));
    vec3 _e237 = c_10;
    pc.c = _e237;
    float _e239 = stretch;
    pc.k = _e239;
    pc.tide = vec4(_e32, l0_2, u_12, lag_2);
    pc.r = _e89;
    if (flung) {
        local_7 = (ub > u_f);
    } else {
        local_7 = false;
    }
    bool _e253 = local_7;
    pc.glow = ((_e253 ? 0.0 : smoothstep((rsn * 4.0), (rsn * 1.2), _e89)) * float((ft <= BH_END)));
    float _e261 = alive;
    pc.alive = _e261;
    Piece _e262 = pc;
    return _e262;
}

vec3 debris_tex(int kind, vec2 px, bool top, float side_y, float seed_8) {
    bool local_8 = false;
    float _e12 = fh21_((px + vec2((seed_8 * 3.1), (float(kind) * 17.0))));
    float _e18 = fh21_(((px * 1.7) + vec2(5.0, seed_8)));
    switch(kind) {
        case 0: {
            if (!(top)) {
                local_8 = (side_y > 0.8);
            } else {
                local_8 = true;
            }
            bool _e25 = local_8;
            if (_e25) {
                return (vec3(0.33, 0.55, 0.2) * (0.75 + (0.45 * _e12)));
            }
            return (vec3(0.52, 0.36, 0.24) * (0.75 + (0.45 * _e12)));
        }
        case 1: {
            return (vec3(0.52, 0.36, 0.24) * (0.75 + (0.45 * _e12)));
        }
        case 2: {
            return ((vec3(0.5, 0.5, 0.5) * (0.78 + (0.35 * _e12))) * (0.9 + (0.1 * _e18)));
        }
        case 3: {
            return (vec3(0.27, 0.27, 0.3) * (0.75 + (0.4 * _e12)));
        }
        case 4: {
            if (top) {
                float ring = fract((length((px - vec2(7.5))) * 0.35));
                return (mix(vec3(0.68, 0.55, 0.34), vec3(0.5, 0.38, 0.22), step(0.5, ring)) * (0.9 + (0.2 * _e12)));
            }
            float _e105 = hash21_(vec2(px.x, seed_8));
            return ((vec3(0.4, 0.31, 0.19) * (0.7 + (0.5 * _e105))) * (0.9 + (0.2 * _e12)));
        }
        default: {
            return ((vec3(0.2, 0.42, 0.13) * (0.5 + (0.8 * _e12))) * (0.6 + (0.4 * step(0.25, _e18))));
        }
    }
}

BhLens bh_lens(vec3 H_2, float rs_l, vec3 rd_1, vec2 uv2_, float scene_len, bool sky, vec3 n_1, vec3 e1_, vec3 e2_, float disk_env, float hot, float seed_9, float time, float sky_env_1, float dim_1) {
    BhLens L = BhLens(false, false, false, vec3(0.0), 0.0, vec3(0.0), 0.0, vec3(0.0), vec3(0.0), 0.0);
    bool local_9 = false;
    bool local_10 = false;
    vec3 pp = vec3(0.0);
    vec3 v_4 = vec3(0.0);
    float travel = 0.0;
    float trans = 1.0;
    vec3 acc = vec3(0.0);
    bool captured = false;
    bool hit = false;
    float rmin = 1000000000.0;
    int i_4 = 0;
    bool local_11 = false;
    bool local_12 = false;
    bool local_13 = false;
    bool local_14 = false;
    vec3 bent = vec3(0.0);
    vec3 far = vec3(0.0);
    bool local_15 = false;
    bool local_16 = false;
    bool local_17 = false;
    L.on = false;
    L.captured = false;
    L.hit = false;
    L.bent = vec3(0.0);
    L.trans = 1.0;
    L.acc = vec3(0.0);
    L.rmin = 1000000000.0;
    L.p = vec3(0.0);
    L.v = rd_1;
    L.w = 0.0;
    float infl = (LENS_R * rs_l);
    float tc_1 = dot(H_2, rd_1);
    float b_8 = length((H_2 - (rd_1 * tc_1)));
    float t0_1 = max((tc_1 - infl), 0.0);
    if ((b_8 < infl)) {
        local_9 = ((tc_1 + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_1);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_1) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_1;
        vec3 _e69 = pp;
        vec3 _e70 = v_4;
        vec3 hv = cross(_e69, _e70);
        float h2_ = dot(hv, hv);
        bool loop_init = true;
        while(true) {
            if (!loop_init) {
                int _e281 = i_4;
                i_4 = (_e281 + 1);
            }
            loop_init = false;
            int _e86 = i_4;
            if ((_e86 < 96)) {
            } else {
                break;
            }
            {
                vec3 _e89 = pp;
                float r_6 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_6);
                if ((r_6 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_6 > 12.5)) {
                    vec3 _e100 = pp;
                    vec3 _e101 = v_4;
                    local_11 = (dot(_e100, _e101) > 0.0);
                } else {
                    local_11 = false;
                }
                bool _e106 = local_11;
                if (_e106) {
                    break;
                }
                float dt_1 = clamp(((r_6 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_6 * r_6);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_6))) * dt_1)));
                vec3 _e128 = pp;
                vec3 _e129 = v_4;
                pp = (_e128 + (_e129 * dt_1));
                float _e132 = travel;
                travel = (_e132 + (dt_1 * rs_l));
                if (!(sky)) {
                    float _e138 = travel;
                    local_12 = (_e138 > scene_len);
                } else {
                    local_12 = false;
                }
                bool _e141 = local_12;
                if (_e141) {
                    hit = true;
                    break;
                }
                float s0_ = dot(prev, n_1);
                vec3 _e144 = pp;
                float s1_ = dot(_e144, n_1);
                if ((disk_env > 0.001)) {
                    local_13 = ((s0_ * s1_) < 0.0);
                } else {
                    local_13 = false;
                }
                bool _e154 = local_13;
                if (_e154) {
                    vec3 _e155 = pp;
                    vec3 x_8 = mix(prev, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_8);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_8, e1_), dot(x_8, e2_));
                        float rot = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_9 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_9 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_8));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_1 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_1) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_1 * g_1) * g_1), 4.0)) * 1.6));
                        float _e272 = trans;
                        trans = (_e272 * (1.0 - (a_d * 0.92)));
                    }
                }
                float _e278 = trans;
                if ((_e278 < 0.02)) {
                    break;
                }
            }
        }
        float _e286 = rmin;
        float w_5 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_5));
            vec3 _e298 = pp;
            vec3 _e301 = v_4;
            far = ((H_2 + (_e298 * rs_l)) + (_e301 * 4000.0));
            bool _e306 = hit;
            if (_e306) {
                vec3 _e307 = pp;
                far = (H_2 + (_e307 * rs_l));
            }
            vec3 _e310 = far;
            vec3 _e311 = project_rel(_e310);
            vec2 uvb = mix(uv2_, _e311.xy, w_5);
            if ((_e311.z > 0.0)) {
                local_15 = all(greaterThan(uvb, vec2(0.001)));
            } else {
                local_15 = false;
            }
            bool _e324 = local_15;
            if (_e324) {
                local_16 = all(lessThan(uvb, vec2(0.999)));
            } else {
                local_16 = false;
            }
            bool on = local_16;
            if (!(on)) {
                local_17 = (w_5 < 0.01);
            } else {
                local_17 = true;
            }
            bool _e339 = local_17;
            if (_e339) {
                vec3 _e345 = bh_scene(clamp(uvb, vec2(0.001), vec2(0.999)), dir_b, seed_9, sky_env_1, dim_1);
                bent = _e345;
            } else {
                if ((dir_b.y > -0.03)) {
                    vec3 _e349 = bh_sky(dir_b, seed_9);
                    bent = ((_e349 * sky_env_1) + (vec3(0.03, 0.025, 0.04) * (1.0 - sky_env_1)));
                } else {
                    bent = (vec3(0.02, 0.016, 0.022) * dim_1);
                }
            }
        }
        bool _e365 = captured;
        L.captured = _e365;
        bool _e367 = hit;
        L.hit = _e367;
        vec3 _e369 = bent;
        L.bent = _e369;
        float _e371 = trans;
        L.trans = _e371;
        vec3 _e373 = acc;
        L.acc = _e373;
        float _e375 = rmin;
        L.rmin = _e375;
        vec3 _e377 = pp;
        L.p = (H_2 + (_e377 * rs_l));
        vec3 _e381 = v_4;
        L.v = _e381;
        L.w = w_5;
    }
    BhLens _e383 = L;
    return _e383;
}

uvec3 pcg3d(uvec3 v0_) {
    uvec3 v_5 = uvec3(0u);
    v_5 = ((v0_ * 1664525u) + uvec3(1013904223u));
    uint _e9 = v_5.x;
    uint _e11 = v_5.y;
    uint _e13 = v_5.z;
    v_5.x = (_e9 + (_e11 * _e13));
    uint _e18 = v_5.y;
    uint _e20 = v_5.z;
    uint _e22 = v_5.x;
    v_5.y = (_e18 + (_e20 * _e22));
    uint _e27 = v_5.z;
    uint _e29 = v_5.x;
    uint _e31 = v_5.y;
    v_5.z = (_e27 + (_e29 * _e31));
    uvec3 _e34 = v_5;
    uvec3 _e35 = v_5;
    v_5 = (_e34 ^ (_e35 >> uvec3(16u)));
    uint _e42 = v_5.x;
    uint _e44 = v_5.y;
    uint _e46 = v_5.z;
    v_5.x = (_e42 + (_e44 * _e46));
    uint _e51 = v_5.y;
    uint _e53 = v_5.z;
    uint _e55 = v_5.x;
    v_5.y = (_e51 + (_e53 * _e55));
    uint _e60 = v_5.z;
    uint _e62 = v_5.x;
    uint _e64 = v_5.y;
    v_5.z = (_e60 + (_e62 * _e64));
    uvec3 _e67 = v_5;
    return _e67;
}

vec3 grad3_(vec3 i_5) {
    uvec3 _e3 = pcg3d(uvec3(ivec3(i_5)));
    return ((vec3(_e3) * 4.656613e-10) - vec3(1.0));
}

float gnoise3_(vec3 p_15) {
    vec3 i_29 = floor(p_15);
    vec3 f_7 = (p_15 - i_29);
    vec3 u_13 = (((f_7 * f_7) * f_7) * ((f_7 * ((f_7 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_29);
    float n000_ = dot(_e15, f_7);
    vec3 _e22 = grad3_((i_29 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_7 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_29 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_7 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_29 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_7 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_29 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_7 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_29 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_7 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_29 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_7 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_29 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_7 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_13.x), mix(n010_, n110_, u_13.x), u_13.y);
    float x1_ = mix(mix(n001_, n101_, u_13.x), mix(n011_, n111_, u_13.x), u_13.y);
    return ((mix(x0_, x1_, u_13.z) * 0.75) + 0.5);
}

float gfbm3_(vec3 p_16, int octaves) {
    vec3 q_2 = vec3(0.0);
    float a_4 = 0.5;
    float s = 0.0;
    float w_2 = 0.0;
    int o = 0;
    mat3x3 m_1 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
    q_2 = p_16;
    bool loop_init_1 = true;
    while(true) {
        if (!loop_init_1) {
            int _e47 = o;
            o = (_e47 + 1);
        }
        loop_init_1 = false;
        int _e24 = o;
        if ((_e24 < octaves)) {
        } else {
            break;
        }
        {
            float _e26 = s;
            float _e27 = a_4;
            vec3 _e28 = q_2;
            float _e29 = gnoise3_(_e28);
            s = (_e26 + (_e27 * _e29));
            float _e32 = w_2;
            float _e33 = a_4;
            w_2 = (_e32 + _e33);
            vec3 _e35 = q_2;
            q_2 = (((m_1 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
            float _e44 = a_4;
            a_4 = (_e44 * 0.5);
        }
    }
    float _e50 = s;
    float _e51 = w_2;
    return (_e50 / _e51);
}

vec2 grad2_(vec2 i_6) {
    uvec3 _e5 = pcg3d(uvec3(ivec3(ivec2(i_6), 7)));
    return ((vec2(_e5.xy) * 4.656613e-10) - vec2(1.0));
}

float gnoise2_(vec2 p_17) {
    vec2 i_30 = floor(p_17);
    vec2 f_8 = (p_17 - i_30);
    vec2 u_14 = (((f_8 * f_8) * f_8) * ((f_8 * ((f_8 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_30);
    float a_16 = dot(_e15, f_8);
    vec2 _e21 = grad2_((i_30 + vec2(1.0, 0.0)));
    float b_9 = dot(_e21, (f_8 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_30 + vec2(0.0, 1.0)));
    float c_22 = dot(_e31, (f_8 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_30 + vec2(1.0, 1.0)));
    float d_12 = dot(_e41, (f_8 - vec2(1.0, 1.0)));
    return ((mix(mix(a_16, b_9, u_14.x), mix(c_22, d_12, u_14.x), u_14.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_2 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_2 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_1 = (((m_2 * q1_1) * 2.01) + vec2(5.3, 2.8));
    float _e22 = gnoise2_(p_18);
    float _e25 = gnoise2_(q1_1);
    float _e29 = gnoise2_(q2_1);
    return ((((0.5 * _e22) + (0.25 * _e25)) + (0.125 * _e29)) / 0.875);
}

float ign(vec2 px_1) {
    return fract((52.982918 * fract(dot(px_1, vec2(0.06711056, 0.00583715)))));
}

float mh(uint i_7, uint seed_10, uint k_2) {
    uint _e3 = pcg(k_2);
    uint _e5 = pcg((seed_10 ^ _e3));
    uint _e7 = pcg((i_7 ^ _e5));
    return (float(_e7) * 2.3283064e-10);
}

vec3 met_where(float fi_4, float seed_11) {
    uint i_31 = uint(fi_4);
    uint s_9 = uint(seed_11);
    float _e5 = mh(i_31, s_9, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_31, s_9, 6u);
        uint c_23 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_23, s_9, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_23, s_9, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_31, s_9, 7u);
        float oa_1 = (_e29 * TAU);
        float _e33 = mh(i_31, s_9, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa_1), sin(oa_1)) * orr));
        float _e48 = mh(c_23, s_9, 3u);
        float _e54 = mh(i_31, s_9, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_31, s_9, 1u);
    float a_17 = (_e60 * TAU);
    float _e65 = mh(i_31, s_9, 2u);
    float r_7 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_31, s_9, 3u);
    return vec3((cos(a_17) * r_7), (sin(a_17) * r_7), (2.5 + (9.5 * _e75)));
}

float met_t(float fi_5, float seed_12) {
    vec3 _e2 = met_where(fi_5, seed_12);
    return _e2.z;
}

float met_path(float tau) {
    return ((MET_V * tau) + ((MET_A * tau) * tau));
}

float met_when(float l) {
    return ((sqrt((22500.0 + (180.0 * l))) - MET_V) / 90.0);
}

vec2 met_off(float fi_6, float seed_13) {
    vec3 _e2 = met_where(fi_6, seed_13);
    return _e2.xy;
}

int met_class(float fi_7, float seed_14) {
    float _e5 = mh(uint(fi_7), uint(seed_14), 4u);
    return ((_e5 < 0.6) ? 0 : ((_e5 < 0.87) ? 1 : 2));
}

vec3 met_dir(float fi_8, float seed_15, float elev, float spread) {
    float _e11 = fh21_(vec2(fi_8, 31.0));
    float phi = ((fract((seed_15 * 0.0911)) * TAU) + (((_e11 - 0.5) * 0.45) * spread));
    float _e20 = fh21_(vec2(fi_8, 37.0));
    float e = (elev + (((_e20 - 0.5) * 0.3) * spread));
    return vec3((cos(e) * cos(phi)), sin(e), (cos(e) * sin(phi)));
}

vec3 ray_seg(vec3 rd_2, vec3 a_5, vec3 b_3) {
    float s_1 = 0.0;
    vec3 ab_2 = (b_3 - a_5);
    float l2_1 = max(dot(ab_2, ab_2), 1e-6);
    float rab = dot(rd_2, ab_2);
    float den_1 = (l2_1 - (rab * rab));
    s_1 = clamp(((den_1 > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den_1) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_5 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_5) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_5) - (a_5 + (ab_2 * _e37)))), t_5, _e42);
}

float pl_w(uint i_8) {
    uint _e1 = md_len();
    if ((i_8 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_8);
    return uintBitsToFloat(_e4);
}

uint pl_u(uint i_9) {
    uint _e1 = md_len();
    if ((i_9 >= _e1)) {
        return 0u;
    }
    uint _e4 = md_at(i_9);
    return _e4;
}

int pl_n() {
    float _e1 = pl_w(0u);
    return int((_e1 + 0.5));
}

vec3 pl_sample(int i_10) {
    int _e3 = pl_n();
    uint b_10 = (PL_P + (3u * uint(min(max(i_10, 0), (_e3 - 1)))));
    float _e11 = pl_w(b_10);
    float _e14 = pl_w((b_10 + 1u));
    float _e17 = pl_w((b_10 + 2u));
    return vec3(_e11, _e14, _e17);
}

vec3 pl_head(float t_1) {
    float _e2 = pl_w(1u);
    float _e5 = pl_w(2u);
    float u_15 = ((t_1 - _e2) / max(_e5, 0.001));
    int i_32 = int(floor(u_15));
    float f_9 = (u_15 - floor(u_15));
    vec3 _e15 = pl_sample((i_32 - 1));
    vec3 _e16 = pl_sample(i_32);
    vec3 _e19 = pl_sample((i_32 + 1));
    vec3 _e22 = pl_sample((i_32 + 2));
    float f2_ = (f_9 * f_9);
    float f3_ = (f2_ * f_9);
    return (0.5 * ((((2.0 * _e16) + ((_e19 - _e15) * f_9)) + (((((2.0 * _e15) - (5.0 * _e16)) + (4.0 * _e19)) - _e22) * f2_)) + (((((3.0 * _e16) - _e15) - (3.0 * _e19)) + _e22) * f3_)));
}

vec3 pl_wind() {
    float _e1 = pl_w(3u);
    float _e3 = pl_w(4u);
    return vec3(_e1, 0.0, _e3);
}

vec3 pl_trail_drift(int i_11, float age, uint seed_16) {
    float fi_10 = float(i_11);
    vec3 wob = vec3(sin(((fi_10 * 0.21) + float((seed_16 % 61u)))), (0.4 * sin(((fi_10 * 0.13) + 2.0))), cos(((fi_10 * 0.17) + float((seed_16 % 37u)))));
    vec3 _e26 = pl_wind();
    return (((_e26 * age) + vec3(0.0, (0.35 * age), 0.0)) + (wob * (0.35 * age)));
}

vec3 pl_trail_at(int i_12, float te, float t_2, uint seed_17) {
    vec3 _e4 = pl_sample(i_12);
    vec3 _e8 = pl_trail_drift(i_12, max((t_2 - te), 0.0), seed_17);
    return (_e4 + _e8);
}

vec3 pl_frag(vec3 p0_, vec3 v0_1, float k_3, float s_2) {
    float e_1 = ((1.0 - exp((-(k_3) * s_2))) / k_3);
    return ((p0_ + (v0_1 * e_1)) - vec3(0.0, ((20.0 * (s_2 - e_1)) / k_3), 0.0));
}

vec3 pl_ray_seg(vec3 rd_3, vec3 a_6, vec3 b_4, float lo, float hi) {
    float s_3 = 0.0;
    vec3 ab_3 = (b_4 - a_6);
    float l2_2 = max(dot(ab_3, ab_3), 1e-6);
    float rab_1 = dot(rd_3, ab_3);
    float den_2 = (l2_2 - (rab_1 * rab_1));
    s_3 = clamp(((den_2 > 1e-6) ? (((rab_1 * dot(rd_3, a_6)) - dot(a_6, ab_3)) / den_2) : 0.0), lo, hi);
    float _e23 = s_3;
    float t_6 = max(dot(rd_3, (a_6 + (ab_3 * _e23))), 0.0);
    s_3 = clamp((dot(((rd_3 * t_6) - a_6), ab_3) / l2_2), lo, hi);
    float _e35 = s_3;
    float _e40 = s_3;
    return vec3(length(((rd_3 * t_6) - (a_6 + (ab_3 * _e35)))), t_6, _e40);
}

vec3 pl_trail_pt(int j, int last, float thead, float t_3, uint seed_18) {
    if ((j > last)) {
        vec3 _e6 = pl_head(thead);
        return _e6;
    }
    float _e10 = pl_w(1u);
    float _e12 = pl_w(2u);
    vec3 _e18 = pl_trail_at(max(j, 0), (_e10 + (_e12 * float(max(j, 0)))), t_3, seed_18);
    return _e18;
}

vec2 pl_half(vec3 rd_4, vec3 p_19, vec3 n_2) {
    float r_8 = dot(rd_4, n_2);
    float c_24 = dot(p_19, n_2);
    if ((abs(r_8) < 1e-6)) {
        return ((c_24 <= 0.0) ? vec2(-1000000000.0, 1000000000.0) : vec2(1.0, 0.0));
    }
    float tc_2 = (c_24 / r_8);
    return ((r_8 > 0.0) ? vec2(tc_2, 1000000000.0) : vec2(-1000000000.0, tc_2));
}

float pl_erf(float x_6) {
    float y = clamp(x_6, -4.0, 4.0);
    return tanh(((1.1284 * y) + (((0.1009 * y) * y) * y)));
}

float smin(float a_7, float b_5, float k_4) {
    float h_5 = clamp((0.5 + ((0.5 * (b_5 - a_7)) / k_4)), 0.0, 1.0);
    return (mix(b_5, a_7, h_5) - ((k_4 * h_5) * (1.0 - h_5)));
}

vec4 pl_puff(int i_13, float a_8, vec3 C, float grow) {
    uint b_11 = (PL_PF + (PL_PW * uint(i_13)));
    float _e9 = pl_w(b_11);
    float s_10 = (a_8 - _e9);
    if ((s_10 <= 0.0)) {
        return vec4(C, 0.0);
    }
    float _e16 = pl_w(5u);
    float H_3 = (_e16 * (1.0 + (0.006 * a_8)));
    float _e24 = pl_w((b_11 + 1u));
    float rise = (1.0 - exp((-(s_10) / _e24)));
    float _e32 = pl_w((b_11 + 3u));
    float r_9 = ((_e32 * (0.22 + (0.78 * (1.0 - exp((-(s_10) / (0.45 * _e24))))))) * grow);
    float _e48 = pl_w((b_11 + 2u));
    float h_6 = (5.0 + ((_e48 * H_3) * rise));
    float foot = clamp(((h_6 - 5.0) / (0.45 * H_3)), 0.0, 1.0);
    float spread_1 = ((0.35 + (0.65 * rise)) * (0.15 + ((0.85 * foot) * foot)));
    float _e71 = pl_w((b_11 + 4u));
    float _e75 = pl_w((b_11 + 5u));
    vec3 _e79 = pl_wind();
    vec3 c_25 = ((C + vec3((_e71 * spread_1), h_6, (_e75 * spread_1))) + (_e79 * (a_8 * pow(clamp((h_6 / H_3), 0.0, 1.0), 1.6))));
    return vec4(c_25, r_9);
}

PlCol pl_column(float a_9, vec3 C_1) {
    PlCol o_1 = PlCol(0, vec3(0.0), vec3(0.0), 0.0, 0.0, vec3(0.0), vec4[18](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0)), vec4(0.0), vec4(0.0), vec4(0.0));
    int i_14 = 0;
    vec4 q_3 = vec4(0.0);
    bool local_18 = false;
    o_1.n = 0;
    o_1.lo = C_1;
    o_1.hi = C_1;
    o_1.a = a_9;
    o_1.C = C_1;
    o_1.s1_ = vec4(C_1, 0.0);
    o_1.grow = ((1.0 + (0.012 * max((a_9 - 6.0), 0.0))) + (0.006 * max((a_9 - PL_SOFT0_), 0.0)));
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e121 = i_14;
            i_14 = (_e121 + 1);
        }
        loop_init_2 = false;
        int _e30 = i_14;
        if ((_e30 < PL_NPUFF)) {
        } else {
            break;
        }
        {
            int _e33 = i_14;
            float _e35 = o_1.grow;
            vec4 _e36 = pl_puff(_e33, a_9, C_1, _e35);
            q_3 = _e36;
            float _e40 = q_3.w;
            int _e41 = i_14;
            q_3.w = (_e40 * ((_e41 < 5) ? 0.8 : 1.0));
            float _e50 = q_3.y;
            float _e52 = q_3.y;
            q_3.y = (_e50 - (12.0 * (1.0 - smoothstep(10.0, 70.0, (_e52 - C_1.y)))));
            int _e64 = i_14;
            vec4 _e66 = q_3;
            float _e71 = q_3.z;
            float _e75 = q_3.w;
            o_1.q[_e64] = vec4((_e66.xy - C_1.xy), (_e71 - C_1.z), _e75);
            float _e78 = q_3.w;
            if ((_e78 <= 0.0)) {
                continue;
            }
            vec3 _e83 = o_1.lo;
            vec4 _e84 = q_3;
            float _e87 = q_3.w;
            o_1.lo = min(_e83, (_e84.xyz - vec3(_e87)));
            vec3 _e93 = o_1.hi;
            vec4 _e94 = q_3;
            float _e97 = q_3.w;
            o_1.hi = max(_e93, (_e94.xyz + vec3(_e97)));
            int _e103 = o_1.n;
            o_1.n = (_e103 + 1);
            int _e106 = i_14;
            if ((_e106 < 5)) {
                float _e112 = q_3.y;
                float _e115 = o_1.s1_.y;
                local_18 = (_e112 >= _e115);
            } else {
                local_18 = false;
            }
            bool _e118 = local_18;
            if (_e118) {
                vec4 _e120 = q_3;
                o_1.s1_ = _e120;
            }
        }
    }
    float _e132 = o_1.s1_.w;
    o_1.s0_ = vec4((C_1 + vec3(0.0, -12.0, 0.0)), min((_e132 * 1.25), (8.0 + (30.0 * clamp((a_9 / 1.2), 0.0, 1.0)))));
    float _e148 = o_1.s1_.w;
    o_1.s1_.w = (_e148 * 0.75);
    o_1.sk = vec4((C_1 + vec3(0.0, -5.0, 0.0)), ((10.0 + (30.0 * clamp((a_9 / 1.5), 0.0, 1.0))) * (1.0 + (0.01 * max((a_9 - 2.0), 0.0)))));
    int _e175 = o_1.n;
    if ((_e175 > 0)) {
        vec3 _e180 = o_1.lo;
        vec4 _e182 = o_1.s0_;
        float _e186 = o_1.s0_.w;
        vec4 _e190 = o_1.sk;
        float _e194 = o_1.sk.w;
        float _e197 = o_1.sk.w;
        o_1.lo = min(_e180, min((_e182.xyz - vec3(_e186)), (_e190.xyz - vec3(_e194, 13.0, _e197))));
        vec3 _e205 = o_1.hi;
        vec4 _e207 = o_1.sk;
        float _e211 = o_1.sk.w;
        float _e214 = o_1.sk.w;
        o_1.hi = max(_e205, (_e207.xyz + vec3(_e211, 13.0, _e214)));
    }
    vec3 _e221 = o_1.lo;
    o_1.lo = (_e221 - vec3(34.0));
    vec3 _e227 = o_1.hi;
    o_1.hi = (_e227 + vec3(34.0));
    PlCol _e231 = o_1;
    return _e231;
}

float pl_col_base(inout PlCol col, vec3 p_20) {
    float d_3 = 1000000.0;
    int i_15 = 0;
    vec3 _e5 = col.C;
    vec3 pc_2 = (p_20 - _e5);
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e52 = i_15;
            i_15 = (_e52 + 1);
        }
        loop_init_3 = false;
        int _e9 = i_15;
        if ((_e9 < PL_NPUFF)) {
        } else {
            break;
        }
        {
            int _e13 = i_15;
            vec4 q_10 = col.q[_e13];
            if ((q_10.w > 0.0)) {
                float low_2 = (1.0 - smoothstep(0.0, 60.0, q_10.y));
                vec3 e_2 = ((pc_2 - q_10.xyz) * vec3((1.0 - (0.25 * low_2)), (1.0 + (0.6 * low_2)), (1.0 - (0.25 * low_2))));
                float _e41 = d_3;
                float _e51 = smin(_e41, ((length(e_2) - q_10.w) / (1.0 + (0.6 * low_2))), 18.0);
                d_3 = _e51;
            }
        }
    }
    vec4 sk_1 = col.sk;
    int _e58 = col.n;
    if ((_e58 > 0)) {
        vec3 r_10 = vec3(sk_1.w, 13.0, sk_1.w);
        vec3 e_3 = ((p_20 - sk_1.xyz) / r_10);
        float k0_ = length(e_3);
        float _e69 = d_3;
        float _e79 = smin(_e69, ((k0_ * (k0_ - 1.0)) / max(length((e_3 / r_10)), 0.0001)), 16.0);
        d_3 = _e79;
    }
    vec4 s0_1 = col.s0_;
    vec4 s1_1 = col.s1_;
    if ((s1_1.w > 0.0)) {
        vec3 ab_4 = (s1_1.xyz - s0_1.xyz);
        float u_16 = clamp((dot((p_20 - s0_1.xyz), ab_4) / max(dot(ab_4, ab_4), 1.0)), 0.0, 1.0);
        float _e98 = d_3;
        float _e109 = smin(_e98, (length(((p_20 - s0_1.xyz) - (ab_4 * u_16))) - mix(s0_1.w, s1_1.w, u_16)), 14.0);
        d_3 = _e109;
    }
    float _e110 = d_3;
    return _e110;
}

float pl_dome(vec3 p_21) {
    float hmax = 0.0;
    uint c_11 = 0u;
    vec3 b_12 = floor((p_21 - vec3(0.5)));
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            uint _e83 = c_11;
            c_11 = (_e83 + 1u);
        }
        loop_init_4 = false;
        uint _e9 = c_11;
        if ((_e9 < 8u)) {
        } else {
            break;
        }
        {
            uint _e12 = c_11;
            uint _e16 = c_11;
            uint _e22 = c_11;
            vec3 o_5 = vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u)));
            vec3 cell = (b_12 + o_5);
            uvec3 q_11 = uvec3(ivec3(cell));
            uint _e35 = pcg((q_11.z + 81u));
            uint _e37 = pcg((q_11.y ^ _e35));
            uint _e39 = pcg((q_11.x ^ _e37));
            vec3 jit = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_4 = ((cell + jit) - p_21);
            float _e71 = hmax;
            hmax = max(_e71, (sz * sqrt(clamp((1.0 - ((dot(e_4, e_4) * 1.7) / (sz * sz))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec3 pl_rot(int k_5, vec3 p_22) {
    if ((k_5 == 0)) {
        return (mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222)) * p_22);
    }
    if ((k_5 == 1)) {
        return (mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971)) * p_22);
    }
    return (mat3x3(vec3(-0.9891, -0.1223, 0.0816), vec3(0.0968, -0.9594, -0.2651), vec3(0.1107, -0.2543, 0.9608)) * p_22);
}

vec4 pl_col_sdf(inout PlCol col_1, vec3 p_23, float d0_, bool fine) {
    float d_4 = 0.0;
    float fray = 0.5;
    bool local_19 = false;
    bool local_20 = false;
    float a_18 = col_1.a;
    vec3 _e7 = col_1.C;
    float _e10 = col_1.grow;
    vec3 _e28 = pl_wind();
    vec3 q_12 = ((((p_23 - _e7) * vec3(1.0, (1.0 / _e10), 1.0)) - vec3(0.0, ((2.2 * a_18) + (10.0 * min(a_18, 1.5))), 0.0)) - (_e28 * (a_18 * 0.4)));
    vec3 _e36 = pl_rot(1, (q_12 * 0.018181818));
    float _e37 = gnoise3_(_e36);
    vec3 _e47 = pl_rot(2, ((q_12 * 0.04347826) + vec3(9.2, (-0.12 * a_18), 4.4)));
    float _e48 = gnoise3_(_e47);
    vec3 _e63 = pl_rot(0, (((q_12 * 0.027777778) + vec3(3.1, 0.0, 7.7)) + (0.3 * vec3((_e48 - 0.5)))));
    float _e64 = pl_dome(_e63);
    float _e68 = col_1.C.y;
    float hy = (p_23.y - _e68);
    float lump = (0.7 + (0.3 * smoothstep(15.0, 110.0, hy)));
    float soft = smoothstep(PL_SOFT0_, PL_SOFT1_, a_18);
    float crisp = (1.0 - (0.8 * soft));
    vec3 _e93 = pl_rot(1, ((q_12 * 0.071428575) + vec3(0.0, (-0.3 * a_18), 1.3)));
    float _e94 = pl_dome(_e93);
    float up_1 = smoothstep(25.0, 130.0, hy);
    d_4 = (d0_ - (((((((26.0 * (_e64 - 0.45)) * crisp) * (0.3 + (0.7 * up_1))) + (((6.0 + (6.0 * (1.0 - up_1))) * (_e94 - 0.45)) * (1.0 - (0.7 * soft)))) + ((18.0 + (8.0 * soft)) * (_e37 - 0.5))) + (8.0 * (_e48 - 0.5))) * lump));
    float ew = smoothstep(0.6, 0.82, _e48);
    float edge_1 = (mix(0.8, 3.5, ew) + (6.0 * (1.0 - smoothstep(0.0, 60.0, hy))));
    if (fine) {
        float _e157 = d_4;
        local_19 = (_e157 < 12.0);
    } else {
        local_19 = false;
    }
    bool _e161 = local_19;
    if (_e161) {
        local_20 = (soft < 0.99);
    } else {
        local_20 = false;
    }
    bool _e167 = local_20;
    if (_e167) {
        vec3 _e177 = pl_rot(2, ((q_12 * 0.18181819) + vec3(1.7, (-0.5 * a_18), -2.1)));
        float _e178 = pl_dome(_e177);
        float _e179 = d_4;
        d_4 = (_e179 - (((2.4 * (_e178 - 0.45)) * (1.0 - soft)) * lump));
        vec3 _e192 = pl_rot(0, (q_12 * 0.5555556));
        float _e199 = gnoise3_((_e192 + vec3(5.0, 1.0, (-0.8 * a_18))));
        fray = _e199;
        float _e200 = d_4;
        float _e201 = fray;
        d_4 = (_e200 - (((2.4 * (_e201 - 0.5)) * (1.0 - soft)) * (0.25 + (0.75 * ew))));
    }
    float _e215 = d_4;
    float _e221 = fray;
    return vec4(_e215, (_e64 * (0.45 + (0.55 * _e94))), edge_1, _e221);
}

vec2 pl_box(vec3 rd_5, vec3 lo_1, vec3 hi_1) {
    vec3 inv_1 = (vec3(1.0) / mix(rd_5, vec3(1e-6), lessThan(abs(rd_5), vec3(1e-6))));
    vec3 ta_1 = (lo_1 * inv_1);
    vec3 tb_1 = (hi_1 * inv_1);
    vec3 tmin = min(ta_1, tb_1);
    vec3 tmax = max(ta_1, tb_1);
    return vec2(max(max(tmin.x, tmin.y), max(tmin.z, 0.0)), min(min(tmax.x, tmax.y), tmax.z));
}

float pl_shadow(vec3 o_2, vec3 L_1, float a_10, vec3 C_2, float j_1) {
    PlCol cs = PlCol(0, vec3(0.0), vec3(0.0), 0.0, 0.0, vec3(0.0), vec4[18](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0)), vec4(0.0), vec4(0.0), vec4(0.0));
    float tau_1 = 0.0;
    int i_16 = 0;
    float cgrow = ((1.0 + (0.012 * max((a_10 - 6.0), 0.0))) + (0.006 * max((a_10 - PL_SOFT0_), 0.0)));
    float _e21 = pl_w(5u);
    vec3 _e36 = pl_wind();
    vec3 ctop = ((C_2 + vec3(0.0, (5.0 + (((1.08 * _e21) * (1.0 + (0.006 * a_10))) * cgrow)), 0.0)) + (_e36 * a_10));
    vec3 _e48 = pl_ray_seg(L_1, ((C_2 - vec3(0.0, 30.0, 0.0)) - o_2), (ctop - o_2), 0.0, 1.0);
    if ((_e48.x > ((130.0 * cgrow) + 40.0))) {
        return 1.0;
    }
    PlCol _e56 = pl_column(a_10, C_2);
    cs = _e56;
    int _e59 = cs.n;
    if ((_e59 == 0)) {
        return 1.0;
    }
    vec3 _e64 = cs.lo;
    vec3 _e67 = cs.hi;
    vec2 _e69 = pl_box(L_1, (_e64 - o_2), (_e67 - o_2));
    if ((_e69.y <= _e69.x)) {
        return 1.0;
    }
    float dt_2 = ((_e69.y - _e69.x) / float(10));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e102 = i_16;
            i_16 = (_e102 + 1);
        }
        loop_init_5 = false;
        int _e84 = i_16;
        if ((_e84 < 10)) {
        } else {
            break;
        }
        {
            float _e86 = tau_1;
            int _e88 = i_16;
            float _e95 = pl_col_base(cs, (o_2 + (L_1 * (_e69.x + ((float(_e88) + j_1) * dt_2)))));
            tau_1 = (_e86 + clamp((0.35 - (_e95 / 30.0)), 0.0, 1.0));
        }
    }
    float thin = (1.0 - (0.85 * smoothstep(PL_SOFT0_, 44.0, a_10)));
    float _e112 = tau_1;
    return exp(((((-(_e112) * dt_2) * 0.03) * thin) * smoothstep(0.3, 1.5, a_10)));
}

float pl_gref(float r_4, vec3 me, vec3 C_3, float dme) {
    return mix(0.0, (me.y - C_3.y), smoothstep(0.0, max(dme, 1.0), r_4));
}

vec2 pl_land(vec2 q_4, float gref) {
    float _e3 = pl_w(PL_HF);
    if ((_e3 < 2.0)) {
        return vec2(gref, 0.0);
    }
    uint n_4 = uint((_e3 + 0.5));
    uint _e11 = md_len();
    if ((_e11 < (1032u + (n_4 * n_4)))) {
        return vec2(gref, 0.0);
    }
    float _e19 = pl_w(1025u);
    float step_ = ((2.0 * _e19) / (_e3 - 1.0));
    vec2 fc = clamp(((q_4 + vec2(_e19)) / vec2(step_)), vec2(0.0), vec2((_e3 - 1.001)));
    uvec2 i0_ = uvec2(floor(fc));
    vec2 t_7 = (fc - floor(fc));
    uint b_13 = ((1032u + (i0_.y * n_4)) + i0_.x);
    uint _e45 = md_at(b_13);
    uint _e48 = md_at((b_13 + 1u));
    uint _e50 = md_at((b_13 + n_4));
    uint _e54 = md_at(((b_13 + n_4) + 1u));
    uvec4 c_26 = uvec4(_e45, _e48, _e50, _e54);
    vec4 hv_1 = ((vec4((c_26 & uvec4(65535u))) / vec4(8.0)) - vec4(512.0));
    vec4 sv = (vec4(((c_26 >> uvec4(16u)) & uvec4(255u))) / vec4(255.0));
    float g_2 = mix(mix(hv_1.x, hv_1.y, t_7.x), mix(hv_1.z, hv_1.w, t_7.x), t_7.y);
    float sh = mix(mix(sv.x, sv.y, t_7.x), mix(sv.z, sv.w, t_7.x), t_7.y);
    float e_5 = smoothstep(-(step_), (3.0 * step_), (max(abs(q_4.x), abs(q_4.y)) - _e19));
    return vec2(g_2, (sh * (1.0 - e_5)));
}

vec2 pl_dust(vec3 p_24, vec3 C_4, float a_11, vec3 me_1, float dme_1, float side, vec4 loc) {
    bool local_21 = false;
    vec3 q_13 = (p_24 - C_4);
    float r_11 = length(q_13.xz);
    vec4 _e12 = _group_0_binding_4_fs.camera_position;
    vec3 w_6 = (p_24 + _e12.xyz);
    float _e16 = pl_gref(r_11, me_1, C_4, dme_1);
    vec2 _e17 = pl_land(q_13.xz, _e16);
    vec2 dl = (q_13.xz - loc.xy);
    float h_7 = ((q_13.y - _e17.x) - (loc.z * exp((-(dot(dl, dl)) / loc.w))));
    float sh_1 = _e17.y;
    if (!((h_7 > 70.0))) {
        local_21 = (h_7 < -4.0);
    } else {
        local_21 = true;
    }
    bool _e41 = local_21;
    if (_e41) {
        return vec2(0.0, h_7);
    }
    float rf = (PL_V * a_11);
    float _e57 = gnoise3_(((w_6 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, (-1.2 * a_11), 0.0)));
    float _e66 = gnoise3_(((w_6 * 0.2857143) + vec3(5.0, (-2.0 * a_11), 1.0)));
    float s_11 = (((((rf - r_11) + ((_e57 - 0.5) * 14.0)) + ((_e66 - 0.5) * 5.0)) - (0.25 * max(h_7, 0.0))) - (22.0 * sh_1));
    if ((s_11 < -3.0)) {
        return vec2(0.0, h_7);
    }
    float since = (max(s_11, 0.0) / PL_V);
    float _e102 = gnoise3_(((w_6 * 0.02631579) + vec3(0.0, (-0.3 * a_11), 9.0)));
    float rise_1 = ((1.0 + (0.8 * smoothstep(0.0, 25.0, s_11))) - (0.7 * smoothstep(30.0, 140.0, s_11)));
    float hw = (((((4.5 + (0.006 * r_11)) * rise_1) * (0.35 + (1.2 * _e57))) * (0.6 + (0.8 * _e102))) + (1.5 * min(since, 6.0)));
    float up_2 = (smoothstep(hw, (hw * 0.35), h_7) * smoothstep(-4.0, 0.0, h_7));
    float lead = smoothstep(-3.0, 1.5, s_11);
    float wall = (((1.6 * exp((-(s_11) / (9.0 + (0.015 * r_11))))) * (0.75 + (0.25 * side))) * (1.0 - (0.6 * sh_1)));
    float haze_1 = (((0.009 * exp((-(since) / 2.5))) + (0.0025 * exp((-(since) / 6.0)))) * (0.5 + _e66));
    float mid = smoothstep(45.0, 160.0, r_11);
    float low_3 = (((((0.22 * (1.0 - (0.45 * sh_1))) * exp((-(since) / 3.0))) * smoothstep(0.0, 30.0, s_11)) * exp((-(max(h_7, 0.0)) / (2.5 + (2.0 * _e57))))) * smoothstep(0.35, 0.7, _e102));
    return vec2((((((((wall * clamp(((1.5 * _e57) + (0.25 * _e66)), 0.0, 1.0)) * (0.35 + (1.3 * _e102))) + (haze_1 * (1.0 - (0.4 * sh_1)))) * up_2) + low_3) * lead) * mid), h_7);
}

PlChunk pl_chunk(int i_17, float a_12, float eka, vec3 C_5) {
    PlChunk o_3 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    uint b_14 = (PL_DB + (PL_DW * uint(i_17)));
    float _e12 = pl_w((b_14 + 5u));
    float tau_3 = (a_12 - _e12);
    float _e17 = pl_w((b_14 + 6u));
    o_3.s = _e17;
    o_3.live = 0.0;
    if ((tau_3 <= 0.0)) {
        PlChunk _e22 = o_3;
        return _e22;
    }
    float _e23 = pl_w(b_14);
    float _e26 = pl_w((b_14 + 1u));
    vec3 dir_2 = vec3(_e23, 0.0, _e26);
    float _e31 = pl_w((b_14 + 3u));
    float _e34 = pl_w((b_14 + 4u));
    float _e38 = pl_w((b_14 + 7u));
    float ek = (eka * _e38);
    float e_6 = ((1.0 - ek) / 0.06);
    float _e47 = pl_w((b_14 + 2u));
    o_3.p = ((C_5 + (dir_2 * (_e47 + (_e31 * e_6)))) + vec3(0.0, ((2.0 + (_e34 * e_6)) - ((9.8 * (tau_3 - e_6)) / 0.06)), 0.0));
    o_3.v = ((dir_2 * (_e31 * ek)) + vec3(0.0, (((_e34 + (9.8 / 0.06)) * ek) - (9.8 / 0.06)), 0.0));
    o_3.live = 1.0;
    PlChunk _e77 = o_3;
    return _e77;
}

float pl_chunk_up(PlChunk ch, vec3 C_6, vec3 me_2, float dme_2) {
    float gref_1 = 0.0;
    float r_12 = length((ch.p - C_6).xz);
    float _e9 = pl_gref(r_12, me_2, C_6, dme_2);
    gref_1 = (C_6.y + _e9);
    float _e14 = gref_1;
    float _e17 = pl_w(1027u);
    if ((ch.p.y < (max(_e14, (C_6.y + _e17)) + 3.0))) {
        float _e27 = gref_1;
        vec2 _e30 = pl_land((ch.p - C_6).xz, (_e27 - C_6.y));
        gref_1 = (C_6.y + _e30.x);
    }
    float _e33 = gref_1;
    float _e36 = gref_1;
    return smoothstep((_e33 - 1.0), (_e36 + 2.0), ch.p.y);
}

void pl_over(inout vec4 h, vec3 c_12, float x_7) {
    vec4 _e3 = h;
    float _e11 = h.w;
    h = vec4(((_e3.xyz * (1.0 - x_7)) + (c_12 * x_7)), (_e11 * (1.0 - x_7)));
    return;
}

PlOut payload(StageIn in_1, uint stage, vec4 up, vec2 up_e) {
    vec2 uv_3 = vec2(0.0);
    float d_5 = 0.0;
    vec3 col_2 = vec3(0.0);
    vec4 hc = vec4(0.0, 0.0, 0.0, 1.0);
    bool local_22 = false;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    bool local_26 = false;
    bool local_27 = false;
    vec3 skyl = vec3(0.0);
    float nsk = 1.0;
    int s_4 = 0;
    float flash = 0.0;
    bool local_28 = false;
    bool local_29 = false;
    bool local_30 = false;
    bool local_31 = false;
    bool local_32 = false;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    bool local_36 = false;
    float tau_2 = 0.0;
    vec3 tc = vec3(0.0);
    vec3 glow = vec3(0.0);
    vec3 pa = vec3(0.0);
    vec3 pv = vec3(0.0);
    bool have_pv = true;
    vec3 pc_1 = vec3(0.0);
    bool have_pc = false;
    int i_18 = 0;
    bool local_37 = false;
    bool local_38 = false;
    vec3 pb = vec3(0.0);
    vec3 pn = vec3(0.0);
    vec3 na = vec3(0.0);
    vec3 oa = vec3(0.0);
    vec3 nb = vec3(0.0);
    vec3 ob = vec3(0.0);
    vec3 lb = vec3(0.0);
    float n1_ = 0.0;
    float n2_ = 0.0;
    float n3_ = 0.0;
    vec3 alb = vec3(0.0);
    vec3 c_13 = vec3(0.0);
    bool local_39 = false;
    bool local_40 = false;
    float ftau = 0.0;
    vec3 ftc = vec3(0.0);
    vec3 fglow = vec3(0.0);
    int f = 0;
    bool local_41 = false;
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    vec3 qa = vec3(0.0);
    int j_2 = 0;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    vec3 c_14 = vec3(0.0);
    float col_t = 0.0;
    bool local_48 = false;
    bool local_49 = false;
    bool local_50 = false;
    PlCol cl = PlCol(0, vec3(0.0), vec3(0.0), 0.0, 0.0, vec3(0.0), vec4[18](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0)), vec4(0.0), vec4(0.0), vec4(0.0));
    float t_4 = 0.0;
    float tr = 1.0;
    vec3 acc_1 = vec3(0.0);
    float tmid = 0.0;
    float wmid = 0.0;
    int nl_1 = 0;
    float lc_face = 0.0;
    float lc_bulk = 1.0;
    int i_19 = 0;
    bool local_51 = false;
    float den = 0.0;
    bool local_52 = false;
    bool local_53 = false;
    vec3 c_15 = vec3(0.0);
    bool local_54 = false;
    bool local_55 = false;
    bool local_56 = false;
    float vis = 1.0;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    bool local_60 = false;
    bool local_61 = false;
    float ylo = 0.0;
    float yhi = 0.0;
    vec4 loc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    float t0_ = 0.0;
    float t1_ = 0.0;
    bool local_62 = false;
    bool local_63 = false;
    vec2 seg[3] = vec2[3](vec2(0.0), vec2(0.0), vec2(0.0));
    int ns[3] = int[3](16, 0, 0);
    bool local_64 = false;
    float tr_1 = 1.0;
    vec3 acc_2 = vec3(0.0);
    int order[3] = int[3](0, 2, 1);
    int si = 0;
    bool local_65 = false;
    bool local_66 = false;
    int i_20 = 0;
    float near = 0.0;
    bool local_67 = false;
    bool local_68 = false;
    float low = 0.0;
    int i_21 = 0;
    bool local_69 = false;
    bool local_70 = false;
    bool local_71 = false;
    bool local_72 = false;
    bool local_73 = false;
    bool local_74 = false;
    float cov = 0.0;
    float smk = 0.0;
    float low_1 = 0.0;
    int i_22 = 0;
    PlChunk ch_1 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    bool local_75 = false;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    float keep = 1.0;
    float shine = 0.0;
    uint i_23 = 0u;
    uint j_3 = 0u;
    bool local_80 = false;
    float up_t = up_e.x;
    uv_3 = in_1.uv;
    float _e7 = now();
    vec4 _e10 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e10.xyz;
    float _e12 = intensity_v();
    float _e13 = seed_v();
    uint seed_19 = uint(_e13);
    float _e18 = _group_0_binding_4_fs.view_params.w;
    float _e22 = _group_0_binding_4_fs.resolution.y;
    float px_a = (_e18 / _e22);
    vec2 _e24 = anchor_xz();
    float _e25 = block_y();
    float gy_1 = (_e25 + 1.0);
    vec3 C_7 = (vec3(_e24.x, gy_1, _e24.y) - cam_1);
    float _e36 = _group_0_binding_4_fs.mod_params[3].x;
    float _e41 = _group_0_binding_4_fs.mod_params[3].y;
    float _e46 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me_3 = (vec3(_e36, _e41, _e46) - cam_1);
    float dme_3 = length((me_3 - C_7).xz);
    vec4 _e54 = _group_0_binding_4_fs.sun;
    vec3 sun = _e54.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_2 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    if ((stage == 1u)) {
        vec4 _e98 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e98.xy);
        ivec2 q_14 = (ivec2(floor(in_1.position.xy)) * 2);
        ivec2 q1_2 = min((q_14 + ivec2(1)), (full - ivec2(1)));
        vec4 _e120 = _group_0_binding_4_fs.resolution;
        float _e123 = depth_at(((vec2(q_14) + vec2(0.5)) * _e120.zw));
        vec4 _e134 = _group_0_binding_4_fs.resolution;
        float _e137 = depth_at(((vec2(float(q1_2.x), float(q_14.y)) + vec2(0.5)) * _e134.zw));
        vec4 _e148 = _group_0_binding_4_fs.resolution;
        float _e151 = depth_at(((vec2(float(q_14.x), float(q1_2.y)) + vec2(0.5)) * _e148.zw));
        vec4 _e158 = _group_0_binding_4_fs.resolution;
        float _e161 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e158.zw));
        ivec2 hq = ivec2(floor(in_1.position.xy));
        d_5 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e123, _e137), max(_e151, _e161)) : min(min(_e123, _e137), min(_e151, _e161)));
        vec4 _e186 = _group_0_binding_4_fs.resolution;
        uv_3 = ((vec2(q_14) + vec2(1.0)) * _e186.zw);
    } else {
        vec2 _e189 = uv_3;
        float _e190 = depth_at(_e189);
        d_5 = _e190;
    }
    float _e191 = d_5;
    bool _e192 = is_sky(_e191);
    vec2 _e193 = uv_3;
    float _e194 = d_5;
    vec3 _e197 = world_offset(_e193, (_e192 ? 0.5 : _e194));
    float scene_len_1 = (!(_e192) ? length(_e197) : 1000000000.0);
    vec2 _e202 = uv_3;
    vec3 _e204 = world_offset(_e202, RAY_DEPTH);
    vec3 rd_6 = normalize(_e204);
    vec2 _e208 = uv_3;
    vec4 _e210 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e208), 0.0);
    vec3 _e212 = srgb_to_linear(_e210.xyz);
    col_2 = _e212;
    if ((stage != 1u)) {
        local_22 = !(_e192);
    } else {
        local_22 = false;
    }
    bool _e226 = local_22;
    if (_e226) {
        local_23 = (_e7 > PL_HIT);
    } else {
        local_23 = false;
    }
    bool _e232 = local_23;
    if (_e232) {
        local_24 = (_e7 < 19.6);
    } else {
        local_24 = false;
    }
    bool _e238 = local_24;
    if (_e238) {
        float rfr = (PL_V * (_e7 - PL_HIT));
        vec2 _e243 = anchor_xz();
        float _e245 = block_y();
        vec2 _e248 = anchor_xz();
        float rs_3 = length((_e197 - (vec3(_e243.x, (_e245 + 1.0), _e248.y) - cam_1)).xz);
        float e_7 = (rfr - rs_3);
        float gust = (exp(-(pow((e_7 / 14.0), 2.0))) + ((0.4 * exp((-(max(e_7, 0.0)) / 50.0))) * step(0.0, e_7)));
        if ((_e212.y > (_e212.x * 1.1))) {
            local_25 = (_e212.y > (_e212.z * 1.05));
        } else {
            local_25 = false;
        }
        bool green = local_25;
        if ((gust > 0.03)) {
            local_26 = green;
        } else {
            local_26 = false;
        }
        bool _e293 = local_26;
        if (_e293) {
            float _e297 = _group_0_binding_4_fs.resolution.y;
            float _e301 = _group_0_binding_4_fs.view_params.w;
            float fpx0_ = (_e297 / (2.0 * tan((_e301 * 0.5))));
            float amp_1 = (min(((0.45 * fpx0_) / max(scene_len_1, 1.0)), 7.0) * gust);
            float ph = dot(floor((in_1.position.xy / vec2(6.0))), vec2(0.37, 0.71));
            vec2 off_1 = (vec2(sin(((_e7 * 29.0) + (ph * 5.0))), cos(((_e7 * 23.0) + (ph * 3.0)))) * amp_1);
            vec2 _e342 = uv_3;
            vec4 _e345 = _group_0_binding_4_fs.resolution;
            vec4 _e350 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e342 + (off_1 * _e345.zw))), 0.0);
            vec3 _e352 = srgb_to_linear(_e350.xyz);
            if ((_e352.y > (_e352.x * 1.1))) {
                local_27 = (_e352.y > (_e352.z * 1.05));
            } else {
                local_27 = false;
            }
            bool _e366 = local_27;
            if (_e366) {
                col_2 = _e352;
            }
        }
    }
    float fade = (1.0 - smoothstep(62.0, PL_LEN, _e7));
    float a_19 = (_e7 - PL_HIT);
    int _e374 = pl_n();
    bool have = (_e374 > 1);
    vec4 _e379 = _group_0_binding_4_fs.sky_color;
    vec3 _e381 = srgb_to_linear(_e379.xyz);
    skyl = _e381;
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e411 = s_4;
            s_4 = (_e411 + 1);
        }
        loop_init_6 = false;
        int _e387 = s_4;
        if ((_e387 < 3)) {
        } else {
            break;
        }
        {
            int _e390 = s_4;
            vec2 su = vec2((0.2 + (0.3 * float(_e390))), 0.04);
            float _e398 = depth_at(su);
            bool _e399 = is_sky(_e398);
            if (_e399) {
                vec3 _e400 = skyl;
                vec4 _e404 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su), 0.0);
                vec3 _e406 = srgb_to_linear(_e404.xyz);
                skyl = (_e400 + _e406);
                float _e408 = nsk;
                nsk = (_e408 + 1.0);
            }
        }
    }
    vec3 _e414 = skyl;
    float _e415 = nsk;
    skyl = (_e414 / vec3(_e415));
    vec3 _e422 = skyl;
    vec3 amb = mix(vec3(0.03, 0.035, 0.05), ((_e422 * 0.85) + vec3(0.04)), day);
    vec3 sunc = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun.y)), warm) * sun_up) + (vec3(0.07, 0.09, 0.14) * moon));
    vec4 _e456 = _group_0_binding_4_fs.fog_color;
    vec3 _e458 = srgb_to_linear(_e456.xyz);
    vec3 _e463 = skyl;
    vec3 haze_c = mix(vec3(0.02, 0.025, 0.04), (_e463 * 1.05), day);
    if ((stage != 1u)) {
        local_28 = (a_19 > 0.0);
    } else {
        local_28 = false;
    }
    bool _e476 = local_28;
    if (_e476) {
        local_29 = (a_19 < 3.0);
    } else {
        local_29 = false;
    }
    bool _e482 = local_29;
    if (_e482) {
        flash = (exp((-(a_19) / 0.16)) + (0.25 * exp((-(a_19) / 0.9))));
        vec3 Pf = (C_7 + vec3(0.0, 10.0, 0.0));
        float df = length(Pf);
        float cth = dot(rd_6, (Pf / vec3(df)));
        float th_1 = sqrt(max((2.0 * (1.0 - cth)), 0.0));
        vec3 fire_c = vec3(3.2, 1.55, 0.5);
        vec3 _e514 = col_2;
        float _e515 = flash;
        col_2 = (_e514 + (((fire_c * _e515) * ((0.12 / (1.0 + pow((th_1 / 0.035), 2.0))) + (0.025 * exp((-(th_1) / 0.4))))) * _e12));
        if (!(_e192)) {
            float dl_1 = length((_e197 - Pf));
            vec3 _e538 = col_2;
            float _e540 = flash;
            col_2 = (_e538 + (((((_e212 * fire_c) * _e540) * 2.0) / vec3((1.0 + pow((dl_1 / 45.0), 2.0)))) * _e12));
        }
    }
    if ((stage != 1u)) {
        local_30 = !(_e192);
    } else {
        local_30 = false;
    }
    bool _e560 = local_30;
    if (_e560) {
        local_31 = have;
    } else {
        local_31 = false;
    }
    bool _e564 = local_31;
    if (_e564) {
        local_32 = (a_19 > 0.3);
    } else {
        local_32 = false;
    }
    bool _e570 = local_32;
    if (_e570) {
        local_33 = (L_2.y > 0.02);
    } else {
        local_33 = false;
    }
    bool _e577 = local_33;
    if (_e577) {
        float _e584 = _group_0_binding_4_fs.mod_params[3].w;
        local_34 = (_e584 < 0.5);
    } else {
        local_34 = false;
    }
    bool _e588 = local_34;
    if (_e588) {
        float _e591 = ign(in_1.position.xy);
        float _e592 = pl_shadow(_e197, L_2, a_19, C_7, _e591);
        vec3 _e593 = col_2;
        col_2 = (_e593 * (1.0 - ((((0.7 * (1.0 - _e592)) * sun_up) * _e12) * fade)));
    }
    if ((stage == 2u)) {
        vec3 _e606 = col_2;
        col_2 = ((_e606 * up.w) + up.xyz);
    }
    if ((stage != 2u)) {
        local_35 = have;
    } else {
        local_35 = false;
    }
    bool _e616 = local_35;
    if (_e616) {
        local_36 = (_e7 > PL_SEEN);
    } else {
        local_36 = false;
    }
    bool _e622 = local_36;
    if (_e622) {
        int _e623 = pl_n();
        float _e625 = pl_w(1u);
        float _e627 = pl_w(2u);
        float thead_1 = min(_e7, PL_HIT);
        int last_1 = min(int(floor(((thead_1 - _e625) / _e627))), (_e623 - 1));
        vec3 sd = vec3((float((seed_19 % 97u)) * 3.1), (float((seed_19 % 89u)) * 1.7), 0.0);
        vec3 _e658 = pl_trail_pt(0, last_1, thead_1, _e7, seed_19);
        pa = (_e658 + C_7);
        vec3 _e661 = pa;
        pv = _e661;
        vec3 _e665 = pa;
        pc_1 = _e665;
        bool loop_init_7 = true;
        while(true) {
            if (!loop_init_7) {
                int _e1437 = i_18;
                i_18 = (_e1437 + 1);
            }
            loop_init_7 = false;
            int _e671 = i_18;
            if ((_e671 <= last_1)) {
            } else {
                break;
            }
            {
                int _e673 = i_18;
                if (((_e673 % 8) == 0)) {
                    int _e680 = i_18;
                    local_37 = ((_e680 + 8) <= last_1);
                } else {
                    local_37 = false;
                }
                bool _e685 = local_37;
                if (_e685) {
                    int _e686 = i_18;
                    vec3 _e689 = pl_trail_pt((_e686 + 8), last_1, thead_1, _e7, seed_19);
                    vec3 pg = (_e689 + C_7);
                    vec3 _e691 = pa;
                    vec3 cg = (0.5 * (_e691 + pg));
                    int _e695 = i_18;
                    float ag = max((_e7 - (_e625 + (_e627 * float(_e695)))), 0.0);
                    vec3 _e702 = pa;
                    float rg = (((0.65 * length((pg - _e702))) + (3.4 * (7.0 + (5.5 * sqrt(ag))))) + 4.0);
                    float tg = max(dot(cg, rd_6), 0.0);
                    if (!((length((cg - (rd_6 * tg))) > rg))) {
                        local_38 = ((tg - rg) > scene_len_1);
                    } else {
                        local_38 = true;
                    }
                    bool _e730 = local_38;
                    if (_e730) {
                        pa = pg;
                        have_pv = false;
                        have_pc = false;
                        int _e733 = i_18;
                        i_18 = (_e733 + 7);
                        continue;
                    }
                }
                bool _e736 = have_pv;
                if (!(_e736)) {
                    int _e738 = i_18;
                    vec3 _e741 = pl_trail_pt((_e738 - 1), last_1, thead_1, _e7, seed_19);
                    pv = (_e741 + C_7);
                }
                vec3 _e743 = pc_1;
                pb = _e743;
                bool _e745 = have_pc;
                if (!(_e745)) {
                    int _e747 = i_18;
                    vec3 _e750 = pl_trail_pt((_e747 + 1), last_1, thead_1, _e7, seed_19);
                    pb = (_e750 + C_7);
                }
                vec3 _e752 = pb;
                vec3 _e753 = pb;
                vec3 _e754 = pa;
                pn = (_e752 + (_e753 - _e754));
                int _e758 = i_18;
                if ((_e758 < last_1)) {
                    int _e760 = i_18;
                    vec3 _e763 = pl_trail_pt((_e760 + 2), last_1, thead_1, _e7, seed_19);
                    pn = (_e763 + C_7);
                }
                vec3 _e765 = pn;
                pc_1 = _e765;
                have_pc = true;
                vec3 pa_1 = pa;
                vec3 pv_1 = pv;
                vec3 _e769 = pa;
                pv = _e769;
                have_pv = true;
                vec3 _e771 = pb;
                pa = _e771;
                vec3 _e772 = pb;
                vec3 ab_5 = (_e772 - pa_1);
                float len_ab = max(length(ab_5), 0.0001);
                vec3 da = (ab_5 / vec3(len_ab));
                int _e779 = i_18;
                float te_a = (_e625 + (_e627 * float(_e779)));
                float age_a = max((_e7 - te_a), 0.0);
                na = da;
                oa = pa_1;
                int _e788 = i_18;
                if ((_e788 == 0)) {
                    oa = (pa_1 - (da * (2.0 + (2.0 * sqrt(age_a)))));
                } else {
                    na = normalize((da + normalize(((pa_1 - pv_1) + vec3(0.0, 1e-5, 0.0)))));
                }
                nb = da;
                vec3 _e808 = pb;
                ob = _e808;
                int _e810 = i_18;
                if ((_e810 < last_1)) {
                    vec3 _e812 = pn;
                    vec3 _e813 = pb;
                    nb = normalize((da + normalize(((_e812 - _e813) + vec3(0.0, 1e-5, 0.0)))));
                } else {
                    vec3 _e823 = pb;
                    ob = (_e823 + ((da * (12.0 + (8.0 * sqrt(max((_e7 - thead_1), 0.0))))) * step(PL_HIT, _e7)));
                }
                vec3 _e837 = oa;
                vec3 _e838 = na;
                vec2 _e839 = pl_half(rd_6, _e837, _e838);
                vec3 _e840 = ob;
                vec3 _e841 = nb;
                vec2 _e843 = pl_half(rd_6, _e840, -(_e841));
                float t1_1 = max(max(_e839.x, _e843.x), 0.0);
                float t2_ = min(min(_e839.y, _e843.y), scene_len_1);
                if ((t2_ <= t1_1)) {
                    continue;
                }
                vec3 _e854 = pb;
                vec3 _e857 = pl_ray_seg(rd_6, pa_1, _e854, -10000.0, 10000.0);
                float tn_1 = clamp(_e857.y, t1_1, t2_);
                float sz_1 = clamp((dot(((rd_6 * tn_1) - pa_1), da) / len_ab), 0.0, 1.0);
                vec3 cp = ((pa_1 + (ab_5 * sz_1)) + ((rd_6 * _e857.y) - (pa_1 + (ab_5 * _e857.z))));
                float te_1 = clamp((te_a + (_e627 * sz_1)), _e625, thead_1);
                float age_1 = max((_e7 - te_1), 0.0);
                float dive = smoothstep(8.400001, 11.0, te_1);
                float smk_1 = smoothstep(4.0, 7.0, te_1);
                float rad = mix((3.0 + (3.0 * sqrt(age_1))), mix((6.0 + (5.0 * sqrt(age_1))), (7.0 + (5.5 * sqrt(age_1))), dive), smk_1);
                if ((_e857.x < (rad * 3.4))) {
                    float sw = ((2.2 * rad) + 3.0);
                    int _e913 = i_18;
                    vec3 _e914 = pl_trail_drift(_e913, age_a, seed_19);
                    vec3 la = (pa_1 - _e914);
                    vec3 _e916 = pb;
                    lb = _e916;
                    int _e918 = i_18;
                    if ((_e918 < last_1)) {
                        vec3 _e920 = pb;
                        int _e921 = i_18;
                        vec3 _e928 = pl_trail_drift((_e921 + 1), max((_e7 - (te_a + _e627)), 0.0), seed_19);
                        lb = (_e920 - _e928);
                    }
                    vec3 _e930 = lb;
                    vec3 laid = (mix(la, _e930, sz_1) - C_7);
                    vec3 across = (((cp - (pa_1 + (ab_5 * sz_1))) / vec3(sw)) + sd);
                    float lv = log2((sw / 8.0));
                    float lk = floor(lv);
                    float lf = (lv - lk);
                    float sA = (8.0 * exp2(lk));
                    vec3 qa_1 = (((laid / vec3(sA)) + across) + vec3((lk * 17.3), (lk * 5.1), 0.0));
                    vec3 qb = (((laid / vec3((2.0 * sA))) + across) + vec3(((lk + 1.0) * 17.3), ((lk + 1.0) * 5.1), 0.0));
                    float lsp = (1.0 / sqrt(((lf * lf) + ((1.0 - lf) * (1.0 - lf)))));
                    float sn = max(length(cross(rd_6, da)), 0.08);
                    float qs = (1.0 / ((2.2 * rad) + 3.0));
                    float along_1 = (((tn_1 * px_a) / sn) * qs);
                    float thru = (((((2.0 * sqrt(max((((2.1 * rad) * rad) - (_e857.x * _e857.x)), 0.0))) * abs(dot(rd_6, da))) / sn) * qs) + 0.001);
                    float w1_ = min(clamp((2.0 * sqrt((1.0 / thru))), 0.0, 1.0), clamp((2.0 - (10.0 * along_1)), 0.0, 1.0));
                    float w2_ = min(clamp((2.0 * sqrt((0.385 / thru))), 0.0, 1.0), clamp((2.0 - ((10.0 * along_1) * 2.6)), 0.0, 1.0));
                    float w3_ = min(clamp((2.0 * sqrt((0.164 / thru))), 0.0, 1.0), clamp((2.0 - ((10.0 * along_1) * 6.1)), 0.0, 1.0));
                    n1_ = 0.5;
                    n2_ = 0.5;
                    n3_ = 0.5;
                    if ((w1_ > 0.0)) {
                        vec3 o_6 = vec3(0.0, 0.0, (0.06 * age_1));
                        float _e1069 = gnoise3_((qa_1 + o_6));
                        float _e1071 = gnoise3_((qb + o_6));
                        n1_ = (0.5 + ((mix(_e1069, _e1071, lf) - 0.5) * lsp));
                    }
                    if ((w2_ > 0.0)) {
                        vec3 o_7 = vec3(4.0, (0.08 * age_1), 1.0);
                        float _e1088 = gnoise3_(((qa_1 * 2.6) + o_7));
                        float _e1092 = gnoise3_(((qb * 2.6) + o_7));
                        n2_ = (0.5 + ((mix(_e1088, _e1092, lf) - 0.5) * lsp));
                    }
                    if ((w3_ > 0.0)) {
                        vec3 o_8 = vec3(1.0, 7.0, (0.15 * age_1));
                        float _e1109 = gnoise3_(((qa_1 * 6.1) + o_8));
                        float _e1113 = gnoise3_(((qb * 6.1) + o_8));
                        n3_ = (0.5 + ((mix(_e1109, _e1113, lf) - 0.5) * lsp));
                    }
                    float _e1122 = n1_;
                    float _e1130 = n2_;
                    float _e1137 = n3_;
                    float puff = (((0.5 + ((0.62 * w1_) * (_e1122 - 0.5))) + ((0.3 * w2_) * (_e1130 - 0.5))) + ((0.08 * w3_) * (_e1137 - 0.5)));
                    float rw = (rad * (0.45 + (1.0 * puff)));
                    float rr = (_e857.x / rw);
                    float prof = (exp(((-(rr) * rr) * 1.4)) * smoothstep(2.3, 1.5, rr));
                    float ka = ((1.183 * sn) / rw);
                    float _e1164 = pl_erf(((t2_ - _e857.y) * ka));
                    float _e1168 = pl_erf(((t1_1 - _e857.y) * ka));
                    float gin = ((0.5 * (_e1164 - _e1168)) / max(sn, 0.5));
                    float thr = (mix(0.32, 0.12, smk_1) + (0.38 * smoothstep(1.5, 18.0, age_1)));
                    float m_3 = (((puff - thr) * 3.2) + (0.3 * exp((-(age_1) / 0.8))));
                    float sl = ((0.448 * sqrt((((0.384 * (1.0 - (w1_ * w1_))) + (0.09 * (1.0 - (w2_ * w2_)))) + (0.0064 * (1.0 - (w3_ * w3_)))))) + 0.001);
                    float dens_1 = clamp((sl * log((1.0 + exp(clamp((m_3 / sl), -30.0, 30.0))))), 0.0, 1.0);
                    float sig = ((((0.26 * exp((-(age_1) / 6.0))) + ((0.25 * exp((-(age_1) / 0.7))) * dive)) * mix(0.35, 1.0, smk_1)) * fade);
                    float dtau = (((((sig * prof) * dens_1) * 1.6) * rad) * gin);
                    vec3 axis = (pa_1 + (ab_5 * sz_1));
                    vec3 nrm_1 = normalize((((cp - axis) - (rd_6 * (0.6 * rad))) + vec3(0.0, 0.0001, 0.0)));
                    float _e1264 = n1_;
                    float ln = (0.5 + (w1_ * (_e1264 - 0.5)));
                    float lit = ((0.35 + (0.65 * clamp(((dot(nrm_1, L_2) * 0.5) + 0.5), 0.0, 1.0))) * (0.6 + ((0.8 * ln) * ln)));
                    alb = mix(vec3(0.5, 0.5, 0.52), vec3(0.17, 0.145, 0.125), smk_1);
                    vec3 _e1296 = alb;
                    vec3 _e1297 = alb;
                    alb = mix(_e1296, ((_e1297 * 1.35) + vec3(0.03)), smoothstep(4.0, 20.0, age_1));
                    vec3 _e1307 = alb;
                    c_13 = (_e1307 * (((sunc * lit) * 0.85) + (amb * (0.6 + (0.4 * ln)))));
                    vec3 _e1319 = c_13;
                    c_13 = (_e1319 + ((((vec3(1.9, 0.75, 0.22) * exp((-(age_1) / 0.12))) * dive) * step(_e7, 13.900001)) * (0.4 + (0.6 * ln))));
                    vec3 _e1339 = c_13;
                    c_13 = mix(_e1339, haze_c, ((1.0 - exp((-(tn_1) / 3000.0))) * 0.75));
                    vec3 _e1349 = tc;
                    vec3 _e1350 = c_13;
                    tc = (_e1349 + (_e1350 * dtau));
                    float _e1353 = tau_2;
                    tau_2 = (_e1353 + dtau);
                    float gx = length(((rd_6 * tn_1) - axis));
                    float chord = (2.0 * sqrt(max(((rad * rad) - (gx * gx)), 0.0)));
                    float fl = ((dive * exp((-(age_1) / 0.13))) * step(_e7, 13.650001));
                    float fw = (rad * (0.75 - (0.35 * clamp((age_1 / 0.3), 0.0, 1.0))));
                    float fprof = (exp((-(pow((gx / max(fw, 0.5)), 2.0)) * 1.6)) * min((fw * 0.5), 1.0));
                    vec3 _e1396 = glow;
                    glow = max(_e1396, (((mix(vec3(3.2, 1.0, 0.18), vec3(4.0, 2.6, 1.0), exp((-(age_1) / 0.06))) * fl) * 1.6) * fprof));
                    float fh = (((1.0 - dive) * exp((-(age_1) / 0.45))) * step(_e7, PL_HIT));
                    vec3 _e1425 = glow;
                    glow = max(_e1425, ((vec3(2.4, 2.3, 2.1) * fh) * min((chord * 0.6), 1.2)));
                }
            }
        }
        float _e1440 = tau_2;
        if ((_e1440 > 0.0)) {
            float _e1443 = tau_2;
            float al_1 = (1.0 - exp(-(_e1443)));
            if ((stage == 0u)) {
                vec3 _e1450 = col_2;
                vec3 _e1451 = tc;
                float _e1452 = tau_2;
                col_2 = mix(_e1450, (_e1451 / vec3(_e1452)), (al_1 * _e12));
            } else {
                vec3 _e1457 = tc;
                float _e1458 = tau_2;
                pl_over(hc, (_e1457 / vec3(_e1458)), (al_1 * _e12));
            }
        }
        if ((stage == 0u)) {
            vec3 _e1464 = col_2;
            vec3 _e1465 = glow;
            col_2 = (_e1464 + (_e1465 * _e12));
        } else {
            vec4 _e1468 = hc;
            vec3 _e1470 = glow;
            float _e1474 = hc.w;
            hc = vec4((_e1468.xyz + (_e1470 * _e12)), _e1474);
        }
    }
    if (have) {
        local_39 = (_e7 > 6.6000004);
    } else {
        local_39 = false;
    }
    bool _e1481 = local_39;
    if (_e1481) {
        local_40 = (_e7 < 20.6);
    } else {
        local_40 = false;
    }
    bool _e1487 = local_40;
    if (_e1487) {
        float _e1489 = pl_w(7u);
        int nf = min(int((_e1489 + 0.5)), 32);
        bool loop_init_8 = true;
        while(true) {
            if (!loop_init_8) {
                int _e1847 = f;
                f = (_e1847 + 1);
            }
            loop_init_8 = false;
            int _e1505 = f;
            if ((_e1505 < nf)) {
            } else {
                break;
            }
            {
                int _e1509 = f;
                uint b_15 = (PL_FR + (PL_FW * uint(_e1509)));
                float _e1513 = pl_w(b_15);
                float s_12 = (_e7 - _e1513);
                if ((s_12 <= 0.0)) {
                    continue;
                }
                float _e1519 = pl_w((b_15 + 1u));
                float _e1522 = pl_w((b_15 + 2u));
                float _e1525 = pl_w((b_15 + 3u));
                bool spark = (_e1525 > 0.5);
                float _e1530 = pl_w((b_15 + 4u));
                float kd = max(_e1530, 0.05);
                float _e1535 = pl_w((b_15 + 5u));
                float _e1538 = pl_w((b_15 + 6u));
                float _e1541 = pl_w((b_15 + 7u));
                vec3 p0_1 = (vec3(_e1535, _e1538, _e1541) + C_7);
                float _e1546 = pl_w((b_15 + 8u));
                float _e1549 = pl_w((b_15 + 9u));
                float _e1552 = pl_w((b_15 + 10u));
                vec3 v0_2 = vec3(_e1546, _e1549, _e1552);
                if ((stage != 1u)) {
                    local_41 = (s_12 < _e1519);
                } else {
                    local_41 = false;
                }
                bool _e1560 = local_41;
                if (_e1560) {
                    vec3 _e1561 = pl_frag(p0_1, v0_2, kd, s_12);
                    vec3 _e1568 = pl_frag(p0_1, v0_2, kd, max((s_12 - (spark ? 0.05 : 0.03)), 0.0));
                    vec3 _e1569 = ray_seg(rd_6, _e1561, _e1568);
                    if ((_e1569.y < ((stage == 2u) ? min((scene_len_1 + 2.0), up_t) : (scene_len_1 + 2.0)))) {
                        float w_7 = max(_e1522, ((_e1569.y * px_a) * 0.8));
                        float e_8 = min((_e1522 / w_7), 1.0);
                        float u_17 = (s_12 / _e1519);
                        vec3 hot_1 = (spark ? vec3(4.0, 3.2, 1.8) : mix(vec3(4.0, 2.3, 1.0), vec3(2.6, 0.75, 0.12), u_17));
                        int _e1605 = f;
                        float fl_1 = (0.75 + (0.25 * sin(((_e7 * 41.0) + (float(_e1605) * 2.3)))));
                        vec3 _e1615 = fglow;
                        fglow = (_e1615 + (((((hot_1 * ((exp(-(pow((_e1569.x / w_7), 2.0))) * 3.0) + (0.25 * exp((-(_e1569.x) / (w_7 * 4.0)))))) * e_8) * e_8) * (1.0 - (u_17 * u_17))) * fl_1));
                    }
                }
                if ((stage != 2u)) {
                    local_42 = !(spark);
                } else {
                    local_42 = false;
                }
                bool _e1648 = local_42;
                if (_e1648) {
                    float s_hi = min(s_12, _e1519);
                    float s_lo = max((s_12 - 3.5), 0.0);
                    vec3 _e1654 = pl_frag(p0_1, v0_2, kd, s_hi);
                    vec3 _e1655 = pl_frag(p0_1, v0_2, kd, s_lo);
                    vec3 cq = (0.5 * (_e1655 + _e1654));
                    float rq = (((0.75 * length((_e1654 - _e1655))) + ((2.0 * _e1522) * (0.6 + (1.1 * sqrt((s_12 - s_lo)))))) + 3.0);
                    float tq_2 = max(dot(cq, rd_6), 0.0);
                    if ((s_hi > s_lo)) {
                        local_43 = (length((cq - (rd_6 * tq_2))) < rq);
                    } else {
                        local_43 = false;
                    }
                    bool _e1686 = local_43;
                    if (_e1686) {
                        local_44 = ((tq_2 - rq) < scene_len_1);
                    } else {
                        local_44 = false;
                    }
                    bool _e1692 = local_44;
                    if (_e1692) {
                        qa = _e1655;
                        j_2 = 1;
                        bool loop_init_9 = true;
                        while(true) {
                            if (!loop_init_9) {
                                int _e1844 = j_2;
                                j_2 = (_e1844 + 1);
                            }
                            loop_init_9 = false;
                            int _e1696 = j_2;
                            if ((_e1696 <= 8)) {
                            } else {
                                break;
                            }
                            {
                                int _e1700 = j_2;
                                float sj = (s_lo + (((s_hi - s_lo) * float(_e1700)) / 8.0));
                                vec3 _e1706 = pl_frag(p0_1, v0_2, kd, sj);
                                vec3 _e1707 = qa;
                                vec3 _e1708 = ray_seg(rd_6, _e1707, _e1706);
                                float age_2 = (s_12 - (sj - (((s_hi - s_lo) / 8.0) * (1.0 - _e1708.z))));
                                float rad_1 = (_e1522 * (0.6 + (1.1 * sqrt(age_2))));
                                if ((_e1708.x < (rad_1 * 2.0))) {
                                    local_45 = (_e1708.y < (scene_len_1 + rad_1));
                                } else {
                                    local_45 = false;
                                }
                                bool _e1734 = local_45;
                                if (_e1734) {
                                    if (!((_e1708.z < 0.9999))) {
                                        int _e1743 = j_2;
                                        local_47 = (_e1743 == 8);
                                    } else {
                                        local_47 = true;
                                    }
                                    bool _e1747 = local_47;
                                    local_46 = _e1747;
                                } else {
                                    local_46 = false;
                                }
                                bool _e1749 = local_46;
                                if (_e1749) {
                                    vec3 cp_1 = (rd_6 * _e1708.y);
                                    int _e1759 = f;
                                    float _e1768 = gnoise3_((((cp_1 - C_7) / vec3(((2.5 * rad_1) + 1.0))) + vec3((float(_e1759) * 7.1), 0.0, (0.1 * age_2))));
                                    float prof_1 = exp((-(pow((_e1708.x / (rad_1 * (0.5 + _e1768))), 2.0)) * 1.4));
                                    float dens_2 = clamp((((_e1768 - 0.18) - (0.25 * smoothstep(0.5, 3.5, age_2))) * 3.0), 0.0, 1.0);
                                    float dtau_1 = ((((((0.5 * exp((-(age_2) / 1.8))) * prof_1) * dens_2) * 1.6) * rad_1) * fade);
                                    c_14 = (vec3(0.19, 0.16, 0.14) * ((sunc * 0.75) + (amb * 0.8)));
                                    vec3 _e1814 = c_14;
                                    c_14 = (_e1814 + ((vec3(1.6, 0.6, 0.15) * exp((-(age_2) / 0.1))) * step(s_12, _e1519)));
                                    vec3 _e1827 = c_14;
                                    c_14 = mix(_e1827, haze_c, ((1.0 - exp((-(_e1708.y) / 3000.0))) * 0.75));
                                    vec3 _e1838 = ftc;
                                    vec3 _e1839 = c_14;
                                    ftc = (_e1838 + (_e1839 * dtau_1));
                                    float _e1842 = ftau;
                                    ftau = (_e1842 + dtau_1);
                                }
                                qa = _e1706;
                            }
                        }
                    }
                }
            }
        }
        float _e1850 = ftau;
        if ((_e1850 > 0.0)) {
            if ((stage == 0u)) {
                vec3 _e1855 = col_2;
                vec3 _e1856 = ftc;
                float _e1857 = ftau;
                float _e1860 = ftau;
                col_2 = mix(_e1855, (_e1856 / vec3(_e1857)), ((1.0 - exp(-(_e1860))) * _e12));
            } else {
                vec3 _e1867 = ftc;
                float _e1868 = ftau;
                float _e1871 = ftau;
                pl_over(hc, (_e1867 / vec3(_e1868)), ((1.0 - exp(-(_e1871))) * _e12));
            }
        }
        vec3 _e1877 = col_2;
        vec3 _e1878 = fglow;
        col_2 = (_e1877 + ((_e1878 * _e12) * fade));
    }
    col_t = ((stage == 2u) ? up_t : 1000000000.0);
    float cgrow_1 = ((1.0 + (0.012 * max((a_19 - 6.0), 0.0))) + (0.006 * max((a_19 - PL_SOFT0_), 0.0)));
    float _e1903 = pl_w(5u);
    vec3 _e1918 = pl_wind();
    vec3 ctop_1 = ((C_7 + vec3(0.0, (5.0 + (((1.08 * _e1903) * (1.0 + (0.006 * a_19))) * cgrow_1)), 0.0)) + (_e1918 * a_19));
    vec3 _e1928 = pl_ray_seg(rd_6, (C_7 - vec3(0.0, 30.0, 0.0)), ctop_1, 0.0, 1.0);
    if ((stage != 2u)) {
        local_48 = have;
    } else {
        local_48 = false;
    }
    bool _e1934 = local_48;
    if (_e1934) {
        local_49 = (a_19 > 0.0);
    } else {
        local_49 = false;
    }
    bool _e1940 = local_49;
    if (_e1940) {
        local_50 = (_e1928.x < ((130.0 * cgrow_1) + 50.0));
    } else {
        local_50 = false;
    }
    bool _e1950 = local_50;
    if (_e1950) {
        PlCol _e1951 = pl_column(a_19, C_7);
        cl = _e1951;
        int _e1954 = cl.n;
        if ((_e1954 > 0)) {
            vec3 _e1958 = cl.lo;
            vec3 _e1960 = cl.hi;
            vec2 _e1961 = pl_box(rd_6, _e1958, _e1960);
            float t1_2 = min(_e1961.y, scene_len_1);
            if ((t1_2 > _e1961.x)) {
                t_4 = _e1961.x;
                float _e1983 = ign((in_1.position.xy + vec2((fract((_e7 * 7.0)) * 37.0), 0.0)));
                float _e1985 = pl_w(5u);
                float ph_1 = (0.8 + ((0.5 + (1.6 * warm)) * pow(clamp(dot(rd_6, L_2), 0.0, 1.0), 5.0)));
                float soft_1 = smoothstep(PL_SOFT0_, PL_SOFT1_, a_19);
                float lift_1 = (((_e1985 * 0.4) * smoothstep(PL_SOFT0_, 38.0, a_19)) - 30.0);
                float thin_1 = exp((-(max(((a_19 - PL_SOFT0_) - 8.0), 0.0)) / 4.5));
                bool loop_init_10 = true;
                while(true) {
                    if (!loop_init_10) {
                        int _e2398 = i_19;
                        i_19 = (_e2398 + 1);
                    }
                    loop_init_10 = false;
                    int _e2030 = i_19;
                    if ((_e2030 < 96)) {
                    } else {
                        break;
                    }
                    {
                        float _e2033 = t_4;
                        if (!((_e2033 > t1_2))) {
                            float _e2038 = tr;
                            local_51 = (_e2038 < 0.03);
                        } else {
                            local_51 = true;
                        }
                        bool _e2042 = local_51;
                        if (_e2042) {
                            break;
                        }
                        float _e2043 = t_4;
                        vec3 p_26 = (rd_6 * _e2043);
                        float _e2045 = pl_col_base(cl, p_26);
                        if ((_e2045 > 40.0)) {
                            float _e2048 = t_4;
                            t_4 = ((_e2048 + _e2045) - 34.0);
                            continue;
                        }
                        float _e2052 = t_4;
                        float st = (max(3.5, (_e2052 * 0.008)) * (0.75 + (0.5 * _e1983)));
                        vec4 _e2063 = pl_col_sdf(cl, p_26, _e2045, true);
                        float ramp = clamp((-(_e2063.x) / (_e2063.z + (26.0 * soft_1))), 0.0, 1.0);
                        den = ((ramp * mix(clamp((0.15 + (1.7 * _e2063.w)), 0.0, 1.0), 1.0, (ramp * ramp))) * thin_1);
                        float _e2084 = den;
                        den = (_e2084 * smoothstep((lift_1 - 25.0), (lift_1 + 35.0), (p_26.y - C_7.y)));
                        if ((soft_1 > 0.0)) {
                            float _e2098 = den;
                            local_52 = (_e2098 > 0.002);
                        } else {
                            local_52 = false;
                        }
                        bool _e2102 = local_52;
                        if (_e2102) {
                            vec3 _e2106 = pl_wind();
                            float _e2117 = gnoise3_(((((p_26 + cam_1) * 0.09090909) - (_e2106 * (a_19 * 0.09))) + vec3(0.0, (-0.05 * a_19), 0.0)));
                            float _e2118 = den;
                            den = (_e2118 * mix(1.0, clamp((0.2 + (1.6 * _e2117)), 0.0, 1.0), soft_1));
                        }
                        float _e2127 = den;
                        if ((_e2127 > 0.002)) {
                            float _e2130 = tr;
                            if (!((_e2130 > 0.25))) {
                                int _e2136 = nl_1;
                                local_53 = (_e2136 == 0);
                            } else {
                                local_53 = true;
                            }
                            bool _e2140 = local_53;
                            if (_e2140) {
                                vec3 fp = (p_26 + (L_2 * 5.0));
                                float _e2144 = pl_col_base(cl, fp);
                                vec4 _e2146 = pl_col_sdf(cl, fp, _e2144, false);
                                lc_face = (_e2146.x - _e2063.x);
                                float _e2153 = pl_col_base(cl, (p_26 + (L_2 * 11.0)));
                                float s1_2 = clamp(((8.0 - _e2153) / 22.0), 0.0, 1.0);
                                float _e2162 = pl_col_base(cl, (p_26 + (L_2 * 30.0)));
                                float s2_ = clamp(((8.0 - _e2162) / 30.0), 0.0, 1.0);
                                float _e2171 = pl_col_base(cl, (p_26 + (L_2 * 62.0)));
                                float s3_ = clamp(((6.0 - _e2171) / 40.0), 0.0, 1.0);
                                lc_bulk = exp((-((((s1_2 * 10.0) + (s2_ * 18.0)) + (s3_ * 22.0))) * 0.3));
                            }
                            int _e2189 = nl_1;
                            nl_1 = (_e2189 + 1);
                            float _e2192 = lc_face;
                            float lam = mix(clamp((0.2 + (_e2192 / 5.0)), 0.0, 1.0), 0.65, soft_1);
                            float _e2200 = lc_bulk;
                            float tsun = (mix(_e2200, 0.7, soft_1) * lam);
                            float hy_1 = clamp(((p_26.y - C_7.y) / max(_e1985, 1.0)), 0.0, 1.0);
                            float deep = clamp((-(_e2045) / 45.0), 0.0, 1.0);
                            float ao = mix(((0.65 + (0.35 * _e2063.y)) * (1.0 - (0.55 * deep))), 0.75, soft_1);
                            float mv = ((0.9 + (0.2 * (_e2063.w - 0.5))) + (0.25 * (_e2063.y - 0.5)));
                            vec3 alb_1 = (mix(vec3(0.56, 0.48, 0.39), vec3(0.53, 0.49, 0.44), smoothstep(0.05, 0.5, hy_1)) * mv);
                            vec3 _e2253 = skyl;
                            vec3 _e2254 = skyl;
                            vec3 skyg = (mix(mix(_e2253, vec3(dot(_e2254, vec3(0.2126, 0.7152, 0.0722))), 0.45), _e458, 0.15) * (1.0 - (0.35 * warm)));
                            c_15 = (alb_1 * (((skyg * ((0.48 * ao) * (0.3 + (0.7 * hy_1)))) + (((vec3(0.2, 0.17, 0.13) * day) * (1.0 - (0.6 * warm))) * ao)) + ((sunc * vec3(0.95, 0.85, 0.72)) * ((1.05 * tsun) * ph_1))));
                            float core_1 = exp((min(_e2045, 0.0) / 26.0));
                            float fire = ((exp((-(a_19) / 0.25)) * exp((-(max((p_26.y - C_7.y), 0.0)) / (16.0 + (40.0 * a_19))))) * core_1);
                            vec3 _e2325 = c_15;
                            c_15 = ((_e2325 * (1.0 - clamp((fire * 2.0), 0.0, 1.0))) + ((vec3(3.6, 1.25, 0.18) * (0.6 + (0.6 * _e2063.y))) * clamp((fire * 1.6), 0.0, 1.0)));
                            float _e2347 = den;
                            float ext = ((_e2347 * 0.4) * st);
                            float al_2 = (1.0 - exp(-(ext)));
                            vec3 _e2355 = acc_1;
                            float _e2356 = tr;
                            vec3 _e2358 = c_15;
                            acc_1 = (_e2355 + ((_e2356 * al_2) * _e2358));
                            float _e2361 = tmid;
                            float _e2362 = tr;
                            float _e2364 = t_4;
                            tmid = (_e2361 + ((_e2362 * al_2) * _e2364));
                            float _e2367 = wmid;
                            float _e2368 = tr;
                            wmid = (_e2367 + (_e2368 * al_2));
                            float _e2371 = tr;
                            tr = (_e2371 * (1.0 - al_2));
                        }
                        float _e2375 = t_4;
                        int _e2383 = i_19;
                        t_4 = (_e2375 + ((_e2063.x > 0.0) ? max((0.55 * _e2063.x), (((0.12 * st) + 0.25) * min((1.0 + (0.06 * float(_e2383))), 2.5))) : st));
                    }
                }
                float _e2401 = tr;
                if ((_e2401 < 0.999)) {
                    float _e2404 = tmid;
                    float _e2405 = wmid;
                    float dist = (_e2404 / max(_e2405, 0.0001));
                    float _e2409 = tr;
                    if ((_e2409 < 0.5)) {
                        col_t = dist;
                    }
                    float ap_1 = (1.0 - exp((-(dist) / 2600.0)));
                    vec3 _e2418 = acc_1;
                    float _e2419 = tr;
                    vec3 ccol = mix((_e2418 / vec3(max((1.0 - _e2419), 0.0001))), haze_c, (ap_1 * 0.8));
                    if ((stage == 0u)) {
                        vec3 _e2431 = col_2;
                        float _e2432 = tr;
                        col_2 = mix(_e2431, ccol, (((1.0 - _e2432) * _e12) * fade));
                    } else {
                        float _e2438 = tr;
                        pl_over(hc, ccol, (((1.0 - _e2438) * _e12) * fade));
                    }
                }
            }
        }
    }
    if ((stage != 1u)) {
        local_54 = have;
    } else {
        local_54 = false;
    }
    bool _e2448 = local_54;
    if (_e2448) {
        local_55 = (_e7 > 2.8);
    } else {
        local_55 = false;
    }
    bool _e2454 = local_55;
    if (_e2454) {
        local_56 = (_e7 < 13.64);
    } else {
        local_56 = false;
    }
    bool _e2460 = local_56;
    if (_e2460) {
        vec3 _e2461 = pl_head(_e7);
        vec3 Hp = (_e2461 + C_7);
        float dh = length(Hp);
        vec3 hn = (Hp / vec3(dh));
        float cth_1 = dot(rd_6, hn);
        float th_2 = sqrt(max((2.0 * (1.0 - cth_1)), 0.0));
        vec3 _e2474 = project_rel(Hp);
        if ((_e2474.z > 0.0)) {
            local_57 = all(greaterThan(_e2474.xy, vec2(0.0)));
        } else {
            local_57 = false;
        }
        bool _e2488 = local_57;
        if (_e2488) {
            local_58 = all(lessThan(_e2474.xy, vec2(1.0)));
        } else {
            local_58 = false;
        }
        bool _e2497 = local_58;
        if (_e2497) {
            float _e2499 = depth_at(_e2474.xy);
            bool _e2500 = is_sky(_e2499);
            if (!(_e2500)) {
                vec3 _e2505 = world_offset(_e2474.xy, _e2499);
                local_59 = (length(_e2505) < (dh - 3.0));
            } else {
                local_59 = false;
            }
            bool _e2511 = local_59;
            if (_e2511) {
                vis = 0.0;
            }
        } else {
            if ((cth_1 < 0.0)) {
                vis = 0.0;
            }
        }
        float dive_1 = smoothstep(9.1, 11.400001, _e7);
        float show = smoothstep(2.8, 4.2, _e7);
        float flick = (0.85 + ((0.15 * sin((_e7 * 37.0))) * sin(((_e7 * 23.0) + 1.0))));
        float size = mix(1.6, 8.0, dive_1);
        float thc = max((size / dh), (px_a * 0.9));
        vec3 hot_2 = mix(vec3(1.0, 0.96, 0.9), vec3(1.0, 0.62, 0.2), dive_1);
        float core_2 = (exp(-(pow((th_2 / thc), 2.0))) * mix(14.0, 9.0, dive_1));
        float bloom = (((0.9 / (1.0 + pow((th_2 / ((thc * 4.0) + 0.004)), 2.0))) + (0.18 * exp((-(th_2) / 0.05)))) * mix(1.0, 0.3, dive_1));
        vec3 sv_1 = (rd_6 - (hn * cth_1));
        vec3 up_3 = normalize((cross(cross(hn, vec3(0.0, 1.0, 0.0)), hn) + vec3(0.0, 1e-5, 0.0)));
        float streak = (((exp((-(abs(dot(sv_1, up_3))) / (px_a * 1.5))) * exp((-(th_2) / 0.12))) * 0.25) * (1.0 - dive_1));
        vec3 _e2613 = col_2;
        float _e2618 = vis;
        col_2 = (_e2613 + (((((hot_2 * ((core_2 + bloom) + streak)) * show) * _e2618) * flick) * _e12));
    }
    if ((stage != 2u)) {
        local_60 = (a_19 > 0.0);
    } else {
        local_60 = false;
    }
    bool _e2630 = local_60;
    if (_e2630) {
        local_61 = (a_19 < 32.0);
    } else {
        local_61 = false;
    }
    bool _e2636 = local_61;
    if (_e2636) {
        float rf_1 = (PL_V * a_19);
        ylo = (min(C_7.y, me_3.y) - 6.0);
        yhi = (max(C_7.y, me_3.y) + 45.0);
        float _e2652 = pl_w(PL_HF);
        if ((_e2652 > 1.0)) {
            float _e2655 = ylo;
            float _e2658 = pl_w(1026u);
            ylo = min(_e2655, ((C_7.y + _e2658) - 6.0));
            float _e2663 = yhi;
            float _e2666 = pl_w(1027u);
            yhi = max(_e2663, ((C_7.y + _e2666) + 45.0));
        }
        if (!(_e192)) {
            vec3 sq = (_e197 - C_7);
            float _e2683 = pl_gref(length(sq.xz), me_3, C_7, dme_3);
            vec2 _e2684 = pl_land(sq.xz, _e2683);
            float off_2 = (sq.y - _e2684.x);
            float _e2688 = pl_w(1025u);
            float stp = ((2.0 * max(_e2688, 260.0)) / 95.0);
            loc_1 = vec4(sq.xz, clamp(off_2, -30.0, (2.5 + (0.1 * max((off_2 - 2.5), 0.0)))), ((stp * stp) * 0.6));
        }
        float _e2712 = col_t;
        t1_ = min(min(scene_len_1, _e2712), 1600.0);
        if ((abs(rd_6.y) > 1e-5)) {
            float _e2721 = ylo;
            float ya = (_e2721 / rd_6.y);
            float _e2724 = yhi;
            float yb = (_e2724 / rd_6.y);
            float _e2727 = t0_;
            t0_ = max(_e2727, min(ya, yb));
            float _e2730 = t1_;
            t1_ = min(_e2730, max(ya, yb));
        } else {
            float _e2733 = ylo;
            if (!((_e2733 > 0.0))) {
                float _e2739 = yhi;
                local_62 = (_e2739 < 0.0);
            } else {
                local_62 = true;
            }
            bool _e2743 = local_62;
            if (_e2743) {
                t1_ = -1.0;
            }
        }
        float a2_ = max(dot(rd_6.xz, rd_6.xz), 1e-8);
        float bb = -(dot(rd_6.xz, C_7.xz));
        float cc = dot(C_7.xz, C_7.xz);
        float Ro = (rf_1 + 12.0);
        float Ri = max((rf_1 - 60.0), 0.0);
        float dout = ((bb * bb) - (a2_ * (cc - (Ro * Ro))));
        float din = ((bb * bb) - (a2_ * (cc - (Ri * Ri))));
        float _e2773 = t1_;
        float _e2774 = t0_;
        if ((_e2773 > _e2774)) {
            local_63 = (dout > 0.0);
        } else {
            local_63 = false;
        }
        bool _e2781 = local_63;
        if (_e2781) {
            float oa_2 = ((-(bb) - sqrt(dout)) / a2_);
            float ob_1 = ((-(bb) + sqrt(dout)) / a2_);
            seg = vec2[3](vec2(oa_2, ob_1), vec2(0.0, -1.0), vec2(0.0, -1.0));
            if ((din > 0.0)) {
                local_64 = (Ri > 0.0);
            } else {
                local_64 = false;
            }
            bool _e2811 = local_64;
            if (_e2811) {
                float ia = ((-(bb) - sqrt(din)) / a2_);
                float ib = ((-(bb) + sqrt(din)) / a2_);
                seg[0] = vec2(oa_2, ia);
                seg[1] = vec2(ib, ob_1);
                seg[2] = vec2(ia, ib);
                ns = int[3](12, 10, 6);
            }
            float _e2832 = t0_;
            float _e2833 = t1_;
            float mid_t = clamp((-(bb) / a2_), _e2832, _e2833);
            vec3 pm = ((rd_6 * mid_t) - C_7);
            float side_1 = clamp((abs(dot(normalize(rd_6.xz), (pm.xz / vec2(max(length(pm.xz), 1.0))))) * 1.6), 0.0, 1.0);
            float _e2866 = ign((in_1.position.xy + vec2(0.0, (fract((_e7 * 5.0)) * 53.0))));
            bool loop_init_11 = true;
            while(true) {
                if (!loop_init_11) {
                    int _e3004 = si;
                    si = (_e3004 + 1);
                }
                loop_init_11 = false;
                int _e2874 = si;
                if ((_e2874 < 3)) {
                } else {
                    break;
                }
                {
                    int _e2877 = si;
                    int k2_ = order[_e2877];
                    float _e2882 = seg[k2_].x;
                    float _e2883 = t0_;
                    float sa = max(_e2882, _e2883);
                    float _e2887 = seg[k2_].y;
                    float _e2888 = t1_;
                    float sb = min(_e2887, _e2888);
                    int n_5 = ns[k2_];
                    if (!((n_5 == 0))) {
                        local_65 = (sb <= sa);
                    } else {
                        local_65 = true;
                    }
                    bool _e2899 = local_65;
                    if (!(_e2899)) {
                        float _e2903 = tr_1;
                        local_66 = (_e2903 < 0.02);
                    } else {
                        local_66 = true;
                    }
                    bool _e2907 = local_66;
                    if (_e2907) {
                        continue;
                    }
                    i_20 = 0;
                    bool loop_init_12 = true;
                    while(true) {
                        if (!loop_init_12) {
                            int _e3001 = i_20;
                            i_20 = (_e3001 + 1);
                        }
                        loop_init_12 = false;
                        int _e2910 = i_20;
                        if ((_e2910 < n_5)) {
                        } else {
                            break;
                        }
                        {
                            int _e2912 = i_20;
                            float u0_ = ((float(_e2912) + _e2866) / float(n_5));
                            int _e2917 = i_20;
                            float u1_ = (((float(_e2917) + _e2866) + 1.0) / float(n_5));
                            float t_8 = (sa + (((sb - sa) * u0_) * u0_));
                            float dt_3 = ((sb - sa) * ((u1_ * u1_) - (u0_ * u0_)));
                            vec3 p_27 = (rd_6 * t_8);
                            vec4 _e2934 = loc_1;
                            vec2 _e2935 = pl_dust(p_27, C_7, a_19, me_3, dme_3, side_1, _e2934);
                            float den_3 = (_e2935.x * smoothstep(2.0, 30.0, t_8));
                            if ((den_3 <= 0.001)) {
                                continue;
                            }
                            float al_3 = (1.0 - exp(((-(den_3) * dt_3) * 0.3)));
                            float h_8 = _e2935.y;
                            vec3 wq = (p_27 + cam_1);
                            float _e2965 = gnoise3_(((wq * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, ((-1.2 * a_19) + 0.5), 0.0)));
                            float lo_4 = ((0.45 + (0.55 * clamp((h_8 / 8.0), 0.0, 1.0))) * (0.55 + (0.7 * _e2965)));
                            vec3 dc = (vec3(0.62, 0.55, 0.34) * (((sunc * 0.75) * lo_4) + (amb * 0.6)));
                            vec3 _e2989 = acc_2;
                            float _e2990 = tr_1;
                            acc_2 = (_e2989 + ((_e2990 * al_3) * dc));
                            float _e2994 = tr_1;
                            tr_1 = (_e2994 * (1.0 - al_3));
                            float _e2998 = tr_1;
                            if ((_e2998 < 0.02)) {
                                break;
                            }
                        }
                    }
                }
            }
            if ((stage == 0u)) {
                vec3 _e3009 = col_2;
                vec3 _e3010 = col_2;
                float _e3011 = tr_1;
                vec3 _e3013 = acc_2;
                col_2 = mix(_e3009, ((_e3010 * _e3011) + _e3013), (_e12 * fade));
            } else {
                float kf = (_e12 * fade);
                vec4 _e3018 = hc;
                float _e3022 = tr_1;
                vec3 _e3026 = acc_2;
                float _e3030 = hc.w;
                float _e3033 = tr_1;
                hc = vec4(((_e3018.xyz * ((1.0 - kf) + (kf * _e3022))) + (_e3026 * kf)), (_e3030 * ((1.0 - kf) + (kf * _e3033))));
            }
        }
    }
    if ((stage == 1u)) {
        if ((a_19 > 0.0)) {
            local_67 = (a_19 < 16.0);
        } else {
            local_67 = false;
        }
        bool _e3049 = local_67;
        if (_e3049) {
            float _e3053 = pl_w(8u);
            local_68 = (_e3053 > 0.5);
        } else {
            local_68 = false;
        }
        bool _e3057 = local_68;
        if (_e3057) {
            low = (min(C_7.y, me_3.y) - 4.0);
            float _e3065 = pl_w(PL_HF);
            if ((_e3065 > 1.0)) {
                float _e3068 = low;
                float _e3071 = pl_w(1026u);
                low = min(_e3068, ((C_7.y + _e3071) - 4.0));
            }
            float _e3079 = _group_0_binding_4_fs.resolution.y;
            float _e3083 = _group_0_binding_4_fs.view_params.w;
            float fpx = (_e3079 / (2.0 * tan((_e3083 * 0.5))));
            float wpx = (1.0 / fpx);
            float eka_1 = exp((-0.06 * a_19));
            vec2 pxy = ((floor(in_1.position.xy) * 2.0) + vec2(1.0));
            bool loop_init_13 = true;
            while(true) {
                if (!loop_init_13) {
                    int _e3206 = i_21;
                    i_21 = (_e3206 + 1);
                }
                loop_init_13 = false;
                int _e3105 = i_21;
                if ((_e3105 < PL_DEBRIS)) {
                } else {
                    break;
                }
                {
                    int _e3108 = i_21;
                    PlChunk _e3109 = pl_chunk(_e3108, a_19, eka_1, C_7);
                    if (!((_e3109.live <= 0.0))) {
                        float _e3118 = low;
                        local_69 = (_e3109.p.y < _e3118);
                    } else {
                        local_69 = true;
                    }
                    bool _e3121 = local_69;
                    if (_e3121) {
                        continue;
                    }
                    float dist_1 = length(_e3109.p);
                    float off_3 = length((_e3109.p - (rd_6 * dot(_e3109.p, rd_6))));
                    if (!((dist_1 < 1.0))) {
                        local_70 = (off_3 > ((((_e3109.s * 4.5) + (length(_e3109.v) * 0.8)) + 1.5) + ((9.0 * dist_1) * wpx)));
                    } else {
                        local_70 = true;
                    }
                    bool _e3151 = local_70;
                    if (_e3151) {
                        continue;
                    }
                    vec3 _e3153 = project_rel(_e3109.p);
                    if ((_e3153.z < 0.0)) {
                        continue;
                    }
                    float rad_2 = max(((_e3109.s * fpx) / dist_1), 0.55);
                    float reach = ((smoothstep(0.45, 0.8, _e3109.s) > 0.0) ? (((rad_2 * 3.0) + (((length(_e3109.v) * 0.6) * fpx) / dist_1)) + 4.0) : (((rad_2 * 1.4) + (((length(_e3109.v) * 0.03) * fpx) / dist_1)) + 2.0));
                    vec4 _e3194 = _group_0_binding_4_fs.resolution;
                    if ((length((pxy - (_e3153.xy * _e3194.xy))) > (reach + 3.0))) {
                        continue;
                    }
                    float _e3202 = pl_chunk_up(_e3109, C_7, me_3, dme_3);
                    if ((_e3202 > 0.0)) {
                        near = 1.0;
                        break;
                    }
                }
            }
        }
        vec4 _e3209 = hc;
        float _e3212 = col_t;
        float _e3215 = near;
        return PlOut(_e3209, vec4(min(scene_len_1, 60000.0), min(_e3212, 60000.0), _e3215, 0.0));
    }
    if (!((stage == 0u))) {
        local_71 = (up_e.y > 0.0);
    } else {
        local_71 = true;
    }
    bool _e3228 = local_71;
    if (_e3228) {
        local_72 = (a_19 > 0.0);
    } else {
        local_72 = false;
    }
    bool _e3234 = local_72;
    if (_e3234) {
        local_73 = (a_19 < 16.0);
    } else {
        local_73 = false;
    }
    bool _e3240 = local_73;
    if (_e3240) {
        float _e3244 = pl_w(8u);
        local_74 = (_e3244 > 0.5);
    } else {
        local_74 = false;
    }
    bool _e3248 = local_74;
    if (_e3248) {
        float _e3252 = _group_0_binding_4_fs.resolution.y;
        float _e3256 = _group_0_binding_4_fs.view_params.w;
        float fpx_1 = (_e3252 / (2.0 * tan((_e3256 * 0.5))));
        vec2 pxy_1 = in_1.position.xy;
        float _e3265 = col_t;
        float lim = min(scene_len_1, _e3265);
        low_1 = (min(C_7.y, me_3.y) - 4.0);
        float _e3278 = pl_w(PL_HF);
        if ((_e3278 > 1.0)) {
            float _e3281 = low_1;
            float _e3284 = pl_w(1026u);
            low_1 = min(_e3281, ((C_7.y + _e3284) - 4.0));
        }
        float wpx_1 = (1.0 / fpx_1);
        float eka_2 = exp((-0.06 * a_19));
        bool loop_init_14 = true;
        while(true) {
            if (!loop_init_14) {
                int _e3551 = i_22;
                i_22 = (_e3551 + 1);
            }
            loop_init_14 = false;
            int _e3296 = i_22;
            if ((_e3296 < PL_DEBRIS)) {
            } else {
                break;
            }
            {
                int _e3299 = i_22;
                PlChunk _e3300 = pl_chunk(_e3299, a_19, eka_2, C_7);
                ch_1 = _e3300;
                float _e3303 = ch_1.live;
                if (!((_e3303 <= 0.0))) {
                    float _e3311 = ch_1.p.y;
                    float _e3312 = low_1;
                    local_75 = (_e3311 < _e3312);
                } else {
                    local_75 = true;
                }
                bool _e3315 = local_75;
                if (_e3315) {
                    continue;
                }
                vec3 _e3317 = ch_1.p;
                float dist_2 = length(_e3317);
                if (!((dist_2 > lim))) {
                    local_76 = (dist_2 < 1.0);
                } else {
                    local_76 = true;
                }
                bool _e3326 = local_76;
                if (_e3326) {
                    continue;
                }
                vec3 _e3328 = ch_1.p;
                vec3 _e3330 = ch_1.p;
                float off_4 = length((_e3328 - (rd_6 * dot(_e3330, rd_6))));
                float _e3336 = ch_1.s;
                vec3 _e3340 = ch_1.v;
                float reach_w = ((((_e3336 * 4.5) + (length(_e3340) * 0.8)) + 1.5) + ((6.0 * dist_2) * wpx_1));
                if ((off_4 > reach_w)) {
                    continue;
                }
                PlChunk _e3353 = ch_1;
                float _e3354 = pl_chunk_up(_e3353, C_7, me_3, dme_3);
                ch_1.live = _e3354;
                float _e3356 = ch_1.live;
                if ((_e3356 <= 0.0)) {
                    continue;
                }
                vec3 _e3360 = ch_1.p;
                vec3 _e3361 = project_rel(_e3360);
                if ((_e3361.z < 0.0)) {
                    continue;
                }
                vec4 _e3368 = _group_0_binding_4_fs.resolution;
                vec2 q0_ = (_e3361.xy * _e3368.xy);
                float _e3372 = ch_1.s;
                float rad_3 = max(((_e3372 * fpx_1) / dist_2), 0.55);
                float _e3378 = ch_1.s;
                float bigc = smoothstep(0.45, 0.8, _e3378);
                vec3 _e3385 = ch_1.v;
                vec3 _e3397 = ch_1.v;
                float reach_1 = ((bigc > 0.0) ? (((rad_3 * 3.0) + (((length(_e3397) * 0.6) * fpx_1) / dist_2)) + 4.0) : (((rad_3 * 1.4) + (((length(_e3385) * 0.03) * fpx_1) / dist_2)) + 2.0));
                if ((length((pxy_1 - q0_)) > reach_1)) {
                    continue;
                }
                vec3 _e3413 = ch_1.p;
                vec3 _e3415 = ch_1.v;
                vec3 _e3419 = project_rel((_e3413 - (_e3415 * 0.03)));
                vec4 _e3423 = _group_0_binding_4_fs.resolution;
                vec2 q1_3 = (_e3419.xy * _e3423.xy);
                vec2 ab_6 = (q1_3 - q0_);
                float w_8 = clamp((dot((pxy_1 - q0_), ab_6) / max(dot(ab_6, ab_6), 0.0001)), 0.0, 1.0);
                float e_9 = length((pxy_1 - (q0_ + (ab_6 * w_8))));
                int _e3440 = i_22;
                float _e3446 = pl_w(((PL_DB + (PL_DW * uint(_e3440))) + 8u));
                float spin = (a_19 * _e3446);
                float th_3 = atan((pxy_1.y - q0_.y), (pxy_1.x - q0_.x));
                int _e3457 = i_22;
                float lump_1 = ((1.0 + (0.28 * sin((((th_3 * 3.0) + float(_e3457)) + spin)))) + (0.12 * sin(((th_3 * 5.0) - (spin * 1.3)))));
                float _e3481 = ch_1.live;
                float c_27 = ((clamp((((rad_3 * lump_1) + 0.5) - e_9), 0.0, 1.0) * _e3481) * clamp((rad_3 / max((length(ab_6) * 0.5), rad_3)), 0.0, 1.0));
                float _e3490 = cov;
                cov = max(_e3490, c_27);
                if ((bigc > 0.0)) {
                    vec3 _e3495 = ch_1.p;
                    vec3 _e3497 = ch_1.v;
                    vec3 _e3506 = project_rel(((_e3495 - (_e3497 * 0.6)) + vec3(0.0, 1.2, 0.0)));
                    vec4 _e3510 = _group_0_binding_4_fs.resolution;
                    vec2 q2_2 = (_e3506.xy * _e3510.xy);
                    vec2 tb_2 = (q2_2 - q0_);
                    float u_18 = clamp((dot((pxy_1 - q0_), tb_2) / max(dot(tb_2, tb_2), 0.0001)), 0.0, 1.0);
                    float wd = ((rad_3 * (0.6 + (1.6 * u_18))) + 0.5);
                    float et = length((pxy_1 - (q0_ + (tb_2 * u_18))));
                    float _e3532 = smk;
                    float _e3544 = ch_1.live;
                    smk = max(_e3532, (((((clamp((1.0 - (et / wd)), 0.0, 1.0) * (1.0 - u_18)) * 0.45) * bigc) * _e3544) * step(0.5, _e3506.z)));
                }
            }
        }
        vec3 dirt = (vec3(0.035, 0.03, 0.026) * ((amb * 1.5) + (sunc * 0.3)));
        vec3 smoke = (vec3(0.28, 0.29, 0.31) * ((amb * 0.8) + (sunc * 0.25)));
        vec3 _e3574 = col_2;
        float _e3575 = smk;
        col_2 = mix(_e3574, smoke, ((_e3575 * _e12) * fade));
        vec3 _e3579 = col_2;
        float _e3580 = cov;
        col_2 = mix(_e3579, dirt, ((_e3580 * _e12) * fade));
    }
    if ((a_19 > 0.0)) {
        local_77 = (a_19 < 30.0);
    } else {
        local_77 = false;
    }
    bool _e3591 = local_77;
    if (_e3591) {
        float rc = length(C_7.xz);
        float tau_4 = (a_19 - (rc / PL_V));
        if ((tau_4 > -0.1)) {
            local_78 = (rc > 50.0);
        } else {
            local_78 = false;
        }
        bool _e3604 = local_78;
        if (_e3604) {
            float _e3607 = pl_gref(rc, me_3, C_7, dme_3);
            vec2 _e3608 = pl_land(-(C_7.xz), _e3607);
            float hc_1 = (-(C_7.y) - _e3608.x);
            float E = (((((((smoothstep(-0.08, 0.05, tau_4) * ((0.6 * exp((-(tau_4) / 0.8))) + (0.4 * exp((-(tau_4) / 3.5))))) * smoothstep(40.0, 8.0, hc_1)) * smoothstep(2600.0, 900.0, rc)) * smoothstep(50.0, 110.0, rc)) * (1.0 - (0.55 * _e3608.y))) * fade) * _e12);
            if ((E > 0.002)) {
                vec3 dust_c = (vec3(0.5, 0.46, 0.4) * ((sunc * 0.55) + (amb * 0.8)));
                vec3 _e3662 = col_2;
                float lum = dot(_e3662, vec3(0.2126, 0.7152, 0.0722));
                vec3 _e3668 = col_2;
                col_2 = mix(_e3668, mix(vec3(lum), dust_c, 0.5), (0.22 * E));
                vec3 _e3675 = col_2;
                col_2 = (_e3675 * mix(vec3(1.0), vec3(1.03, 0.99, 0.93), E));
                vec2 pxy_2 = in_1.position.xy;
                vec4 _e3688 = _group_0_binding_4_fs.resolution;
                vec2 res = _e3688.xy;
                float _e3697 = gnoise3_(vec3((pxy_2 / vec2((0.15 * res.y))), 3.1));
                float _e3707 = gnoise3_(vec3((pxy_2 / vec2((0.07 * res.y))), 7.7));
                float film = ((_e3697 * 0.8) + (_e3707 * 0.2));
                vec3 _e3711 = col_2;
                col_2 = mix(_e3711, dust_c, ((0.12 * E) * smoothstep(0.35, 0.95, film)));
            }
            float vis_1 = ((((smoothstep(40.0, 8.0, hc_1) * smoothstep(2600.0, 900.0, rc)) * smoothstep(60.0, 140.0, rc)) * (1.0 - (0.5 * _e3608.y))) * _e12);
            if ((vis_1 > 0.0)) {
                local_79 = (tau_4 > 0.2);
            } else {
                local_79 = false;
            }
            bool _e3744 = local_79;
            if (_e3744) {
                vec2 pxy_3 = in_1.position.xy;
                vec4 _e3749 = _group_0_binding_4_fs.resolution;
                vec2 res_1 = _e3749.xy;
                bool loop_init_15 = true;
                while(true) {
                    if (!loop_init_15) {
                        uint _e4001 = i_23;
                        i_23 = (_e4001 + 1u);
                    }
                    loop_init_15 = false;
                    uint _e3757 = i_23;
                    if ((_e3757 < 14u)) {
                    } else {
                        break;
                    }
                    {
                        uint _e3760 = i_23;
                        float _e3762 = mh(_e3760, seed_19, 976u);
                        float t0_2 = (0.25 + (1.4 * _e3762));
                        float age_3 = (tau_4 - t0_2);
                        if ((age_3 <= 0.0)) {
                            continue;
                        }
                        uint _e3770 = i_23;
                        float _e3772 = mh(_e3770, seed_19, 977u);
                        uint _e3777 = i_23;
                        float _e3779 = mh(_e3777, seed_19, 978u);
                        vec2 c_28 = (vec2((0.03 + (0.94 * _e3772)), (0.02 + (0.4 * pow(_e3779, 1.3)))) * res_1);
                        uint _e3788 = i_23;
                        float _e3790 = mh(_e3788, seed_19, 979u);
                        float r_13 = ((0.011 + (0.026 * pow(_e3790, 0.8))) * res_1.y);
                        vec2 d0_1 = (pxy_3 - c_28);
                        if ((dot(d0_1, d0_1) > ((16.0 * r_13) * r_13))) {
                            continue;
                        }
                        uint _e3808 = i_23;
                        float _e3810 = mh(_e3808, seed_19, 980u);
                        float life = (smoothstep(0.0, 0.08, age_3) * (1.0 - smoothstep(6.0, 16.0, (age_3 + (4.0 * _e3810)))));
                        j_3 = 0u;
                        bool loop_init_16 = true;
                        while(true) {
                            if (!loop_init_16) {
                                uint _e3998 = j_3;
                                j_3 = (_e3998 + 1u);
                            }
                            loop_init_16 = false;
                            uint _e3822 = j_3;
                            if ((_e3822 < 4u)) {
                            } else {
                                break;
                            }
                            {
                                uint _e3825 = i_23;
                                uint _e3828 = j_3;
                                float _e3831 = mh(((_e3825 * 7u) + _e3828), seed_19, 992u);
                                uint _e3832 = j_3;
                                if ((_e3832 > 0u)) {
                                    local_80 = (_e3831 > 0.3);
                                } else {
                                    local_80 = false;
                                }
                                bool _e3840 = local_80;
                                if (_e3840) {
                                    continue;
                                }
                                uint _e3841 = i_23;
                                uint _e3844 = j_3;
                                uint k2_1 = ((_e3841 * 7u) + _e3844);
                                float _e3847 = mh(k2_1, seed_19, 993u);
                                uint _e3853 = j_3;
                                float rj = ((_e3853 == 0u) ? r_13 : (r_13 * (0.22 + (0.3 * _e3847))));
                                float _e3859 = mh(k2_1, seed_19, 994u);
                                float ang_4 = (TAU * _e3859);
                                float _e3866 = mh(k2_1, seed_19, 995u);
                                uint _e3873 = j_3;
                                vec2 cj = ((_e3873 == 0u) ? c_28 : (c_28 + ((vec2(cos(ang_4), sin(ang_4)) * r_13) * (1.4 + (0.9 * _e3866)))));
                                vec2 dj = (pxy_3 - cj);
                                float _e3880 = mh(k2_1, seed_19, 996u);
                                float rot_1 = (TAU * _e3880);
                                float cr_1 = cos(rot_1);
                                float sr = sin(rot_1);
                                float _e3895 = mh(k2_1, seed_19, 997u);
                                float stretch_1 = (1.0 + ((mix(0.4, 0.06, smoothstep(0.012, 0.03, (rj / res_1.y))) * 2.0) * _e3895));
                                vec2 e_10 = vec2((((dj.x * cr_1) + (dj.y * sr)) / stretch_1), ((-(dj.x) * sr) + (dj.y * cr_1)));
                                float th_4 = atan(e_10.y, e_10.x);
                                float _e3917 = mh(k2_1, seed_19, 998u);
                                float ph_2 = (TAU * _e3917);
                                float q_15 = ((length(e_10) / rj) * ((1.0 + (0.05 * sin(((3.0 * th_4) + ph_2)))) + (0.035 * sin(((5.0 * th_4) - (2.0 * ph_2))))));
                                if ((q_15 >= 1.4)) {
                                    continue;
                                }
                                float body = (1.0 - smoothstep(0.3, 1.38, q_15));
                                float ring_1 = (body * mix(0.9, 1.15, smoothstep(0.1, 0.8, q_15)));
                                float _e3961 = gnoise3_(vec3((e_10 / vec2((0.8 * rj))), float((k2_1 % 97u))));
                                float mott = (0.94 + (0.12 * _e3961));
                                float _e3967 = mh(k2_1, seed_19, 999u);
                                uint _e3974 = j_3;
                                float op = ((0.14 + (0.34 * pow(_e3967, 0.7))) * ((_e3974 == 0u) ? 1.0 : 0.85));
                                float _e3981 = keep;
                                keep = (_e3981 * (1.0 - (((ring_1 * mott) * op) * life)));
                                float _e3988 = shine;
                                shine = (_e3988 + (((body * smoothstep(0.3, -0.9, (dj.y / rj))) * op) * life));
                            }
                        }
                    }
                }
                vec3 _e4004 = col_2;
                float _e4005 = keep;
                float _e4022 = shine;
                col_2 = ((_e4004 * mix(1.0, _e4005, (vis_1 * fade))) + (((((vec3(0.42, 0.38, 0.33) * ((sunc * 0.45) + (amb * 0.9))) * 0.4) * min(_e4022, 1.0)) * vis_1) * fade));
            }
        }
    }
    vec3 _e4029 = col_2;
    vec3 _e4033 = linear_to_srgb(max(_e4029, vec3(0.0)));
    float _e4034 = capture();
    if ((_e4034 > 2.5)) {
        vec2 sp = floor(in_1.position.xy);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e4033.y * 0.5) + ((_e4033.x + _e4033.z) * 0.25));
        float ycc_co = (_e4033.x - _e4033.z);
        float ycc_cg = (_e4033.y - ((_e4033.x + _e4033.z) * 0.5));
        return PlOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return PlOut(vec4(_e4033, 1.0), vec4(0.0));
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    PlOut _e7 = payload(in_, 0u, vec4(0.0), vec2(1000000000.0, 1.0));
    _fs2p_location0 = _e7.c;
    return;
}

