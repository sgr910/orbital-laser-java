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
struct TsG {
    vec2 m;
    vec2 n;
    float dp;
    float send;
    float sd;
};
struct TsHit {
    float t;
    bool hit;
};
struct TsLight {
    vec3 L;
    vec3 amb;
    vec3 sunc;
    vec3 skyl;
    vec3 fogl;
    float day;
    vec3 nightw;
};
struct TsPieceHit {
    float t;
    vec3 rgb;
    bool hit;
    vec3 alb;
    vec3 nw;
};
struct TsChop {
    float h;
    vec2 g;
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
const float TS_LEN = 42.0;
const float TS_T = 9.0;
const float TS_V0_ = 100.0;
const float TS_C = 1.07e-5;
const float TS_SEA = 100.0;
const float TS_A = 420.0;
const float TS_FACE = 105.0;
const float TS_HOLD = 6.5;
const float TS_DRAIN = 14.0;
const float TS_LOW = 0.15;
const uint TSM = 384u;
const uint TSM_S = 64u;
const uint TSM_U = 44u;
const uint TSB = 64u;
const uint TSBW = 12u;
const int TS_BIGN = 3;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

vec3 ts_cam = vec3(0.0);

uniform sampler2D _group_0_binding_8_fs;
vec4 orbBlockLod(vec3 c, float lod) {
    int tile = clamp(int(c.z + 0.5), 0, 4095);
    vec2 inner = clamp(fract(c.xy), vec2(0.5 / 16.0), vec2(15.5 / 16.0));
    vec2 uv = (vec2(float(tile % 64), float(tile / 64)) + inner) / 64.0;
    return textureLod(_group_0_binding_8_fs, uv, 0.0);
}


layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_18 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_18.x | (c_18.y << 8u)) | (c_18.z << 16u)) | (c_18.w << 24u));
}

uint md_len() {
    uvec2 d_3 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_3.x) - 1), (int(d_3.y) - 1)));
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
    float f_2 = _group_0_binding_4_fs.view_params.y;
    return ((n_3 * f_2) / ((depth_1 * (f_2 - n_3)) + n_3));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_30 = (_e16 * ndc);
    return (p_30.xyz / vec3(p_30.w));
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
    vec3 lo = (c_1 / vec3(12.92));
    vec3 hi = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi, lo, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_1 = (c_2 * 12.92);
    vec3 hi_1 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_1, lo_1, lessThanEqual(c_2, vec3(0.0031308)));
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
    vec2 f_3 = fract(p_2);
    vec2 u_21 = ((f_3 * f_3) * (vec2(3.0) - (2.0 * f_3)));
    float _e10 = hash21_(i_25);
    float _e15 = hash21_((i_25 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_25 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_25 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_21.x), mix(_e20, _e25, u_21.x), u_21.y);
}

float fbm(vec2 p_3) {
    vec2 o_1 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_1);
    vec2 q2_ = ((q1_ * 2.03) + o_1);
    vec2 q3_ = ((q2_ * 2.03) + o_1);
    vec2 q4_ = ((q3_ * 2.03) + o_1);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_26 = floor(p_4);
    vec3 f_4 = fract(p_4);
    vec3 u_22 = ((f_4 * f_4) * (vec3(3.0) - (2.0 * f_4)));
    float _e10 = hash31_(i_26);
    float _e16 = hash31_((i_26 + vec3(1.0, 0.0, 0.0)));
    float a_13 = mix(_e10, _e16, u_22.x);
    float _e24 = hash31_((i_26 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_26 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_22.x);
    float _e38 = hash31_((i_26 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_26 + vec3(1.0, 0.0, 1.0)));
    float c_19 = mix(_e38, _e44, u_22.x);
    float _e52 = hash31_((i_26 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_26 + vec3(1.0, 1.0, 1.0)));
    float d_4 = mix(_e52, _e58, u_22.x);
    return mix(mix(a_13, b_7, u_22.y), mix(c_19, d_4, u_22.y), u_22.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_6 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_7 = ((q_6 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_6);
    float _e22 = vnoise3_(r_7);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_23 = ((x * 747796405u) + 2891336453u);
    uint w_8 = (((s_23 >> ((s_23 >> 28u) + 4u)) ^ s_23) * 277803737u);
    return ((w_8 >> 22u) ^ w_8);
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
    vec2 f_5 = fract(p_8);
    vec2 u_23 = ((f_5 * f_5) * (vec2(3.0) - (2.0 * f_5)));
    float _e10 = fh21_(i_27);
    float _e15 = fh21_((i_27 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_27 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_27 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_23.x), mix(_e22, _e27, u_23.x), u_23.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_28 = floor(p_10);
    vec3 f_6 = fract(p_10);
    vec3 u_24 = ((f_6 * f_6) * (vec3(3.0) - (2.0 * f_6)));
    float _e10 = fh31_(i_28);
    float _e16 = fh31_((i_28 + vec3(1.0, 0.0, 0.0)));
    float a_14 = mix(_e10, _e16, u_24.x);
    float _e24 = fh31_((i_28 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_28 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_24.x);
    float _e38 = fh31_((i_28 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_28 + vec3(1.0, 0.0, 1.0)));
    float c_20 = mix(_e38, _e44, u_24.x);
    float _e52 = fh31_((i_28 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_28 + vec3(1.0, 1.0, 1.0)));
    float d_5 = mix(_e52, _e58, u_24.x);
    return mix(mix(a_14, b_8, u_24.y), mix(c_20, d_5, u_24.y), u_24.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_3 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_3));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_3));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_3));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_3));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_4 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_4));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_4));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_4));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_5 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_5));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_5));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_5));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_5));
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
    float c_21 = cos(_e0);
    float s_24 = sin(_e0);
    return vec4(c_21, s_24, -(s_24), c_21);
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
    vec2 nrm_3 = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_25 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_25, seed_1, tq_1);
    float off_1 = (dot(ap, nrm_3) - _e23);
    float along = (dot(ap, dir_1) - (u_25 * len_1));
    float d_6 = length(vec2(off_1, along));
    float w_9 = (wid * (1.0 - (0.75 * u_25)));
    float core = exp(-(pow((d_6 / w_9), 2.0)));
    float g_25 = (1.0 / (1.0 + pow((d_6 / (w_9 * 3.0)), 2.0)));
    return vec3(core, (g_25 * g_25), u_25);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_26 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_7 = length((p_14 - (a_2 + (ab_1 * u_26))));
    float ww = (w * (1.0 - (0.65 * u_26)));
    return vec2(exp(-(pow((d_7 / ww), 2.0))), (1.0 / (1.0 + pow((d_7 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_15 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_8 = ((r * cos(a_15)) - (R * 0.5));
    return (exp(-(pow((d_8 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 f_7 = (fract(q_9) - vec3(0.5));
    float _e11 = fh31_((floor(q_9) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_7, f_7)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_6 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_6));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_6));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_6));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_6));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_22 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_22, _e14, (sky_env * 0.94));
    }
    return c_22;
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
    float c_23 = cos(ang_1);
    float s_25 = sin(ang_1);
    return (((v_3 * c_23) + (cross(a_3, v_3) * s_25)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_23)));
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
    vec3 ro_9 = -(c_9);
    vec3 ro_s = (((ro_9 - (u_4 * dot(u_4, ro_9))) * sk) + ((u_4 * dot(u_4, ro_9)) / vec3(k)));
    vec3 rd_s = (((rd - (u_4 * dot(u_4, rd))) * sk) + ((u_4 * dot(u_4, rd)) / vec3(k)));
    vec3 _e30 = rot_axis(ro_s, ax, -(ang_2));
    vec3 ro_l = (_e30 / vec3(hs));
    vec3 _e34 = rot_axis(rd_s, ax, -(ang_2));
    vec3 rd_l = (_e34 / vec3(hs));
    vec3 inv = (vec3(1.0) / mix(rd_l, vec3(1e-6), lessThan(abs(rd_l), vec3(1e-6))));
    vec3 ta_2 = ((vec3(-1.0) - ro_l) * inv);
    vec3 tb_1 = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta_2, tb_1);
    vec3 thi = max(ta_2, tb_1);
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
    float s_26 = (min(ft, BH_END) - _e24);
    if ((s_26 <= 0.0)) {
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
    float ub = (s_26 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_27 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_27);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_27) * u_27));
    float lift = smoothstep(0.0, 0.45, u_27);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy_1 = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy_1, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy_1 - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_27));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_26);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_27, lag_2);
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
    pc.tide = vec4(_e32, l0_2, u_27, lag_2);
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
    float b_9 = length((H_2 - (rd_1 * tc_1)));
    float t0_2 = max((tc_1 - infl), 0.0);
    if ((b_9 < infl)) {
        local_9 = ((tc_1 + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_2);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_2) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_2;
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
                float r_8 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_8);
                if ((r_8 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_8 > 12.5)) {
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
                float dt_1 = clamp(((r_8 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_1 = (r_8 * r_8);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_1 * r2_1) * r_8))) * dt_1)));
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
                    vec3 x_12 = mix(prev, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_12);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_12, e1_), dot(x_12, e2_));
                        float rot = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_10 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_10 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_12));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_26 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_26) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_26 * g_26) * g_26), 4.0)) * 1.6));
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
        float w_10 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_10));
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
            vec2 uvb = mix(uv2_, _e311.xy, w_10);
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
                local_17 = (w_10 < 0.01);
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
        L.w = w_10;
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
    vec3 f_8 = (p_15 - i_29);
    vec3 u_28 = (((f_8 * f_8) * f_8) * ((f_8 * ((f_8 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_29);
    float n000_ = dot(_e15, f_8);
    vec3 _e22 = grad3_((i_29 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_8 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_29 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_8 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_29 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_8 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_29 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_8 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_29 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_8 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_29 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_8 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_29 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_8 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_28.x), mix(n010_, n110_, u_28.x), u_28.y);
    float x1_ = mix(mix(n001_, n101_, u_28.x), mix(n011_, n111_, u_28.x), u_28.y);
    return ((mix(x0_, x1_, u_28.z) * 0.75) + 0.5);
}

float gfbm3_(vec3 p_16, int octaves) {
    vec3 q_2 = vec3(0.0);
    float a_4 = 0.5;
    float s = 0.0;
    float w_2 = 0.0;
    int o = 0;
    mat3x3 m_4 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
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
            q_2 = (((m_4 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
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
    vec2 f_9 = (p_17 - i_30);
    vec2 u_29 = (((f_9 * f_9) * f_9) * ((f_9 * ((f_9 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_30);
    float a_16 = dot(_e15, f_9);
    vec2 _e21 = grad2_((i_30 + vec2(1.0, 0.0)));
    float b_10 = dot(_e21, (f_9 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_30 + vec2(0.0, 1.0)));
    float c_24 = dot(_e31, (f_9 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_30 + vec2(1.0, 1.0)));
    float d_9 = dot(_e41, (f_9 - vec2(1.0, 1.0)));
    return ((mix(mix(a_16, b_10, u_29.x), mix(c_24, d_9, u_29.x), u_29.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_5 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_5 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_1 = (((m_5 * q1_1) * 2.01) + vec2(5.3, 2.8));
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
    uint s_27 = uint(seed_11);
    float _e5 = mh(i_31, s_27, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_31, s_27, 6u);
        uint c_25 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_25, s_27, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_25, s_27, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_31, s_27, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_31, s_27, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_25, s_27, 3u);
        float _e54 = mh(i_31, s_27, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_31, s_27, 1u);
    float a_17 = (_e60 * TAU);
    float _e65 = mh(i_31, s_27, 2u);
    float r_9 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_31, s_27, 3u);
    return vec3((cos(a_17) * r_9), (sin(a_17) * r_9), (2.5 + (9.5 * _e75)));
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
    float den = (l2_1 - (rab * rab));
    s_1 = clamp(((den > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_12 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_12) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_12) - (a_5 + (ab_2 * _e37)))), t_12, _e42);
}

float ts_sq(float x_6) {
    return (x_6 * x_6);
}

TsG ts_geo() {
    TsG g = TsG(vec2(0.0), vec2(0.0), 0.0, 0.0, 0.0);
    float _e1 = wing_a();
    g.m = vec2(cos(_e1), sin(_e1));
    float _e9 = g.m.y;
    float _e13 = g.m.x;
    g.n = vec2(-(_e9), _e13);
    float _e19 = _group_0_binding_4_fs.mod_params[3].x;
    float _e24 = _group_0_binding_4_fs.mod_params[3].z;
    vec2 _e26 = anchor_xz();
    vec2 me = (vec2(_e19, _e24) - _e26);
    g.dp = length(me);
    float _e32 = g.dp;
    g.send = min((_e32 + 160.0), 720.0);
    float _e38 = seed_v();
    g.sd = (fract((_e38 * 0.6180339)) * 40.0);
    TsG _e44 = g;
    return _e44;
}

float ts_tau(float s_2) {
    float sp = max(s_2, 0.0);
    return ((s_2 / TS_V0_) + ((TS_C * sp) * sp));
}

float ts_vel(float s_3) {
    return (1.0 / (0.01 + (2.14e-5 * max(s_3, 0.0))));
}

float ts_front(float t_1) {
    float tt = (t_1 - TS_T);
    if ((tt < 0.0)) {
        return (tt * TS_V0_);
    }
    return ((-(0.01) + sqrt(((0.01 * 0.01) + (4.28e-5 * tt)))) / 2.14e-5);
}

float ts_lag(float s_4, float u_6, float sd) {
    float c_26 = ((3e-7 * u_6) * u_6);
    return (c_26 + ((((0.34 * sin((((u_6 * 0.0043) + sd) + (s_4 * 0.0011)))) + (0.13 * sin((((u_6 * 0.0127) + (sd * 1.7)) - (s_4 * 0.0023))))) + (0.05 * sin((((u_6 * 0.0331) + (sd * 0.6)) + (s_4 * 0.0041))))) * smoothstep(-650.0, -150.0, s_4)));
}

float ts_arr(float s_5, float u_7, float sd_1) {
    float _e4 = ts_tau(s_5);
    float _e6 = ts_lag(s_5, u_7, sd_1);
    return ((TS_T + _e4) + _e6);
}

float ts_rise(float s_6, float u_8, float sd_2) {
    if ((s_6 > -380.0)) {
        return 1.0;
    }
    return smoothstep(-950.0, -600.0, ((s_6 + (20.0 * sin(((u_8 * 0.0031) + (sd_2 * 2.1))))) + (12.0 * sin(((u_8 * 0.0083) + (sd_2 * 0.7))))));
}

float ts_env(float s_7, float u_9, TsG g_1) {
    float _e4 = ts_rise(s_7, u_9, g_1.sd);
    float up = (0.22 + (0.78 * _e4));
    float dec = (1.0 - (0.345 * smoothstep(-640.0, -40.0, s_7)));
    float run = (1.0 - (0.13 * smoothstep(0.0, g_1.send, s_7)));
    float end = (1.0 - smoothstep((g_1.send - 80.0), (g_1.send + 30.0), s_7));
    float lat = (1.0 - smoothstep(1900.0, 3300.0, abs(u_9)));
    float lump_1 = (((1.0 + (0.028 * sin((((u_9 * 0.0063) + (g_1.sd * 1.7)) + (s_7 * 0.0016))))) + (0.024 * sin((((u_9 * 0.0171) + (g_1.sd * 0.9)) - (s_7 * 0.0031))))) + (0.016 * sin((((u_9 * 0.0419) + (g_1.sd * 2.3)) + (s_7 * 0.0047)))));
    return (((((up * dec) * run) * end) * lat) * lump_1);
}

float ts_break(float s_8, float u_10, float sd_3) {
    return smoothstep(-0.25, 0.7, ((sin((((u_10 * 0.0094) + sd_3) + (s_8 * 0.0037))) + (0.6 * sin((((u_10 * 0.0231) - (s_8 * 0.0083)) + (sd_3 * 3.1))))) + (0.3 * sin((((u_10 * 0.0577) + (s_8 * 0.011)) + (sd_3 * 1.3))))));
}

float ts_t0_(float s_9, TsG g_2) {
    float _e4 = ts_tau(g_2.dp);
    float _e8 = ts_vel(g_2.dp);
    return ((((TS_T + _e4) + (TS_FACE / _e8)) + TS_HOLD) + (0.0016 * (s_9 - g_2.dp)));
}

float ts_x(float t_2, float s_10, TsG g_3) {
    float _e3 = ts_t0_(s_10, g_3);
    return clamp(((t_2 - _e3) / TS_DRAIN), 0.0, 1.0);
}

float ts_prof(float tau_1, float s_11) {
    if ((tau_1 <= 0.0)) {
        return 0.0;
    }
    float _e6 = ts_vel(s_11);
    float tr_4 = (TS_FACE / _e6);
    float rr = clamp((tau_1 / tr_4), 0.0, 1.0);
    return (pow(rr, 1.7) * (1.0 - (TS_LOW * smoothstep(tr_4, (tr_4 * 3.0), tau_1))));
}

float ts_fall(float lv, float x_7) {
    if ((x_7 <= 0.0)) {
        return lv;
    }
    float e_1 = smoothstep(0.0, 0.42, x_7);
    return mix(lv, (12.0 - ((118.0 * x_7) * x_7)), e_1);
}

float ts_toe_e(float s_12, float u_11, TsG g_4) {
    bool local_18 = false;
    bool local_19 = false;
    if (!((s_12 < -320.0))) {
        local_18 = (s_12 > 700.0);
    } else {
        local_18 = true;
    }
    bool _e11 = local_18;
    if (!(_e11)) {
        local_19 = (abs(u_11) > 345.0);
    } else {
        local_19 = true;
    }
    bool _e19 = local_19;
    if (_e19) {
        return 0.0;
    }
    return (((smoothstep(-320.0, -230.0, s_12) * (1.0 - smoothstep(610.0, 700.0, s_12))) * (1.0 - smoothstep(270.0, 345.0, abs(u_11)))) * smoothstep(45.0, 150.0, length(vec2((s_12 - g_4.dp), u_11))));
}

float ts_toe(float s_13, float u_12, float gy, TsG g_5) {
    float _e9 = ts_toe_e(s_13, u_12, g_5);
    return (clamp((gy * 0.012), -0.55, 0.42) * _e9);
}

bool ts_have() {
    uint _e0 = md_len();
    return (_e0 > 3200u);
}

float ts_gcell(int i_8, int j) {
    bool local_20 = false;
    bool local_21 = false;
    bool local_22 = false;
    if (!((i_8 < 0))) {
        local_20 = (j < 0);
    } else {
        local_20 = true;
    }
    bool _e10 = local_20;
    if (!(_e10)) {
        local_21 = (i_8 >= 64);
    } else {
        local_21 = true;
    }
    bool _e17 = local_21;
    if (!(_e17)) {
        local_22 = (j >= 44);
    } else {
        local_22 = true;
    }
    bool _e24 = local_22;
    if (_e24) {
        return 0.0;
    }
    uint _e33 = md_at(((TSM + (uint(j) * TSM_S)) + uint(i_8)));
    uint w_11 = (_e33 >> 16u);
    return ((w_11 == 0u) ? 0.0 : (float(w_11) - 2048.0));
}

float ts_ground(float s_14, float u_13) {
    bool _e2 = ts_have();
    if (!(_e2)) {
        return 0.0;
    }
    float x_13 = (((s_14 + 320.0) / 16.0) - 0.5);
    float y_3 = (((u_13 + 352.0) / 16.0) - 0.5);
    int i_32 = int(floor(x_13));
    int j_6 = int(floor(y_3));
    vec2 f_10 = vec2((x_13 - floor(x_13)), (y_3 - floor(y_3)));
    float _e26 = ts_gcell(i_32, j_6);
    float _e29 = ts_gcell((i_32 + 1), j_6);
    float _e34 = ts_gcell(i_32, (j_6 + 1));
    float _e39 = ts_gcell((i_32 + 1), (j_6 + 1));
    return mix(mix(_e26, _e29, f_10.x), mix(_e34, _e39, f_10.x), f_10.y);
}

float ts_f(vec3 pa, float t_3, TsG g_6) {
    float tau_2 = 0.0;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    float lv_1 = 0.0;
    bool local_26 = false;
    float s_28 = dot(pa.xz, g_6.m);
    float u_30 = dot(pa.xz, g_6.n);
    float _e9 = ts_env(s_28, u_30, g_6);
    if ((_e9 < 0.03)) {
        return 10000.0;
    }
    float a_18 = (TS_A * _e9);
    float yb = clamp(((pa.y + TS_SEA) / a_18), 0.0, 1.0);
    float y2_ = (yb * yb);
    float inb = smoothstep(-560.0, -160.0, s_28);
    float _e27 = ts_break(s_28, u_30, g_6.sd);
    float lean = ((((0.1 + ((0.34 * _e27) * inb)) * y2_) * y2_) * yb);
    float _e37 = ts_arr(s_28, u_30, g_6.sd);
    tau_2 = ((t_3 - _e37) + lean);
    float _e41 = tau_2;
    if ((_e41 > -0.7)) {
        float _e46 = tau_2;
        local_23 = (_e46 < 2.4);
    } else {
        local_23 = false;
    }
    bool _e50 = local_23;
    if (_e50) {
        local_24 = (pa.y < 170.0);
    } else {
        local_24 = false;
    }
    bool _e57 = local_24;
    if (_e57) {
        float _e58 = ts_toe_e(s_28, u_30, g_6);
        if ((_e58 > 0.0)) {
            float _e61 = ts_ground(s_28, u_30);
            float k_8 = (1.0 - smoothstep((_e61 + 6.0), (_e61 + 75.0), pa.y));
            float _e70 = tau_2;
            tau_2 = (_e70 - ((clamp((_e61 * 0.012), -0.55, 0.42) * _e58) * k_8));
        }
    }
    float _e79 = tau_2;
    float _e80 = ts_prof(_e79, s_28);
    float _e81 = ts_x(t_3, s_28, g_6);
    if (!((_e80 <= 0.0))) {
        local_25 = (_e81 >= 1.0);
    } else {
        local_25 = true;
    }
    bool _e90 = local_25;
    if (_e90) {
        return 10000.0;
    }
    float _e102 = fvnoise(vec2(((u_30 * 0.052) + g_6.sd), ((t_3 * 0.9) + (s_28 * 0.01))));
    float tear = (((_e102 - 0.5) * (5.0 + (11.0 * inb))) * smoothstep(0.8, 1.0, yb));
    float _e118 = ts_fall((((a_18 * _e80) - TS_SEA) + tear), _e81);
    lv_1 = _e118;
    if ((_e81 > 0.03)) {
        local_26 = (_e81 < 0.97);
    } else {
        local_26 = false;
    }
    bool _e127 = local_26;
    if (_e127) {
        vec3 _e139 = ts_cam;
        float k_9 = ((smoothstep(0.03, 0.2, _e81) * (1.0 - smoothstep(0.7, 0.95, _e81))) * smoothstep(10.0, 55.0, length((pa.xz - _e139.xz))));
        if ((k_9 > 0.0)) {
            float r_10 = (s_28 + (t_3 * 30.0));
            float _e152 = lv_1;
            lv_1 = (_e152 + (k_9 * (((0.85 * sin(((r_10 * 0.17) + (u_30 * 0.06)))) * sin((((u_30 * 0.11) - (r_10 * 0.04)) + 1.3))) + ((0.45 * sin((((r_10 * 0.37) - (u_30 * 0.21)) + 2.1))) * sin(((u_30 * 0.29) + (r_10 * 0.13)))))));
        }
    }
    float _e191 = lv_1;
    return (pa.y - _e191);
}

TsHit ts_march(vec3 ro, vec3 rd_3, float t0_, float t1_, float time_1, TsG g_7, float j_1) {
    TsHit h = TsHit(0.0, false);
    float tin = 0.0;
    float t_4 = 0.0;
    float tp = 0.0;
    int i_9 = 0;
    float a_6 = 0.0;
    float b_4 = 0.0;
    int k_3 = 0;
    h.hit = false;
    h.t = t1_;
    float s0_1 = dot(ro.xz, g_7.m);
    float rs_3 = dot(rd_3.xz, g_7.m);
    float _e17 = ts_front(time_1);
    float sf = (_e17 + 240.0);
    tin = t0_;
    if ((s0_1 > sf)) {
        if ((rs_3 >= -0.0001)) {
            TsHit _e24 = h;
            return _e24;
        }
        float _e25 = tin;
        tin = max(_e25, ((s0_1 - sf) / -(rs_3)));
    }
    if ((ro.y > 400.4)) {
        if ((rd_3.y >= -0.0001)) {
            TsHit _e36 = h;
            return _e36;
        }
        float _e37 = tin;
        tin = max(_e37, ((ro.y - 400.4) / -(rd_3.y)));
    }
    float _e44 = tin;
    t_4 = (_e44 + (j_1 * 2.0));
    float _e49 = tin;
    tp = _e49;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e114 = i_9;
            i_9 = (_e114 + 1);
        }
        loop_init_2 = false;
        int _e53 = i_9;
        if ((_e53 < 90)) {
        } else {
            break;
        }
        {
            float _e56 = t_4;
            if ((_e56 > t1_)) {
                break;
            }
            float _e58 = t_4;
            float _e61 = ts_f((ro + (rd_3 * _e58)), time_1, g_7);
            if ((_e61 < 0.0)) {
                float _e64 = tp;
                a_6 = _e64;
                float _e66 = t_4;
                b_4 = _e66;
                k_3 = 0;
                bool loop_init_3 = true;
                while(true) {
                    if (!loop_init_3) {
                        int _e83 = k_3;
                        k_3 = (_e83 + 1);
                    }
                    loop_init_3 = false;
                    int _e70 = k_3;
                    if ((_e70 < 7)) {
                    } else {
                        break;
                    }
                    {
                        float _e73 = a_6;
                        float _e74 = b_4;
                        float mid = (0.5 * (_e73 + _e74));
                        float _e80 = ts_f((ro + (rd_3 * mid)), time_1, g_7);
                        if ((_e80 < 0.0)) {
                            b_4 = mid;
                        } else {
                            a_6 = mid;
                        }
                    }
                }
                float _e87 = b_4;
                h.t = _e87;
                h.hit = true;
                TsHit _e90 = h;
                return _e90;
            }
            float _e91 = t_4;
            tp = _e91;
            float _e92 = t_4;
            bool far_back = (dot((ro + (rd_3 * _e92)).xz, g_7.m) < (sf - 480.0));
            float _e101 = t_4;
            float _e106 = t_4;
            t_4 = (_e101 + clamp((_e61 * (far_back ? 0.7 : 0.14)), (0.7 + (_e106 * 0.0012)), 60.0));
        }
    }
    TsHit _e117 = h;
    return _e117;
}

vec3 ts_normal(vec3 p_19, float t_5, TsG g_8) {
    vec2 k_10 = vec2(1.0, -1.0);
    float _e11 = ts_f((p_19 + (k_10.xyy * 1.5)), t_5, g_8);
    float _e17 = ts_f((p_19 + (k_10.yyx * 1.5)), t_5, g_8);
    float _e24 = ts_f((p_19 + (k_10.yxy * 1.5)), t_5, g_8);
    float _e31 = ts_f((p_19 + (k_10.xxx * 1.5)), t_5, g_8);
    return normalize((((((k_10.xyy * _e11) + (k_10.yyx * _e17)) + (k_10.yxy * _e24)) + (k_10.xxx * _e31)) + vec3(1e-5)));
}

float ts_vn3_(vec3 p_20) {
    vec3 i_33 = floor(p_20);
    vec3 f_11 = fract(p_20);
    vec3 u_31 = ((f_11 * f_11) * (vec3(3.0) - (2.0 * f_11)));
    float _e10 = fh31_(i_33);
    float _e16 = fh31_((i_33 + vec3(1.0, 0.0, 0.0)));
    float a_19 = mix(_e10, _e16, u_31.x);
    float _e24 = fh31_((i_33 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_33 + vec3(1.0, 1.0, 0.0)));
    float b_11 = mix(_e24, _e30, u_31.x);
    float _e38 = fh31_((i_33 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_33 + vec3(1.0, 0.0, 1.0)));
    float c_27 = mix(_e38, _e44, u_31.x);
    float _e52 = fh31_((i_33 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_33 + vec3(1.0, 1.0, 1.0)));
    float d_10 = mix(_e52, _e58, u_31.x);
    return mix(mix(a_19, b_11, u_31.y), mix(c_27, d_10, u_31.y), u_31.z);
}

float ts_fbm3_(vec3 p_21, int oct) {
    float a_7 = 0.5;
    vec3 q_3 = vec3(0.0);
    float s_15 = 0.0;
    float n_2 = 0.0;
    int i_10 = 0;
    q_3 = p_21;
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e53 = i_10;
            i_10 = (_e53 + 1);
        }
        loop_init_4 = false;
        int _e11 = i_10;
        if ((_e11 < oct)) {
        } else {
            break;
        }
        {
            float _e13 = s_15;
            float _e14 = a_7;
            vec3 _e15 = q_3;
            float _e16 = ts_vn3_(_e15);
            s_15 = (_e13 + (_e14 * _e16));
            float _e19 = n_2;
            float _e20 = a_7;
            n_2 = (_e19 + _e20);
            float _e22 = a_7;
            a_7 = (_e22 * 0.5);
            float _e26 = q_3.x;
            float _e30 = q_3.z;
            float _e35 = q_3.y;
            float _e37 = q_3.x;
            float _e41 = q_3.z;
            q_3 = ((vec3(((_e26 * 0.8) - (_e30 * 0.6)), _e35, ((_e37 * 0.6) + (_e41 * 0.8))) * 2.07) + vec3(5.1, 1.3, 7.7));
        }
    }
    float _e56 = s_15;
    float _e57 = n_2;
    return (_e56 / _e57);
}

float ts_surf_h(float s_16, float u_14, float ta, float t_6, TsG g_9) {
    bool local_27 = false;
    float _e5 = ts_env(s_16, u_14, g_9);
    if ((_e5 < 0.03)) {
        return -10000.0;
    }
    float _e10 = ts_arr(s_16, u_14, g_9.sd);
    float tau_3 = (ta - _e10);
    float _e12 = ts_prof(tau_3, s_16);
    float _e13 = ts_x(t_6, s_16, g_9);
    if (!((_e12 <= 0.0))) {
        local_27 = (_e13 >= 1.0);
    } else {
        local_27 = true;
    }
    bool _e22 = local_27;
    if (_e22) {
        return -10000.0;
    }
    float _e29 = ts_fall((((TS_A * _e5) * _e12) - TS_SEA), _e13);
    return _e29;
}

float ts_surf_y(float s_17, float u_15, float t_7, TsG g_10) {
    float hold = 0.0;
    float _e6 = ts_toe_e(s_17, u_15, g_10);
    if ((_e6 > 0.0)) {
        float _e9 = ts_ground(s_17, u_15);
        float _e10 = ts_toe(s_17, u_15, _e9, g_10);
        hold = _e10;
    }
    float _e11 = hold;
    float _e14 = ts_surf_h(s_17, u_15, (t_7 + -(_e11)), t_7, g_10);
    return _e14;
}

uint ts_ud(uint i_11) {
    uint _e1 = md_len();
    if ((i_11 >= _e1)) {
        return 0u;
    }
    uint _e4 = md_at(i_11);
    return _e4;
}

vec3 ts_565_(uint c_11) {
    vec3 _e21 = srgb_to_linear(vec3((float(((c_11 >> 11u) & 31u)) / 31.0), (float(((c_11 >> 5u) & 63u)) / 63.0), (float((c_11 & 31u)) / 31.0)));
    return _e21;
}

float ts_lod(float t_8) {
    float _e4 = _group_0_binding_4_fs.view_params.w;
    float _e13 = _group_0_binding_4_fs.resolution.w;
    float px_4 = ((2.0 * tan((0.5 * _e4))) * _e13);
    return log2(max(((t_8 * px_4) * 16.0), 0.0001));
}

vec2 ts_face_st(uint m_1, vec2 uv_3) {
    vec3 q_11 = (vec3((uvec3(m_1, (m_1 >> 2u), (m_1 >> 4u)) & uvec3(3u))) - vec3(1.0));
    vec3 r_11 = (vec3((uvec3((m_1 >> 6u), (m_1 >> 8u), (m_1 >> 10u)) & uvec3(3u))) - vec3(1.0));
    return fract(((vec2(((q_11.x + (uv_3.x * q_11.z)) + (uv_3.y * r_11.y)), ((q_11.y + (uv_3.x * r_11.x)) + (uv_3.y * r_11.z))) * 0.99999) + vec2(5e-6)));
}

vec3 ts_tint(uint c_12) {
    if ((c_12 == 65535u)) {
        return vec3(1.0);
    }
    return vec3((float(((c_12 >> 11u) & 31u)) / 31.0), (float(((c_12 >> 5u) & 63u)) / 63.0), (float((c_12 & 31u)) / 31.0));
}

vec3 ts_face(uint bk, uint face, vec2 uv_4, float lod) {
    bool local_28 = false;
    vec3 rgb = vec3(0.0);
    bool local_29 = false;
    uint o_2 = (TSB + (bk * TSBW));
    uint _e8 = ts_ud(o_2);
    uint _e11 = ts_ud((o_2 + 1u));
    vec3 _e24 = ts_565_(((face == 0u) ? (_e8 & 65535u) : ((face == 1u) ? (_e11 & 65535u) : (_e8 >> 16u))));
    uint _e30 = ts_ud(((o_2 + 2u) + (3u * face)));
    if (!(((_e30 & 1u) == 0u))) {
        local_28 = (lod > 3.5);
    } else {
        local_28 = true;
    }
    bool _e41 = local_28;
    if (_e41) {
        return _e24;
    }
    uint _e47 = ts_ud(((o_2 + 4u) + (3u * face)));
    vec2 _e48 = ts_face_st(_e47, uv_4);
    float lv_2 = clamp(lod, 0.0, float((uint(1) - 1u)));
    vec4 c0_ = orbBlockLod(vec3(_e48, int(((_e30 >> 2u) & 8191u))), lv_2);
    vec3 _e67 = ts_tint((_e30 >> 16u));
    vec3 _e69 = srgb_to_linear((c0_.xyz * _e67));
    rgb = _e69;
    if (((_e30 & 2u) != 0u)) {
        local_29 = (c0_.w < 0.5);
    } else {
        local_29 = false;
    }
    bool _e81 = local_29;
    if (_e81) {
        rgb = (_e24 * 0.3);
    }
    uint _e89 = ts_ud(((o_2 + 3u) + (3u * face)));
    if (((_e89 & 1u) != 0u)) {
        vec4 c1_ = orbBlockLod(vec3(_e48, int(((_e89 >> 2u) & 8191u))), lv_2);
        vec3 _e102 = rgb;
        vec3 _e106 = ts_tint((_e89 >> 16u));
        vec3 _e108 = srgb_to_linear((c1_.xyz * _e106));
        rgb = mix(_e102, _e108, c1_.w);
    }
    vec3 _e111 = rgb;
    return _e111;
}

vec2 ts_map(float s_18, float u_16) {
    bool local_30 = false;
    bool local_31 = false;
    bool local_32 = false;
    bool _e2 = ts_have();
    if (!(_e2)) {
        return vec2(0.5, 0.12);
    }
    int i_34 = int(floor(((s_18 + 320.0) / 16.0)));
    int j_7 = int(floor(((u_16 + 352.0) / 16.0)));
    if (!((i_34 < 0))) {
        local_30 = (j_7 < 0);
    } else {
        local_30 = true;
    }
    bool _e27 = local_30;
    if (!(_e27)) {
        local_31 = (i_34 >= 64);
    } else {
        local_31 = true;
    }
    bool _e34 = local_31;
    if (!(_e34)) {
        local_32 = (j_7 >= 44);
    } else {
        local_32 = true;
    }
    bool _e41 = local_32;
    if (_e41) {
        return vec2(0.25, 0.0);
    }
    uint _e52 = ts_ud(((TSM + (uint(j_7) * TSM_S)) + uint(i_34)));
    return (vec2(float((_e52 & 255u)), float(((_e52 >> 8u) & 255u))) / vec2(255.0));
}

uint ts_kind(float r_4, float r2_, float tr, float bd) {
    float x_8 = 0.0;
    float wl = ((3.0 * tr) + 0.25);
    float wp = ((2.6 * bd) + 0.12);
    float ws = ((2.2 * bd) + 0.05);
    float wo = (1.4 * bd);
    float wf = ((3.5 * tr) + 0.1);
    x_8 = (r_4 * (((((wl + wp) + ws) + wo) + wf) + 1.7));
    float _e30 = x_8;
    if ((_e30 < wl)) {
        return (uint((r2_ * 4.0)) % 4u);
    }
    float _e37 = x_8;
    x_8 = (_e37 - wl);
    float _e39 = x_8;
    if ((_e39 < wp)) {
        return ((r2_ > 0.85) ? 22u : ((r2_ > 0.4) ? 5u : 4u));
    }
    float _e50 = x_8;
    x_8 = (_e50 - wp);
    float _e52 = x_8;
    if ((_e52 < ws)) {
        return ((r2_ > 0.65) ? ((r2_ > 0.9) ? 18u : 8u) : ((r2_ > 0.35) ? 7u : 6u));
    }
    float _e67 = x_8;
    x_8 = (_e67 - ws);
    float _e69 = x_8;
    if ((_e69 < wo)) {
        return (9u + (uint((r2_ * 6.0)) % 6u));
    }
    float _e78 = x_8;
    x_8 = (_e78 - wo);
    float _e80 = x_8;
    if ((_e80 < wf)) {
        return (12u + (uint((r2_ * 2.0)) % 2u));
    }
    return ((r2_ > 0.55) ? ((r2_ > 0.8) ? 17u : 16u) : ((r2_ > 0.3) ? 15u : 14u));
}

mat3x3 ts_rodrigues(vec3 ax_2, float a_8) {
    float c_28 = cos(a_8);
    float s_29 = sin(a_8);
    float k_11 = (1.0 - c_28);
    return mat3x3(vec3((c_28 + ((ax_2.x * ax_2.x) * k_11)), (((ax_2.y * ax_2.x) * k_11) + (ax_2.z * s_29)), (((ax_2.z * ax_2.x) * k_11) - (ax_2.y * s_29))), vec3((((ax_2.x * ax_2.y) * k_11) - (ax_2.z * s_29)), (c_28 + ((ax_2.y * ax_2.y) * k_11)), (((ax_2.z * ax_2.y) * k_11) + (ax_2.x * s_29))), vec3((((ax_2.x * ax_2.z) * k_11) + (ax_2.y * s_29)), (((ax_2.y * ax_2.z) * k_11) - (ax_2.x * s_29)), (c_28 + ((ax_2.z * ax_2.z) * k_11))));
}

vec3 ts_skyr(vec3 r_5, TsLight li) {
    vec3 hor = mix(li.fogl, li.skyl, smoothstep(0.0, 0.5, r_5.y));
    return mix((vec3(0.012, 0.03, 0.03) * (0.3 + li.day)), hor, smoothstep(-0.12, 0.04, r_5.y));
}

TsPieceHit ts_piece_hit(vec3 ro_1, vec3 rd_4, vec3 c_13, vec3 h_1, mat3x3 m_2, uint kind_1, TsLight li_1, float wet) {
    TsPieceHit out_ = TsPieceHit(0.0, vec3(0.0), false, vec3(0.0), vec3(0.0));
    bool local_33 = false;
    bool local_34 = false;
    vec3 nl_1 = vec3(0.0);
    vec2 uv_5 = vec2(0.0);
    uint face_1 = 2u;
    vec3 rgb_1 = vec3(0.0);
    out_.hit = false;
    mat3x3 mt = transpose(m_2);
    vec3 o_3 = (mt * (ro_1 - c_13));
    vec3 d_11 = (mt * rd_4);
    vec3 inv_1 = (vec3(1.0) / (d_11 + vec3(((d_11.x < 0.0) ? -1e-6 : 1e-6), ((d_11.y < 0.0) ? -1e-6 : 1e-6), ((d_11.z < 0.0) ? -1e-6 : 1e-6))));
    vec3 t1_3 = ((-(h_1) - o_3) * inv_1);
    vec3 t2_ = ((h_1 - o_3) * inv_1);
    vec3 tn_1 = min(t1_3, t2_);
    vec3 tf_1 = max(t1_3, t2_);
    float tnear = max(max(tn_1.x, tn_1.y), tn_1.z);
    float tfar = min(min(tf_1.x, tf_1.y), tf_1.z);
    if (!((tnear >= tfar))) {
        local_33 = (tfar <= 0.0);
    } else {
        local_33 = true;
    }
    bool _e62 = local_33;
    if (!(_e62)) {
        local_34 = (tnear <= 0.0);
    } else {
        local_34 = true;
    }
    bool _e69 = local_34;
    if (_e69) {
        TsPieceHit _e70 = out_;
        return _e70;
    }
    vec3 p_31 = (o_3 + (d_11 * tnear));
    if ((kind_1 < 4u)) {
        if ((tnear == tn_1.z)) {
            nl_1.z = -(sign(d_11.z));
            uv_5 = fract((p_31.xy + h_1.xy));
            float _e96 = nl_1.z;
            face_1 = ((_e96 > 0.0) ? 0u : 1u);
        } else {
            if ((tnear == tn_1.x)) {
                nl_1.x = -(sign(d_11.x));
                uv_5 = fract(vec2((p_31.y + h_1.y), (1.0 - (p_31.z + h_1.z))));
            } else {
                nl_1.y = -(sign(d_11.y));
                uv_5 = fract(vec2((p_31.x + h_1.x), (1.0 - (p_31.z + h_1.z))));
            }
        }
    } else {
        if ((tnear == tn_1.y)) {
            nl_1.y = -(sign(d_11.y));
            uv_5 = fract((p_31.xz + h_1.xz));
            float _e143 = nl_1.y;
            face_1 = ((_e143 > 0.0) ? 0u : 1u);
        } else {
            if ((tnear == tn_1.x)) {
                nl_1.x = -(sign(d_11.x));
                uv_5 = fract(vec2((p_31.z + h_1.z), (1.0 - (p_31.y + h_1.y))));
            } else {
                nl_1.z = -(sign(d_11.z));
                uv_5 = fract(vec2((p_31.x + h_1.x), (1.0 - (p_31.y + h_1.y))));
            }
        }
    }
    vec3 _e177 = nl_1;
    vec3 nw = (m_2 * _e177);
    uint _e179 = face_1;
    vec2 _e180 = uv_5;
    float _e181 = ts_lod(tnear);
    vec3 _e182 = ts_face(kind_1, _e179, _e180, _e181);
    float dif = clamp(dot(nw, li_1.L), 0.0, 1.0);
    float _e198 = ts_vn3_(((p_31 + vec3((float(kind_1) * 3.1), 0.0, 0.0)) * vec3(0.9, 0.9, 0.45)));
    float mud = smoothstep(0.32, 0.62, _e198);
    vec3 wetc = mix(_e182, ((pow(_e182, vec3(1.35)) * vec3(0.62, 0.56, 0.47)) * 0.9), wet);
    vec3 albw = mix(wetc, vec3(0.085, 0.062, 0.042), ((wet * 0.62) * mud));
    float _e223 = luminance(li_1.amb);
    vec3 ambw = mix(li_1.amb, vec3(_e223), 0.7);
    rgb_1 = (albw * (((ambw * (1.15 + (0.5 * nw.y))) + ((li_1.sunc * dif) * 0.6)) + vec3(0.02)));
    float fr = pow((1.0 - clamp(dot(nw, -(rd_4)), 0.0, 1.0)), 4.0);
    vec3 _e250 = rgb_1;
    vec3 _e252 = ts_skyr(reflect(rd_4, nw), li_1);
    float _e254 = luminance(li_1.skyl);
    rgb_1 = (_e250 + (((mix(_e252, vec3(_e254), 0.7) * fr) * 0.14) * wet));
    out_.t = tnear;
    vec3 _e265 = rgb_1;
    out_.rgb = _e265;
    out_.hit = true;
    out_.alb = _e182;
    out_.nw = nw;
    TsPieceHit _e270 = out_;
    return _e270;
}

TsPieceHit ts_piece(vec3 ro_2, vec3 rd_5, uint hh, vec3 ctr, float time_2, float grow, float scale, float tr_1, float bd_1, TsLight li_2, float wet_1, float flat_, float longest, float rest) {
    vec3 half_ = vec3(0.5);
    bool local_35 = false;
    bool local_36 = false;
    bool local_37 = false;
    bool local_38 = false;
    bool local_39 = false;
    bool local_40 = false;
    bool local_41 = false;
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    mat3x3 m_3 = mat3x3(0.0);
    uint _e16 = pcg((hh ^ 1759714724u));
    uint _e19 = pcg((_e16 + 461845907u));
    vec4 r_12 = (vec4(uvec4((hh & 65535u), (hh >> 16u), (_e16 & 65535u), (_e16 >> 16u))) / vec4(65536.0));
    vec3 r2_2 = (vec3(uvec3((_e19 & 1023u), ((_e19 >> 10u) & 1023u), ((_e19 >> 20u) & 1023u))) / vec3(1024.0));
    uint _e50 = ts_kind(r_12.x, r2_2.x, tr_1, bd_1);
    bool log_ = (_e50 < 4u);
    if (log_) {
        half_ = vec3(0.5, 0.5, (2.5 + (3.5 * r2_2.y)));
    } else {
        if (!((_e50 == 12u))) {
            local_35 = (_e50 == 13u);
        } else {
            local_35 = true;
        }
        bool _e72 = local_35;
        if (_e72) {
            half_ = vec3((0.7 + (0.5 * r2_2.y)), (0.5 + (0.4 * r2_2.z)), (0.8 + (0.5 * r2_2.x)));
        } else {
            if (!((_e50 == 4u))) {
                local_36 = (_e50 == 5u);
            } else {
                local_36 = true;
            }
            bool _e97 = local_36;
            if (!(_e97)) {
                local_37 = (_e50 == 22u);
            } else {
                local_37 = true;
            }
            bool _e104 = local_37;
            if (_e104) {
                half_ = ((r2_2.z > 0.6) ? vec3(1.0, 1.0, 0.5) : vec3(1.5, 0.5, (1.0 + (0.5 * r2_2.y))));
            } else {
                if (!((_e50 == 6u))) {
                    local_38 = (_e50 == 7u);
                } else {
                    local_38 = true;
                }
                bool _e129 = local_38;
                if (!(_e129)) {
                    local_39 = (_e50 == 8u);
                } else {
                    local_39 = true;
                }
                bool _e136 = local_39;
                if (!(_e136)) {
                    local_40 = (_e50 == 18u);
                } else {
                    local_40 = true;
                }
                bool _e143 = local_40;
                if (_e143) {
                    half_ = ((r2_2.z > 0.45) ? vec3(1.0, 0.5, (0.5 + (0.5 * r2_2.y))) : vec3(0.5));
                } else {
                    if (!((_e50 == 14u))) {
                        local_41 = (_e50 == 15u);
                    } else {
                        local_41 = true;
                    }
                    bool _e166 = local_41;
                    if (!(_e166)) {
                        local_42 = (_e50 == 16u);
                    } else {
                        local_42 = true;
                    }
                    bool _e173 = local_42;
                    if (!(_e173)) {
                        local_43 = (_e50 == 17u);
                    } else {
                        local_43 = true;
                    }
                    bool _e180 = local_43;
                    if (!(_e180)) {
                        local_44 = (_e50 == 23u);
                    } else {
                        local_44 = true;
                    }
                    bool _e187 = local_44;
                    if (_e187) {
                        half_ = vec3((1.3 + (0.4 * r2_2.y)), 0.6, (1.3 + (0.4 * r2_2.z)));
                    }
                }
            }
        }
    }
    vec3 _e200 = half_;
    half_ = ((_e200 * grow) * scale);
    float _e205 = half_.z;
    half_.z = min(_e205, longest);
    vec3 ax_3 = normalize((vec3((r_12.y - 0.5), (r_12.z - 0.5), (r_12.w - 0.5)) + vec3(0.001, 0.002, 0.003)));
    float rate = ((0.35 + (1.2 * r2_2.x)) * (log_ ? 0.4 : 1.0));
    float slow = clamp(((time_2 - (rest - 1.0)) / 2.0), 0.0, 1.0);
    float spun = (min(time_2, (rest - 1.0)) + (2.0 * (slow - ((0.5 * slow) * slow))));
    float ang_5 = (((r2_2.z * 6.2831855) + (rate * spun)) - (roundEven((((r2_2.z * 6.2831855) + (rate * rest)) / 6.2831855)) * 6.2831855));
    mat3x3 _e269 = ts_rodrigues(ax_3, (ang_5 * (1.0 - flat_)));
    m_3 = _e269;
    if ((flat_ > 0.0)) {
        mat3x3 _e297 = ts_rodrigues(vec3(cos((r_12.x * 6.283)), 0.0, sin((r_12.x * 6.283))), ((flat_ * 0.09) * sin(((time_2 * (0.9 + (0.7 * r_12.w))) + (r_12.x * 6.283)))));
        float turn = (((r_12.w - 0.5) * 6.283) + (((time_2 - rest) * (0.03 + (0.09 * r2_2.y))) * ((r2_2.x > 0.5) ? 1.0 : -1.0)));
        mat3x3 _e323 = ts_rodrigues(vec3(0.0, 1.0, 0.0), (flat_ * turn));
        mat3x3 _e325 = m_3;
        m_3 = ((_e323 * _e297) * _e325);
    }
    vec3 _e327 = half_;
    mat3x3 _e328 = m_3;
    TsPieceHit _e329 = ts_piece_hit(ro_2, rd_5, ctr, _e327, _e328, _e50, li_2, wet_1);
    return _e329;
}

float ts_ism(float a_9, float b_5, float x_9) {
    float u_32 = clamp(((x_9 - a_9) / (b_5 - a_9)), 0.0, 1.0);
    float inside = ((b_5 - a_9) * (((u_32 * u_32) * u_32) - ((((0.5 * u_32) * u_32) * u_32) * u_32)));
    return (inside + max((x_9 - b_5), 0.0));
}

float ts_drift(float s_19, float u_17, float time_3, TsG g_11) {
    float _e5 = ts_arr(s_19, u_17, g_11.sd);
    float tau_4 = max((time_3 - _e5), 0.0);
    float _e9 = ts_vel(s_19);
    float tr_5 = (TS_FACE / _e9);
    float _e16 = ts_ism(tr_5, (tr_5 + TS_HOLD), tau_4);
    float d1_1 = ((0.8 * _e9) * (tau_4 - (0.85 * _e16)));
    float t1_4 = (tr_5 + TS_HOLD);
    float _e25 = ts_ism(t1_4, (t1_4 + TS_DRAIN), tau_4);
    float _e32 = ts_ism((t1_4 + TS_DRAIN), ((t1_4 + TS_DRAIN) + 3.0), tau_4);
    float d2_1 = (24.0 * (_e25 - _e32));
    return (d1_1 - d2_1);
}

float a_h_y(float s_20, float u_18, float time_4, TsG g_12) {
    float _e4 = ts_surf_h(s_20, u_18, time_4, time_4, g_12);
    return max(_e4, 0.0);
}

TsPieceHit ts_deb_ext(vec3 ro_3, vec3 rd_6, vec3 hp, float t_hit, float time_5, TsG g_13, TsLight li_3) {
    TsPieceHit best = TsPieceHit(0.0, vec3(0.0), false, vec3(0.0), vec3(0.0));
    int di = -1;
    int dj = 0;
    uint k_4 = 0u;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    best.hit = false;
    best.t = 1000000000.0;
    if ((t_hit > 900.0)) {
        TsPieceHit _e14 = best;
        return _e14;
    }
    float _e15 = ts_front(time_5);
    float _e18 = ts_tau(g_13.dp);
    float _e22 = ts_vel(g_13.dp);
    float t0_3 = (((TS_T + _e18) + (TS_FACE / _e22)) + TS_HOLD);
    float dt_d = max((time_5 - t0_3), 0.0);
    float _e31 = ts_front(min(time_5, t0_3));
    float fr_1 = (_e31 - (26.0 * (dt_d - (1.0 - exp(-(dt_d))))));
    float a_h = (dot(hp.xz, g_13.m) - fr_1);
    float u_h = dot(hp.xz, g_13.n);
    int ia0_ = int(floor((a_h / 7.0)));
    int iu0_ = int(floor((u_h / 7.0)));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e259 = di;
            di = (_e259 + 1);
        }
        loop_init_5 = false;
        int _e56 = di;
        if ((_e56 <= 1)) {
        } else {
            break;
        }
        {
            dj = -1;
            bool loop_init_6 = true;
            while(true) {
                if (!loop_init_6) {
                    int _e256 = dj;
                    dj = (_e256 + 1);
                }
                loop_init_6 = false;
                int _e61 = dj;
                if ((_e61 <= 1)) {
                } else {
                    break;
                }
                {
                    int _e64 = di;
                    int ia = (ia0_ + _e64);
                    int _e66 = dj;
                    int iu = (iu0_ + _e66);
                    uint _e78 = pcg(uint(((iu * 104729) + 7)));
                    uint _e80 = pcg((uint(((ia * 7919) + 100003)) ^ _e78));
                    k_4 = 0u;
                    bool loop_init_7 = true;
                    while(true) {
                        if (!loop_init_7) {
                            uint _e253 = k_4;
                            k_4 = (_e253 + 1u);
                        }
                        loop_init_7 = false;
                        uint _e83 = k_4;
                        if ((_e83 < 2u)) {
                        } else {
                            break;
                        }
                        {
                            uint _e86 = k_4;
                            uint _e90 = pcg((_e80 + (_e86 * 2135587861u)));
                            float r0_3 = (float((_e90 & 65535u)) / 65536.0);
                            float r1_ = (float((_e90 >> 16u)) / 65536.0);
                            uint _e103 = pcg((_e90 + 2654435769u));
                            float r2_3 = (float((_e103 & 65535u)) / 65536.0);
                            float r3_ = (float((_e103 >> 16u)) / 65536.0);
                            float f_12 = fract((r1_ + (time_5 * 0.2)));
                            float grow_1 = (smoothstep(0.0, 0.16, f_12) * smoothstep(1.0, 0.84, f_12));
                            float a_c = ((float(ia) + f_12) * 7.0);
                            float u_c = ((float(iu) + r2_3) * 7.0);
                            float s_c = (fr_1 + a_c);
                            float _e133 = ts_arr(s_c, u_c, g_13.sd);
                            float tau_c = (time_5 - _e133);
                            float _e135 = ts_x(time_5, s_c, g_13);
                            float _e148 = a_h_y(s_c, u_c, time_5, g_13);
                            float dens_1 = (((((0.5 * smoothstep(0.0, 0.4, tau_c)) * (1.0 - smoothstep(35.0, 130.0, (_e15 - s_c)))) * (1.0 - smoothstep(10.0, 42.0, _e148))) + 0.012) + (0.07 * smoothstep(0.02, 0.2, _e135)));
                            if (!((r0_3 > dens_1))) {
                                local_45 = (grow_1 < 0.05);
                            } else {
                                local_45 = true;
                            }
                            bool _e170 = local_45;
                            if (_e170) {
                                continue;
                            }
                            float _e171 = ts_surf_y(s_c, u_c, time_5, g_13);
                            if ((_e171 < -1000.0)) {
                                continue;
                            }
                            float _e174 = ts_t0_(s_c, g_13);
                            float flat_1 = smoothstep(-1.8, 0.7, (time_5 - _e174));
                            float y_c = (_e171 + mix((-0.8 + ((r3_ - 0.4) * 3.0)), (-0.3 - (0.4 * r3_)), flat_1));
                            vec3 ctr_1 = vec3(((g_13.m.x * s_c) + (g_13.n.x * u_c)), y_c, ((g_13.m.y * s_c) + (g_13.n.y * u_c)));
                            vec2 _e206 = ts_map(s_c, u_c);
                            uint _e208 = pcg((_e90 ^ _e103));
                            float _e232 = ts_t0_(g_13.dp, g_13);
                            TsPieceHit _e235 = ts_piece(ro_3, rd_6, _e208, ctr_1, time_5, grow_1, mix((1.2 + clamp((t_hit / 200.0), 0.0, 2.0)), (1.0 + clamp((t_hit / 500.0), 0.0, 1.0)), flat_1), _e206.x, _e206.y, li_3, (0.55 + (0.4 * flat_1)), flat_1, 6.8, (_e232 - 0.8));
                            if (_e235.hit) {
                                float _e241 = best.t;
                                local_46 = (_e235.t < _e241);
                            } else {
                                local_46 = false;
                            }
                            bool _e244 = local_46;
                            if (_e244) {
                                local_47 = (_e235.t < (t_hit + 5.0));
                            } else {
                                local_47 = false;
                            }
                            bool _e252 = local_47;
                            if (_e252) {
                                best = _e235;
                            }
                        }
                    }
                }
            }
        }
    }
    TsPieceHit _e262 = best;
    return _e262;
}

TsPieceHit ts_deb_under(vec3 ro_4, vec3 rd_7, float lw, float time_6, float cs, float cu, TsG g_14, TsLight li_4, float j_2) {
    TsPieceHit best_1 = TsPieceHit(0.0, vec3(0.0), false, vec3(0.0), vec3(0.0));
    ivec3 ic = ivec3(0);
    vec3 tm = vec3(0.0);
    float tc = 0.0;
    int i_12 = 0;
    uint k_5 = 0u;
    bool local_48 = false;
    bool local_49 = false;
    bool local_50 = false;
    best_1.hit = false;
    best_1.t = 1000000000.0;
    float _e14 = ts_drift(cs, cu, time_6, g_14);
    vec3 rop = (ro_4 - vec3((g_14.m.x * _e14), 0.0, (g_14.m.y * _e14)));
    vec2 _e25 = ts_map(cs, cu);
    float reach_1 = min(lw, 46.0);
    ic = ivec3(floor((rop / vec3(14.0))));
    ivec3 st = ivec3(sign(rd_7));
    vec3 inv_2 = (vec3(1.0) / (abs(rd_7) + vec3(1e-5)));
    ivec3 _e42 = ic;
    tm = ((((((vec3(_e42) + vec3(0.5)) + (0.5 * vec3(st))) - (rop / vec3(14.0))) * sign(rd_7)) * 14.0) * inv_2);
    vec3 td = (14.0 * inv_2);
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e253 = i_12;
            i_12 = (_e253 + 1);
        }
        loop_init_8 = false;
        int _e64 = i_12;
        if ((_e64 < 9)) {
        } else {
            break;
        }
        {
            float _e67 = tc;
            if ((_e67 > reach_1)) {
                break;
            }
            int _e70 = ic.y;
            if ((_e70 >= -7)) {
                int _e74 = ic.x;
                int _e81 = ic.y;
                int _e88 = ic.z;
                uint _e94 = pcg(uint(((_e88 * 83492) + 3)));
                uint _e96 = pcg((uint(((_e81 * 19349) + 11)) ^ _e94));
                uint _e98 = pcg((uint(((_e74 * 73856) + 5)) ^ _e96));
                k_5 = 0u;
                bool loop_init_9 = true;
                while(true) {
                    if (!loop_init_9) {
                        uint _e178 = k_5;
                        k_5 = (_e178 + 1u);
                    }
                    loop_init_9 = false;
                    uint _e101 = k_5;
                    if ((_e101 < 2u)) {
                    } else {
                        break;
                    }
                    {
                        uint _e104 = k_5;
                        uint _e108 = pcg((_e98 + (_e104 * 2135587861u)));
                        if (((float((_e108 & 65535u)) / 65536.0) > 0.72)) {
                            continue;
                        }
                        uint _e118 = pcg((_e108 + 2246822507u));
                        vec3 jit = ((vec3(float((_e118 & 255u)), float(((_e118 >> 8u) & 255u)), float(((_e118 >> 16u) & 255u))) / vec3(255.0)) - vec3(0.5));
                        ivec3 _e139 = ic;
                        uint _e145 = k_5;
                        vec3 ctr_2 = (((vec3(_e139) + vec3(0.5)) * 14.0) + (jit * ((_e145 == 1u) ? 7.0 : 1.6)));
                        uint _e154 = pcg((_e108 ^ _e118));
                        uint _e156 = k_5;
                        TsPieceHit _e168 = ts_piece(rop, rd_7, _e154, ctr_2, time_6, 1.0, ((_e156 == 1u) ? 0.5 : 1.0), _e25.x, _e25.y, li_4, 0.3, 0.0, 6.0, 102.0);
                        if (_e168.hit) {
                            float _e174 = best_1.t;
                            local_48 = (_e168.t < _e174);
                        } else {
                            local_48 = false;
                        }
                        bool _e177 = local_48;
                        if (_e177) {
                            best_1 = _e168;
                        }
                    }
                }
                bool _e182 = best_1.hit;
                if (_e182) {
                    float _e186 = best_1.t;
                    float _e187 = tc;
                    local_49 = (_e186 < (((_e187 + td.x) + td.y) + td.z));
                } else {
                    local_49 = false;
                }
                bool _e196 = local_49;
                if (_e196) {
                    TsPieceHit _e197 = best_1;
                    return _e197;
                }
            }
            float _e199 = tm.x;
            float _e201 = tm.y;
            if ((_e199 < _e201)) {
                float _e206 = tm.x;
                float _e208 = tm.z;
                local_50 = (_e206 < _e208);
            } else {
                local_50 = false;
            }
            bool _e211 = local_50;
            if (_e211) {
                float _e213 = tm.x;
                tc = _e213;
                float _e216 = tm.x;
                tm.x = (_e216 + td.x);
                int _e221 = ic.x;
                ic.x = (_e221 + st.x);
            } else {
                float _e225 = tm.y;
                float _e227 = tm.z;
                if ((_e225 < _e227)) {
                    float _e230 = tm.y;
                    tc = _e230;
                    float _e233 = tm.y;
                    tm.y = (_e233 + td.y);
                    int _e238 = ic.y;
                    ic.y = (_e238 + st.y);
                } else {
                    float _e242 = tm.z;
                    tc = _e242;
                    float _e245 = tm.z;
                    tm.z = (_e245 + td.z);
                    int _e250 = ic.z;
                    ic.z = (_e250 + st.z);
                }
            }
        }
    }
    TsPieceHit _e256 = best_1;
    return _e256;
}

float ts_puff(vec2 p_22) {
    float h_2 = 0.0;
    int y = -1;
    int x_10 = 0;
    vec2 i_35 = floor(p_22);
    vec2 f_13 = (p_22 - i_35);
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            int _e78 = y;
            y = (_e78 + 1);
        }
        loop_init_10 = false;
        int _e7 = y;
        if ((_e7 <= 1)) {
        } else {
            break;
        }
        {
            x_10 = -1;
            bool loop_init_11 = true;
            while(true) {
                if (!loop_init_11) {
                    int _e75 = x_10;
                    x_10 = (_e75 + 1);
                }
                loop_init_11 = false;
                int _e12 = x_10;
                if ((_e12 <= 1)) {
                } else {
                    break;
                }
                {
                    int _e17 = x_10;
                    int _e21 = y;
                    ivec2 c_29 = ivec2((int(i_35.x) + _e17), (int(i_35.y) + _e21));
                    uint _e36 = pcg(uint(((c_29.y * 131071) + 7)));
                    uint _e38 = pcg((uint(((c_29.x * 8191) + 100003)) ^ _e36));
                    vec2 o_4 = (vec2(float((_e38 & 65535u)), float((_e38 >> 16u))) / vec2(65536.0));
                    int _e49 = x_10;
                    int _e51 = y;
                    vec2 r_13 = ((vec2(float(_e49), float(_e51)) + o_4) - f_13);
                    float rad = ((0.5 + ((0.5 * o_4.x) * o_4.y)) + (0.25 * o_4.y));
                    float _e67 = h_2;
                    h_2 = max(_e67, sqrt(max(((rad * rad) - dot(r_13, r_13)), 0.0)));
                }
            }
        }
    }
    float _e81 = h_2;
    return _e81;
}

float ts_boil(vec2 p_23) {
    float _e1 = ts_puff(p_23);
    float _e8 = ts_puff(((p_23 * 2.7) + vec2(11.3, 4.7)));
    float _e18 = ts_puff(((p_23 * 7.1) + vec2(3.1, 9.2)));
    return ((_e1 + (0.42 * _e8)) + (0.16 * _e18));
}

vec2 ts_ripple(vec2 p_24, float t_9, float f) {
    vec2 g_15 = vec2(0.0);
    float a_10 = 1.0;
    float w_3 = 0.11;
    float ang_4 = 0.7;
    int i_13 = 0;
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e70 = i_13;
            i_13 = (_e70 + 1);
        }
        loop_init_12 = false;
        int _e14 = i_13;
        if ((_e14 < 6)) {
        } else {
            break;
        }
        {
            float _e17 = ang_4;
            float _e19 = ang_4;
            vec2 d_12 = vec2(cos(_e17), sin(_e19));
            float _e23 = w_3;
            float _e25 = w_3;
            int _e33 = i_13;
            float ph = (((dot(d_12, p_24) * _e23) + ((t_9 * sqrt((_e25 * 9.8))) * 1.6)) + (float(_e33) * 1.9));
            float c_30 = (0.5 + (0.5 * sin(ph)));
            float _e43 = a_10;
            float k_12 = ((_e43 * pow(c_30, 2.0)) * cos(ph));
            vec2 _e49 = g_15;
            g_15 = (_e49 + (d_12 * k_12));
            int _e54 = i_13;
            float fade = clamp(((f * 6.0) - float(_e54)), 0.0, 1.0);
            float _e60 = a_10;
            a_10 = ((_e60 * 0.72) * fade);
            float _e64 = w_3;
            w_3 = (_e64 * 1.62);
            float _e67 = ang_4;
            ang_4 = (_e67 + 2.399);
        }
    }
    vec2 _e73 = g_15;
    return _e73;
}

vec3 ts_vnd(vec2 p_25) {
    vec2 i_36 = floor(p_25);
    vec2 f_14 = (p_25 - i_36);
    vec2 e_2 = ((f_14 * f_14) * (vec2(3.0) - (2.0 * f_14)));
    vec2 de = ((6.0 * f_14) * (vec2(1.0) - f_14));
    uvec2 q_12 = (uvec2(ivec2(i_36)) * uvec2(2654435761u, 2246822507u));
    uint _e25 = pcg((q_12.x ^ q_12.y));
    float a_20 = (float((_e25 >> 16u)) / 65535.0);
    uint _e36 = pcg(((q_12.x + 2654435761u) ^ q_12.y));
    float b_12 = (float((_e36 >> 16u)) / 65535.0);
    uint _e47 = pcg((q_12.x ^ (q_12.y + 2246822507u)));
    float c_31 = (float((_e47 >> 16u)) / 65535.0);
    uint _e60 = pcg(((q_12.x + 2654435761u) ^ (q_12.y + 2246822507u)));
    float d_13 = (float((_e60 >> 16u)) / 65535.0);
    float k_13 = (((a_20 - b_12) - c_31) + d_13);
    return vec3((de.x * ((b_12 - a_20) + (k_13 * e_2.y))), (de.y * ((c_31 - a_20) + (k_13 * e_2.x))), (((a_20 + ((b_12 - a_20) * e_2.x)) + ((c_31 - a_20) * e_2.y)) + ((k_13 * e_2.x) * e_2.y)));
}

TsChop ts_chop(vec2 p_26, float v_6, float time_7, float px_2) {
    TsChop c_14 = TsChop(0.0, vec2(0.0));
    vec2 q_4 = vec2(0.0);
    float sum = 0.0;
    int i_14 = 0;
    bool local_51 = false;
    c_14.h = 0.0;
    c_14.g = vec2(0.0);
    float top_1 = log2((17.0 / max((2.8 * px_2), 0.015)));
    int first = max((int(ceil(top_1)) - 6), 0);
    q_4 = p_26;
    i_14 = first;
    while(true) {
        int _e27 = i_14;
        float fi_10 = float(_e27);
        if ((fi_10 >= top_1)) {
            break;
        }
        float l_1 = (17.0 / exp2(fi_10));
        float ca_1 = cos(((fi_10 * 1.37) + 0.4));
        float sa = sin(((fi_10 * 1.37) + 0.4));
        vec2 _e42 = q_4;
        vec2 m_6 = (_e42 + vec2((fi_10 * 17.3), ((-(time_7) * v_6) * (1.0 - (0.07 * fi_10)))));
        vec2 r_14 = ((vec2(((ca_1 * m_6.x) + (sa * m_6.y)), ((-(sa) * m_6.x) + (ca_1 * m_6.y))) * vec2(1.0, 1.5)) / vec2(l_1));
        vec3 _e72 = ts_vnd(r_14);
        float e_3 = ((2.0 * _e72.z) - 1.0);
        float br = (0.5 + (0.5 * sin(((((r_14.y * 2.3) + (r_14.x * 1.1)) + (5.0 * _e72.z)) + fi_10))));
        float w_12 = ((1.0 - abs(e_3)) * (0.3 + (0.7 * br)));
        vec2 wg = ((((((2.0 * w_12) * -2.0) * sign(e_3)) * _e72.xy) * (0.3 + (0.7 * br))) * vec2(1.0, 1.5));
        int _e128 = i_14;
        if ((_e128 == first)) {
            local_51 = (first > 0);
        } else {
            local_51 = false;
        }
        bool _e135 = local_51;
        float a_21 = (clamp((top_1 - fi_10), 0.0, 1.0) * (_e135 ? (1.0 - clamp(((top_1 - 5.0) - fi_10), 0.0, 1.0)) : 1.0));
        float _e141 = c_14.h;
        c_14.h = (_e141 + ((a_21 * ((w_12 * w_12) - 0.36)) * exp2((-0.55 * fi_10))));
        float _e151 = sum;
        sum = (_e151 + (a_21 * exp2((-0.55 * fi_10))));
        vec2 gl = ((vec2(((ca_1 * wg.x) - (sa * wg.y)), ((sa * wg.x) + (ca_1 * wg.y))) * a_21) * (0.55 + (0.14 * fi_10)));
        vec2 _e176 = c_14.g;
        c_14.g = (_e176 + gl);
        vec2 _e178 = q_4;
        q_4 = (_e178 + ((gl * l_1) * 0.022));
        int _e183 = i_14;
        i_14 = (_e183 + 1);
    }
    float _e188 = c_14.h;
    float _e189 = sum;
    c_14.h = (_e188 / max(_e189, 0.2));
    vec2 _e195 = c_14.g;
    c_14.g = (_e195 * 0.3);
    TsChop _e198 = c_14;
    return _e198;
}

float ts_web(vec2 p_27) {
    float d1_ = 9.0;
    float d2_ = 9.0;
    int y_1 = -1;
    int x_11 = 0;
    vec2 i_37 = floor(p_27);
    vec2 f_15 = (p_27 - i_37);
    bool loop_init_13 = true;
    while(true) {
        if (!loop_init_13) {
            int _e62 = y_1;
            y_1 = (_e62 + 1);
        }
        loop_init_13 = false;
        int _e9 = y_1;
        if ((_e9 <= 1)) {
        } else {
            break;
        }
        {
            x_11 = -1;
            bool loop_init_14 = true;
            while(true) {
                if (!loop_init_14) {
                    int _e59 = x_11;
                    x_11 = (_e59 + 1);
                }
                loop_init_14 = false;
                int _e14 = x_11;
                if ((_e14 <= 1)) {
                } else {
                    break;
                }
                {
                    int _e19 = x_11;
                    int _e23 = y_1;
                    ivec2 c_32 = ivec2((int(i_37.x) + _e19), (int(i_37.y) + _e23));
                    uint _e35 = pcg(((uint(c_32.x) * 2654435761u) ^ (uint(c_32.y) * 2246822507u)));
                    int _e36 = x_11;
                    int _e38 = y_1;
                    vec2 r_15 = ((vec2(float(_e36), float(_e38)) + (vec2(float((_e35 & 65535u)), float((_e35 >> 16u))) / vec2(65536.0))) - f_15);
                    float d_14 = dot(r_15, r_15);
                    float _e54 = d1_;
                    if ((d_14 < _e54)) {
                        float _e56 = d1_;
                        d2_ = _e56;
                        d1_ = d_14;
                    } else {
                        float _e57 = d2_;
                        if ((d_14 < _e57)) {
                            d2_ = d_14;
                        }
                    }
                }
            }
        }
    }
    float _e65 = d2_;
    float _e67 = d1_;
    return (sqrt(_e65) - sqrt(_e67));
}

float ts_lace(vec2 q_5, float cov, float px_3) {
    float f_1 = 0.0;
    if ((cov <= 0.002)) {
        return 0.0;
    }
    float far_1 = smoothstep(1.2, 3.5, px_3);
    if ((far_1 >= 1.0)) {
        return cov;
    }
    float _e19 = ts_web(((q_5 / vec2(13.0)) + vec2(31.7, 11.1)));
    float _e26 = ts_web(((q_5 / vec2(4.3)) + vec2(7.3, 3.9)));
    float aa1_ = ((1.5 * px_3) / 13.0);
    float aa2_ = ((1.5 * px_3) / 4.3);
    f_1 = max((1.0 - smoothstep(0.0, (aa1_ + 0.03), ((_e19 - (cov * 0.72)) + 0.03))), (1.0 - smoothstep(0.0, (aa2_ + 0.05), ((_e26 - (cov * 0.95)) + 0.28))));
    if ((px_3 < 0.1)) {
        float _e66 = ts_web(((q_5 / vec2(1.4)) + vec2(1.3, 8.9)));
        float k3_ = (1.0 - smoothstep(0.05, 0.1, px_3));
        float _e72 = f_1;
        f_1 = max(_e72, (k3_ * (1.0 - smoothstep(0.0, (((1.5 * px_3) / 1.4) + 0.08), ((_e66 - (cov * 0.95)) + 0.42)))));
    }
    float _e89 = f_1;
    return mix(clamp(_e89, 0.0, 1.0), cov, far_1);
}

vec3 ts_surface(vec3 p_28, vec3 rd_8, float ht, float time_8, TsG g_16, TsLight li_5, float hg, float j_3) {
    TsChop ch = TsChop(0.0, vec2(0.0));
    float white = 0.0;
    float rushn = 0.0;
    float b0_ = 0.0;
    float bx = 0.0;
    float by = 0.0;
    vec3 bump = vec3(0.0);
    float lump = 0.5;
    bool local_52 = false;
    vec3 nrm = vec3(0.0);
    vec3 body = vec3(0.0);
    vec3 wet_2 = vec3(0.0);
    float lace = 0.0;
    vec3 whitec = vec3(0.0);
    vec3 c_15 = vec3(0.0);
    vec3 _e8 = ts_normal(p_28, time_8, g_16);
    float s_30 = dot(p_28.xz, g_16.m);
    float u_33 = dot(p_28.xz, g_16.n);
    float _e15 = ts_env(s_30, u_33, g_16);
    float a_22 = (TS_A * _e15);
    float _e19 = ts_arr(s_30, u_33, g_16.sd);
    float tau_5 = (time_8 - _e19);
    float _e21 = ts_vel(s_30);
    float w_13 = (tau_5 * _e21);
    float ybar = clamp(((p_28.y + TS_SEA) / a_22), 0.0, 1.05);
    float dtop = max(((a_22 - TS_SEA) - p_28.y), 0.0);
    float _e37 = ts_break(s_30, u_33, g_16.sd);
    float _e43 = _group_0_binding_4_fs.view_params.w;
    float _e51 = _group_0_binding_4_fs.resolution.w;
    float px_5 = (((ht * 2.0) * tan((0.5 * _e43))) * _e51);
    float near = (1.0 - smoothstep(0.4, 2.4, px_5));
    float mid_1 = (1.0 - smoothstep(2.0, 10.0, px_5));
    float face_2 = (1.0 - smoothstep(0.35, 0.8, _e8.y));
    float v_7 = (p_28.y - w_13);
    float _e85 = ts_fbm3_(vec3((u_33 * 0.016), (v_7 * 0.012), ((time_8 * 0.13) + g_16.sd)), (2 + int((mid_1 * 2.0))));
    float _e96 = ts_fbm3_(vec3(((u_33 * 0.06) + 3.0), (v_7 * 0.03), (time_8 * 0.25)), 2);
    float ck = (1.0 - smoothstep(90.0, 380.0, ht));
    ch.h = 0.0;
    ch.g = vec2(0.0);
    if ((ck > 0.0)) {
        TsChop _e117 = ts_chop(vec2((u_33 + (9.0 * _e96)), (v_7 * 0.8)), 36.0, time_8, px_5);
        ch = _e117;
    }
    float vd = (v_7 + (38.0 * time_8));
    float _e130 = ts_fbm3_(vec3((u_33 * 0.21), (vd * 0.012), 3.0), (2 + int(mid_1)));
    float reach_2 = ((5.0 + (9.0 * _e15)) + (((((((a_22 - TS_SEA) * 0.17) * _e37) * _e37) * _e37) * smoothstep(-520.0, -180.0, s_30)) * smoothstep(0.3, 0.7, _e85)));
    float _e165 = ch.h;
    float wc = ((((1.0 - (dtop / reach_2)) + ((_e96 - 0.5) * 0.7)) + ((_e130 - 0.5) * 0.9)) + ((_e165 * 1.1) * ck));
    white = ((smoothstep(0.0, 0.5, wc) * mix((smoothstep(0.36, 0.6, _e130) * 0.7), 1.0, smoothstep(0.25, 0.75, wc))) * smoothstep(-20.0, 90.0, (w_13 + 60.0)));
    float sharp = (1.0 - smoothstep(0.5, 2.4, px_5));
    float _e215 = ts_fbm3_(vec3((u_33 * 0.024), ((p_28.y + (time_8 * 15.0)) * 0.03), ((s_30 * 0.017) - (time_8 * 0.5))), (2 + int((mid_1 * 2.0))));
    float _e218 = ts_ground((s_30 + 18.0), u_33);
    float _e221 = ts_ground((s_30 - 18.0), u_33);
    float climbk = clamp((((_e218 - _e221) / 36.0) * 2.2), 0.0, 1.0);
    float foot = ((1.0 - smoothstep((5.0 + ((22.0 + (50.0 * climbk)) * _e215)), (15.0 + ((38.0 + (60.0 * climbk)) * _e215)), (hg + (14.0 * (_e130 - 0.5))))) * smoothstep(-700.0, -420.0, s_30));
    float _e254 = white;
    white = max(_e254, foot);
    float rush = (1.0 - smoothstep(2.0, 30.0, ht));
    if ((rush > 0.0)) {
        float _e277 = ts_fbm3_(vec3((u_33 * 0.1), ((p_28.y + (time_8 * 60.0)) * 0.05), (time_8 * 1.5)), 3);
        float _e279 = ch.h;
        rushn = (_e277 + (_e279 * 0.42));
        float _e283 = white;
        float _e297 = rushn;
        white = max(_e283, ((0.21 * smoothstep(0.0, 0.3, rush)) * smoothstep((0.6 - (0.2 * rush)), (0.72 - (0.2 * rush)), _e297)));
    }
    int oct_1 = min(min(max((int(log2((5.0 / max(px_5, 0.05)))) + 1), 1), 5), ((ck > 0.8) ? 2 : 5));
    if ((foot < 0.99)) {
        vec3 bq = vec3((u_33 * 0.075), (vd * 0.013), (time_8 * 0.3));
        float _e334 = ts_fbm3_(bq, oct_1);
        b0_ = _e334;
        float _e339 = ts_fbm3_((bq + vec3(0.35, 0.0, 0.0)), oct_1);
        bx = _e339;
        float _e344 = ts_fbm3_((bq + vec3(0.0, 0.35, 0.0)), oct_1);
        by = _e344;
    }
    vec3 tn_2 = vec3(g_16.n.x, 0.0, g_16.n.y);
    vec3 tu = normalize(cross(_e8, tn_2));
    float _e353 = b0_;
    float _e354 = bx;
    float _e357 = b0_;
    float _e358 = by;
    bump = (((_e353 - _e354) * tn_2) + ((_e357 - _e358) * tu));
    if ((foot > 0.01)) {
        local_52 = (sharp > 0.01);
    } else {
        local_52 = false;
    }
    bool _e372 = local_52;
    if (_e372) {
        vec2 fq = vec2((((u_33 * 0.13) + (4.0 * _e85)) + 2048.0), ((((p_28.y + (time_8 * 15.0)) * 0.13) + (4.0 * _e96)) + 2048.0));
        float _e392 = ts_boil(fq);
        float _e397 = ts_boil((fq + vec2(0.06, 0.0)));
        float _e402 = ts_boil((fq + vec2(0.0, 0.06)));
        float _e415 = ts_fbm3_(vec3((u_33 * 0.55), ((p_28.y + (time_8 * 18.0)) * 0.5), (s_30 * 0.3)), 3);
        lump = mix(0.5, clamp((((_e392 - 0.2) / 1.05) + ((_e415 - 0.5) * 0.7)), 0.0, 1.0), sharp);
        vec3 _e428 = bump;
        bump = mix(_e428, (((((_e392 - _e397) * tn_2) + ((_e392 - _e402) * tu)) * 0.8) + (((_e415 - 0.5) * tu) * 0.5)), (foot * sharp));
    }
    vec3 _e444 = bump;
    float _e464 = ch.g.x;
    float _e468 = ch.g.y;
    vec3 wn = normalize(((_e8 + ((_e444 * (1.2 + ((2.2 + (6.0 * foot)) * mid_1))) * (1.0 - ((0.85 * ck) * (1.0 - foot))))) + ((((tn_2 * _e464) + (tu * _e468)) * 0.5) * ck)));
    float bdif = clamp(dot(wn, li_5.L), 0.0, 1.0);
    float _e479 = b0_;
    float cav = mix(0.62, smoothstep(0.3, 0.66, _e479), (0.15 + (0.85 * (1.0 - smoothstep(0.4, 2.2, px_5)))));
    vec2 rp = vec2(u_33, (v_7 + (30.0 * time_8)));
    vec2 _e505 = ts_ripple((rp * vec2(1.0, 0.5)), time_8, (near + (0.35 * mid_1)));
    float stretch_1 = ((0.09 + (0.2 * mid_1)) * (0.2 + (0.8 * (1.0 - smoothstep(220.0, 800.0, ht)))));
    float _e529 = ch.g.x;
    float _e533 = ch.g.y;
    nrm = normalize(((_e8 + (((tn_2 * _e505.x) + (tu * _e505.y)) * stretch_1)) + ((((tn_2 * _e529) + (tu * _e533)) * 0.62) * ck)));
    vec3 _e542 = nrm;
    if ((dot(_e542, rd_8) > -0.02)) {
        vec3 _e546 = nrm;
        vec3 _e547 = nrm;
        nrm = normalize((_e546 + ((rd_8 * (dot(_e547, rd_8) + 0.02)) * -1.0)));
    }
    vec3 _e556 = nrm;
    float cosv = clamp(dot(_e556, -(rd_8)), 0.0, 1.0);
    float fresnel = (0.035 + (0.965 * pow((1.0 - cosv), 5.0)));
    vec3 _e568 = nrm;
    vec3 refl = reflect(rd_8, _e568);
    vec3 _e570 = ts_skyr(refl, li_5);
    float _e571 = luminance(_e570);
    vec3 skyg = mix(_e570, (vec3(_e571) * vec3(0.92, 1.0, 0.98)), 0.75);
    float thin = exp((-(dtop) / 40.0));
    float thin2_ = exp((-(dtop) / 11.0));
    vec3 deep = mix(vec3(0.0075, 0.012, 0.0105), vec3(0.016, 0.027, 0.023), smoothstep(0.25, 0.9, ybar));
    float _e602 = luminance(li_5.sunc);
    vec3 sunw = mix(li_5.sunc, vec3(_e602), 0.65);
    vec3 _e609 = nrm;
    vec3 lightw = (((li_5.amb * 1.3) + (sunw * (0.22 + (0.5 * clamp(dot(_e609, li_5.L), 0.0, 1.0))))) + li_5.nightw);
    body = (((deep * lightw) * 2.4) * (1.0 + (1.6 * clamp(((_e505.y * stretch_1) * 2.2), -0.7, 1.4))));
    float chopv = (v_7 - (30.0 * time_8));
    float _e655 = ts_fbm3_(vec3(((u_33 * 0.22) + (2.0 * _e96)), (chopv * 0.07), (time_8 * 0.5)), ((2 + int(near)) + int(mid_1)));
    float _e663 = ts_vn3_(vec3((u_33 * 0.8), (chopv * 0.3), (time_8 * 1.2)));
    float _e678 = ch.h;
    float fine_c = mix((((_e655 - 0.5) * (0.5 + (0.5 * mid_1))) + (((_e663 - 0.5) * 0.55) * near)), (_e678 * 1.1), ck);
    float fine_far = (1.0 - smoothstep(120.0, 520.0, ht));
    vec3 _e687 = body;
    body = (_e687 * (1.0 + ((1.5 * fine_c) * fine_far)));
    vec3 _e694 = body;
    body = (_e694 + (((vec3(0.014, 0.052, 0.04) * thin) * thin) * (((li_5.amb * 2.0) + (sunw * 0.6)) + (li_5.nightw * 2.0))));
    float tra = pow(clamp(((dot(rd_8, li_5.L) * 0.5) + 0.5), 0.0, 1.0), 4.0);
    vec3 _e722 = body;
    body = (_e722 + ((((vec3(0.05, 0.3, 0.2) * sunw) * tra) * thin2_) * (0.7 + (0.6 * _e85))));
    float mudk = ((1.0 - smoothstep(6.0, 60.0, hg)) * smoothstep(-500.0, -200.0, s_30));
    vec3 _e745 = body;
    body = mix(_e745, ((vec3(0.045, 0.034, 0.022) * lightw) * 1.3), (mudk * 0.8));
    float lip = smoothstep(0.05, -0.55, _e8.y);
    vec3 _e760 = body;
    body = (_e760 * (1.0 - (0.75 * lip)));
    float rl = clamp(dot(refl, li_5.L), 0.0, 1.0);
    float _e779 = ts_vn3_(vec3((u_33 * 0.9), ((v_7 * 0.5) + (time_8 * 7.0)), (time_8 * 2.0)));
    float spk = ((smoothstep(0.42, 0.62, _e779) * near) + ((1.0 - near) * 0.5));
    vec3 spec = (((min((pow(rl, 420.0) * 1.5), 1.1) * li_5.sunc) * (0.15 + (1.3 * spk))) + ((pow(rl, 40.0) * li_5.sunc) * 0.05));
    float shut = ((1.0 - (0.8 * lip)) * (0.2 + (0.4 * smoothstep(0.1, 0.8, ybar))));
    vec3 _e821 = body;
    wet_2 = (mix(_e821, (skyg * shut), clamp((((fresnel * (1.0 - (0.4 * face_2))) + ((0.4 * clamp((_e505.y * 0.5), 0.0, 1.0)) * stretch_1)) + (((0.35 * clamp(fine_c, 0.0, 1.0)) * mid_1) * fine_far)), 0.0, 1.0)) + spec);
    float vr = (v_7 - (46.0 * time_8));
    float ang_6 = ((0.5 * sin(((u_33 * 0.0071) + g_16.sd))) + (0.26 * sin((((u_33 * 0.0173) - (p_28.y * 0.003)) + 1.7))));
    float su = (u_33 + ((ang_6 * (p_28.y + 60.0)) * 0.55));
    float _e881 = ts_vn3_(vec3((su * 0.13), (vr * 0.0052), 1.0));
    float _e888 = ts_vn3_(vec3((su * 0.27), (vr * 0.0115), 3.0));
    lace = ((smoothstep(0.66, 0.86, _e881) * 0.5) + ((smoothstep(0.64, 0.84, _e888) * 0.34) * mid_1));
    float back = (smoothstep(0.82, 0.96, _e8.y) * smoothstep(40.0, 130.0, w_13));
    float lacek = smoothstep(0.5, 0.68, (((_e85 + (0.2 * smoothstep(0.6, 1.0, ybar))) + (0.12 * mudk)) + (0.2 * back)));
    float _e925 = lace;
    float cov0_ = clamp(((_e925 * lacek) * (0.5 + (0.5 * smoothstep(0.3, 0.9, ybar)))), 0.0, 1.0);
    float _e941 = ch.g.x;
    float _e948 = ch.g.y;
    vec2 lq = vec2(((su + (5.0 * _e96)) + ((14.0 * _e941) * ck)), ((vr + ((12.0 * _e948) * ck)) * 0.45));
    float _e957 = ch.h;
    float fleck = smoothstep(0.34, 0.5, (((_e957 + (0.3 * (_e96 - 0.5))) + (0.25 * smoothstep(0.35, 0.8, ybar))) - 0.12));
    float _e977 = ch.h;
    float _e983 = ts_lace(lq, clamp(((cov0_ * 1.15) + ((0.4 * _e977) * cov0_)), 0.0, 1.0), px_5);
    float foamthin = mix(cov0_, max(_e983, (fleck * 0.9)), ck);
    float _e990 = luminance(li_5.amb);
    vec3 ambw_1 = mix(li_5.amb, vec3(_e990), 0.6);
    vec3 shade = ((((ambw_1 * (1.5 + (0.5 * wn.y))) * (0.45 + (0.75 * cav))) + ((mix(sunw, li_5.sunc, 0.4) * bdif) * (0.6 + (0.4 * cav)))) + ((li_5.nightw * 2.6) * (0.6 + (0.6 * cav))));
    whitec = ((vec3(0.86, 0.88, 0.87) * shade) * (1.0 - (0.34 * ck)));
    vec3 sh2_ = (((ambw_1 * (1.4 + (0.5 * wn.y))) + (mix(sunw, li_5.sunc, 0.3) * (0.15 + (0.85 * bdif)))) + (li_5.nightw * 2.4));
    float _e1054 = lump;
    float crest = smoothstep(0.2, 0.62, _e1054);
    vec3 cream = vec3(0.62, 0.57, 0.48);
    vec3 mudd = vec3(0.05, 0.038, 0.027);
    vec3 footc = ((mix(mix(mudd, cream, (0.1 + (0.34 * _e215))), mix(mudd, cream, (crest * crest)), sharp) * sh2_) * (0.72 + (0.28 * smoothstep(0.0, 26.0, hg))));
    vec3 _e1083 = whitec;
    whitec = mix(_e1083, footc, foot);
    vec3 _e1085 = whitec;
    whitec = (_e1085 + (((vec3(0.0, 0.016, 0.014) * (1.0 - cav)) * (li_5.amb + (li_5.sunc * 0.25))) * (1.0 - foot)));
    float _e1103 = white;
    float _e1104 = b0_;
    float cover0_ = clamp((_e1103 * (0.8 + (0.45 * _e1104))), 0.0, 1.0);
    float _e1120 = ch.h;
    float _e1126 = ts_lace(((lq * 0.8) + vec2(5.0, 2.0)), clamp(((cover0_ * 1.05) + ((_e1120 * 0.5) * cover0_)), 0.0, 1.0), px_5);
    float cover = mix(cover0_, mix(_e1126, cover0_, foot), ck);
    vec3 _e1129 = wet_2;
    c_15 = mix(_e1129, ((vec3(0.62, 0.66, 0.64) * shade) * 0.9), ((foamthin * (1.0 - cover)) * 0.8));
    vec3 _e1144 = c_15;
    vec3 _e1145 = whitec;
    c_15 = mix(_e1144, _e1145, cover);
    vec3 _e1147 = c_15;
    return _e1147;
}

vec3 ts_torrent(vec3 p_29, vec3 rd_9, float ht_1, float time_9, TsG g_17, TsLight li_6, float hg_1) {
    vec3 nrm_1 = vec3(0.0);
    vec3 c_16 = vec3(0.0);
    float cov_1 = 0.0;
    float s_31 = dot(p_29.xz, g_17.m);
    float u_34 = dot(p_29.xz, g_17.n);
    float _e18 = _group_0_binding_4_fs.view_params.w;
    float _e26 = _group_0_binding_4_fs.resolution.w;
    float px_6 = (((ht_1 * 2.0) * tan((0.5 * _e18))) * _e26);
    vec3 tn_3 = vec3(g_17.n.x, 0.0, g_17.n.y);
    vec3 tm_1 = vec3(g_17.m.x, 0.0, g_17.m.y);
    float _e47 = ts_fbm3_(vec3((s_31 * 0.009), (u_34 * 0.012), 2.0), 2);
    float w0_ = (_e47 - 0.5);
    float run_1 = ((s_31 + (time_9 * 30.0)) + (24.0 * w0_));
    float cross_ = (u_34 + (34.0 * w0_));
    TsChop _e63 = ts_chop(vec2(cross_, (run_1 * 0.85)), 11.0, time_9, px_6);
    vec2 _e72 = ts_ripple(vec2(cross_, run_1), (time_9 * 1.2), (1.0 - smoothstep(1.0, 6.0, px_6)));
    vec3 _e73 = ts_normal(p_29, time_9, g_17);
    nrm_1 = normalize(((_e73 + (((tn_3 * _e72.x) + (tm_1 * _e72.y)) * 0.1)) + (((tn_3 * _e63.g.x) + (tm_1 * _e63.g.y)) * 0.5)));
    vec3 _e94 = nrm_1;
    if ((dot(_e94, rd_9) > -0.02)) {
        vec3 _e98 = nrm_1;
        vec3 _e99 = nrm_1;
        nrm_1 = normalize((_e98 - (rd_9 * (dot(_e99, rd_9) + 0.02))));
    }
    vec3 _e106 = nrm_1;
    float cosv_1 = clamp(dot(_e106, -(rd_9)), 0.0, 1.0);
    float fresnel_1 = (0.03 + (0.5 * pow((1.0 - cosv_1), 5.0)));
    vec3 _e118 = nrm_1;
    vec3 refl_1 = reflect(rd_9, _e118);
    vec3 _e120 = nrm_1;
    float dif_1 = clamp(dot(_e120, li_6.L), 0.0, 1.0);
    float _e126 = luminance(li_6.amb);
    vec3 ambg = mix(li_6.amb, vec3(_e126), 0.8);
    vec3 lw_2 = (((ambg * 1.25) + (li_6.sunc * (0.22 + (0.55 * dif_1)))) + li_6.nightw);
    float _e149 = ts_fbm3_(vec3((cross_ * 0.05), (run_1 * 0.04), (time_9 * 0.2)), 2);
    c_16 = (mix(vec3(0.04, 0.027, 0.016), vec3(0.1, 0.068, 0.04), clamp(((_e149 + (1.3 * _e63.h)) + (0.25 * _e72.y)), 0.0, 1.0)) * lw_2);
    vec3 _e170 = c_16;
    vec3 _e171 = ts_skyr(refl_1, li_6);
    c_16 = mix(_e170, (_e171 * vec3(0.5, 0.45, 0.36)), fresnel_1);
    float rl_1 = clamp(dot(refl_1, li_6.L), 0.0, 1.0);
    vec3 _e181 = c_16;
    c_16 = ((_e181 + (min((pow(rl_1, 240.0) * 1.2), 0.8) * li_6.sunc)) + ((pow(rl_1, 26.0) * li_6.sunc) * 0.04));
    float _e206 = ts_fbm3_(vec3((cross_ * 0.05), (run_1 * 0.017), (time_9 * 0.1)), 3);
    float _e217 = ts_fbm3_(vec3((cross_ * 0.17), (run_1 * 0.06), ((time_9 * 0.2) + 4.0)), 3);
    float _e228 = ts_fbm3_(vec3((cross_ * 0.012), ((run_1 - (time_9 * 8.0)) * 0.07), 9.0), 2);
    cov_1 = ((0.07 + (0.26 * smoothstep(0.48, 0.64, _e206))) + (0.32 * smoothstep(0.56, 0.68, (_e217 + (0.3 * (_e206 - 0.5))))));
    float _e248 = cov_1;
    cov_1 = max(_e248, (0.5 * smoothstep(0.6, 0.65, (_e228 + (0.3 * (_e217 - 0.5))))));
    float _e260 = cov_1;
    cov_1 = max(_e260, (0.9 * (1.0 - smoothstep(0.3, (2.2 + (2.6 * _e149)), hg_1))));
    vec2 q_13 = vec2((cross_ + (6.0 * _e63.g.x)), ((run_1 * 0.42) + (4.0 * _e63.g.y)));
    float _e285 = cov_1;
    float _e286 = cov_1;
    float _e293 = ts_lace(q_13, clamp((_e285 + ((_e286 * _e63.h) * 1.6)), 0.0, 1.0), px_6);
    vec3 cn = normalize((vec3(0.0, 1.0, 0.0) + (((tn_3 * _e63.g.x) + (tm_1 * _e63.g.y)) * 1.1)));
    float fd = clamp(dot(cn, li_6.L), 0.0, 1.0);
    vec3 foamc = (mix(vec3(0.3, 0.24, 0.17), vec3(0.6, 0.52, 0.39), clamp((0.7 + (2.0 * _e63.h)), 0.0, 1.0)) * (((ambg * 1.55) + (li_6.sunc * (0.3 + (0.5 * fd)))) + (li_6.nightw * 2.4)));
    vec3 _e341 = c_16;
    c_16 = mix(_e341, foamc, clamp(_e293, 0.0, 1.0));
    if ((px_6 < 0.5)) {
        vec2 cq = (vec2(cross_, run_1) / vec2(3.4));
        vec2 ci = floor(cq);
        uint _e366 = pcg(((uint((int(ci.x) + 40000)) * 2654435761u) ^ (uint((int(ci.y) + 40000)) * 2246822507u)));
        vec4 r_16 = (vec4(float((_e366 & 255u)), float(((_e366 >> 8u) & 255u)), float(((_e366 >> 16u) & 255u)), float((_e366 >> 24u))) / vec4(255.0));
        float _e388 = cov_1;
        if ((r_16.x < (0.08 + (0.34 * clamp(_e388, 0.0, 1.0))))) {
            float a_23 = (r_16.y * 6.283);
            vec2 d_15 = ((((cq - ci) - vec2(0.5)) * 3.4) + ((r_16.zw - vec2(0.5)) * 1.1));
            vec2 l_2 = vec2(((cos(a_23) * d_15.x) + (sin(a_23) * d_15.y)), ((-(sin(a_23)) * d_15.x) + (cos(a_23) * d_15.y)));
            vec2 b_13 = (abs(l_2) - vec2((0.3 + (0.85 * r_16.z)), (0.08 + (0.13 * r_16.w))));
            float e_4 = max(b_13.x, b_13.y);
            float m_7 = (1.0 - smoothstep(-(px_6), px_6, e_4));
            vec3 wood = mix(vec3(0.055, 0.04, 0.028), vec3(0.16, 0.115, 0.07), r_16.w);
            vec3 _e456 = c_16;
            c_16 = mix(_e456, (wood * lw_2), m_7);
        }
    }
    vec3 _e459 = c_16;
    return _e459;
}

float ts_flow(float s_21, float u_19, float t_10, TsG g_18) {
    float _e6 = ts_tau(s_21);
    float tau_6 = ((t_10 - TS_T) - _e6);
    float _e9 = ts_vel(s_21);
    float tr_6 = (TS_FACE / _e9);
    float _e11 = ts_vel(s_21);
    float rise_1 = ((0.25 * _e11) * (1.0 - (0.8 * smoothstep(tr_6, (tr_6 + TS_HOLD), tau_6))));
    float _e22 = ts_x(t_10, s_21, g_18);
    float dr_1 = smoothstep(0.0, 0.5, _e22);
    return ((rise_1 * (1.0 - dr_1)) - ((24.0 * dr_1) * (1.0 - smoothstep(0.8, 1.0, _e22))));
}

vec4 ts_bigbox(int w_4, int i_15) {
    if ((w_4 == 1)) {
        switch(i_15) {
            case 0: {
                return vec4(0.0, -3.0, 0.0, 5.0);
            }
            case 1: {
                return vec4(-5.5, -3.0, 4.5, 4.0);
            }
            case 2: {
                return vec4(0.0, -7.0, 2.0, 6.0);
            }
            case 3: {
                return vec4(2.0, -2.5, -0.1, 9.0);
            }
            case 4: {
                return vec4(0.0, 3.0, 4.0, 8.0);
            }
            default: {
                return vec4(-3.0, 5.0, 3.0, 8.0);
            }
        }
    }
    switch(i_15) {
        case 0: {
            return vec4(0.0, 0.0, 0.0, 0.0);
        }
        case 1: {
            return vec4(0.0, 0.0, 9.0, 12.0);
        }
        case 2: {
            return vec4(2.2, 1.5, 6.0, 12.0);
        }
        case 3: {
            return vec4(-2.0, -1.5, 11.0, 12.0);
        }
        case 4: {
            return vec4(0.0, 2.0, 12.0, 13.0);
        }
        default: {
            return vec4(0.6, -2.0, 5.0, 13.0);
        }
    }
}

vec3 ts_bighalf(int w_5, int i_16) {
    if ((w_5 == 1)) {
        switch(i_16) {
            case 0: {
                return vec3(6.0, 3.0, 0.5);
            }
            case 1: {
                return vec3(0.5, 3.0, 5.0);
            }
            case 2: {
                return vec3(6.5, 1.0, 5.5);
            }
            case 3: {
                return vec3(1.0, 1.0, 0.56);
            }
            case 4: {
                return vec3(7.0, 0.5, 5.5);
            }
            default: {
                return vec3(4.0, 1.0, 3.5);
            }
        }
    }
    switch(i_16) {
        case 0: {
            return vec3(1.0, 1.0, 13.0);
        }
        case 1: {
            return vec3(3.5, 3.5, 3.0);
        }
        case 2: {
            return vec3(2.5, 2.5, 2.5);
        }
        case 3: {
            return vec3(3.0, 2.5, 3.0);
        }
        case 4: {
            return vec3(2.5, 2.0, 2.5);
        }
        default: {
            return vec3(2.0, 2.0, 2.0);
        }
    }
}

TsPieceHit ts_bigs(vec3 ro_5, vec3 rd_10, float el, TsG g_19, TsLight li_7) {
    TsPieceHit best_2 = TsPieceHit(0.0, vec3(0.0), false, vec3(0.0), vec3(0.0));
    int k_6 = 0;
    float tp_1 = 0.0;
    int w_6 = 0;
    vec2 off = vec2(0.0);
    bool local_53 = false;
    int i_17 = 0;
    bool local_54 = false;
    best_2.hit = false;
    best_2.t = 1000000000.0;
    bool loop_init_15 = true;
    while(true) {
        if (!loop_init_15) {
            int _e139 = k_6;
            k_6 = (_e139 + 1);
        }
        loop_init_15 = false;
        int _e12 = k_6;
        if ((_e12 < TS_BIGN)) {
        } else {
            break;
        }
        {
            tp_1 = 2.55;
            w_6 = 0;
            off = vec2(11.0, 3.0);
            int _e23 = k_6;
            if ((_e23 == 1)) {
                tp_1 = 3.75;
                w_6 = 1;
                off = vec2(-15.0, -1.0);
            } else {
                int _e31 = k_6;
                if ((_e31 == 2)) {
                    tp_1 = 5.3;
                    w_6 = 0;
                    off = vec2(-7.0, 7.0);
                }
            }
            float _e39 = tp_1;
            float dt_2 = (el - _e39);
            if ((abs(dt_2) > 1.6)) {
                continue;
            }
            float along_1 = (-(dt_2) * 52.0);
            vec3 side = vec3(g_19.n.x, 0.0, g_19.n.y);
            float _e62 = off.x;
            float _e66 = off.y;
            vec3 c_33 = (((ro_5 - (vec3(g_19.m.x, 0.0, g_19.m.y) * along_1)) + (side * _e62)) + vec3(0.0, (_e66 + (dt_2 * 1.5)), 0.0));
            vec3 oc = (c_33 - ro_5);
            float b_14 = dot(oc, rd_10);
            if (!(((dot(oc, oc) - (b_14 * b_14)) > (24.0 * 24.0)))) {
                local_53 = (b_14 < -(24.0));
            } else {
                local_53 = true;
            }
            bool _e88 = local_53;
            if (_e88) {
                continue;
            }
            int _e89 = k_6;
            vec3 ax_4 = normalize(vec3(0.5, (0.25 + (0.5 * float(_e89))), -0.6));
            int _e101 = k_6;
            mat3x3 _e108 = ts_rodrigues(ax_4, (((0.9 * el) + (1.7 * float(_e101))) + 0.5));
            i_17 = 0;
            bool loop_init_16 = true;
            while(true) {
                if (!loop_init_16) {
                    int _e136 = i_17;
                    i_17 = (_e136 + 1);
                }
                loop_init_16 = false;
                int _e111 = i_17;
                if ((_e111 < 6)) {
                } else {
                    break;
                }
                {
                    int _e114 = w_6;
                    int _e115 = i_17;
                    vec4 _e116 = ts_bigbox(_e114, _e115);
                    int _e120 = w_6;
                    int _e121 = i_17;
                    vec3 _e122 = ts_bighalf(_e120, _e121);
                    TsPieceHit _e126 = ts_piece_hit(ro_5, rd_10, (c_33 + (_e108 * _e116.xyz)), _e122, _e108, uint(_e116.w), li_7, 0.3);
                    if (_e126.hit) {
                        float _e132 = best_2.t;
                        local_54 = (_e126.t < _e132);
                    } else {
                        local_54 = false;
                    }
                    bool _e135 = local_54;
                    if (_e135) {
                        best_2 = _e126;
                    }
                }
            }
        }
    }
    TsPieceHit _e142 = best_2;
    return _e142;
}

vec3 ts_under(vec3 ro_6, vec3 rd_11, float scene_len_1, vec3 scene, float time_10, float el_1, TsG g_20, TsLight li_8, float j_4, bool sky_1) {
    float t_exit = 1000000000.0;
    float tp_2 = 0.0;
    int i_18 = 0;
    float a_11 = 0.0;
    float b_6 = 0.0;
    int k_7 = 0;
    float lw_1 = 0.0;
    TsPieceHit deb = TsPieceHit(0.0, vec3(0.0), false, vec3(0.0), vec3(0.0));
    bool local_55 = false;
    bool piece = false;
    bool local_56 = false;
    vec3 waterc = vec3(0.0);
    vec3 acc_1 = vec3(0.0);
    float trf = 1.0;
    float bub = 0.0;
    int i_19 = 0;
    vec3 w_7 = vec3(0.0);
    float shaft = 0.0;
    int i_20 = 0;
    vec3 ins = vec3(0.0);
    vec3 far_col = vec3(0.0);
    vec3 out_1 = vec3(0.0);
    float cs_2 = dot(ro_6.xz, g_20.m);
    float cu_1 = dot(ro_6.xz, g_20.n);
    float _e16 = ts_surf_y(cs_2, cu_1, time_10, g_20);
    float dep_c = max((_e16 - ro_6.y), 0.0);
    bool loop_init_17 = true;
    while(true) {
        if (!loop_init_17) {
            int _e66 = i_18;
            i_18 = (_e66 + 1);
        }
        loop_init_17 = false;
        int _e27 = i_18;
        if ((_e27 < 26)) {
        } else {
            break;
        }
        {
            int _e30 = i_18;
            float fi_11 = (float(_e30) + j_4);
            float t_13 = (0.5 + ((fi_11 * fi_11) * 0.19));
            if ((t_13 > scene_len_1)) {
                break;
            }
            float _e41 = ts_f((ro_6 + (rd_11 * t_13)), time_10, g_20);
            if ((_e41 > 0.0)) {
                float _e44 = tp_2;
                a_11 = _e44;
                b_6 = t_13;
                k_7 = 0;
                bool loop_init_18 = true;
                while(true) {
                    if (!loop_init_18) {
                        int _e62 = k_7;
                        k_7 = (_e62 + 1);
                    }
                    loop_init_18 = false;
                    int _e49 = k_7;
                    if ((_e49 < 6)) {
                    } else {
                        break;
                    }
                    {
                        float _e52 = a_11;
                        float _e53 = b_6;
                        float mid_2 = (0.5 * (_e52 + _e53));
                        float _e59 = ts_f((ro_6 + (rd_11 * mid_2)), time_10, g_20);
                        if ((_e59 > 0.0)) {
                            b_6 = mid_2;
                        } else {
                            a_11 = mid_2;
                        }
                    }
                }
                float _e65 = b_6;
                t_exit = _e65;
                break;
            }
            tp_2 = t_13;
        }
    }
    float _e69 = t_exit;
    lw_1 = min(min(scene_len_1, _e69), 150.0);
    float _e74 = lw_1;
    TsPieceHit _e75 = ts_deb_under(ro_6, rd_11, _e74, time_10, cs_2, cu_1, g_20, li_8, j_4);
    deb = _e75;
    TsPieceHit _e77 = ts_bigs(ro_6, rd_11, el_1, g_20, li_8);
    if (_e77.hit) {
        float _e83 = deb.t;
        local_55 = (_e77.t < _e83);
    } else {
        local_55 = false;
    }
    bool _e86 = local_55;
    if (_e86) {
        deb = _e77;
    }
    bool _e90 = deb.hit;
    if (_e90) {
        float _e94 = deb.t;
        float _e95 = lw_1;
        local_56 = (_e94 < _e95);
    } else {
        local_56 = false;
    }
    bool _e98 = local_56;
    if (_e98) {
        float _e100 = deb.t;
        lw_1 = _e100;
        piece = true;
    }
    vec3 sig = vec3(0.034, 0.038, 0.052);
    float _e107 = lw_1;
    vec3 tr_7 = exp((-(sig) * _e107));
    float day = max(li_8.day, 0.0);
    float night = (1.0 - smoothstep(0.1, 0.55, li_8.day));
    float lit = ((0.5 + (0.5 * exp((-(dep_c) / 55.0)))) * (0.5 + (0.5 * day)));
    float up_1 = smoothstep(-0.7, 0.9, rd_11.y);
    waterc = mix(vec3(0.052, 0.058, 0.03), mix(vec3(0.1, 0.16, 0.085), vec3(0.3, 0.42, 0.27), (up_1 * up_1)), smoothstep(0.1, 0.9, up_1));
    vec3 _e155 = waterc;
    waterc = mix(_e155, mix(vec3(0.014, 0.024, 0.04), vec3(0.04, 0.085, 0.13), up_1), night);
    float _e166 = ts_flow(cs_2, cu_1, time_10, g_20);
    float fl = ((_e166 * 2.4) + (70.0 * exp((-(max(el_1, 0.0)) / 1.1))));
    vec3 vel = vec3((g_20.m.x * fl), 0.0, (g_20.m.y * fl));
    vec3 tn_4 = vec3(g_20.n.x, 0.0, g_20.n.y);
    float swirl = (1.7 * time_10);
    float th_1 = (0.46 + (0.16 * smoothstep(0.1, 2.6, el_1)));
    float reach_3 = mix(36.0, 90.0, smoothstep(0.3, 3.0, el_1));
    vec3 foamlit = ((mix(vec3(0.92, 0.94, 0.92), vec3(0.24, 0.24, 0.15), smoothstep(0.12, 1.5, el_1)) * (0.42 + (0.58 * day))) + (li_8.nightw * 2.0));
    bool loop_init_19 = true;
    while(true) {
        if (!loop_init_19) {
            int _e377 = i_19;
            i_19 = (_e377 + 1);
        }
        loop_init_19 = false;
        int _e237 = i_19;
        if ((_e237 < 12)) {
        } else {
            break;
        }
        {
            int _e240 = i_19;
            float t_14 = ((((float(_e240) + 0.5) + ((j_4 - 0.5) * 0.3)) * reach_3) / 12.0);
            vec3 q_14 = (ro_6 + (rd_11 * t_14));
            w_7 = (q_14 - (vel * time_10));
            vec3 _e257 = w_7;
            float al_1 = dot(_e257.xz, g_20.m);
            vec3 _e261 = w_7;
            float ac = dot(_e261.xz, g_20.n);
            float ca_2 = cos((swirl + (al_1 * 0.012)));
            float sa_1 = sin((swirl + (al_1 * 0.012)));
            float _e275 = w_7.y;
            float _e280 = w_7.y;
            vec3 wr = vec3(((ac * ca_2) - (_e275 * sa_1)), ((ac * sa_1) + (_e280 * ca_2)), (al_1 * 0.38));
            float _e286 = lw_1;
            if ((t_14 > _e286)) {
                break;
            }
            float _e291 = ts_fbm3_((wr * 0.035), 2);
            float _e299 = ts_fbm3_(((wr * 0.3) + vec3((_e291 * 3.0))), 3);
            float n_4 = ((_e291 * 0.62) + (_e299 * 0.38));
            float bl = smoothstep((th_1 - 0.03), (th_1 + 0.2), n_4);
            if ((bl > 0.0)) {
                float a_24 = (1.0 - exp((((-(bl) * reach_3) / 12.0) * (0.018 + (0.34 * (1.0 - smoothstep(0.1, 1.5, el_1)))))));
                float shade_1 = (0.55 + ((0.75 * smoothstep(0.3, 0.68, _e299)) * smoothstep(0.32, 0.6, (_e291 + 0.1))));
                vec3 _e342 = acc_1;
                float _e343 = trf;
                acc_1 = (_e342 + ((((_e343 * a_24) * foamlit) * shade_1) * exp((-(t_14) * 0.016))));
                float _e353 = trf;
                trf = (_e353 * (1.0 - a_24));
            }
            float _e357 = bub;
            float _e371 = ts_vn3_((vec3(wr.x, (wr.y + (time_10 * 12.0)), wr.z) * 0.62));
            bub = (_e357 + (exp((-(t_14) * 0.05)) * smoothstep(0.8, 0.9, _e371)));
        }
    }
    float _e380 = bub;
    bub = (_e380 / 12.0);
    bool loop_init_20 = true;
    while(true) {
        if (!loop_init_20) {
            int _e438 = i_20;
            i_20 = (_e438 + 1);
        }
        loop_init_20 = false;
        int _e387 = i_20;
        if ((_e387 < 8)) {
        } else {
            break;
        }
        {
            int _e390 = i_20;
            float _e393 = lw_1;
            float t_15 = (((float(_e390) + j_4) * min(_e393, 70.0)) / 8.0);
            vec3 q_15 = (ro_6 + (rd_11 * t_15));
            float sd_4 = max((_e16 - q_15.y), 0.0);
            vec2 dsun = (q_15.xz + ((li_8.L.xz / vec2(max(li_8.L.y, 0.2))) * sd_4));
            float _e425 = ts_vn3_(vec3((dsun.x * 0.05), (dsun.y * 0.05), (time_10 * 0.6)));
            float pat = smoothstep(0.42, 0.72, _e425);
            float _e429 = shaft;
            shaft = (_e429 + ((pat * exp((-(sd_4) / 80.0))) * 0.125));
        }
    }
    vec3 _e441 = waterc;
    ins = (_e441 * lit);
    vec3 _e444 = ins;
    float _e451 = shaft;
    ins = (_e444 + ((((vec3(0.42, 0.5, 0.34) * li_8.sunc) * _e451) * 0.34) * lit));
    vec3 _e457 = ins;
    float _e462 = bub;
    ins = (_e457 + (((vec3(0.75, 0.8, 0.72) * _e462) * 0.55) * lit));
    far_col = (scene * (0.45 + (0.55 * lit)));
    bool _e474 = piece;
    if (_e474) {
        float _e477 = deb.nw.y;
        float wup = (0.5 + (0.5 * _e477));
        float _e484 = deb.nw.x;
        float _e490 = deb.nw.z;
        float wside = (0.72 + (0.28 * abs(((_e484 * g_20.m.x) + (_e490 * g_20.m.y)))));
        vec3 down = ((mix(vec3(0.13, 0.16, 0.1), vec3(0.72, 0.88, 0.62), (wup * wup)) * lit) * wside);
        vec3 _e519 = deb.nw;
        vec3 sunk = (((((li_8.sunc * vec3(0.5, 0.62, 0.42)) * clamp(dot(_e519, li_8.L), 0.0, 1.0)) * exp((-(dep_c) / 45.0))) * 0.4) * day);
        vec3 _e533 = deb.alb;
        far_col = (_e533 * (((down * (0.5 + (0.5 * day))) + sunk) + (li_8.nightw * 0.9)));
    } else {
        float _e545 = t_exit;
        if ((_e545 < scene_len_1)) {
            float w_up = clamp((-0.0 + rd_11.y), 0.0, 1.0);
            float window = smoothstep(0.35, 0.75, w_up);
            float _e554 = t_exit;
            vec3 pe = (ro_6 + (rd_11 * _e554));
            float _e567 = ts_fbm3_(vec3((pe.x * 0.07), (pe.z * 0.07), (time_10 * 0.9)), 3);
            vec3 skyc = ((mix(li_8.fogl, li_8.skyl, 0.6) * (0.75 + (0.9 * _e567))) + ((li_8.sunc * pow(clamp(dot(rd_11, li_8.L), 0.0, 1.0), 12.0)) * 1.4));
            float foamb = (smoothstep(0.52, 0.72, _e567) * 0.8);
            vec3 _e592 = ins;
            far_col = (mix((_e592 * 1.5), (skyc * (0.6 + (0.5 * day))), window) + (((vec3(0.75, 0.78, 0.7) * foamb) * (0.2 + (0.8 * day))) * (0.3 + (0.7 * window))));
        }
    }
    float _e621 = lw_1;
    bool _e625 = piece;
    vec3 trp = (_e625 ? (tr_7 * exp((vec3(-0.013, -0.011, -0.01) * _e621))) : tr_7);
    vec3 _e627 = far_col;
    vec3 _e629 = ins;
    out_1 = ((_e627 * trp) + (_e629 * (vec3(1.0) - trp)));
    vec3 _e636 = out_1;
    float _e637 = trf;
    vec3 _e639 = acc_1;
    out_1 = ((_e636 * _e637) + _e639);
    float e_5 = max(el_1, 0.0);
    vec3 _e643 = out_1;
    out_1 = (_e643 + ((vec3(1.5, 1.5, 1.45) * exp((-(e_5) / 0.075))) * (0.25 + (0.75 * day))));
    vec3 _e659 = out_1;
    return _e659;
}

vec4 ts_spray(vec3 ro_7, vec3 rd_12, float t0_1, float t1_1, float time_11, TsG g_21, TsLight li_9, float j_5) {
    float ta_1 = 0.0;
    float tb = 0.0;
    bool local_57 = false;
    bool local_58 = false;
    float tr_2 = 1.0;
    vec3 acc_2 = vec3(0.0);
    int i_21 = 0;
    float rise = 0.0;
    float lc = 0.0;
    float cut = 0.0;
    float s0_2 = dot(ro_7.xz, g_21.m);
    float rs_4 = dot(rd_12.xz, g_21.m);
    float _e14 = ts_front(time_11);
    ta_1 = t0_1;
    tb = t1_1;
    if ((abs(rs_4) > 0.0001)) {
        float ca_3 = (((_e14 - 330.0) - s0_2) / rs_4);
        float cb = (((_e14 + 300.0) - s0_2) / rs_4);
        float _e28 = ta_1;
        ta_1 = max(_e28, min(ca_3, cb));
        float _e31 = tb;
        tb = min(_e31, max(ca_3, cb));
    } else {
        if (!((s0_2 < (_e14 - 330.0)))) {
            local_57 = (s0_2 > (_e14 + 300.0));
        } else {
            local_57 = true;
        }
        bool _e44 = local_57;
        if (_e44) {
            return vec4(0.0, 0.0, 0.0, 1.0);
        }
    }
    if ((rd_12.y > 0.0001)) {
        float _e54 = tb;
        tb = min(_e54, ((472.0 - ro_7.y) / rd_12.y));
    } else {
        if ((rd_12.y < -0.0001)) {
            local_58 = (ro_7.y > 472.0);
        } else {
            local_58 = false;
        }
        bool _e68 = local_58;
        if (_e68) {
            float _e69 = ta_1;
            ta_1 = max(_e69, ((ro_7.y - 472.0) / -(rd_12.y)));
        } else {
            if ((ro_7.y > 472.0)) {
                return vec4(0.0, 0.0, 0.0, 1.0);
            }
        }
    }
    float _e83 = tb;
    float _e84 = ta_1;
    if ((_e83 <= _e84)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e91 = tb;
    float _e92 = ta_1;
    int n_5 = min(max((int(((_e91 - _e92) / 16.0)) + 4), 4), 18);
    float _e102 = tb;
    float _e103 = ta_1;
    float dt_3 = ((_e102 - _e103) / float(n_5));
    float jj = (0.5 + ((j_5 - 0.5) * 0.35));
    float _e119 = luminance(li_9.amb);
    vec3 ambn = vec3(_e119);
    vec3 lightc = (((ambn * 1.7) + (li_9.sunc * 0.62)) + (li_9.nightw * 2.2));
    bool loop_init_21 = true;
    while(true) {
        if (!loop_init_21) {
            int _e421 = i_21;
            i_21 = (_e421 + 1);
        }
        loop_init_21 = false;
        int _e133 = i_21;
        if ((_e133 < n_5)) {
        } else {
            break;
        }
        {
            float _e135 = ta_1;
            int _e136 = i_21;
            float t_16 = (_e135 + ((float(_e136) + jj) * dt_3));
            vec3 p_32 = (ro_7 + (rd_12 * t_16));
            float s_32 = dot(p_32.xz, g_21.m);
            float u_35 = dot(p_32.xz, g_21.n);
            float _e149 = ts_env(s_32, u_35, g_21);
            if ((_e149 < 0.12)) {
                continue;
            }
            float _e153 = ts_arr(s_32, u_35, g_21.sd);
            float tau_7 = (time_11 - _e153);
            float _e156 = ts_vel(s_32);
            float _e159 = ts_vel(s_32);
            float dc = (((TS_FACE / _e156) - tau_7) * _e159);
            rise = 1.0;
            lc = ((TS_A * _e149) - TS_SEA);
            if ((_e14 < -380.0)) {
                float _e172 = ts_rise(min(s_32, _e14), u_35, g_21.sd);
                rise = _e172;
                float _e175 = ts_env(min(s_32, _e14), u_35, g_21);
                lc = ((TS_A * _e175) - TS_SEA);
            }
            float _e179 = ts_surf_h(s_32, u_35, time_11, time_11, g_21);
            if ((p_32.y < _e179)) {
                continue;
            }
            float _e183 = ts_break(s_32, u_35, g_21.sd);
            float _e198 = rise;
            float tall = (((26.0 + (44.0 * (1.0 - smoothstep(-650.0, -120.0, s_32)))) * (0.55 + (0.45 * _e183))) * (0.2 + (0.8 * smoothstep(0.45, 1.0, _e198))));
            float _e208 = lc;
            float hc = max((p_32.y - _e208), 0.0);
            float _e236 = lc;
            float _e239 = lc;
            float plume = (((exp(-(pow((hc / tall), 1.6))) * smoothstep(-300.0, -60.0, (dc - (hc * 0.9)))) * (1.0 - smoothstep(0.0, (70.0 + (hc * 0.12)), (dc - (hc * 0.5))))) * smoothstep((0.6 * _e236), (0.97 * _e239), p_32.y));
            float _e245 = ts_ground(s_32, u_35);
            float over = (p_32.y - _e245);
            float skirt = (((smoothstep(-8.0, 6.0, over) * (1.0 - smoothstep(14.0, 72.0, over))) * exp((-(max(dc, 0.0)) / 120.0))) * smoothstep(-110.0, 0.0, dc));
            if (((plume + skirt) < 0.004)) {
                continue;
            }
            float _e287 = ts_fbm3_(vec3((u_35 * 0.012), ((p_32.y - (time_11 * 16.0)) * 0.016), (((s_32 - _e14) + (time_11 * 12.0)) * 0.012)), 3);
            float _e304 = ts_fbm3_(vec3((u_35 * 0.024), ((p_32.y - (time_11 * 30.0)) * 0.011), (((s_32 - _e14) + (time_11 * 34.0)) * 0.024)), 2);
            float _e316 = rise;
            float _e321 = rise;
            float dens_2 = ((((plume * 1.1) * smoothstep(0.4, 0.74, ((_e287 * 0.75) + (_e304 * 0.45)))) * smoothstep(0.3, 0.85, _e316)) + ((skirt * (0.26 + (0.5 * (1.0 - _e321)))) * smoothstep(0.3, 0.68, _e287)));
            if ((dens_2 < 0.001)) {
                continue;
            }
            float pn = smoothstep(240.0, 60.0, t_16);
            cut = 1.0;
            if ((pn > 0.0)) {
                float _e357 = ts_vn3_(vec3((u_35 * 0.19), ((p_32.y - (time_11 * 34.0)) * 0.14), ((s_32 + (time_11 * 20.0)) * 0.19)));
                cut = mix(1.0, (smoothstep(0.48, 0.66, _e357) * 0.75), pn);
            }
            float _e365 = cut;
            float ext = (((((dens_2 * _e365) * dt_3) * 0.024) * smoothstep(0.1, 0.3, _e149)) * smoothstep(0.0, 1.5, time_11));
            float a_25 = (1.0 - exp(-(ext)));
            float _e382 = lc;
            float _e385 = lc;
            float lit_1 = (0.5 + (0.6 * smoothstep((0.3 * _e382), (_e385 + 40.0), p_32.y)));
            vec3 _e394 = acc_2;
            float _e395 = tr_2;
            acc_2 = (_e394 + ((((_e395 * a_25) * lightc) * lit_1) * mix(vec3(0.62, 0.58, 0.52), vec3(0.86, 0.88, 0.88), smoothstep(_e245, (_e245 + 60.0), p_32.y))));
            float _e414 = tr_2;
            tr_2 = (_e414 * (1.0 - a_25));
            float _e418 = tr_2;
            if ((_e418 < 0.02)) {
                break;
            }
        }
    }
    vec3 _e424 = acc_2;
    float _e425 = tr_2;
    return vec4(_e424, _e425);
}

vec4 ts_tails(vec3 ro_8, vec3 rd_13, float t1_2, float tmore, float time_12, TsG g_22, TsLight li_10) {
    bool local_59 = false;
    float tr_3 = 1.0;
    vec3 acc_3 = vec3(0.0);
    int i_22 = 0;
    bool local_60 = false;
    bool local_61 = false;
    bool local_62 = false;
    bool local_63 = false;
    bool local_64 = false;
    bool local_65 = false;
    float rs_5 = dot(rd_13.xz, g_22.m);
    float s0_3 = dot(ro_8.xz, g_22.m);
    if (!((rs_5 > -0.12))) {
        float _e18 = ts_front(time_12);
        local_59 = (s0_3 < _e18);
    } else {
        local_59 = true;
    }
    bool _e21 = local_59;
    if (_e21) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e29 = ts_front(time_12);
    float k0_ = floor((_e29 / 58.0));
    float _e34 = luminance(li_10.amb);
    vec3 ambn_1 = mix(li_10.amb, vec3(_e34), 0.7);
    vec3 lightc_1 = (((ambn_1 * 1.7) + (li_10.sunc * 0.75)) + (li_10.nightw * 2.4));
    bool loop_init_22 = true;
    while(true) {
        if (!loop_init_22) {
            int _e435 = i_22;
            i_22 = (_e435 + 1);
        }
        loop_init_22 = false;
        int _e55 = i_22;
        if ((_e55 < 4)) {
        } else {
            break;
        }
        {
            int _e58 = i_22;
            float k_14 = (k0_ - float(_e58));
            float sr = (k_14 * 58.0);
            float t_17 = (((sr - s0_3) - (0.4 * ro_8.y)) / (rs_5 - (0.4 * rd_13.y)));
            if (!((t_17 <= 0.5))) {
                local_60 = (t_17 > (t1_2 + tmore));
            } else {
                local_60 = true;
            }
            bool _e80 = local_60;
            if (!(_e80)) {
                local_61 = (t_17 > 460.0);
            } else {
                local_61 = true;
            }
            bool _e87 = local_61;
            if (_e87) {
                continue;
            }
            vec3 p_33 = (ro_8 + (rd_13 * t_17));
            float u_36 = dot(p_33.xz, g_22.n);
            float ci_1 = floor((u_36 / 120.0));
            float cu_2 = (((ci_1 + 0.38) + (0.24 * fract(((ci_1 * 0.61803) + (k_14 * 0.4142))))) * 120.0);
            uint _e119 = pcg((uint((int(k_14) + 8192)) * 104729u));
            uint _e121 = pcg(((uint((int(ci_1) + 8192)) * 7919u) ^ _e119));
            vec3 r_17 = (vec3(float((_e121 & 1023u)), float(((_e121 >> 10u) & 1023u)), float(((_e121 >> 20u) & 1023u))) / vec3(1024.0));
            vec2 _e139 = ts_map(sr, cu_2);
            float _e150 = ts_ground((sr + 20.0), cu_2);
            float _e153 = ts_ground((sr - 20.0), cu_2);
            if (!((r_17.z > (0.3 + (0.6 * clamp((((_e139.x * 1.4) + (_e139.y * 2.0)) + ((_e150 - _e153) * 0.06)), 0.0, 1.0)))))) {
                float _e167 = ts_env(sr, cu_2, g_22);
                local_62 = (_e167 < 0.3);
            } else {
                local_62 = true;
            }
            bool _e171 = local_62;
            if (_e171) {
                continue;
            }
            float _e173 = ts_arr(sr, cu_2, g_22.sd);
            float _e177 = ts_ground(sr, cu_2);
            float _e178 = ts_toe(sr, cu_2, _e177, g_22);
            float age = (((time_12 - _e173) - 0.15) - _e178);
            if (!((age <= 0.0))) {
                local_63 = (age > 4.2);
            } else {
                local_63 = true;
            }
            bool _e188 = local_63;
            if (_e188) {
                continue;
            }
            float _e189 = ts_ground(sr, cu_2);
            float hg_3 = (p_33.y - _e189);
            float _e194 = ts_ground((sr + 20.0), cu_2);
            float _e197 = ts_ground((sr - 20.0), cu_2);
            float hit_1 = clamp((((_e194 - _e197) / 40.0) * 2.6), 0.0, 1.0);
            float hb = (((38.0 + ((96.0 * r_17.x) * r_17.x)) + (70.0 * hit_1)) * sqrt(min((age / 0.8), 1.0)));
            float climb = max(hg_3, 0.0);
            float lean_1 = ((r_17.y - 0.5) * 0.7);
            float fan = (((u_36 - cu_2) / (climb + 5.0)) - lean_1);
            float width = (0.62 * (0.55 + (0.45 * min(age, 1.4))));
            if (!((abs(fan) > width))) {
                local_64 = (hg_3 > (hb * 1.9));
            } else {
                local_64 = true;
            }
            bool _e249 = local_64;
            if (!(_e249)) {
                local_65 = (hg_3 < -11.0);
            } else {
                local_65 = true;
            }
            bool _e256 = local_65;
            if (_e256) {
                continue;
            }
            float _e272 = ts_fbm3_(vec3(((fan * 7.0) + (r_17.z * 9.0)), ((climb - (time_12 * 46.0)) * 0.022), (k_14 * 1.7)), 3);
            float _e284 = ts_fbm3_(vec3((fan * 26.0), ((climb - (time_12 * 70.0)) * 0.07), (k_14 * 3.1)), 3);
            float fray = ((hg_3 / max(hb, 1.0)) + ((_e272 - 0.5) * 0.8));
            float body_1 = ((1.0 - smoothstep(0.35, 1.0, (abs(fan) / width))) * smoothstep(-3.0, 8.0, (hg_3 + (8.0 * (_e272 - 0.5)))));
            float top_2 = (1.0 - smoothstep(0.55, 1.02, fray));
            float jets = smoothstep(0.42, 0.56, ((((_e272 * 0.62) + (_e284 * 0.5)) - ((0.5 * (abs(fan) / width)) * (abs(fan) / width))) + 0.16));
            vec2 dp_1 = vec2(((u_36 * 5.3) + (13.0 * _e284)), (((p_33.y - (time_12 * 60.0)) * 2.4) + (19.0 * _e272)));
            vec3 _e347 = ts_vnd(dp_1);
            float drops = (((smoothstep(0.72, 0.8, _e347.z) * smoothstep(0.42, 0.56, _e284)) * (1.0 - smoothstep(0.75, 1.5, fray))) * smoothstep(0.3, 0.8, fray));
            float fade_1 = (1.0 - smoothstep(1.3, 4.0, age));
            float edge_1 = smoothstep(0.5, 0.36, abs((((u_36 / 120.0) - ci_1) - 0.5)));
            float a_26 = (((edge_1 * (1.0 - smoothstep(240.0, 450.0, t_17))) * (1.0 - smoothstep((t1_2 + (0.2 * tmore)), (t1_2 + tmore), t_17))) * clamp(((fade_1 * body_1) * (((top_2 * jets) * 0.95) + (drops * 0.55))), 0.0, 1.0));
            if ((a_26 > 0.003)) {
                vec3 c_34 = (lightc_1 * mix(vec3(0.46, 0.41, 0.34), vec3(0.93, 0.93, 0.91), (smoothstep(0.32, 0.62, _e284) * (0.45 + (0.55 * clamp((hg_3 / 30.0), 0.0, 1.0))))));
                vec3 _e426 = acc_3;
                float _e427 = tr_3;
                acc_3 = (_e426 + ((_e427 * a_26) * c_34));
                float _e431 = tr_3;
                tr_3 = (_e431 * (1.0 - a_26));
            }
        }
    }
    vec3 _e438 = acc_3;
    float _e439 = tr_3;
    return vec4(_e438, _e439);
}

float ts_dim(float cs_1, float time_13) {
    float _e2 = ts_front(time_13);
    float dist = (cs_1 - _e2);
    return ((((0.5 * smoothstep(0.2, 2.2, time_13)) + (0.34 * (1.0 - smoothstep(30.0, 620.0, dist)))) * (1.0 - (0.5 * smoothstep(130.0, 500.0, -(dist))))) * (1.0 - smoothstep(33.0, 41.0, time_13)));
}

float ts_closed(float y_2, float s_22, float u_20, float time_14, TsG g_23) {
    float _e6 = ts_env(s_22, u_20, g_23);
    float a_27 = (TS_A * _e6);
    float x_14 = pow(clamp(((y_2 + TS_SEA) / max(a_27, 1.0)), 0.0, 1.0), 0.5882353);
    float _e19 = ts_arr(s_22, u_20, g_23.sd);
    float _e23 = ts_vel(s_22);
    return ((time_14 - _e19) - ((x_14 * TS_FACE) / _e23));
}

vec3 ts_face_d(vec2 uv_6, vec2 du, vec3 rel) {
    float _e5 = depth_at((uv_6 + du));
    vec3 _e6 = world_offset((uv_6 + du), _e5);
    vec3 a_28 = (_e6 - rel);
    float _e10 = depth_at((uv_6 - du));
    vec3 _e11 = world_offset((uv_6 - du), _e10);
    vec3 b_15 = (rel - _e11);
    return ((dot(a_28, a_28) < dot(b_15, b_15)) ? a_28 : b_15);
}

vec4 ts_mirror(vec3 rel_1, vec3 r_6) {
    float t_11 = 0.7;
    int i_23 = 0;
    bool local_66 = false;
    bool local_67 = false;
    bool local_68 = false;
    bool local_69 = false;
    bool local_70 = false;
    bool loop_init_23 = true;
    while(true) {
        if (!loop_init_23) {
            int _e95 = i_23;
            i_23 = (_e95 + 1);
        }
        loop_init_23 = false;
        int _e6 = i_23;
        if ((_e6 < 12)) {
        } else {
            break;
        }
        {
            float _e9 = t_11;
            vec3 p_34 = (rel_1 + (r_6 * _e9));
            vec3 _e12 = project_rel(p_34);
            if (!((_e12.z < 0.0))) {
                local_66 = (_e12.x < 0.0);
            } else {
                local_66 = true;
            }
            bool _e23 = local_66;
            if (!(_e23)) {
                local_67 = (_e12.x > 1.0);
            } else {
                local_67 = true;
            }
            bool _e31 = local_67;
            if (!(_e31)) {
                local_68 = (_e12.y < 0.0);
            } else {
                local_68 = true;
            }
            bool _e39 = local_68;
            if (!(_e39)) {
                local_69 = (_e12.y > 1.0);
            } else {
                local_69 = true;
            }
            bool _e47 = local_69;
            if (_e47) {
                break;
            }
            float _e49 = depth_at(_e12.xy);
            bool _e50 = is_sky(_e49);
            if (!(_e50)) {
                float lp_1 = length(p_34);
                vec3 _e54 = world_offset(_e12.xy, _e49);
                float over_1 = (lp_1 - length(_e54));
                if ((over_1 > 0.0)) {
                    float _e61 = t_11;
                    local_70 = (over_1 < ((_e61 * 0.75) + 1.0));
                } else {
                    local_70 = false;
                }
                bool _e68 = local_70;
                if (_e68) {
                    float e_6 = min(min(_e12.x, (1.0 - _e12.x)), min(_e12.y, (1.0 - _e12.y)));
                    vec4 _e84 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e12.xy), 0.0);
                    vec3 _e86 = srgb_to_linear(_e84.xyz);
                    return vec4(_e86, smoothstep(0.0, 0.06, e_6));
                }
            }
            float _e91 = t_11;
            t_11 = (_e91 * 1.55);
        }
    }
    return vec4(0.0);
}

vec3 ts_wet(vec3 col, vec3 pl, vec3 rel_2, vec2 uv_7, vec3 rd_14, float time_15, float reach, TsG g_24, TsLight li_11) {
    vec3 nrm_2 = vec3(0.0);
    vec3 c_17 = vec3(0.0);
    vec4 _e11 = _group_0_binding_4_fs.resolution;
    vec2 px_7 = _e11.zw;
    vec3 _e16 = ts_face_d(uv_7, vec2(0.0, px_7.y), rel_2);
    vec3 _e20 = ts_face_d(uv_7, vec2(px_7.x, 0.0), rel_2);
    nrm_2 = normalize(cross(_e16, _e20));
    vec3 _e24 = nrm_2;
    if ((dot(_e24, rd_14) > 0.0)) {
        vec3 _e28 = nrm_2;
        nrm_2 = -(_e28);
    }
    float _e31 = nrm_2.y;
    float top_3 = smoothstep(0.5, 0.8, _e31);
    float dist_1 = length(rel_2);
    float fine = (1.0 - smoothstep(60.0, 220.0, dist_1));
    float _e41 = anchor_x();
    float _e43 = anchor_z();
    vec3 wp_1 = (pl + vec3(fract(_e41), 0.0, fract(_e43)));
    float _e51 = nrm_2.x;
    float _e54 = nrm_2.z;
    float across = ((abs(_e51) > abs(_e54)) ? wp_1.z : wp_1.x);
    vec2 tx = ((floor(((((top_3 > 0.5) ? wp_1.xz : vec2(across, wp_1.y)) * 16.0) + vec2(0.002))) + vec2(0.5)) / vec2(16.0));
    float s_33 = ((top_3 > 0.5) ? dot(tx, g_24.m) : tx.x);
    float u_37 = ((top_3 > 0.5) ? dot(tx, g_24.n) : tx.y);
    uint _e102 = pcg(uint(int(floor((tx.y * 16.0)))));
    uint _e104 = pcg(((uint(int(floor((tx.x * 16.0)))) * 2654435761u) ^ _e102));
    float grain = (((float((_e104 & 65535u)) / 65536.0) - 0.5) * (1.0 - smoothstep(25.0, 70.0, dist_1)));
    float ps = dot(pl.xz, g_24.m);
    float pu = dot(pl.xz, g_24.n);
    float _e124 = ts_ground(ps, pu);
    float _e127 = ts_ground((ps + 10.0), pu);
    float _e131 = ts_ground(ps, (pu + 10.0));
    float level = (1.0 - smoothstep(0.1, 0.3, (length(vec2((_e127 - _e124), (_e131 - _e124))) / 10.0)));
    float lowest = (1.0 - smoothstep(1.2, 2.8, (pl.y - _e124)));
    float _e158 = fvnoise((vec2((s_33 * 0.021), (u_37 * 0.034)) + vec2(3.1, 7.7)));
    float wob = (_e158 - 0.5);
    float _e172 = fvnoise(vec2(((s_33 * 0.06) + (4.0 * wob)), ((u_37 * 0.095) - (3.0 * wob))));
    float _e182 = fvnoise((vec2((s_33 * 0.21), (u_37 * 0.26)) + vec2(11.0, 5.0)));
    float blot = clamp((((0.65 * _e172) + (0.35 * _e182)) + (0.1 * grain)), 0.0, 1.0);
    float height = abs((fract((pl.y + 0.5)) - 0.5));
    float on_block = (1.0 - smoothstep(0.03, 0.05, (height - (0.05 * clamp((dist_1 / 400.0), 0.0, 1.0)))));
    float land = mix(1.0, max(on_block, smoothstep(250.0, 400.0, dist_1)), top_3);
    float pool = (((((smoothstep(0.585, 0.615, (blot + (0.09 * (level - 1.0)))) * top_3) * level) * lowest) * on_block) * (1.0 - smoothstep(180.0, 340.0, dist_1)));
    float dry = clamp((((blot * 1.1) - 0.05) + (0.45 * pool)), 0.0, 1.0);
    float k_15 = (((1.0 - smoothstep((33.0 + (6.0 * dry)), (35.5 + (6.0 * dry)), time_15)) * smoothstep(0.0, 5.0, (reach + (3.0 * (_e182 - 0.3))))) * land);
    float _e268 = fvnoise(vec2((s_33 * 0.03), (u_37 * 0.05)));
    float _e280 = fvnoise(vec2(((u_37 * 0.6) + (6.0 * _e268)), ((s_33 + (time_15 * 9.0)) * 0.05)));
    float rtop = (smoothstep(0.93, 0.985, ((1.0 - abs(((2.0 * _e280) - 1.0))) + (0.05 * grain))) * mix(1.0, 0.25, level));
    float _e306 = fvnoise(vec2((s_33 * 0.8), ((u_37 + (time_15 * 7.0)) * 0.09)));
    float rside = (smoothstep(0.6, 0.68, (_e306 + (0.12 * grain))) * (1.0 - smoothstep(20.0, 70.0, dist_1)));
    float rill = ((mix((rside * 0.7), rtop, top_3) * fine) * (1.0 - pool));
    float _e326 = luminance(col);
    vec3 deep_1 = max((vec3(_e326) + ((col - vec3(_e326)) * 1.3)), vec3(0.0));
    float soak = (mix(0.74, 0.5, smoothstep(0.34, 0.6, (blot + (0.3 * grain)))) * mix(1.0, 0.72, rill));
    vec3 tint_1 = vec3((soak * 1.03), soak, (soak * 0.92));
    c_17 = mix(col, (deep_1 * tint_1), k_15);
    vec3 _e357 = nrm_2;
    float nv = clamp(dot(_e357, -(rd_14)), 0.0, 1.0);
    float fr_2 = pow((1.0 - nv), 5.0);
    vec3 _e365 = nrm_2;
    vec3 refl_2 = reflect(rd_14, _e365);
    vec3 _e372 = ts_skyr(vec3(refl_2.x, abs(refl_2.y), refl_2.z), li_11);
    float sheen = ((((0.02 + (0.13 * fr_2)) * (0.35 + (0.65 * level))) * (0.55 + (0.9 * clamp((grain + (_e182 * 0.6)), 0.0, 1.0)))) * top_3);
    vec3 _e392 = c_17;
    c_17 = (_e392 + ((_e372 * sheen) * k_15));
    vec3 _e396 = c_17;
    c_17 = (_e396 + (((_e372 * rill) * (0.03 + (0.16 * fr_2))) * k_15));
    float pk = (pool * k_15);
    if ((pk > 0.003)) {
        float _e418 = fvnoise(vec2(((wp_1.x * 1.3) + (time_15 * 0.5)), (wp_1.z * 1.3)));
        float _e429 = fvnoise(vec2((wp_1.x * 1.3), ((wp_1.z * 1.3) - (time_15 * 0.4))));
        vec2 tr_8 = (vec2(_e418, _e429) - vec2(0.5));
        vec3 rn = normalize(vec3((tr_8.x * 0.05), 1.0, (tr_8.y * 0.05)));
        vec3 rr_1 = reflect(rd_14, rn);
        vec4 _e444 = ts_mirror(rel_2, rr_1);
        vec3 _e445 = ts_skyr(rr_1, li_11);
        vec3 seen = mix(_e445, _e444.xyz, _e444.w);
        float f_16 = (0.03 + (0.97 * pow((1.0 - clamp(dot(rn, -(rd_14)), 0.0, 1.0)), 5.0)));
        vec3 _e460 = c_17;
        vec3 under_1 = (_e460 * vec3(0.55, 0.5, 0.42));
        vec3 _e466 = c_17;
        c_17 = mix(_e466, mix(under_1, seen, clamp((f_16 + 0.12), 0.0, 1.0)), pk);
        vec3 _e472 = c_17;
        c_17 = (_e472 + ((((li_11.sunc * pow(clamp(dot(rr_1, li_11.L), 0.0, 1.0), 400.0)) * 1.6) * pk) * (1.0 - _e444.w)));
    }
    vec3 _e488 = c_17;
    return _e488;
}

vec4 tsunami(StageIn in_1) {
    vec2 uv_8 = vec2(0.0);
    vec3 col_1 = vec3(0.0);
    TsLight li_12 = TsLight(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, vec3(0.0));
    bool local_71 = false;
    float sh = 0.0;
    bool local_72 = false;
    bool local_73 = false;
    float t_front = 0.0;
    float hg_2 = 0.0;
    float hgs = 10000.0;
    bool local_74 = false;
    vec3 sf_c = vec3(0.0);
    float a_12 = 1.0;
    vec3 under = vec3(0.0);
    float t_see = 0.0;
    uv_8 = in_1.uv;
    float _e3 = now();
    float _e4 = intensity_v();
    vec4 _e7 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e7.xyz;
    vec2 _e9 = anchor_xz();
    float _e10 = block_y();
    float gy_2 = (_e10 + 1.0);
    vec3 _e17 = camera_rest();
    vec3 C = ((vec3(_e9.x, gy_2, _e9.y) - cam_1) - _e17);
    TsG _e19 = ts_geo();
    vec3 ro_10 = -(C);
    ts_cam = ro_10;
    float cs_3 = dot(ro_10.xz, _e19.m);
    float cu0_ = dot(ro_10.xz, _e19.n);
    float _e28 = ts_f(ro_10, _e3, _e19);
    bool inw = (_e28 < 0.0);
    float _e32 = ts_closed(ro_10.y, cs_3, cu0_, _e3, _e19);
    if (inw) {
        float ee = max(_e32, 0.0);
        float _e38 = _group_0_binding_4_fs.resolution.x;
        float _e42 = _group_0_binding_4_fs.resolution.w;
        float aspect = (_e38 * _e42);
        float ang_7 = ((((0.62 * sin(((ee * 3.1) + 0.5))) * exp((-(ee) / 1.1))) + (0.05 * sin((_e3 * 1.1)))) + (0.03 * sin(((_e3 * 2.3) + 1.0))));
        float zoom = ((1.0 - ((0.14 * exp((-(ee) / 1.4))) * (0.5 + (0.5 * sin(((ee * 7.0) + 1.0)))))) - 0.03);
        vec2 _e90 = uv_8;
        vec2 c_35 = ((_e90 - vec2(0.5)) * vec2(aspect, 1.0));
        vec2 r_18 = (vec2(((c_35.x * cos(ang_7)) - (c_35.y * sin(ang_7))), ((c_35.x * sin(ang_7)) + (c_35.y * cos(ang_7)))) * zoom);
        uv_8 = ((r_18 / vec2(aspect, 1.0)) + vec2(0.5));
    }
    vec2 _e119 = uv_8;
    float _e120 = depth_at(_e119);
    bool _e121 = is_sky(_e120);
    vec2 _e122 = uv_8;
    vec3 _e125 = world_offset(_e122, (_e121 ? 0.5 : _e120));
    float scene_len_2 = (!(_e121) ? length(_e125) : 1000000000.0);
    vec2 _e130 = uv_8;
    vec3 _e132 = world_offset(_e130, RAY_DEPTH);
    vec3 rd_15 = normalize(_e132);
    vec2 _e136 = uv_8;
    vec4 _e138 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e136), 0.0);
    vec3 _e140 = srgb_to_linear(_e138.xyz);
    col_1 = _e140;
    vec4 _e144 = _group_0_binding_4_fs.sun;
    vec3 sun = _e144.xyz;
    li_12.day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    li_12.L = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    vec4 _e184 = _group_0_binding_4_fs.sky_color;
    vec3 _e186 = srgb_to_linear(_e184.xyz);
    li_12.skyl = _e186;
    vec4 _e190 = _group_0_binding_4_fs.fog_color;
    vec3 _e192 = srgb_to_linear(_e190.xyz);
    li_12.fogl = _e192;
    vec3 _e199 = li_12.skyl;
    float _e206 = li_12.day;
    li_12.amb = mix(vec3(0.02, 0.025, 0.035), ((_e199 * 0.6) + vec3(0.03)), _e206);
    li_12.sunc = ((mix(vec3(1.25, 1.18, 1.05), vec3(1.4, 0.62, 0.3), warm) * sun_up) + (vec3(0.05, 0.07, 0.11) * (1.0 - sun_up)));
    float _e233 = li_12.day;
    li_12.nightw = (vec3(0.03, 0.045, 0.075) * (1.0 - smoothstep(0.1, 0.55, _e233)));
    uvec2 pj = uvec2(floor(in_1.position.xy));
    uint _e254 = pcg(((pj.y * 2246822507u) ^ uint((_e3 * 60.0))));
    uint _e256 = pcg(((pj.x * 2654435761u) ^ _e254));
    float j_8 = (float((_e256 & 65535u)) / 65536.0);
    float _e262 = ts_front(_e3);
    float _e263 = ts_dim(cs_3, _e3);
    vec3 _e266 = li_12.skyl;
    li_12.skyl = (_e266 * (1.0 - (0.55 * _e263)));
    vec3 _e274 = li_12.fogl;
    li_12.fogl = (_e274 * (1.0 - (0.6 * _e263)));
    vec3 _e282 = li_12.amb;
    li_12.amb = (_e282 * (1.0 - (0.5 * _e263)));
    if (_e121) {
        float tow = clamp((0.5 - (0.5 * dot(rd_15.xz, _e19.m))), 0.0, 1.0);
        float band = ((0.5 + (0.5 * tow)) * (1.0 - smoothstep(0.0, (0.5 + (0.35 * _e263)), (rd_15.y - (0.15 * tow)))));
        vec3 _e313 = col_1;
        float _e314 = luminance(_e313);
        float _e337 = ts_fbm3_(vec3((((rd_15.x * 2.2) / (abs(rd_15.y) + 0.25)) + (_e3 * 0.02)), ((rd_15.z * 2.2) / (abs(rd_15.y) + 0.25)), 1.0), 4);
        vec3 storm = ((vec3(0.2, 0.235, 0.26) * (_e314 + 0.05)) * (1.4 + (1.7 * _e337)));
        vec3 _e350 = col_1;
        col_1 = mix(_e350, (storm * 0.62), (clamp((_e263 * 1.25), 0.0, 1.0) * (0.6 + (0.4 * band))));
    } else {
        vec3 _e362 = col_1;
        float _e363 = luminance(_e362);
        vec3 _e364 = col_1;
        vec3 _e366 = col_1;
        col_1 = mix(_e364, (mix(vec3(_e363), _e366, 0.6) * vec3(0.62, 0.68, 0.76)), clamp((_e263 * 1.35), 0.0, 1.0));
        vec3 pl_1 = (ro_10 + _e125);
        float ps_1 = dot(pl_1.xz, _e19.m);
        float ahead = (ps_1 - (_e262 + 0.0));
        if ((ahead > -60.0)) {
            local_71 = (ahead < 900.0);
        } else {
            local_71 = false;
        }
        bool _e392 = local_71;
        if (_e392) {
            vec3 _e394 = li_12.L;
            float Ls = dot(_e394.xz, _e19.m);
            if ((Ls < -0.02)) {
                float tc_2 = ((ahead + 60.0) / -(Ls));
                float _e411 = ts_env((ps_1 - ahead), dot(pl_1.xz, _e19.n), _e19);
                float top_4 = (((TS_A * _e411) - TS_SEA) + 20.0);
                float _e424 = li_12.L.y;
                sh = (1.0 - smoothstep((top_4 - 40.0), (top_4 + 40.0), (pl_1.y + (tc_2 * _e424))));
            }
            float close = (1.0 - smoothstep(0.0, 170.0, ahead));
            float _e435 = sh;
            float _e442 = li_12.day;
            float dark = (max((_e435 * 0.72), (close * 0.55)) * (0.4 + (0.6 * _e442)));
            vec3 _e448 = col_1;
            col_1 = (_e448 * (1.0 - dark));
        }
        float pu_1 = dot(pl_1.xz, _e19.n);
        float _e456 = ts_arr(ps_1, pu_1, _e19.sd);
        float tau_p = (_e3 - _e456);
        float _e459 = ts_env(ps_1, pu_1, _e19);
        float reach_4 = (((TS_A * _e459) - TS_SEA) - pl_1.y);
        if ((tau_p > 1.0)) {
            local_72 = (reach_4 > -3.0);
        } else {
            local_72 = false;
        }
        bool _e472 = local_72;
        if (_e472) {
            local_73 = (_e3 < 41.5);
        } else {
            local_73 = false;
        }
        bool _e478 = local_73;
        if (_e478) {
            vec3 _e479 = col_1;
            vec2 _e480 = uv_8;
            TsLight _e481 = li_12;
            vec3 _e482 = ts_wet(_e479, pl_1, _e125, _e480, rd_15, _e3, reach_4, _e19, _e481);
            col_1 = _e482;
        }
    }
    if (inw) {
        TsLight _e483 = li_12;
        vec3 _e484 = ts_under(ro_10, rd_15, scene_len_2, _e140, _e3, _e32, _e19, _e483, j_8, _e121);
        col_1 = _e484;
        vec3 _e485 = col_1;
        vec3 _e489 = linear_to_srgb(max(_e485, vec3(0.0)));
        return vec4(_e489, 1.0);
    }
    TsHit _e495 = ts_march(ro_10, rd_15, 0.0, min(scene_len_2, 6000.0), _e3, _e19, j_8);
    t_front = min(scene_len_2, 6000.0);
    if (_e495.hit) {
        t_front = _e495.t;
        vec3 pw = (ro_10 + (rd_15 * _e495.t));
        float _e511 = ts_ground(dot(pw.xz, _e19.m), dot(pw.xz, _e19.n));
        float hg0_ = (pw.y - _e511);
        hg_2 = hg0_;
        if (!(_e121)) {
            local_74 = (rd_15.y < -0.02);
        } else {
            local_74 = false;
        }
        bool _e523 = local_74;
        if (_e523) {
            hgs = (max((scene_len_2 - _e495.t), 0.0) * -(rd_15.y));
        }
        float ps_h = dot(pw.xz, _e19.m);
        float _e535 = ts_vel(ps_h);
        float trh = (TS_FACE / _e535);
        float _e537 = ts_x(_e3, ps_h, _e19);
        float _e549 = ts_arr(ps_h, dot(pw.xz, _e19.n), _e19.sd);
        float dr_2 = max(smoothstep(0.0, 0.12, _e537), smoothstep((trh + 0.8), (trh + 3.0), (_e3 - _e549)));
        if ((dr_2 < 1.0)) {
            TsLight _e559 = li_12;
            float _e560 = hg_2;
            vec3 _e561 = ts_surface(pw, rd_15, _e495.t, _e3, _e19, _e559, _e560, j_8);
            sf_c = _e561;
        }
        if ((dr_2 > 0.0)) {
            vec3 _e564 = sf_c;
            TsLight _e566 = li_12;
            float _e567 = hgs;
            vec3 _e568 = ts_torrent(pw, rd_15, _e495.t, _e3, _e19, _e566, _e567);
            sf_c = mix(_e564, _e568, dr_2);
        }
        vec3 _e572 = col_1;
        under = _e572;
        if (!(_e121)) {
            float path = max((scene_len_2 - _e495.t), 0.0);
            a_12 = (1.0 - exp((-(path) / 5.0)));
            vec3 _e585 = col_1;
            under = (_e585 * exp((vec3(-0.1, -0.12, -0.16) * path)));
        }
        vec3 _e593 = under;
        vec3 _e594 = sf_c;
        float _e595 = a_12;
        col_1 = mix(_e593, _e594, _e595);
        TsLight _e610 = li_12;
        TsPieceHit _e611 = ts_deb_ext(ro_10, rd_15, (ro_10 + (rd_15 * (_e495.t - min((0.7 / max(-(rd_15.y), 0.01)), 7.0)))), _e495.t, _e3, _e19, _e610);
        t_see = _e495.t;
        if (_e611.hit) {
            float sunk_1 = clamp((1.0 - exp(((-(max((_e611.t - _e495.t), 0.0)) * -(rd_15.y)) * 2.4))), 0.0, 1.0);
            vec3 _e631 = col_1;
            col_1 = mix(_e611.rgb, _e631, sunk_1);
            t_see = _e611.t;
        }
        float _e634 = t_see;
        float haze_1 = (1.0 - exp((-(_e634) * 0.00013)));
        vec3 _e641 = col_1;
        vec3 _e643 = li_12.fogl;
        col_1 = mix(_e641, ((_e643 * 0.72) * (1.0 - (0.5 * _e263))), (haze_1 * 0.75));
    }
    float _e654 = t_front;
    TsLight _e659 = li_12;
    vec4 _e660 = ts_tails(ro_10, rd_15, _e654, (_e495.hit ? 70.0 : 0.0), _e3, _e19, _e659);
    vec3 _e661 = col_1;
    col_1 = ((_e661 * _e660.w) + _e660.xyz);
    float _e667 = t_front;
    TsLight _e668 = li_12;
    vec4 _e669 = ts_spray(ro_10, rd_15, 0.0, _e667, _e3, _e19, _e668, j_8);
    vec3 _e670 = col_1;
    col_1 = ((_e670 * _e669.w) + _e669.xyz);
    vec3 _e675 = col_1;
    vec3 _e679 = linear_to_srgb(max(_e675, vec3(0.0)));
    return vec4(_e679, 1.0);
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    vec4 _e1 = tsunami(in_);
    _fs2p_location0 = _e1;
    return;
}

