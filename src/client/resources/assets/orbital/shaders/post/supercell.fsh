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
struct ScFlash {
    vec4 p[3];
};
struct VxFunnel {
    vec3 foot;
    vec3 top;
    vec2 vel;
    float low;
    float touch;
    float debris;
    float rope;
    float r;
    float spin;
};
struct ScVol {
    vec4 c;
    float t;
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
const float SC_FORMED = 6.5;
const float SC_STORM0_ = 4.0;
const float SC_WAVES = 15.0;
const float SC_CONV = 24.0;
const float SC_STORM1_ = 27.85;
const float SC_FINALE = 29.0;
const float SC_CLEAR = 32.5;
const float SC_LEN = 42.0;
const uint SC_B = 16u;
const uint SC_BW = 4u;
const uint SC_NB = 140u;
const uint SC_F = 576u;
const uint VX_W = 148u;
const float VX_DT = 0.5;
const float VX_DOWN = 3.5;
const uint SC_K = 1024u;
const uint SC_I = 1192u;
const uint SC_NI = 64u;
const float SC_BASE = 80.0;
const float SC_WALL = 46.0;
const float SC_TOP = 150.0;
const float SC_TOWER = 315.0;
const float SC_ANV0_ = 270.0;
const float SC_ANV1_ = 335.0;
const float SC_LEAD = 0.09;
const float SC_SUCK = 0.16;
const float VX_ROPE = 4.0;
const float VX_RT = 11.0;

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
    uvec4 c_14 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_14.x | (c_14.y << 8u)) | (c_14.z << 16u)) | (c_14.w << 24u));
}

uint md_len() {
    uvec2 d_5 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_5.x) - 1), (int(d_5.y) - 1)));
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
    float n_6 = _group_0_binding_4_fs.view_params.x;
    float f_9 = _group_0_binding_4_fs.view_params.y;
    return ((n_6 * f_9) / ((depth_1 * (f_9 - n_6)) + n_6));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_24 = (_e16 * ndc);
    return (p_24.xyz / vec3(p_24.w));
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
    vec3 hi_1 = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi_1, lo_2, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_3 = (c_2 * 12.92);
    vec3 hi_2 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_2, lo_3, lessThanEqual(c_2, vec3(0.0031308)));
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
    vec2 f_10 = fract(p_2);
    vec2 u_7 = ((f_10 * f_10) * (vec2(3.0) - (2.0 * f_10)));
    float _e10 = hash21_(i_25);
    float _e15 = hash21_((i_25 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_25 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_25 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_7.x), mix(_e20, _e25, u_7.x), u_7.y);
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
    vec3 f_11 = fract(p_4);
    vec3 u_8 = ((f_11 * f_11) * (vec3(3.0) - (2.0 * f_11)));
    float _e10 = hash31_(i_26);
    float _e16 = hash31_((i_26 + vec3(1.0, 0.0, 0.0)));
    float a_13 = mix(_e10, _e16, u_8.x);
    float _e24 = hash31_((i_26 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_26 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_8.x);
    float _e38 = hash31_((i_26 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_26 + vec3(1.0, 0.0, 1.0)));
    float c_15 = mix(_e38, _e44, u_8.x);
    float _e52 = hash31_((i_26 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_26 + vec3(1.0, 1.0, 1.0)));
    float d_6 = mix(_e52, _e58, u_8.x);
    return mix(mix(a_13, b_7, u_8.y), mix(c_15, d_6, u_8.y), u_8.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_6 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_5 = ((q_6 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_6);
    float _e22 = vnoise3_(r_5);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_9 = ((x * 747796405u) + 2891336453u);
    uint w_4 = (((s_9 >> ((s_9 >> 28u) + 4u)) ^ s_9) * 277803737u);
    return ((w_4 >> 22u) ^ w_4);
}

float fh21_(vec2 p_6) {
    uvec2 q_7 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_7.y);
    uint _e8 = pcg((q_7.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_8 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_8.z);
    uint _e9 = pcg((q_8.y ^ _e7));
    uint _e11 = pcg((q_8.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_27 = floor(p_8);
    vec2 f_12 = fract(p_8);
    vec2 u_9 = ((f_12 * f_12) * (vec2(3.0) - (2.0 * f_12)));
    float _e10 = fh21_(i_27);
    float _e15 = fh21_((i_27 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_27 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_27 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e22, _e27, u_9.x), u_9.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_28 = floor(p_10);
    vec3 f_13 = fract(p_10);
    vec3 u_10 = ((f_13 * f_13) * (vec3(3.0) - (2.0 * f_13)));
    float _e10 = fh31_(i_28);
    float _e16 = fh31_((i_28 + vec3(1.0, 0.0, 0.0)));
    float a_14 = mix(_e10, _e16, u_10.x);
    float _e24 = fh31_((i_28 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_28 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_10.x);
    float _e38 = fh31_((i_28 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_28 + vec3(1.0, 0.0, 1.0)));
    float c_16 = mix(_e38, _e44, u_10.x);
    float _e52 = fh31_((i_28 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_28 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_14, b_8, u_10.y), mix(c_16, d_7, u_10.y), u_10.z);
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
    float c_17 = cos(_e0);
    float s_10 = sin(_e0);
    return vec4(c_17, s_10, -(s_10), c_17);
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
    float n1_ = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_ = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp) + ((n2_ * amp) * 0.38)) + ((n3_ * amp) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_1 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_1));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_11 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_11, seed_1, tq_1);
    float off = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_11 * len_1));
    float d_8 = length(vec2(off, along));
    float w_5 = (wid * (1.0 - (0.75 * u_11)));
    float core_2 = exp(-(pow((d_8 / w_5), 2.0)));
    float g = (1.0 / (1.0 + pow((d_8 / (w_5 * 3.0)), 2.0)));
    return vec3(core_2, (g * g), u_11);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_12 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_9 = length((p_14 - (a_2 + (ab_1 * u_12))));
    float ww = (w * (1.0 - (0.65 * u_12)));
    return vec2(exp(-(pow((d_9 / ww), 2.0))), (1.0 / (1.0 + pow((d_9 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_15 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_10 = ((r * cos(a_15)) - (R * 0.5));
    return (exp(-(pow((d_10 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 q_9 = (d_2 * 140.0);
    vec3 f_14 = (fract(q_9) - vec3(0.5));
    float _e11 = fh31_((floor(q_9) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_14, f_14)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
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
    vec3 c_18 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_18, _e14, (sky_env * 0.94));
    }
    return c_18;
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
    float c_19 = cos(ang_1);
    float s_11 = sin(ang_1);
    return (((v_3 * c_19) + (cross(a_3, v_3) * s_11)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_19)));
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
    float s_12 = (min(ft, BH_END) - _e24);
    if ((s_12 <= 0.0)) {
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
    float ub = (s_12 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_13 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_13);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_13) * u_13));
    float lift = smoothstep(0.0, 0.45, u_13);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_13));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_12);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_13, lag_2);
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
        float dt_1 = ((ub - u_f) * T_in);
        vec3 tdir = ((E1_ * sin(th)) - (E2_ * cos(th)));
        vec3 _e187 = c_10;
        c_10 = (_e187 + (((tdir * 65.0) + (n * 16.0)) * dt_1));
        float _e195 = alive;
        alive = (_e195 * (1.0 - smoothstep(2.5, 4.0, dt_1)));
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
    pc.tide = vec4(_e32, l0_2, u_13, lag_2);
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
    float tc = dot(H_2, rd_1);
    float b_9 = length((H_2 - (rd_1 * tc)));
    float t0_1 = max((tc - infl), 0.0);
    if ((b_9 < infl)) {
        local_9 = ((tc + infl) > 0.0);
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
                float dt_2 = clamp(((r_6 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_6 * r_6);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_6))) * dt_2)));
                vec3 _e128 = pp;
                vec3 _e129 = v_4;
                pp = (_e128 + (_e129 * dt_2));
                float _e132 = travel;
                travel = (_e132 + (dt_2 * rs_l));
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
                        vec2 q_10 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_10 * 0.9) + vec2(seed_9, 3.0)));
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
        float w_6 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_6));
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
            vec2 uvb = mix(uv2_, _e311.xy, w_6);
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
                local_17 = (w_6 < 0.01);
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
        L.w = w_6;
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
    vec3 f_15 = (p_15 - i_29);
    vec3 u_14 = (((f_15 * f_15) * f_15) * ((f_15 * ((f_15 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_29);
    float n000_ = dot(_e15, f_15);
    vec3 _e22 = grad3_((i_29 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_15 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_29 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_15 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_29 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_15 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_29 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_15 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_29 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_15 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_29 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_15 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_29 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_15 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_14.x), mix(n010_, n110_, u_14.x), u_14.y);
    float x1_ = mix(mix(n001_, n101_, u_14.x), mix(n011_, n111_, u_14.x), u_14.y);
    return ((mix(x0_, x1_, u_14.z) * 0.75) + 0.5);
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
    vec2 f_16 = (p_17 - i_30);
    vec2 u_15 = (((f_16 * f_16) * f_16) * ((f_16 * ((f_16 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_30);
    float a_16 = dot(_e15, f_16);
    vec2 _e21 = grad2_((i_30 + vec2(1.0, 0.0)));
    float b_10 = dot(_e21, (f_16 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_30 + vec2(0.0, 1.0)));
    float c_20 = dot(_e31, (f_16 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_30 + vec2(1.0, 1.0)));
    float d_11 = dot(_e41, (f_16 - vec2(1.0, 1.0)));
    return ((mix(mix(a_16, b_10, u_15.x), mix(c_20, d_11, u_15.x), u_15.y) * 0.9) + 0.5);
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
    uint s_13 = uint(seed_11);
    float _e5 = mh(i_31, s_13, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_31, s_13, 6u);
        uint c_21 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_21, s_13, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_21, s_13, 2u);
        float cr_1 = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_31, s_13, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_31, s_13, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr_1) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_21, s_13, 3u);
        float _e54 = mh(i_31, s_13, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_31, s_13, 1u);
    float a_17 = (_e60 * TAU);
    float _e65 = mh(i_31, s_13, 2u);
    float r_7 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_31, s_13, 3u);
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
    float e_1 = (elev + (((_e20 - 0.5) * 0.3) * spread));
    return vec3((cos(e_1) * cos(phi)), sin(e_1), (cos(e_1) * sin(phi)));
}

vec3 ray_seg(vec3 rd_2, vec3 a_5, vec3 b_3) {
    float s_1 = 0.0;
    vec3 ab_2 = (b_3 - a_5);
    float l2_1 = max(dot(ab_2, ab_2), 1e-6);
    float rab = dot(rd_2, ab_2);
    float den_1 = (l2_1 - (rab * rab));
    s_1 = clamp(((den_1 > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den_1) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_20 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_20) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_20) - (a_5 + (ab_2 * _e37)))), t_20, _e42);
}

float sc_w(uint i_8) {
    uint _e1 = md_len();
    if ((i_8 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_8);
    return uintBitsToFloat(_e4);
}

bool sc_have() {
    uint _e0 = md_len();
    return (_e0 > SC_K);
}

float smin(float a_6, float b_4, float k_3) {
    float h_5 = clamp((0.5 + ((0.5 * (b_4 - a_6)) / k_3)), 0.0, 1.0);
    return (mix(b_4, a_6, h_5) - ((k_3 * h_5) * (1.0 - h_5)));
}

vec3 pl_ray_seg(vec3 rd_3, vec3 a_7, vec3 b_5, float lo, float hi) {
    float s_2 = 0.0;
    vec3 ab_3 = (b_5 - a_7);
    float l2_2 = max(dot(ab_3, ab_3), 1e-6);
    float rab_1 = dot(rd_3, ab_3);
    float den_2 = (l2_2 - (rab_1 * rab_1));
    s_2 = clamp(((den_2 > 1e-6) ? (((rab_1 * dot(rd_3, a_7)) - dot(a_7, ab_3)) / den_2) : 0.0), lo, hi);
    float _e23 = s_2;
    float t_21 = max(dot(rd_3, (a_7 + (ab_3 * _e23))), 0.0);
    s_2 = clamp((dot(((rd_3 * t_21) - a_7), ab_3) / l2_2), lo, hi);
    float _e35 = s_2;
    float _e40 = s_2;
    return vec3(length(((rd_3 * t_21) - (a_7 + (ab_3 * _e35)))), t_21, _e40);
}

float pl_dome(vec3 p_19) {
    float hmax = 0.0;
    uint c_11 = 0u;
    vec3 b_11 = floor((p_19 - vec3(0.5)));
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            uint _e83 = c_11;
            c_11 = (_e83 + 1u);
        }
        loop_init_2 = false;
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
            vec3 cell = (b_11 + o_5);
            uvec3 q_11 = uvec3(ivec3(cell));
            uint _e35 = pcg((q_11.z + 81u));
            uint _e37 = pcg((q_11.y ^ _e35));
            uint _e39 = pcg((q_11.x ^ _e37));
            vec3 jit = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_2 = ((cell + jit) - p_19);
            float _e71 = hmax;
            hmax = max(_e71, (sz * sqrt(clamp((1.0 - ((dot(e_2, e_2) * 1.7) / (sz * sz))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec3 pl_rot(int k_4, vec3 p_20) {
    if ((k_4 == 0)) {
        return (mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222)) * p_20);
    }
    return (mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971)) * p_20);
}

vec2 rot2_(vec2 v_6, float a_8) {
    float c_22 = cos(a_8);
    float s_14 = sin(a_8);
    return vec2(((c_22 * v_6.x) - (s_14 * v_6.y)), ((s_14 * v_6.x) + (c_22 * v_6.y)));
}

float sc_form(float t_1) {
    return smoothstep(0.0, SC_FORMED, t_1);
}

float sc_fade(float t_2) {
    return (1.0 - smoothstep(SC_CLEAR, 41.0, t_2));
}

float sc_deck_r(float t_3) {
    return (70.0 + (230.0 * smoothstep(0.2, 8.0, t_3)));
}

float sc_anvil_r(float t_4) {
    return (-40.0 + (340.0 * smoothstep(3.5, 13.0, t_4)));
}

float sc_rain(float t_5) {
    return (smoothstep(3.5, 8.0, t_5) * (1.0 - smoothstep(31.5, 35.5, t_5)));
}

float sc_base(float r_4) {
    return mix(SC_BASE, SC_WALL, (1.0 - smoothstep(28.0, 70.0, r_4)));
}

float sc_shape(vec3 q_3, float t_6) {
    float r_8 = length(q_3.xz);
    float _e4 = sc_form(t_6);
    float _e5 = sc_base(r_8);
    float base = (_e5 + (14.0 * (1.0 - _e4)));
    float tower = (1.0 - smoothstep(80.0, 175.0, r_8));
    float full = mix(SC_TOP, SC_TOWER, (tower * smoothstep(1.0, 6.2, t_6)));
    float top_1 = (base + ((full - base) * (0.3 + (0.7 * smoothstep(0.0, 4.4, t_6)))));
    float _e40 = sc_deck_r(t_6);
    float deck = min((min((q_3.y - base), (top_1 - q_3.y)) / 14.0), ((_e40 - r_8) / 45.0));
    vec2 qa = (q_3.xz - vec2((80.0 * _e4), (10.0 * _e4)));
    float ra = length((qa * vec2(0.8, 1.0)));
    float _e57 = sc_anvil_r(t_6);
    float sag = (18.0 * (1.0 - smoothstep(0.0, _e57, ra)));
    float anv = (min((min((q_3.y - ((SC_ANV0_ + (12.0 * smoothstep(0.3, 1.0, (ra / _e57)))) - sag)), ((SC_ANV1_ - (14.0 * smoothstep(0.4, 1.0, (ra / _e57)))) - q_3.y)) / 12.0), ((_e57 - ra) / 60.0)) - (3.0 * (1.0 - smoothstep(3.5, 5.8, t_6))));
    float _e109 = sc_fade(t_6);
    return ((max(deck, anv) - (1.8 * (1.0 - smoothstep(0.0, 3.0, t_6)))) - (9.0 * pow((1.0 - _e109), 1.3)));
}

vec2 sc_den(vec3 q_4, float t_7, bool fine) {
    float d_3 = 0.0;
    float crown = 0.5;
    bool local_18 = false;
    bool local_19 = false;
    float _e3 = sc_shape(q_4, t_7);
    if ((_e3 < -2.6)) {
        return vec2(0.0, 0.0);
    }
    float r_9 = length(q_4.xz);
    float low = (1.0 - smoothstep(SC_TOP, SC_ANV0_, q_4.y));
    float ang_4 = ((((0.12 * t_7) * 60.0) / (60.0 + r_9)) * low);
    vec2 _e27 = rot2_(q_4.xz, -(ang_4));
    vec3 qr = vec3(_e27, q_4.y).xzy;
    vec3 boil = vec3(0.0, (-0.9 * t_7), 0.0);
    vec3 _e39 = pl_rot(0, (qr * 0.013333334));
    float _e43 = gnoise3_((_e39 + (boil * 0.013333334)));
    vec3 _e47 = pl_rot(1, (qr * 0.037037037));
    float _e54 = gnoise3_((_e47 + vec3(3.1, (-0.03 * t_7), 7.7)));
    d_3 = ((_e3 + ((_e43 - 0.5) * 2.6)) + ((_e54 - 0.5) * 1.2));
    float tw = ((1.0 - smoothstep(80.0, 180.0, r_9)) * smoothstep(130.0, 170.0, q_4.y));
    if (fine) {
        float _e80 = d_3;
        local_18 = (_e80 > -1.2);
    } else {
        local_18 = false;
    }
    bool _e84 = local_18;
    if (_e84) {
        float _e87 = d_3;
        local_19 = (_e87 < 1.0);
    } else {
        local_19 = false;
    }
    bool _e91 = local_19;
    if (_e91) {
        if ((tw > 0.01)) {
            vec3 _e100 = pl_rot(0, ((qr + (boil * 1.3)) * 0.041666668));
            float _e101 = pl_dome(_e100);
            crown = _e101;
            float _e102 = d_3;
            float _e103 = crown;
            d_3 = (_e102 + (((_e103 - 0.45) * 1.8) * tw));
        }
        float _e118 = gnoise3_(((qr * 0.125) + vec3(0.0, (-0.12 * t_7), 0.0)));
        float _e119 = d_3;
        d_3 = (_e119 + ((_e118 - 0.5) * 0.7));
    }
    float _e125 = sc_base(r_9);
    float scud = (((1.0 - smoothstep(30.0, 110.0, r_9)) * smoothstep((_e125 - 26.0), (_e125 - 4.0), q_4.y)) * (1.0 - smoothstep((_e125 - 4.0), (_e125 + 4.0), q_4.y)));
    if ((scud > 0.01)) {
        vec2 _e157 = rot2_(q_4.xz, (((-0.3 * t_7) * 50.0) / (50.0 + r_9)));
        vec3 qs = vec3(_e157, q_4.y).xzy;
        float _e168 = gnoise3_(((qs * 0.071428575) + vec3(5.0, 0.0, 1.0)));
        float _e169 = d_3;
        float _e175 = sc_form(t_7);
        d_3 = max(_e169, ((((_e168 - 0.62) * 6.0) * scud) * _e175));
    }
    float _e178 = d_3;
    float _e182 = sc_fade(t_7);
    float _e184 = crown;
    return vec2((clamp((_e178 * 0.9), 0.0, 1.0) * _e182), _e184);
}

void sc_keep(inout ScFlash fl, vec4 fp) {
    int lo_1 = 0;
    float _e7 = fl.p[1].w;
    int _e9 = lo_1;
    float _e12 = fl.p[_e9].w;
    if ((_e7 < _e12)) {
        lo_1 = 1;
    }
    float _e18 = fl.p[2].w;
    int _e20 = lo_1;
    float _e23 = fl.p[_e20].w;
    if ((_e18 < _e23)) {
        lo_1 = 2;
    }
    int _e28 = lo_1;
    float _e31 = fl.p[_e28].w;
    if ((fp.w > _e31)) {
        vec4 _e37 = fl.p[0];
        int _e38 = lo_1;
        fl.p[0] = ((_e38 == 0) ? fp : _e37);
        vec4 _e46 = fl.p[1];
        int _e47 = lo_1;
        fl.p[1] = ((_e47 == 1) ? fp : _e46);
        vec4 _e55 = fl.p[2];
        int _e56 = lo_1;
        fl.p[2] = ((_e56 == 2) ? fp : _e55);
        return;
    } else {
        return;
    }
}

float sc_stroke(float a_9, uint n_2) {
    bool local_20 = false;
    float s_3 = 0.0;
    float ts = 0.0;
    uint k_5 = 0u;
    if (!((a_9 < 0.0))) {
        local_20 = (a_9 > 1.0);
    } else {
        local_20 = true;
    }
    bool _e10 = local_20;
    if (_e10) {
        return 0.0;
    }
    uint count = (2u + (n_2 % 3u));
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            uint _e68 = k_5;
            k_5 = (_e68 + 1u);
        }
        loop_init_3 = false;
        uint _e22 = k_5;
        if ((_e22 <= count)) {
        } else {
            break;
        }
        {
            uint _e26 = k_5;
            uint _e28 = pcg(((n_2 * 13u) + _e26));
            float h_6 = (float((_e28 & 1023u)) / 1023.0);
            uint _e38 = k_5;
            float dk = ((_e38 == 0u) ? 0.0 : (0.05 + (0.1 * h_6)));
            float _e43 = ts;
            ts = (_e43 + dk);
            float _e45 = s_3;
            uint _e50 = k_5;
            float _e55 = ts;
            float _e64 = ts;
            s_3 = (_e45 + ((((_e50 == 0u) ? 1.0 : (0.55 + (0.35 * h_6))) * exp((-(max((a_9 - _e55), 0.0)) / 0.045))) * step(_e64, a_9)));
        }
    }
    float _e71 = s_3;
    return (_e71 + (0.1 * exp((-(a_9) / 0.35))));
}

float sc_snap(float a_10, uint n_3) {
    bool local_21 = false;
    if (!((a_10 < 0.0))) {
        local_21 = (a_10 > 0.5);
    } else {
        local_21 = true;
    }
    bool _e10 = local_21;
    if (_e10) {
        return 0.0;
    }
    float re = (((((n_3 & 3u) == 0u) ? 0.5 : 0.0) * exp((-(max((a_10 - 0.055), 0.0)) / 0.025))) * step(0.055, a_10));
    return ((exp((-(a_10) / 0.03)) + re) + (0.12 * exp((-(a_10) / 0.1))));
}

bool sc_is_run(float t_8) {
    return (t_8 > SC_STORM1_);
}

float sc_hush(float t_9) {
    float tf_1 = (t_9 - SC_FINALE);
    return ((tf_1 < 0.0) ? smoothstep(-0.16, -0.13, tf_1) : 0.0);
}

float sc_hushcut(float t_10) {
    return (1.0 - smoothstep(28.84, 28.87, t_10));
}

bool sc_arc(uint i_9, uint seed_16) {
    float _e3 = mh(i_9, seed_16, 122u);
    return (_e3 < 0.4);
}

vec3 sc_arc_root(vec3 f, uint i_10, uint seed_17) {
    float _e7 = mh(i_10, seed_17, 123u);
    float a_18 = (atan(f.z, f.x) + (0.8 * (_e7 - 0.5)));
    float _e14 = mh(i_10, seed_17, 124u);
    float rr = (50.0 + (35.0 * _e14));
    float _e21 = sc_base(rr);
    return vec3((cos(a_18) * rr), (_e21 + 2.0), (sin(a_18) * rr));
}

vec3 sc_arc_bend(vec3 f_1, vec3 root, uint i_11, uint seed_18) {
    float _e5 = mh(i_11, seed_18, 125u);
    float k_9 = (0.3 + (0.2 * _e5));
    float _e16 = mh(i_11, seed_18, 126u);
    return vec3(mix(f_1.x, root.x, k_9), mix(f_1.y, root.y, (0.7 + (0.15 * _e16))), mix(f_1.z, root.z, k_9));
}

float sc_leader(float a_11) {
    return clamp(((a_11 + SC_LEAD) / SC_LEAD), 0.0, 1.0);
}

vec4 sc_bolt(uint i_12) {
    uint o_6 = (SC_B + (SC_BW * i_12));
    float _e7 = sc_w((o_6 + 1u));
    float _e10 = sc_w((o_6 + 3u));
    float _e13 = sc_w((o_6 + 2u));
    float _e14 = sc_w(o_6);
    return vec4(_e7, _e10, _e13, _e14);
}

uint sc_first(float t_11) {
    uint s_15 = uint(clamp(floor(t_11), 0.0, 63.0));
    uint _e8 = md_len();
    if (((SC_I + s_15) >= _e8)) {
        return 0u;
    }
    uint _e13 = md_at((SC_I + s_15));
    return _e13;
}

float sc_size(float t_12) {
    return (mix(0.45, 1.0, smoothstep(SC_STORM0_, SC_WAVES, t_12)) * (1.0 + (0.2 * smoothstep(SC_CONV, SC_FINALE, t_12))));
}

float sc_conv(float t_13) {
    return smoothstep(SC_CONV, SC_FINALE, t_13);
}

bool sc_positive(uint i_13, uint seed_19) {
    float _e3 = mh(i_13, seed_19, 90u);
    return (_e3 < 0.08);
}

vec3 sc_root(vec3 f_2, uint i_14, uint seed_20, float t_14) {
    vec3 root_1 = vec3(0.0);
    float _e6 = mh(i_14, seed_20, 81u);
    float a_19 = (TAU * _e6);
    float r_10 = length(f_2.xz);
    float _e15 = mh(i_14, seed_20, 82u);
    float _e18 = sc_base(r_10);
    float _e26 = mh(i_14, seed_20, 82u);
    root_1 = vec3((f_2.x + ((22.0 * cos(a_19)) * _e15)), (_e18 + 4.0), (f_2.z + ((22.0 * sin(a_19)) * _e26)));
    bool _e31 = sc_positive(i_14, seed_20);
    if (_e31) {
        vec2 out_ = (f_2.xz / vec2(max(r_10, 1.0)));
        root_1 = vec3((f_2.x + (out_.x * 45.0)), 262.0, (f_2.z + (out_.y * 45.0)));
    }
    vec3 knot = vec3((9.0 * cos(a_19)), 54.0, (9.0 * sin(a_19)));
    vec3 _e57 = root_1;
    float _e58 = sc_conv(t_14);
    return mix(_e57, knot, (0.9 * pow(_e58, 1.2)));
}

float sc_lin(float x_6, float s_4) {
    float i_32 = floor(x_6);
    float f_17 = (x_6 - i_32);
    float _e5 = fh21_(vec2(i_32, s_4));
    float _e9 = fh21_(vec2((i_32 + 1.0), s_4));
    return ((mix(_e5, _e9, f_17) * 2.0) - 1.0);
}

float sc_kink(float u_6, float s_5, float fq) {
    float v_7 = (u_6 * fq);
    float _e6 = sc_lin((v_7 * 4.0), s_5);
    float _e13 = sc_lin((v_7 * 11.0), (s_5 + 1.7));
    float _e21 = sc_lin((v_7 * 29.0), (s_5 + 3.1));
    float _e29 = sc_lin((v_7 * 70.0), (s_5 + 5.3));
    return (((((0.11 * _e6) + (0.05 * _e13)) + (0.024 * _e21)) + (0.011 * _e29)) / sqrt(fq));
}

vec3 sc_channel(vec2 px_2, vec2 sa, vec2 sb, float s_6, float w_3, bool pin, float fq_1) {
    vec2 ab_4 = (sb - sa);
    float L_2 = max(length(ab_4), 1.0);
    vec2 dir_2 = (ab_4 / vec2(L_2));
    vec2 nrm_1 = vec2(-(dir_2.y), dir_2.x);
    vec2 ap_1 = (px_2 - sa);
    float u_16 = clamp((dot(ap_1, dir_2) / L_2), 0.0, 1.0);
    float env = ((pin ? (sqrt(max((1.0 - u_16), 0.0)) * 1.15) : 1.0) * smoothstep(0.0, 0.04, u_16));
    float _e36 = sc_kink(u_16, s_6, fq_1);
    float k0_ = (_e36 * env);
    float _e40 = sc_kink((u_16 + 0.002), s_6, fq_1);
    float k1_ = (_e40 * env);
    float slope = ((k1_ - k0_) / 0.002);
    float off_1 = ((dot(ap_1, nrm_1) - (k0_ * L_2)) / sqrt((1.0 + (slope * slope))));
    float along_1 = (dot(ap_1, dir_2) - (u_16 * L_2));
    float d_12 = length(vec2(off_1, along_1));
    float core_3 = exp(-(pow((d_12 / w_3), 2.0)));
    float g_2 = (1.0 / (1.0 + pow((d_12 / (w_3 * 9.0)), 2.0)));
    return vec3(core_3, (g_2 * g_2), u_16);
}

vec2 sc_draw_bolt(vec2 px_3, vec3 a_12, vec3 b_6, float seed_21, float wmul, float lead, float scene_len_1) {
    bool local_22 = false;
    float core = 0.0;
    float glow = 0.0;
    int j = 0;
    vec3 _e7 = project_rel(a_12);
    vec3 _e8 = project_rel(b_6);
    if (!((_e7.z < 0.0))) {
        local_22 = (_e8.z < 0.0);
    } else {
        local_22 = true;
    }
    bool _e19 = local_22;
    if (_e19) {
        return vec2(0.0);
    }
    vec4 _e24 = _group_0_binding_4_fs.resolution;
    vec2 res = _e24.xy;
    vec2 sa_1 = (_e7.xy * res);
    vec2 sb_1 = (_e8.xy * res);
    vec2 ab_5 = (sb_1 - sa_1);
    float L_3 = max(length(ab_5), 1.0);
    float dist = length((0.5 * (a_12 + b_6)));
    float _e42 = _group_0_binding_4_fs.view_params.w;
    float focal = (res.y / (2.0 * tan((_e42 * 0.5))));
    float w_7 = (clamp(((0.35 * focal) / dist), 0.7, 4.0) * wmul);
    float u0_ = clamp((dot((px_3 - sa_1), ab_5) / (L_3 * L_3)), 0.0, 1.0);
    if ((length((px_3 - (sa_1 + (ab_5 * u0_)))) > ((0.45 * L_3) + (40.0 * w_7)))) {
        return vec2(0.0);
    }
    float la = length(a_12);
    float lb = length(b_6);
    float fq_2 = max((length((a_12 - b_6)) / 100.0), 1.0);
    vec3 _e82 = sc_channel(px_3, sa_1, sb_1, seed_21, w_7, true, fq_2);
    float seen = (((scene_len_1 > (mix(la, lb, _e82.z) - 3.0)) ? 1.0 : 0.0) * smoothstep((lead + 0.01), (lead - 0.01), _e82.z));
    core = (_e82.x * seen);
    glow = (_e82.y * seen);
    vec2 dir_3 = (ab_5 / vec2(L_3));
    vec2 nrm_2 = vec2(-(dir_3.y), dir_3.x);
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e234 = j;
            j = (_e234 + 1);
        }
        loop_init_4 = false;
        int _e112 = j;
        if ((_e112 < 5)) {
        } else {
            break;
        }
        {
            int _e115 = j;
            float fj = float(_e115);
            float hu = fract(((seed_21 * 0.618) + (fj * 0.377)));
            float u_17 = (0.1 + (0.62 * fract((hu + (fj * 0.21)))));
            if ((u_17 > lead)) {
                continue;
            }
            float _e134 = sc_kink(u_17, seed_21, fq_2);
            vec2 root_3 = ((sa_1 + (ab_5 * u_17)) + ((((nrm_2 * _e134) * sqrt((1.0 - u_17))) * 1.15) * L_3));
            float side = ((fract(((seed_21 * 0.71) + (fj * 0.53))) > 0.5) ? 1.0 : -1.0);
            vec2 bdir = normalize((dir_3 + ((nrm_2 * side) * (0.55 + (0.6 * fract(((seed_21 * 1.3) + (fj * 0.7))))))));
            float len_2 = ((L_3 * (0.12 + (0.22 * fract(((seed_21 * 0.9) + (fj * 0.77)))))) * (1.0 - (0.5 * u_17)));
            vec3 _e195 = sc_channel(px_3, root_3, (root_3 + (bdir * len_2)), ((seed_21 + 7.0) + (fj * 3.3)), (w_7 * 0.55), false, fq_2);
            float grown = smoothstep((_e195.z - 0.02), (_e195.z + 0.02), ((lead - u_17) * 3.0));
            float fade = pow((1.0 - _e195.z), 1.6);
            float fs = ((((scene_len_1 > (mix(la, lb, (u_17 + (_e195.z * 0.25))) - 3.0)) ? 1.0 : 0.0) * grown) * fade);
            float _e224 = core;
            core = (_e224 + (_e195.x * fs));
            float _e228 = glow;
            glow = (_e228 + ((_e195.y * fs) * 0.7));
        }
    }
    float _e237 = core;
    float _e238 = glow;
    return vec2(_e237, _e238);
}

VxFunnel vx_at(uint k_6, float t_15, vec3 C) {
    VxFunnel f_3 = VxFunnel(vec3(0.0), vec3(0.0), vec2(0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool local_23 = false;
    uint o_7 = (SC_F + (VX_W * k_6));
    float _e8 = sc_w(o_7);
    float _e11 = sc_w((o_7 + 1u));
    float _e14 = sc_w((o_7 + 2u));
    int n_7 = max(int((_e14 + 0.5)), 1);
    float u_18 = clamp(((t_15 - _e8) / VX_DT), 0.0, float((n_7 - 1)));
    int i_33 = min(int(floor(u_18)), max((n_7 - 2), 0));
    float fr = (u_18 - float(i_33));
    uint a_20 = ((o_7 + 4u) + (3u * uint(i_33)));
    uint b_12 = ((o_7 + 4u) + (3u * uint(min((i_33 + 1), (n_7 - 1)))));
    float _e54 = sc_w(a_20);
    float _e57 = sc_w((a_20 + 2u));
    float _e60 = sc_w((a_20 + 1u));
    vec3 pa = vec3(_e54, _e57, _e60);
    float _e62 = sc_w(b_12);
    float _e65 = sc_w((b_12 + 2u));
    float _e68 = sc_w((b_12 + 1u));
    vec3 pb = vec3(_e62, _e65, _e68);
    vec3 p_25 = mix(pa, pb, fr);
    f_3.foot = (C + p_25);
    f_3.vel = ((pb.xz - pa.xz) / vec2(0.5));
    vec2 _e84 = f_3.vel;
    vec2 top_xz = ((p_25.xz * 0.85) + (_e84 * 1.2));
    float _e91 = sc_base(length(top_xz));
    f_3.top = (C + vec3(top_xz.x, (_e91 + 3.0), top_xz.y));
    float down = smoothstep(_e8, (_e8 + VX_DOWN), t_15);
    float lift_1 = smoothstep((_e11 - 1.6), _e11, t_15);
    f_3.low = max((1.0 - down), lift_1);
    f_3.touch = (smoothstep((_e8 + 2.8), (_e8 + VX_DOWN), t_15) * (1.0 - smoothstep((_e11 - 1.8), (_e11 - 1.2), t_15)));
    f_3.debris = (smoothstep((_e8 + 1.5749999), (_e8 + VX_DOWN), t_15) * (1.0 - smoothstep((_e11 - 2.0), (_e11 - 0.6), t_15)));
    f_3.rope = smoothstep((_e11 - VX_ROPE), (_e11 - 1.2), t_15);
    float _e144 = sc_w((o_7 + 3u));
    f_3.r = _e144;
    f_3.spin = (float(k_6) * 2.1);
    if (!((t_15 < _e8))) {
        local_23 = (t_15 > _e11);
    } else {
        local_23 = true;
    }
    bool _e155 = local_23;
    if (_e155) {
        f_3.low = 1.0;
        f_3.debris = 0.0;
    }
    VxFunnel _e160 = f_3;
    return _e160;
}

float vx_radius(VxFunnel f_4, float s_7) {
    float foot = ((1.0 + (0.4 * f_4.r)) * mix(1.0, 0.55, f_4.rope));
    float cone = mix(VX_RT, 3.85, f_4.rope);
    float tip = smoothstep((f_4.low - 0.02), (f_4.low + 0.3), s_7);
    return (mix(foot, cone, pow(s_7, mix(3.5, 5.0, f_4.rope))) * mix(0.25, 1.0, tip));
}

vec3 vx_axis(VxFunnel f_5, float s_8, float t_16) {
    vec3 along_2 = mix(f_5.foot, f_5.top, s_8);
    vec3 side_1 = normalize((vec3(-((f_5.top - f_5.foot).z), 0.0, (f_5.top - f_5.foot).x) + vec3(0.001, 0.0, 0.0)));
    float amp_1 = ((mix(3.0, 10.0, f_5.rope) * sin((3.14159 * s_8))) * (1.0 - (0.7 * f_5.low)));
    float w1_ = (sin((((s_8 * 5.0) - (t_16 * 0.9)) + f_5.spin)) * amp_1);
    float w2_ = ((cos((((s_8 * 3.0) - (t_16 * 0.6)) + (f_5.spin * 1.3))) * amp_1) * 0.6);
    return ((along_2 + (side_1 * w1_)) + (vec3(side_1.z, 0.0, -(side_1.x)) * w2_));
}

float vx_bound(VxFunnel f_6) {
    return (25.0 + (3.0 * f_6.r));
}

vec4 vx_den(VxFunnel f_7, vec3 p_21, float t_17) {
    float dust = 0.0;
    bool local_24 = false;
    float H_3 = max((f_7.top.y - f_7.foot.y), 10.0);
    float s_16 = clamp(((p_21.y - f_7.foot.y) / H_3), 0.0, 1.0);
    vec3 _e16 = vx_axis(f_7, s_16, t_17);
    vec2 e_3 = (p_21 - _e16).xz;
    float d_13 = length(e_3);
    float th_1 = atan(e_3.y, e_3.x);
    float w_8 = mix(9.0, 2.5, s_16);
    float thr = ((th_1 - (w_8 * t_17)) - f_7.spin);
    float stri = (0.5 + (0.5 * sin(((6.0 * thr) + (p_21.y * 0.55)))));
    float _e57 = gnoise3_((vec3((cos(thr) * 2.0), (sin(thr) * 2.0), ((p_21.y * 0.09) - (t_17 * 1.4))) + vec3(f_7.spin)));
    float _e58 = vx_radius(f_7, s_16);
    float rs_3 = (_e58 * ((0.9 + (0.12 * stri)) + (0.18 * (_e57 - 0.5))));
    float vis = smoothstep((f_7.low - 0.03), (f_7.low + 0.03), s_16);
    float fun = ((smoothstep(rs_3, (rs_3 * 0.8), d_13) * (0.75 + (0.25 * stri))) * vis);
    float hy = (p_21.y - f_7.foot.y);
    if ((f_7.debris > 0.01)) {
        local_24 = (hy < 26.0);
    } else {
        local_24 = false;
    }
    bool _e99 = local_24;
    if (_e99) {
        float dd = length((p_21 - f_7.foot).xz);
        float thd = ((atan((p_21 - f_7.foot).z, (p_21 - f_7.foot).x) - (7.0 * t_17)) - f_7.spin);
        float _e135 = gnoise3_(vec3((cos(thd) * 1.8), (sin(thd) * 1.8), (((hy * 0.12) - (t_17 * 0.6)) + f_7.spin)));
        float rd0_ = ((5.0 + (2.6 * f_7.r)) * (0.8 + (0.45 * _e135)));
        float top_2 = (7.0 + (14.0 * smoothstep(rd0_, 0.0, dd)));
        dust = (((smoothstep(rd0_, (rd0_ * 0.45), dd) * smoothstep(top_2, (top_2 * 0.3), hy)) * smoothstep(-1.5, 1.0, hy)) * f_7.debris);
        float _e160 = dust;
        dust = ((_e160 * (0.55 + (0.45 * sin(((3.0 * thd) + (hy * 0.4)))))) * 1.7);
    }
    float _e174 = dust;
    return vec4(fun, _e174, clamp((d_13 / max(rs_3, 0.5)), 0.0, 1.0), stri);
}

float vx_pieces(vec2 px_4, VxFunnel f_8, float t_18, float scene_len_2) {
    float cover = 0.0;
    uint i_15 = 0u;
    if ((f_8.debris < 0.02)) {
        return 0.0;
    }
    vec4 _e10 = _group_0_binding_4_fs.resolution;
    vec2 res_1 = _e10.xy;
    float _e16 = _group_0_binding_4_fs.view_params.w;
    float focal_1 = (res_1.y / (2.0 * tan((_e16 * 0.5))));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            uint _e169 = i_15;
            i_15 = (_e169 + 1u);
        }
        loop_init_5 = false;
        uint _e27 = i_15;
        if ((_e27 < 16u)) {
        } else {
            break;
        }
        {
            uint _e30 = i_15;
            uint _e35 = pcg(((_e30 * 3u) + 1u));
            uint _e39 = i_15;
            uint _e44 = pcg(((_e39 * 3u) + 2u));
            uint _e48 = i_15;
            uint _e53 = pcg(((_e48 * 3u) + 3u));
            vec3 h_7 = (vec3(float((_e35 & 1023u)), float((_e44 & 1023u)), float((_e53 & 1023u))) / vec3(1023.0));
            float life = fract(((t_18 * (0.25 + (0.2 * h_7.x))) + h_7.y));
            float r_11 = (((4.0 + (2.5 * f_8.r)) * (0.7 + (0.6 * h_7.z))) + (((10.0 * life) * life) * step(0.7, h_7.x)));
            float a_21 = (((TAU * h_7.x) + (t_18 * (5.0 - (2.5 * h_7.z)))) + f_8.spin);
            float y = ((1.0 + ((26.0 * life) * (0.4 + (0.6 * h_7.y)))) - (30.0 * max((life - 0.75), 0.0)));
            vec3 q_12 = (f_8.foot + vec3((cos(a_21) * r_11), y, (sin(a_21) * r_11)));
            vec3 _e125 = project_rel(q_12);
            if ((_e125.z < 0.0)) {
                continue;
            }
            float dq = length(q_12);
            float sz_1 = max((((0.28 * focal_1) / dq) * (0.4 + (0.8 * h_7.z))), 0.5);
            float dpx = length((px_4 - (_e125.xy * res_1)));
            float _e145 = cover;
            cover = max(_e145, ((((smoothstep((sz_1 + 0.7), (sz_1 - 0.3), dpx) * ((scene_len_2 > dq) ? 1.0 : 0.0)) * f_8.debris) * smoothstep(0.0, 0.08, life)) * (1.0 - smoothstep(0.9, 1.0, life))));
        }
    }
    float _e172 = cover;
    return _e172;
}

float sc_rain_lines(vec3 rd_4, vec3 cq, vec3 vel, float near, float time_1) {
    float sum = 0.0;
    int k_7 = 0;
    vec2 last = vec2(0.0);
    int n_4 = 0;
    vec2 p_22 = vec2(0.0);
    float ts_1 = 0.0;
    bool local_25 = false;
    float spd = length(vel);
    vec3 w_9 = (vel / vec3(max(spd, 0.001)));
    vec3 e1_1 = normalize(cross(w_9, ((abs(w_9.x) < 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))));
    vec3 e2_1 = cross(w_9, e1_1);
    vec2 c2_ = vec2(dot(cq, e1_1), dot(cq, e2_1));
    vec2 r2_1 = vec2(dot(rd_4, e1_1), dot(rd_4, e2_1));
    float rr_1 = dot(r2_1, r2_1);
    float rw = dot(rd_4, w_9);
    float aw0_ = dot(cq, w_9);
    float _e38 = _group_0_binding_4_fs.resolution.y;
    float _e42 = _group_0_binding_4_fs.view_params.w;
    float focal_2 = (_e38 / (2.0 * tan((_e42 * 0.5))));
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e353 = k_7;
            k_7 = (_e353 + 1);
        }
        loop_init_6 = false;
        int _e53 = k_7;
        if ((_e53 < 5)) {
        } else {
            break;
        }
        {
            int _e56 = k_7;
            float fk = float(_e56);
            float cell_1 = (0.45 * pow(1.9, fk));
            float ta_1 = (1.3 * pow(1.9, fk));
            float tb_1 = min((ta_1 * 1.9), near);
            if ((ta_1 >= tb_1)) {
                break;
            }
            vec2 pa_1 = (c2_ + (r2_1 * ta_1));
            vec2 pb_1 = (c2_ + (r2_1 * tb_1));
            last = vec2(1000000000.0);
            n_4 = 0;
            bool loop_init_7 = true;
            while(true) {
                if (!loop_init_7) {
                    int _e350 = n_4;
                    n_4 = (_e350 + 1);
                }
                loop_init_7 = false;
                int _e79 = n_4;
                if ((_e79 < 6)) {
                } else {
                    break;
                }
                {
                    int _e82 = n_4;
                    vec2 g_3 = floor((mix(pa_1, pb_1, ((float(_e82) + 0.5) / 6.0)) / vec2(cell_1)));
                    vec2 _e92 = last;
                    if (all(equal(g_3, _e92))) {
                        continue;
                    }
                    last = g_3;
                    int _e105 = k_7;
                    uint _e110 = pcg(((uint(int(g_3.y)) * 2246822507u) ^ (uint(_e105) * 668265263u)));
                    uint _e112 = pcg(((uint(int(g_3.x)) * 2654435761u) ^ _e110));
                    float _e124 = vnoise((((g_3 * cell_1) * 0.02631579) + vec2(0.0, (((time_1 * 0.9) * spd) / 38.0))));
                    if (((float((_e112 & 65535u)) / 65535.0) > ((0.4 + (0.12 * fk)) * (0.25 + ((1.5 * _e124) * _e124))))) {
                        continue;
                    }
                    uint _e141 = pcg(_e112);
                    p_22 = (((g_3 + vec2(0.15, 0.15)) + ((0.7 * vec2(float((_e141 & 65535u)), float((_e141 >> 16u)))) / vec2(65535.0))) * cell_1);
                    vec2 _e164 = p_22;
                    ts_1 = clamp(((rr_1 > 1e-6) ? (dot((_e164 - c2_), r2_1) / rr_1) : (0.5 * (ta_1 + tb_1))), ta_1, tb_1);
                    vec2 tilt = (((vec2(float(((_e141 >> 3u) & 255u)), float(((_e141 >> 11u) & 255u))) / vec2(255.0)) - vec2(0.5)) * 0.14);
                    vec2 _e192 = p_22;
                    float _e193 = ts_1;
                    p_22 = (_e192 + (tilt * (aw0_ + (rw * _e193))));
                    vec2 _e201 = p_22;
                    ts_1 = clamp(((rr_1 > 1e-6) ? (dot((_e201 - c2_), r2_1) / rr_1) : (0.5 * (ta_1 + tb_1))), ta_1, tb_1);
                    float _e209 = ts_1;
                    vec2 _e212 = p_22;
                    float d_14 = length(((c2_ + (r2_1 * _e209)) - _e212));
                    float _e216 = ts_1;
                    float px_5 = ((d_14 * focal_2) / _e216);
                    float wpx = (0.55 + (1.1 / (1.0 + fk)));
                    if ((px_5 > (3.0 * wpx))) {
                        continue;
                    }
                    uint _e229 = pcg((_e141 ^ 81u));
                    float period = (cell_1 * (1.6 + ((2.4 * float((_e229 & 255u))) / 255.0)));
                    float hl = (float(((_e229 >> 8u) & 255u)) / 255.0);
                    float len_3 = (((cell_1 * (0.15 + ((0.9 * hl) * hl))) + (spd * 0.008)) / (1.0 + (0.3 * fk)));
                    float _e261 = ts_1;
                    float half_t = min((((wpx * _e261) / focal_2) / max(sqrt(rr_1), 0.001)), (0.5 * (tb_1 - ta_1)));
                    float _e272 = ts_1;
                    float x0_1 = ((((aw0_ + (rw * (_e272 - half_t))) - ((spd * (0.9 + ((0.2 * float(((_e229 >> 16u) & 255u))) / 255.0))) * time_1)) / period) + (float((_e229 >> 24u)) / 255.0));
                    float x1_1 = (x0_1 + (((2.0 * abs(rw)) * half_t) / period));
                    float lf = (len_3 / period);
                    float fx = fract(x0_1);
                    if (!((floor(x1_1) != floor(x0_1)))) {
                        local_25 = ((x1_1 - x0_1) >= 1.0);
                    } else {
                        local_25 = true;
                    }
                    bool _e323 = local_25;
                    float on_1 = (_e323 ? 0.7 : (step(fx, lf) * (0.25 + (0.75 * smoothstep(0.0, lf, fx)))));
                    float hb2_ = (float((_e141 & 255u)) / 255.0);
                    float _e331 = sum;
                    sum = (_e331 + (((on_1 * exp(((-(px_5) * px_5) / (wpx * wpx)))) * (0.6 - (0.07 * fk))) * (0.3 + ((1.2 * hb2_) * hb2_))));
                }
            }
        }
    }
    float _e356 = sum;
    return _e356;
}

void sc_over(inout vec4 h, vec3 c_12, float x_7) {
    vec4 _e3 = h;
    float _e11 = h.w;
    h = vec4(((_e3.xyz * (1.0 - x_7)) + (c_12 * x_7)), (_e11 * (1.0 - x_7)));
    return;
}

float sc_flash_at(ScFlash fl_1, vec3 p_23) {
    float e = 0.0;
    int j_1 = 0;
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e26 = j_1;
            j_1 = (_e26 + 1);
        }
        loop_init_8 = false;
        int _e6 = j_1;
        if ((_e6 < 3)) {
        } else {
            break;
        }
        {
            int _e10 = j_1;
            vec4 f_18 = fl_1.p[_e10];
            if ((f_18.w > 0.001)) {
                vec3 d_15 = (p_23 - f_18.xyz);
                float _e17 = e;
                e = (_e17 + (f_18.w / (1.0 + (dot(d_15, d_15) * 0.0003125))));
            }
        }
    }
    float _e29 = e;
    return _e29;
}

ScVol sc_volume(vec3 rd_5, float scene_len_3, vec3 C_1, float time_2, float j_2, ScFlash fl_2, vec3 L_1, vec3 amb, vec3 sunc, bool fine_1) {
    vec4 acc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    float tmid = 0.0;
    float wmid = 0.0;
    float t0_ = 0.0;
    float t1_ = 0.0;
    bool local_26 = false;
    bool local_27 = false;
    bool local_28 = false;
    float dt = 0.0;
    float t_19 = 0.0;
    int i_16 = 0;
    bool local_29 = false;
    float sun_t = 0.0;
    bool local_30 = false;
    float r0_3 = 0.0;
    float r1_ = 0.0;
    bool local_31 = false;
    float tr = 1.0;
    vec3 cr = vec3(0.0);
    int i_17 = 0;
    float den = 0.0;
    bool local_32 = false;
    uint k_8 = 0u;
    bool local_33 = false;
    vec4 fa = vec4(0.0);
    float ftm = 0.0;
    int i_18 = 0;
    bool local_34 = false;
    ScVol o_1 = ScVol(vec4(0.0), 0.0);
    vec3 fc = vec3(0.75, 0.8, 1.15);
    float _e24 = sc_form(time_2);
    float _e25 = sc_fade(time_2);
    float _e26 = sc_deck_r(time_2);
    float _e27 = sc_anvil_r(time_2);
    float reach = (max(_e26, (_e27 + 110.0)) + 40.0);
    float ylo = ((C_1.y + SC_WALL) - 30.0);
    float yhi = ((C_1.y + SC_ANV1_) + 15.0);
    t1_ = scene_len_3;
    if ((abs(rd_5.y) > 1e-5)) {
        float ta_2 = ((ylo - 0.0) / rd_5.y);
        float tb_2 = ((yhi - 0.0) / rd_5.y);
        float _e58 = t0_;
        t0_ = max(_e58, min(ta_2, tb_2));
        float _e61 = t1_;
        t1_ = min(_e61, max(ta_2, tb_2));
    } else {
        if (!((0.0 < ylo))) {
            local_26 = (0.0 > yhi);
        } else {
            local_26 = true;
        }
        bool _e72 = local_26;
        if (_e72) {
            t1_ = -1.0;
        }
    }
    vec2 oc = -(C_1.xz);
    vec2 dxz = rd_5.xz;
    float qa_1 = dot(dxz, dxz);
    float qb = dot(oc, dxz);
    float qc = (dot(oc, oc) - (reach * reach));
    float disc = ((qb * qb) - (qa_1 * qc));
    if (!((disc <= 0.0))) {
        local_27 = (qa_1 < 1e-8);
    } else {
        local_27 = true;
    }
    bool _e93 = local_27;
    if (_e93) {
        if ((qc > 0.0)) {
            t1_ = -1.0;
        }
    } else {
        float sq = sqrt(disc);
        float _e98 = t0_;
        t0_ = max(_e98, ((-(qb) - sq) / qa_1));
        float _e103 = t1_;
        t1_ = min(_e103, ((-(qb) + sq) / qa_1));
    }
    float _e108 = t1_;
    float _e109 = t0_;
    if ((_e108 > _e109)) {
        local_28 = ((_e24 * _e25) > 0.001);
    } else {
        local_28 = false;
    }
    bool _e117 = local_28;
    if (_e117) {
        int n_8 = (fine_1 ? 56 : 36);
        float _e121 = t1_;
        float _e122 = t0_;
        float span = (_e121 - _e122);
        float dt0_ = clamp((span / float(n_8)), 2.5, 7.0);
        dt = dt0_;
        float _e130 = t0_;
        float _e131 = dt;
        t_19 = (_e130 + (_e131 * j_2));
        float ph = (0.75 + (0.6 * pow(clamp(dot(rd_5, L_1), 0.0, 1.0), 6.0)));
        bool loop_init_9 = true;
        while(true) {
            if (!loop_init_9) {
                int _e349 = i_16;
                i_16 = (_e349 + 1);
            }
            loop_init_9 = false;
            int _e145 = i_16;
            if ((_e145 < 96)) {
            } else {
                break;
            }
            {
                float _e148 = t_19;
                float _e149 = t1_;
                if (!((_e148 > _e149))) {
                    float _e155 = acc_1.w;
                    local_29 = (_e155 < 0.03);
                } else {
                    local_29 = true;
                }
                bool _e159 = local_29;
                if (_e159) {
                    break;
                }
                float _e160 = t_19;
                vec3 p_26 = (rd_5 * _e160);
                vec3 q_13 = (p_26 - C_1);
                float _e163 = sc_shape(q_13, time_2);
                if ((_e163 < -3.0)) {
                    float _e166 = t_19;
                    float _e167 = dt;
                    t_19 = (_e166 + max(_e167, ((-(_e163) - 2.6) * 11.0)));
                    continue;
                }
                vec2 _e175 = sc_den(q_13, time_2, fine_1);
                float _e176 = t_19;
                vec2 dn = (_e175 * vec2(smoothstep(12.0, 70.0, _e176), 1.0));
                if ((dn.x > 0.003)) {
                    float r_12 = length(q_13.xz);
                    float _e188 = sc_base(r_12);
                    float tower_1 = (1.0 - smoothstep(80.0, 175.0, r_12));
                    float top_3 = mix(SC_TOP, SC_TOWER, tower_1);
                    float h01_ = clamp(((q_13.y - _e188) / max((top_3 - _e188), 1.0)), 0.0, 1.0);
                    sun_t = exp((-(min(max((top_3 - q_13.y), 0.0), 110.0)) * 0.022));
                    if (fine_1) {
                        vec3 q2_2 = (q_13 + (L_1 * 16.0));
                        float _e218 = sun_t;
                        float _e219 = sc_shape(q2_2, time_2);
                        sun_t = (_e218 * exp((-(clamp((_e219 + 0.5), 0.0, 1.0)) * 1.4)));
                    }
                    float anvil = smoothstep(240.0, 280.0, q_13.y);
                    float _e232 = sun_t;
                    sun_t = max(_e232, (anvil * 0.7));
                    vec3 alb = (mix(mix(vec3(0.1, 0.14, 0.11), vec3(0.3, 0.33, 0.31), smoothstep(0.0, 0.35, h01_)), vec3(0.6, 0.61, 0.63), smoothstep(0.35, 1.0, h01_)) * (0.85 + (0.3 * dn.y)));
                    float _e262 = sc_flash_at(fl_2, p_26);
                    vec3 ambg = mix(amb, vec3(dot(amb, vec3(0.2126, 0.7152, 0.0722))), 0.65);
                    float _e279 = sun_t;
                    vec3 c_23 = ((alb * (((ambg * (0.45 + (0.55 * h01_))) * (2.0 - _e25)) + (((sunc * mix(0.6, _e279, _e25)) * 0.85) * ph))) + ((fc * _e262) * (vec3(0.5) + (0.5 * alb))));
                    float _e299 = dt;
                    float ext = (((dn.x * 0.07) * _e299) * (0.35 + (0.65 * _e25)));
                    float al_1 = (1.0 - exp(-(ext)));
                    sc_over(acc_1, c_23, al_1);
                    float _e310 = tmid;
                    float _e312 = acc_1.w;
                    float _e314 = t_19;
                    tmid = (_e310 + ((_e312 * al_1) * _e314));
                    float _e317 = wmid;
                    float _e319 = acc_1.w;
                    wmid = (_e317 + (_e319 * al_1));
                }
                int _e322 = i_16;
                if ((dn.x < 0.003)) {
                    local_30 = (_e163 < -1.0);
                } else {
                    local_30 = false;
                }
                bool _e341 = local_30;
                dt = ((dt0_ * (0.8 + (0.4 * fract((j_2 + (float(_e322) * 0.618)))))) * (_e341 ? 2.0 : 1.0));
                float _e346 = t_19;
                float _e347 = dt;
                t_19 = (_e346 + _e347);
            }
        }
    }
    float _e352 = sc_rain(time_2);
    float rk = (_e352 * _e25);
    if ((rk > 0.001)) {
        float _e356 = sc_deck_r(time_2);
        float rr_2 = (_e356 * 0.78);
        float yb = (C_1.y + SC_BASE);
        r1_ = scene_len_3;
        if ((abs(rd_5.y) > 1e-5)) {
            float ta_3 = ((C_1.y - 4.0) / rd_5.y);
            float tb_3 = (yb / rd_5.y);
            float _e376 = r0_3;
            r0_3 = max(_e376, min(ta_3, tb_3));
            float _e379 = r1_;
            r1_ = min(_e379, max(ta_3, tb_3));
        }
        float qc2_ = (dot(oc, oc) - (rr_2 * rr_2));
        float disc2_ = ((qb * qb) - (qa_1 * qc2_));
        if ((disc2_ > 0.0)) {
            local_31 = (qa_1 > 1e-8);
        } else {
            local_31 = false;
        }
        bool _e395 = local_31;
        if (_e395) {
            float sq_1 = sqrt(disc2_);
            float _e397 = r0_3;
            r0_3 = max(_e397, ((-(qb) - sq_1) / qa_1));
            float _e402 = r1_;
            r1_ = min(_e402, ((-(qb) + sq_1) / qa_1));
        } else {
            if ((qc2_ > 0.0)) {
                r1_ = -1.0;
            }
        }
        float _e410 = r1_;
        float _e411 = r0_3;
        r1_ = min(_e410, (_e411 + 700.0));
        float _e415 = r1_;
        float _e416 = r0_3;
        if ((_e415 > _e416)) {
            float _e419 = r1_;
            float _e420 = r0_3;
            float dtr = ((_e419 - _e420) / float(10));
            bool loop_init_10 = true;
            while(true) {
                if (!loop_init_10) {
                    int _e575 = i_17;
                    i_17 = (_e575 + 1);
                }
                loop_init_10 = false;
                int _e431 = i_17;
                if ((_e431 < 10)) {
                } else {
                    break;
                }
                {
                    float _e433 = r0_3;
                    int _e434 = i_17;
                    float t_22 = (_e433 + ((float(_e434) + j_2) * dtr));
                    vec3 p_27 = (rd_5 * t_22);
                    vec3 q_14 = (p_27 - C_1);
                    float r_13 = length(q_14.xz);
                    vec2 sx = (q_14.xz + vec2(((0.3 * q_14.y) + (3.0 * time_2)), 0.0));
                    float _e458 = gnoise3_(vec3((sx * 0.03846154), (time_2 * 0.06)));
                    float _e472 = gnoise3_(vec3((sx.x * 0.33333334), ((q_14.y + (32.0 * time_2)) * 0.045454547), (sx.y * 0.33333334)));
                    float _e486 = gnoise3_(vec3((sx.x * 0.14285715), ((q_14.y + (20.0 * time_2)) * 0.011111111), (sx.y * 0.14285715)));
                    den = (((((rk * smoothstep(0.46, 0.64, _e458)) * smoothstep(0.38, 0.62, _e486)) * (0.55 + (0.9 * smoothstep(0.45, 0.75, _e472)))) * (1.0 - smoothstep((rr_2 * 0.6), rr_2, r_13))) * smoothstep(18.0, 50.0, length((q_14.xz - vec2(-20.0, 0.0)))));
                    float _e520 = den;
                    float _e526 = sc_base(r_13);
                    float _e529 = sc_base(r_13);
                    den = ((_e520 * smoothstep(-4.0, 6.0, q_14.y)) * (1.0 - smoothstep((_e526 - 10.0), _e529, q_14.y)));
                    float _e535 = den;
                    den = (_e535 * smoothstep(40.0, 140.0, t_22));
                    float _e540 = den;
                    if ((_e540 > 0.001)) {
                        float _e543 = sc_flash_at(fl_2, p_27);
                        vec3 c_24 = ((vec3(0.36, 0.39, 0.42) * ((amb * 0.8) + (sunc * 0.15))) + ((fc * _e543) * 0.35));
                        float _e558 = den;
                        float al_2 = (1.0 - exp(((-(_e558) * 0.05) * dtr)));
                        vec3 _e566 = cr;
                        float _e567 = tr;
                        cr = (_e566 + ((_e567 * al_2) * c_24));
                        float _e571 = tr;
                        tr = (_e571 * (1.0 - al_2));
                    }
                }
            }
            float _e578 = tr;
            float keep = max(_e578, 0.55);
            vec3 _e581 = cr;
            float _e585 = tr;
            cr = ((_e581 * (1.0 - keep)) / vec3(max((1.0 - _e585), 0.0001)));
            vec3 _e592 = cr;
            vec4 _e593 = acc_1;
            float _e598 = acc_1.w;
            acc_1 = vec4((_e592 + (keep * _e593.xyz)), (keep * _e598));
            float _e601 = tr;
            if ((_e601 < 0.98)) {
                float _e606 = wmid;
                local_32 = (_e606 < 0.001);
            } else {
                local_32 = false;
            }
            bool _e610 = local_32;
            if (_e610) {
                float _e611 = r0_3;
                float _e612 = r1_;
                tmid = (0.5 * (_e611 + _e612));
                wmid = 1.0;
            }
        }
    }
    bool _e617 = sc_have();
    if (_e617) {
        float _e619 = sc_w(2u);
        uint nf = uint((_e619 + 0.5));
        bool loop_init_11 = true;
        while(true) {
            if (!loop_init_11) {
                uint _e912 = k_8;
                k_8 = (_e912 + 1u);
            }
            loop_init_11 = false;
            uint _e625 = k_8;
            if ((_e625 < min(nf, 4u))) {
            } else {
                break;
            }
            {
                uint _e629 = k_8;
                VxFunnel _e630 = vx_at(_e629, time_2, C_1);
                if ((_e630.low >= 0.999)) {
                    continue;
                }
                float _e634 = vx_bound(_e630);
                vec3 _e639 = pl_ray_seg(rd_5, _e630.foot, _e630.top, 0.0, 1.0);
                if (!((_e639.x > _e634))) {
                    local_33 = ((_e639.y - _e634) > scene_len_3);
                } else {
                    local_33 = true;
                }
                bool _e649 = local_33;
                if (_e649) {
                    continue;
                }
                float _e651 = vx_radius(_e630, _e639.z);
                float half_ = (((_e651 * 1.3) + 4.0) + ((_e639.z < 0.4) ? (6.0 + (3.0 * _e630.r)) : 0.0));
                float ft0_ = max((_e639.y - half_), 0.0);
                float ft1_ = min((_e639.y + half_), scene_len_3);
                int nn = (fine_1 ? 26 : 18);
                float fdt = ((ft1_ - ft0_) / float(nn));
                fa = vec4(0.0, 0.0, 0.0, 1.0);
                ftm = 0.0;
                i_18 = 0;
                bool loop_init_12 = true;
                while(true) {
                    if (!loop_init_12) {
                        int _e838 = i_18;
                        i_18 = (_e838 + 1);
                    }
                    loop_init_12 = false;
                    int _e690 = i_18;
                    if ((_e690 < nn)) {
                    } else {
                        break;
                    }
                    {
                        int _e692 = i_18;
                        float t_23 = (ft0_ + ((float(_e692) + j_2) * fdt));
                        vec3 p_28 = (rd_5 * t_23);
                        vec3 qb_1 = (p_28 - C_1);
                        vec4 _e699 = vx_den(_e630, p_28, time_2);
                        float _e701 = sc_shape(qb_1, time_2);
                        float _e708 = sc_base(length(qb_1.xz));
                        float _e713 = sc_base(length(qb_1.xz));
                        vec2 dd_1 = ((_e699.xy * smoothstep(0.4, -0.6, _e701)) * smoothstep((_e708 + 1.0), (_e713 - 6.0), qb_1.y));
                        float den_3 = (dd_1.x + dd_1.y);
                        if ((den_3 > 0.002)) {
                            float _e724 = sc_flash_at(fl_2, p_28);
                            float s01_ = clamp(((p_28.y - _e630.foot.y) / max((_e630.top.y - _e630.foot.y), 1.0)), 0.0, 1.0);
                            vec3 _e738 = vx_axis(_e630, s01_, time_2);
                            vec3 nrm_3 = normalize((vec3((p_28 - _e738).x, 0.0, (p_28 - _e738).z) + vec3(0.0, 0.001, 0.0)));
                            float lit = (0.55 + (0.45 * dot(nrm_3, normalize((vec3(L_1.x, 0.0, L_1.z) + vec3(0.001, 0.0, 0.0))))));
                            float rim = smoothstep(0.55, 1.0, _e699.z);
                            vec3 fcol = ((mix(vec3(0.16, 0.18, 0.18), vec3(0.27, 0.29, 0.3), ((s01_ * 0.5) + (0.5 * rim))) * (0.8 + (0.25 * _e699.w))) * (1.0 - (0.4 * smoothstep(0.7, 1.0, s01_))));
                            vec3 dcol = vec3(0.36, 0.3, 0.22);
                            vec3 alb_1 = (((fcol * dd_1.x) + (dcol * dd_1.y)) / vec3(den_3));
                            vec3 c_25 = ((alb_1 * ((amb * (0.75 + (0.6 * lit))) + ((sunc * 0.15) * lit))) + (((fc * _e724) * 0.5) * alb_1));
                            float al_3 = (1.0 - exp(((-(den_3) * 0.9) * fdt)));
                            sc_over(fa, c_25, al_3);
                            float _e831 = ftm;
                            ftm = (_e831 + (t_23 * al_3));
                            float _e835 = fa.w;
                            if ((_e835 < 0.03)) {
                                break;
                            }
                        }
                    }
                }
                float _e842 = fa.w;
                if ((_e842 < 0.999)) {
                    float _e845 = ftm;
                    float _e847 = fa.w;
                    float ftd = (_e845 / max((1.0 - _e847), 0.001));
                    float _e853 = tmid;
                    float _e854 = wmid;
                    float mid = (_e853 / max(_e854, 0.0001));
                    float _e858 = wmid;
                    if (!((_e858 < 0.001))) {
                        local_34 = (ftd < mid);
                    } else {
                        local_34 = true;
                    }
                    bool _e866 = local_34;
                    if (_e866) {
                        vec4 _e867 = fa;
                        float _e870 = fa.w;
                        vec4 _e871 = acc_1;
                        float _e876 = fa.w;
                        float _e878 = acc_1.w;
                        acc_1 = vec4((_e867.xyz + (_e870 * _e871.xyz)), (_e876 * _e878));
                    } else {
                        vec4 _e881 = acc_1;
                        float _e884 = acc_1.w;
                        vec4 _e885 = fa;
                        float _e890 = fa.w;
                        float _e892 = acc_1.w;
                        acc_1 = vec4((_e881.xyz + (_e884 * _e885.xyz)), (_e890 * _e892));
                    }
                    float _e895 = tmid;
                    float _e897 = fa.w;
                    tmid = (_e895 + ((ftd * (1.0 - _e897)) * 4.0));
                    float _e904 = wmid;
                    float _e906 = fa.w;
                    wmid = (_e904 + ((1.0 - _e906) * 4.0));
                }
            }
        }
    }
    vec4 _e917 = acc_1;
    o_1.c = _e917;
    float _e919 = tmid;
    float _e920 = wmid;
    float _e924 = wmid;
    o_1.t = ((_e924 > 0.0001) ? (_e919 / max(_e920, 0.0001)) : 1000000000.0);
    ScVol _e929 = o_1;
    return _e929;
}

PlOut supercell(StageIn in_, uint stage, vec4 up) {
    vec2 uv_3 = vec2(0.0);
    float d_4 = 0.0;
    vec3 col = vec3(0.0);
    vec3 skyl = vec3(0.0);
    ScFlash fl_3 = ScFlash(vec4[3](vec4(0.0), vec4(0.0), vec4(0.0)));
    vec3 gflash = vec3(0.0);
    float sky_flash = 0.0;
    uint i_19 = 0u;
    float I = 0.0;
    vec3 root_2 = vec3(0.0);
    bool local_35 = false;
    uint i_20 = 0u;
    bool local_36 = false;
    float fin = 0.0;
    bool local_37 = false;
    int n_5 = 0;
    bool local_38 = false;
    bool local_39 = false;
    float vol_t = 1000000000.0;
    float vol_a = 1.0;
    uint kf = 0u;
    float core_1 = 0.0;
    float glow_1 = 0.0;
    uint i_21 = 0u;
    uint i_22 = 0u;
    bool local_40 = false;
    bool local_41 = false;
    uint i_23 = 0u;
    bool local_42 = false;
    bool local_43 = false;
    uv_3 = in_.uv;
    float _e5 = now();
    float _e6 = intensity_v();
    float _e7 = seed_v();
    uint seed_22 = uint(_e7);
    vec2 _e9 = anchor_xz();
    vec4 _e12 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e12.xyz;
    float _e14 = block_y();
    float gy_1 = (_e14 + 1.0);
    vec3 C_2 = (vec3(_e9.x, gy_1, _e9.y) - cam_1);
    vec4 _e23 = _group_0_binding_4_fs.sun;
    vec3 sun = _e23.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_4 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    if ((stage == 1u)) {
        vec4 _e67 = _group_0_binding_4_fs.resolution;
        ivec2 full_1 = ivec2(_e67.xy);
        ivec2 q_15 = (ivec2(floor(in_.position.xy)) * 2);
        ivec2 q1_2 = min((q_15 + ivec2(1)), (full_1 - ivec2(1)));
        vec4 _e89 = _group_0_binding_4_fs.resolution;
        float _e92 = depth_at(((vec2(q_15) + vec2(0.5)) * _e89.zw));
        vec4 _e103 = _group_0_binding_4_fs.resolution;
        float _e106 = depth_at(((vec2(float(q1_2.x), float(q_15.y)) + vec2(0.5)) * _e103.zw));
        vec4 _e117 = _group_0_binding_4_fs.resolution;
        float _e120 = depth_at(((vec2(float(q_15.x), float(q1_2.y)) + vec2(0.5)) * _e117.zw));
        vec4 _e127 = _group_0_binding_4_fs.resolution;
        float _e130 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e127.zw));
        ivec2 hq = ivec2(floor(in_.position.xy));
        d_4 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e92, _e106), max(_e120, _e130)) : min(min(_e92, _e106), min(_e120, _e130)));
        vec4 _e155 = _group_0_binding_4_fs.resolution;
        uv_3 = ((vec2(q_15) + vec2(1.0)) * _e155.zw);
    } else {
        vec2 _e158 = uv_3;
        float _e159 = depth_at(_e158);
        d_4 = _e159;
    }
    float _e160 = d_4;
    bool _e161 = is_sky(_e160);
    vec2 _e162 = uv_3;
    float _e163 = d_4;
    vec3 _e166 = world_offset(_e162, (_e161 ? 0.5 : _e163));
    float scene_len_4 = (!(_e161) ? length(_e166) : 1000000000.0);
    vec2 _e171 = uv_3;
    vec3 _e173 = world_offset(_e171, RAY_DEPTH);
    vec3 rd_6 = normalize(_e173);
    vec2 _e177 = uv_3;
    vec4 _e179 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e177), 0.0);
    vec3 _e181 = srgb_to_linear(_e179.xyz);
    col = _e181;
    float _e183 = sc_form(_e5);
    float _e184 = sc_fade(_e5);
    float form = (_e183 * _e184);
    bool _e186 = sc_have();
    vec4 _e189 = _group_0_binding_4_fs.sky_color;
    vec3 _e191 = srgb_to_linear(_e189.xyz);
    skyl = _e191;
    vec3 _e197 = skyl;
    vec3 amb0_ = mix(vec3(0.02, 0.025, 0.035), ((_e197 * 0.55) + vec3(0.03)), day);
    vec3 amb_1 = (amb0_ * mix(1.0, 0.55, form));
    vec3 sunc_1 = (((mix(vec3(1.25, 1.18, 1.05), vec3(1.4, 0.62, 0.3), warm) * sun_up) + (vec3(0.05, 0.07, 0.11) * moon)) * mix(1.0, 0.6, form));
    fl_3.p[0] = vec4(0.0);
    fl_3.p[1] = vec4(0.0);
    fl_3.p[2] = vec4(0.0);
    float tf_2 = (_e5 - SC_FINALE);
    if (_e186) {
        float _e249 = sc_w(0u);
        uint nb = min(uint((_e249 + 0.5)), SC_NB);
        uint _e255 = sc_first(_e5);
        i_19 = _e255;
        bool loop_init_13 = true;
        while(true) {
            if (!loop_init_13) {
                uint _e355 = i_19;
                i_19 = (_e355 + 1u);
            }
            loop_init_13 = false;
            uint _e257 = i_19;
            if ((_e257 < nb)) {
            } else {
                break;
            }
            {
                uint _e259 = i_19;
                vec4 _e260 = sc_bolt(_e259);
                float a_22 = (_e5 - _e260.w);
                if ((a_22 < 0.0)) {
                    break;
                }
                if ((a_22 > 1.0)) {
                    continue;
                }
                bool _e268 = sc_is_run(_e260.w);
                uint _e269 = i_19;
                uint _e271 = pcg((_e269 ^ seed_22));
                float _e272 = sc_stroke(a_22, _e271);
                uint _e273 = i_19;
                bool _e274 = sc_positive(_e273, seed_22);
                float _e280 = sc_size(_e260.w);
                I = ((_e272 * (_e274 ? 1.6 : 1.0)) * _e280);
                uint _e284 = i_19;
                vec3 _e286 = sc_root(_e260.xyz, _e284, seed_22, _e260.w);
                root_2 = (C_2 + _e286);
                if (_e268) {
                    uint _e289 = i_19;
                    uint _e291 = pcg((_e289 ^ seed_22));
                    float _e292 = sc_snap(a_22, _e291);
                    float _e293 = sc_hushcut(_e5);
                    float _e296 = sc_size(_e260.w);
                    I = (((_e292 * _e293) * _e296) * 1.1);
                    uint _e300 = i_19;
                    bool _e301 = sc_arc(_e300, seed_22);
                    if (_e301) {
                        uint _e303 = i_19;
                        vec3 _e304 = sc_arc_root(_e260.xyz, _e303, seed_22);
                        root_2 = (C_2 + _e304);
                    }
                }
                vec3 foot_1 = (C_2 + _e260.xyz);
                vec3 _e308 = root_2;
                float _e314 = I;
                vec4 fp_1 = vec4((_e308 + vec3(0.0, 20.0, 0.0)), (_e314 * 2.5));
                sc_keep(fl_3, fp_1);
                if ((stage != 1u)) {
                    local_35 = !(_e161);
                } else {
                    local_35 = false;
                }
                bool _e324 = local_35;
                if (_e324) {
                    float dl = length((_e166 - foot_1));
                    vec3 _e327 = gflash;
                    float _e332 = I;
                    gflash = (_e327 + (((vec3(0.8, 0.85, 1.1) * _e332) * 5.0) / vec3((1.0 + ((dl * dl) / 300.0)))));
                }
                float _e344 = sky_flash;
                float _e345 = I;
                sky_flash = (_e344 + ((_e345 * 0.5) / (1.0 + (length(foot_1) / 300.0))));
            }
        }
        float _e359 = sc_w(3u);
        uint nk = uint((_e359 + 0.5));
        bool loop_init_14 = true;
        while(true) {
            if (!loop_init_14) {
                uint _e449 = i_20;
                i_20 = (_e449 + 1u);
            }
            loop_init_14 = false;
            uint _e365 = i_20;
            if ((_e365 < min(nk, 64u))) {
            } else {
                break;
            }
            {
                uint _e371 = i_20;
                uint o_8 = (SC_K + (3u * _e371));
                float _e374 = sc_w(o_8);
                float a_23 = (_e5 - _e374);
                if (!((a_23 < 0.0))) {
                    local_36 = (a_23 > 0.7);
                } else {
                    local_36 = true;
                }
                bool _e384 = local_36;
                if (_e384) {
                    continue;
                }
                float _e419 = sc_hush(_e5);
                float I_1 = ((((exp((-(a_23) / 0.06)) + ((0.7 * exp((-(max((a_23 - 0.14), 0.0)) / 0.05))) * step(0.14, a_23))) + ((0.5 * exp((-(max((a_23 - 0.33), 0.0)) / 0.06))) * step(0.33, a_23))) * 1.6) * (1.0 - _e419));
                float _e425 = sc_w((o_8 + 1u));
                uint _e427 = i_20;
                float _e429 = mh(_e427, seed_22, 97u);
                float _e435 = sc_w((o_8 + 2u));
                vec3 p_29 = (C_2 + vec3(_e425, (120.0 + (60.0 * _e429)), _e435));
                vec4 fp_2 = vec4(p_29, I_1);
                sc_keep(fl_3, fp_2);
                float _e439 = sky_flash;
                sky_flash = (_e439 + ((I_1 * 0.12) / (1.0 + (length(p_29) / 300.0))));
            }
        }
    }
    if ((tf_2 > 0.0)) {
        local_37 = (tf_2 < 3.0);
    } else {
        local_37 = false;
    }
    bool _e461 = local_37;
    if (_e461) {
        fin = ((0.4 * (1.0 - smoothstep(1.6, 2.4, tf_2))) * (0.75 + (0.25 * sin((tf_2 * 41.0)))));
        bool loop_init_15 = true;
        while(true) {
            if (!loop_init_15) {
                int _e510 = n_5;
                n_5 = (_e510 + 1);
            }
            loop_init_15 = false;
            int _e479 = n_5;
            if ((_e479 < 7)) {
            } else {
                break;
            }
            {
                int _e490 = n_5;
                float ts_2 = float[7](0.0, 0.12, 0.3, 0.52, 0.8, 1.12, 1.5)[_e490];
                float _e492 = fin;
                int _e493 = n_5;
                fin = (_e492 + (((1.0 - (0.09 * float(_e493))) * exp((-(max((tf_2 - ts_2), 0.0)) / 0.08))) * step(ts_2, tf_2)));
            }
        }
        float _e520 = fin;
        fl_3.p[0] = vec4((C_2 + vec3(0.0, 60.0, 0.0)), (_e520 * 2.2));
        if ((stage != 1u)) {
            local_38 = !(_e161);
        } else {
            local_38 = false;
        }
        bool _e530 = local_38;
        if (_e530) {
            float dl_1 = length((_e166 - C_2));
            vec3 _e533 = gflash;
            float _e538 = fin;
            gflash = (_e533 + (((vec3(0.85, 0.88, 1.1) * _e538) * 18.0) / vec3((1.0 + ((dl_1 * dl_1) / 2500.0)))));
        }
        float _e550 = sky_flash;
        float _e551 = fin;
        sky_flash = (_e550 + ((_e551 * 0.6) / (1.0 + (length(C_2) / 400.0))));
    }
    if ((stage != 1u)) {
        if (!(_e161)) {
            float rr_3 = length((_e166 - C_2).xz);
            float _e567 = sc_deck_r(_e5);
            float _e570 = sc_deck_r(_e5);
            float cover_1 = (form * (1.0 - smoothstep((_e567 * 0.75), (_e570 * 1.05), rr_3)));
            float _e577 = sc_rain(_e5);
            float _e578 = sc_fade(_e5);
            float _e580 = sc_deck_r(_e5);
            float _e583 = sc_deck_r(_e5);
            float wet = ((_e577 * _e578) * (1.0 - smoothstep((_e580 * 0.55), (_e583 * 0.8), rr_3)));
            float _e590 = sc_deck_r(_e5);
            float _e591 = sc_deck_r(_e5);
            float shade = (form * (1.0 - smoothstep(_e590, (_e591 * 1.9), rr_3)));
            vec3 _e598 = col;
            col = ((((_e598 * ((1.0 - (0.3 * form)) - (0.42 * cover_1))) * (1.0 - ((0.3 * shade) * (1.0 - cover_1)))) * mix(vec3(1.0), vec3(0.9, 1.0, 0.94), max(cover_1, (0.6 * shade)))) * mix(vec3(1.0), vec3(0.84, 0.86, 0.9), wet));
            vec3 _e634 = col;
            vec3 _e635 = gflash;
            col = (_e634 + ((_e181 * _e635) * _e6));
            if ((tf_2 > 0.0)) {
                local_39 = (tf_2 < 5.0);
            } else {
                local_39 = false;
            }
            bool _e646 = local_39;
            if (_e646) {
                float front = (140.0 * tf_2);
                float e_4 = (rr_3 - front);
                float ring_1 = (exp(-(pow((e_4 / 6.0), 2.0))) * exp((-(tf_2) / 1.6)));
                float behind = ((smoothstep(4.0, -30.0, e_4) * exp((-(tf_2) / 2.2))) * smoothstep(0.0, 25.0, rr_3));
                vec3 _e673 = col;
                col = (_e673 + ((((_e181 * 2.2) + vec3(0.25, 0.22, 0.18)) * ring_1) * _e6));
                vec3 _e684 = col;
                col = mix(_e684, (vec3(0.2, 0.18, 0.16) * ((amb0_ * 2.0) + vec3(0.08))), ((0.45 * behind) * _e6));
                vec3 _e699 = col;
                col = (_e699 + (((vec3(2.6, 0.9, 0.25) * exp((-(max((rr_3 - 6.0), 0.0)) / 9.0))) * exp((-(tf_2) / 1.8))) * _e6));
            }
        } else {
            vec3 _e720 = col;
            float lum = dot(_e720, vec3(0.2126, 0.7152, 0.0722));
            vec3 _e726 = col;
            col = (mix(_e726, (vec3(lum) * vec3(0.92, 1.0, 0.95)), (0.6 * form)) * (1.0 - (0.62 * form)));
        }
        vec3 _e741 = col;
        float _e755 = sky_flash;
        col = (_e741 + (((((((_e181 * 0.5) + (amb0_ * 0.4)) + vec3(0.01)) * vec3(0.8, 0.85, 1.1)) * min(_e755, 2.5)) * (_e161 ? 1.0 : 0.5)) * _e6));
    }
    if ((stage == 2u)) {
        vec3 _e771 = col;
        col = ((_e771 * up.w) + up.xyz);
        vol_a = up.w;
    } else {
        if ((_e5 < SC_LEN)) {
            float _e789 = ign((in_.position.xy + vec2((fract((_e5 * 7.0)) * 37.0), 0.0)));
            ScFlash _e790 = fl_3;
            ScVol _e792 = sc_volume(rd_6, scene_len_4, C_2, _e5, _e789, _e790, L_4, amb_1, sunc_1, true);
            vol_t = _e792.t;
            vol_a = _e792.c.w;
            if ((stage == 0u)) {
                vec3 _e798 = col;
                col = ((_e798 * mix(1.0, _e792.c.w, _e6)) + (_e792.c.xyz * _e6));
            } else {
                vec4 srgb_h = _e792.c;
                return PlOut(vec4((srgb_h.xyz * _e6), mix(1.0, srgb_h.w, _e6)), vec4(min(scene_len_4, 60000.0), ((_e792.t < 100000000.0) ? _e792.t : 1000000000.0), 0.0, 0.0));
            }
        }
    }
    float cam_above = smoothstep(((C_2.y + SC_TOP) - 20.0), ((C_2.y + SC_TOP) + 20.0), 0.0);
    float _e839 = vol_a;
    float behind_1 = mix(1.0, _e839, cam_above);
    float _e842 = sc_hush(_e5);
    vec3 _e843 = col;
    col = (_e843 * (1.0 - ((0.32 * _e842) * _e6)));
    if (_e186) {
        float _e851 = sc_w(2u);
        uint nf_1 = uint((_e851 + 0.5));
        bool loop_init_16 = true;
        while(true) {
            if (!loop_init_16) {
                uint _e897 = kf;
                kf = (_e897 + 1u);
            }
            loop_init_16 = false;
            uint _e857 = kf;
            if ((_e857 < min(nf_1, 4u))) {
            } else {
                break;
            }
            {
                uint _e861 = kf;
                VxFunnel _e862 = vx_at(_e861, _e5, C_2);
                if ((_e862.debris < 0.02)) {
                    continue;
                }
                vec3 _e875 = pl_ray_seg(rd_6, _e862.foot, (_e862.foot + vec3(0.0, 30.0, 0.0)), 0.0, 1.0);
                if ((_e875.x < (14.0 + (3.0 * _e862.r)))) {
                    float _e885 = vx_pieces(in_.position.xy, _e862, _e5, scene_len_4);
                    vec3 _e886 = col;
                    col = mix(_e886, (vec3(0.07, 0.06, 0.05) * (amb0_ + vec3(0.05))), (_e885 * _e6));
                }
            }
        }
    }
    if (_e186) {
        vec2 px_6 = in_.position.xy;
        float _e903 = sc_w(0u);
        uint nb_1 = min(uint((_e903 + 0.5)), SC_NB);
        uint _e913 = sc_first(_e5);
        i_21 = _e913;
        bool loop_init_17 = true;
        while(true) {
            if (!loop_init_17) {
                uint _e1047 = i_21;
                i_21 = (_e1047 + 1u);
            }
            loop_init_17 = false;
            uint _e915 = i_21;
            if ((_e915 < nb_1)) {
            } else {
                break;
            }
            {
                uint _e917 = i_21;
                vec4 _e918 = sc_bolt(_e917);
                float a_24 = (_e5 - _e918.w);
                if ((a_24 < -0.09)) {
                    break;
                }
                if ((a_24 > 1.0)) {
                    continue;
                }
                uint _e925 = i_21;
                bool _e926 = sc_positive(_e925, seed_22);
                uint _e928 = i_21;
                vec3 _e930 = sc_root(_e918.xyz, _e928, seed_22, _e918.w);
                vec3 root_4 = (C_2 + _e930);
                vec3 foot_2 = (C_2 + _e918.xyz);
                uint _e934 = i_21;
                uint _e938 = pcg(((_e934 * 7u) + seed_22));
                float sd = ((float((_e938 % 1000u)) * 0.13) + 3.0);
                float _e947 = sc_size(_e918.w);
                bool _e949 = sc_is_run(_e918.w);
                if (_e949) {
                    uint _e950 = i_21;
                    uint _e952 = pcg((_e950 ^ seed_22));
                    float _e953 = sc_snap(a_24, _e952);
                    float _e954 = sc_hushcut(_e5);
                    float I_2 = ((_e953 * _e954) * 1.3);
                    if ((I_2 < 0.004)) {
                        continue;
                    }
                    uint _e960 = i_21;
                    bool _e961 = sc_arc(_e960, seed_22);
                    if (_e961) {
                        uint _e963 = i_21;
                        vec3 _e964 = sc_arc_root(_e918.xyz, _e963, seed_22);
                        vec3 ra_1 = (C_2 + _e964);
                        uint _e968 = i_21;
                        vec3 _e969 = sc_arc_bend(_e918.xyz, (ra_1 - C_2), _e968, seed_22);
                        vec3 bend = (C_2 + _e969);
                        vec2 _e976 = sc_draw_bolt(px_6, ra_1, bend, (sd + 1.9), (0.9 * _e947), 1.0, scene_len_4);
                        vec2 _e980 = sc_draw_bolt(px_6, bend, foot_2, sd, (1.15 * _e947), 1.0, scene_len_4);
                        float _e981 = core_1;
                        core_1 = (_e981 + ((_e976.x + _e980.x) * I_2));
                        float _e987 = glow_1;
                        glow_1 = (_e987 + ((_e976.y + _e980.y) * I_2));
                    } else {
                        vec2 _e996 = sc_draw_bolt(px_6, root_4, foot_2, sd, (1.15 * _e947), 1.0, scene_len_4);
                        float _e997 = core_1;
                        core_1 = (_e997 + (_e996.x * I_2));
                        float _e1001 = glow_1;
                        glow_1 = (_e1001 + (_e996.y * I_2));
                    }
                    continue;
                }
                if ((a_24 < 0.0)) {
                    float _e1009 = sc_leader(a_24);
                    vec2 _e1010 = sc_draw_bolt(px_6, root_4, foot_2, sd, (0.6 * _e947), _e1009, scene_len_4);
                    float _e1011 = core_1;
                    core_1 = (_e1011 + (_e1010.x * 0.12));
                    float _e1016 = glow_1;
                    glow_1 = (_e1016 + (_e1010.y * 0.1));
                    continue;
                }
                uint _e1021 = i_21;
                uint _e1023 = pcg((_e1021 ^ seed_22));
                float _e1024 = sc_stroke(a_24, _e1023);
                float I_3 = ((_e1024 * (_e926 ? 1.5 : 1.0)) * mix(0.6, 1.0, _e947));
                vec2 _e1038 = sc_draw_bolt(px_6, root_4, foot_2, sd, ((_e926 ? 1.6 : 1.0) * _e947), 1.0, scene_len_4);
                float _e1039 = core_1;
                core_1 = (_e1039 + (_e1038.x * I_3));
                float _e1043 = glow_1;
                glow_1 = (_e1043 + (_e1038.y * I_3));
            }
        }
        float _e1051 = sc_w(3u);
        uint nk_1 = uint((_e1051 + 0.5));
        bool loop_init_18 = true;
        while(true) {
            if (!loop_init_18) {
                uint _e1169 = i_22;
                i_22 = (_e1169 + 1u);
            }
            loop_init_18 = false;
            uint _e1057 = i_22;
            if ((_e1057 < min(nk_1, 64u))) {
            } else {
                break;
            }
            {
                uint _e1061 = i_22;
                float _e1063 = mh(_e1061, seed_22, 98u);
                if ((_e1063 > 0.5)) {
                    continue;
                }
                uint _e1068 = i_22;
                uint o_9 = (SC_K + (3u * _e1068));
                float _e1071 = sc_w(o_9);
                float a_25 = (_e5 - _e1071);
                if (!((a_25 < 0.0))) {
                    local_40 = (a_25 > 0.5);
                } else {
                    local_40 = true;
                }
                bool _e1081 = local_40;
                if (_e1081) {
                    continue;
                }
                float _e1084 = sc_w((o_9 + 1u));
                float _e1087 = sc_w((o_9 + 2u));
                vec3 p0_ = vec3(_e1084, 0.0, _e1087);
                uint _e1091 = i_22;
                float _e1093 = mh(_e1091, seed_22, 99u);
                float ang_5 = (TAU * _e1093);
                uint _e1095 = i_22;
                float _e1097 = mh(_e1095, seed_22, 100u);
                float len_4 = (60.0 + (80.0 * _e1097));
                vec3 p1_ = (p0_ + vec3((cos(ang_5) * len_4), 0.0, (sin(ang_5) * len_4)));
                float _e1112 = sc_base(length(p0_.xz));
                vec3 ra_2 = (C_2 + vec3(p0_.x, (_e1112 - 2.0), p0_.z));
                float _e1121 = sc_base(length(p1_.xz));
                vec3 rb = (C_2 + vec3(p1_.x, (_e1121 - 2.0), p1_.z));
                float I_4 = (((exp((-(a_25) / 0.07)) + ((0.6 * exp((-(max((a_25 - 0.15), 0.0)) / 0.06))) * step(0.15, a_25))) * 0.6) * (1.0 - _e842));
                uint _e1150 = i_22;
                vec2 _e1160 = sc_draw_bolt(px_6, ra_2, rb, ((float(_e1150) * 3.7) + 11.0), 0.7, clamp((a_25 / 0.12), 0.0, 1.0), scene_len_4);
                float _e1161 = core_1;
                core_1 = (_e1161 + (_e1160.x * I_4));
                float _e1165 = glow_1;
                glow_1 = (_e1165 + (_e1160.y * I_4));
            }
        }
        vec3 main_root = (C_2 + vec3(0.0, 52.0, 0.0));
        float main_sd = float((seed_22 % 13u));
        if ((tf_2 > -0.16)) {
            local_41 = (tf_2 < 0.0);
        } else {
            local_41 = false;
        }
        bool _e1187 = local_41;
        if (_e1187) {
            float lead_1 = pow(clamp(((tf_2 + SC_SUCK) / SC_SUCK), 0.0, 1.0), 1.5);
            vec2 _e1196 = sc_draw_bolt(px_6, main_root, C_2, main_sd, 1.2, lead_1, scene_len_4);
            float _e1197 = core_1;
            core_1 = (_e1197 + (_e1196.x * 0.14));
            float _e1202 = glow_1;
            glow_1 = (_e1202 + (_e1196.y * 0.08));
        }
        float _e1207 = fin;
        if ((_e1207 > 0.0)) {
            vec2 _e1212 = sc_draw_bolt(px_6, main_root, C_2, main_sd, 6.5, 1.0, scene_len_4);
            float _e1213 = core_1;
            float _e1215 = fin;
            core_1 = (_e1213 + (_e1212.x * _e1215));
            float _e1218 = glow_1;
            float _e1220 = fin;
            glow_1 = (_e1218 + (_e1212.y * _e1220));
            float sp = (exp((-(tf_2) / 0.08)) * step(tf_2, 0.4));
            if ((sp > 0.01)) {
                bool loop_init_19 = true;
                while(true) {
                    if (!loop_init_19) {
                        uint _e1305 = i_23;
                        i_23 = (_e1305 + 1u);
                    }
                    loop_init_19 = false;
                    uint _e1234 = i_23;
                    if ((_e1234 < 9u)) {
                    } else {
                        break;
                    }
                    {
                        uint _e1238 = i_23;
                        uint _e1240 = i_23;
                        float _e1242 = mh(_e1240, seed_22, 113u);
                        float a_26 = (((TAU * (float(_e1238) + (0.4 * _e1242))) / 9.0) + float((seed_22 % 7u)));
                        uint _e1253 = i_23;
                        float _e1255 = mh(_e1253, seed_22, 114u);
                        float rr_4 = (50.0 + (35.0 * _e1255));
                        float _e1262 = sc_base(rr_4);
                        vec3 root_5 = (C_2 + vec3((cos(a_26) * rr_4), (_e1262 + 2.0), (sin(a_26) * rr_4)));
                        uint _e1269 = i_23;
                        float _e1271 = mh(_e1269, seed_22, 115u);
                        vec3 hit_1 = (C_2 + vec3(0.0, (12.0 + (28.0 * _e1271)), 0.0));
                        uint _e1280 = i_23;
                        vec2 _e1292 = sc_draw_bolt(px_6, root_5, hit_1, (((float(_e1280) * 23.1) + 5.0) + float((seed_22 % 11u))), 2.2, 1.0, scene_len_4);
                        float _e1293 = core_1;
                        core_1 = (_e1293 + ((_e1292.x * sp) * 1.6));
                        float _e1299 = glow_1;
                        glow_1 = (_e1299 + ((_e1292.y * sp) * 1.4));
                    }
                }
            }
        }
        vec3 _e1308 = col;
        float _e1313 = core_1;
        float _e1323 = glow_1;
        col = (_e1308 + (((((vec3(2.4, 2.4, 3.2) * min(_e1313, 3.0)) * 2.4) + ((vec3(0.42, 0.4, 1.0) * _e1323) * 1.2)) * behind_1) * _e6));
    }
    if ((tf_2 > 0.0)) {
        local_42 = (tf_2 < 1.5);
    } else {
        local_42 = false;
    }
    bool _e1338 = local_42;
    if (_e1338) {
        float near_1 = (1.0 / (1.0 + (length(C_2) / 350.0)));
        float wo = ((((0.65 * exp((-(tf_2) / 0.08))) + (0.2 * exp((-(tf_2) / 0.6)))) * near_1) * _e6);
        vec3 _e1361 = col;
        col = mix(_e1361, vec3(1.3, 1.32, 1.45), clamp(wo, 0.0, 1.0));
    }
    float _e1368 = sc_rain(_e5);
    float _e1369 = sc_fade(_e5);
    float rk_1 = (_e1368 * _e1369);
    if ((rk_1 > 0.01)) {
        local_43 = (stage != 1u);
    } else {
        local_43 = false;
    }
    bool _e1378 = local_43;
    if (_e1378) {
        vec4 _e1381 = _group_0_binding_4_fs.resolution;
        vec2 res_2 = _e1381.xy;
        vec2 _e1383 = uv_3;
        float edge_1 = mix(0.3, 1.0, smoothstep(0.12, 0.48, length(((_e1383 - vec2(0.5)) * vec2((res_2.x / res_2.y), 1.0)))));
        vec3 cq_1 = -(C_2);
        float _e1401 = sc_deck_r(_e5);
        float _e1404 = sc_deck_r(_e5);
        float _e1414 = sc_base(length(cq_1.xz));
        float _e1419 = sc_base(length(cq_1.xz));
        float under = ((1.0 - smoothstep((_e1401 * 0.6), (_e1404 * 0.8), length(cq_1.xz))) * (1.0 - smoothstep((_e1414 - 20.0), _e1419, cq_1.y)));
        float _e1429 = sc_rain_lines(rd_6, cq_1, vec3(2.2, -16.0, 0.8), scene_len_4, _e5);
        float streak = ((_e1429 * under) * 0.8);
        vec3 _e1433 = col;
        float _e1448 = sky_flash;
        col = (_e1433 + (((((vec3(0.62, 0.66, 0.72) * streak) * rk_1) * edge_1) * (((amb0_ * 0.7) + vec3(0.02)) + (vec3(0.7) * min(_e1448, 2.0)))) * _e6));
    }
    vec3 _e1456 = col;
    vec3 _e1460 = linear_to_srgb(max(_e1456, vec3(0.0)));
    float _e1461 = capture();
    if ((_e1461 > 2.5)) {
        vec2 sp_1 = floor(in_.position.xy);
        float chk = fract(((sp_1.x + sp_1.y) * 0.5));
        float ycc_y = ((_e1460.y * 0.5) + ((_e1460.x + _e1460.z) * 0.25));
        float ycc_co = (_e1460.x - _e1460.z);
        float ycc_cg = (_e1460.y - ((_e1460.x + _e1460.z) * 0.5));
        return PlOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return PlOut(vec4(_e1460, 1.0), vec4(0.0));
}

vec2 sc_heard() {
    vec2 _e0 = anchor_xz();
    float _e2 = block_y();
    vec2 _e5 = anchor_xz();
    vec3 C_3 = vec3(_e0.x, (_e2 + 1.0), _e5.y);
    float _e12 = _group_0_binding_4_fs.mod_params[3].x;
    float _e17 = _group_0_binding_4_fs.mod_params[3].y;
    float _e22 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me = vec3(_e12, _e17, _e22);
    float dist_1 = length((me - C_3));
    float _e26 = now();
    return vec2((((_e26 - SC_FINALE) - 0.05) - (dist_1 / 343.0)), clamp((1.5 / (1.0 + (dist_1 / 350.0))), 0.2, 1.0));
}

StageIn sc_jolt(StageIn in_1) {
    bool local_44 = false;
    bool local_45 = false;
    vec2 q_5 = vec2(0.0);
    StageIn o_2 = StageIn(vec4(0.0), vec2(0.0));
    vec2 _e1 = sc_heard();
    float s_17 = _e1.x;
    if (!((s_17 <= 0.0))) {
        local_44 = (s_17 > 6.0);
    } else {
        local_44 = true;
    }
    bool _e11 = local_44;
    if (!(_e11)) {
        float _e15 = intensity_v();
        local_45 = (_e15 <= 0.0);
    } else {
        local_45 = true;
    }
    bool _e19 = local_45;
    if (_e19) {
        return in_1;
    }
    float g_4 = _e1.y;
    float hit_2 = (((0.034 * g_4) * exp((-(s_17) / 0.22))) * smoothstep(0.0, 0.015, s_17));
    vec2 ring_2 = vec2(((0.65 * sin(((s_17 * 53.0) + 0.6))) + (0.35 * sin(((s_17 * 89.0) + 2.1)))), ((0.65 * cos(((s_17 * 47.0) + 1.3))) + (0.35 * sin(((s_17 * 77.0) + 0.4)))));
    float shud = (((0.005 * g_4) * exp((-(s_17) / 1.8))) * smoothstep(0.08, 0.4, s_17));
    vec2 sh = vec2((((0.55 * sin(((s_17 * 17.0) + 0.3))) + (0.3 * sin(((s_17 * 29.0) + 1.9)))) + (0.15 * sin((s_17 * 53.0)))), (((0.55 * cos(((s_17 * 15.0) + 2.2))) + (0.3 * sin(((s_17 * 31.0) + 0.7)))) + (0.15 * cos((s_17 * 59.0)))));
    vec2 off_2 = ((ring_2 * hit_2) + (sh * shud));
    float roll = ((((0.018 * g_4) * exp((-(s_17) / 0.3))) * sin(((s_17 * 41.0) + 0.9))) + (((0.0025 * g_4) * exp((-(s_17) / 1.8))) * sin((s_17 * 11.0))));
    vec4 _e147 = _group_0_binding_4_fs.resolution;
    vec2 res_3 = _e147.xy;
    float asp = (res_3.x / res_3.y);
    float zoom = ((1.0 + (2.2 * (hit_2 + shud))) + ((1.1 * abs(roll)) * asp));
    q_5 = (((in_1.uv - vec2(0.5)) * vec2(asp, 1.0)) / vec2(zoom));
    float _e173 = q_5.x;
    float _e177 = q_5.y;
    float _e182 = q_5.x;
    float _e186 = q_5.y;
    q_5 = (vec2(((_e173 * cos(roll)) - (_e177 * sin(roll))), ((_e182 * sin(roll)) + (_e186 * cos(roll)))) + off_2);
    o_2 = in_1;
    vec2 _e194 = q_5;
    o_2.uv = clamp(((_e194 / vec2(asp, 1.0)) + vec2(0.5)), vec2(0.0), vec2(1.0));
    vec2 _e208 = o_2.uv;
    o_2.position = vec4((_e208 * res_3), in_1.position.zw);
    StageIn _e213 = o_2;
    return _e213;
}

vec3 sc_press(vec3 c_13, vec2 uv_4) {
    bool local_46 = false;
    bool local_47 = false;
    vec3 o_3 = vec3(0.0);
    vec2 _e2 = sc_heard();
    float s_18 = _e2.x;
    if (!((s_18 < -0.21))) {
        local_46 = (s_18 > 3.0);
    } else {
        local_46 = true;
    }
    bool _e12 = local_46;
    if (!(_e12)) {
        float _e16 = intensity_v();
        local_47 = (_e16 <= 0.0);
    } else {
        local_47 = true;
    }
    bool _e20 = local_47;
    if (_e20) {
        return c_13;
    }
    float g_5 = _e2.y;
    vec4 _e24 = _group_0_binding_4_fs.resolution;
    vec2 res_4 = _e24.xy;
    float r_14 = length(((uv_4 - vec2(0.5)) * vec2((res_4.x / res_4.y), 1.0)));
    o_3 = c_13;
    float suck = (smoothstep(-0.21, -0.02, s_18) * (1.0 - smoothstep(0.0, 0.03, s_18)));
    vec3 _e46 = o_3;
    float lum_1 = dot(_e46, vec3(0.2126, 0.7152, 0.0722));
    vec3 _e52 = o_3;
    o_3 = (mix(_e52, vec3(lum_1), ((0.35 * suck) * g_5)) * (1.0 - (((0.55 * suck) * g_5) * smoothstep(0.25, 0.85, r_14))));
    float punch = ((g_5 * smoothstep(0.0, 0.012, s_18)) * exp((-(max(s_18, 0.0)) / 0.09)));
    vec3 _e79 = o_3;
    vec3 _e84 = o_3;
    o_3 = (_e79 + (((vec3(0.95, 0.97, 1.05) - (_e84 * 0.3)) * punch) * (1.0 - (0.45 * smoothstep(0.1, 0.9, r_14)))));
    float haze_1 = ((g_5 * smoothstep(0.03, 0.25, s_18)) * exp((-(max((s_18 - 0.25), 0.0)) / 1.2)));
    vec3 _e111 = o_3;
    o_3 = mix(_e111, (vec3(0.42, 0.4, 0.37) * (0.6 + (0.4 * lum_1))), (0.22 * haze_1));
    vec3 _e124 = o_3;
    return max(_e124, vec3(0.0));
}

void main() {
    StageIn in0_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    StageIn _e1 = sc_jolt(in0_);
    PlOut _e5 = supercell(_e1, 0u, vec4(0.0));
    vec4 o_10 = _e5.c;
    vec3 _e9 = sc_press(o_10.xyz, in0_.uv);
    _fs2p_location0 = vec4(_e9, o_10.w);
    return;
}

