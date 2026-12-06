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
struct PlChunk {
    vec3 p;
    vec3 v;
    float s;
    float live;
};
struct PlCol {
    float a;
    vec3 C;
    float hc;
    float Rt;
    float rt;
    float st;
    vec3 sr;
    vec3 ring;
    vec3 surge;
    vec3 lo;
    vec3 hi;
};
struct PlOut {
    vec4 c;
    vec4 e;
};
struct RdHit {
    float t;
    float cov;
    vec3 q;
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
const float PL_SEEN = 1.0;
const float PL_HIT = 7.0;
const float PL_BURST = 0.0;
const float PL_LEN = 60.0;
const float PL_FADE = 8.0;
const float PL_SOFT0_ = 5.0;
const float PL_SOFT1_ = 10.0;
const float PL_CHURN = 7.0;
const float PL_V = 343.0;
const uint PL_P = 16u;
const uint PL_HF = 1024u;
const int PL_DEBRIS = 256;
const uint PL_DB = 10496u;
const uint PL_DW = 10u;
const float PL_DM = 26.0;
const float PL_S = 0.85;
const float RD_R = 6.3;
const float RD_L = 171.0;
const float RD_NOSE = 16.0;
const float RD_DOWN = 40.0;
const float RD_TOP_END = 80.0;
const float RD_LET_GO = 1.8;
const float RD_SINK = 0.12;
const float RD_FLOOR = -50.0;
const float RD_RIP_V = 190.0;
const float RD_RIP_L = 19.0;
const float RD_JV = 190.0;
const float RD_JG = 60.0;
const vec3 RD_GOLD = vec3(1.0, 0.8, 0.5);
const vec3 RD_WGOLD = vec3(1.0, 0.88, 0.64);
const int RD_IF_STYLE = 1;
const float RD_IF_CATCH = 0.35;
const float RD_IF_JUMP = 0.08;
const float RD_IF_END = 1.6;
const vec3 RD_IF_ROD = vec3(0.05, 0.045, 0.05);

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

vec2 pl_px = vec2(0.0);

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_22 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_22.x | (c_22.y << 8u)) | (c_22.z << 16u)) | (c_22.w << 24u));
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
    float f = _group_0_binding_4_fs.view_params.y;
    return ((n_3 * f) / ((depth_1 * (f - n_3)) + n_3));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_26 = (_e16 * ndc);
    return (p_26.xyz / vec3(p_26.w));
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
    vec3 lo_3 = (c_1 / vec3(12.92));
    vec3 hi_3 = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi_3, lo_3, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_4 = (c_2 * 12.92);
    vec3 hi_4 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_4, lo_4, lessThanEqual(c_2, vec3(0.0031308)));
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
    int i_23 = int((_e5 + 0.5));
    if ((i_23 <= 0)) {
        return c_3;
    }
    switch(i_23) {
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
    vec2 i_24 = floor(p_2);
    vec2 f_1 = fract(p_2);
    vec2 u_6 = ((f_1 * f_1) * (vec2(3.0) - (2.0 * f_1)));
    float _e10 = hash21_(i_24);
    float _e15 = hash21_((i_24 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_24 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_24 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_6.x), mix(_e20, _e25, u_6.x), u_6.y);
}

float fbm(vec2 p_3) {
    vec2 o_6 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_6);
    vec2 q2_ = ((q1_ * 2.03) + o_6);
    vec2 q3_ = ((q2_ * 2.03) + o_6);
    vec2 q4_ = ((q3_ * 2.03) + o_6);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_25 = floor(p_4);
    vec3 f_2 = fract(p_4);
    vec3 u_7 = ((f_2 * f_2) * (vec3(3.0) - (2.0 * f_2)));
    float _e10 = hash31_(i_25);
    float _e16 = hash31_((i_25 + vec3(1.0, 0.0, 0.0)));
    float a_16 = mix(_e10, _e16, u_7.x);
    float _e24 = hash31_((i_25 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_25 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_7.x);
    float _e38 = hash31_((i_25 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_25 + vec3(1.0, 0.0, 1.0)));
    float c_23 = mix(_e38, _e44, u_7.x);
    float _e52 = hash31_((i_25 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_25 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_7.x);
    return mix(mix(a_16, b_8, u_7.y), mix(c_23, d_7, u_7.y), u_7.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_11 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_6 = ((q_11 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_11);
    float _e22 = vnoise3_(r_6);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_5 = ((x * 747796405u) + 2891336453u);
    uint w_4 = (((s_5 >> ((s_5 >> 28u) + 4u)) ^ s_5) * 277803737u);
    return ((w_4 >> 22u) ^ w_4);
}

float fh21_(vec2 p_6) {
    uvec2 q_12 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_12.y);
    uint _e8 = pcg((q_12.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_13 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_13.z);
    uint _e9 = pcg((q_13.y ^ _e7));
    uint _e11 = pcg((q_13.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_26 = floor(p_8);
    vec2 f_3 = fract(p_8);
    vec2 u_8 = ((f_3 * f_3) * (vec2(3.0) - (2.0 * f_3)));
    float _e10 = fh21_(i_26);
    float _e15 = fh21_((i_26 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_26 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_26 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_8.x), mix(_e22, _e27, u_8.x), u_8.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_27 = floor(p_10);
    vec3 f_4 = fract(p_10);
    vec3 u_9 = ((f_4 * f_4) * (vec3(3.0) - (2.0 * f_4)));
    float _e10 = fh31_(i_27);
    float _e16 = fh31_((i_27 + vec3(1.0, 0.0, 0.0)));
    float a_17 = mix(_e10, _e16, u_9.x);
    float _e24 = fh31_((i_27 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_27 + vec3(1.0, 1.0, 0.0)));
    float b_9 = mix(_e24, _e30, u_9.x);
    float _e38 = fh31_((i_27 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_27 + vec3(1.0, 0.0, 1.0)));
    float c_24 = mix(_e38, _e44, u_9.x);
    float _e52 = fh31_((i_27 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_27 + vec3(1.0, 1.0, 1.0)));
    float d_8 = mix(_e52, _e58, u_9.x);
    return mix(mix(a_17, b_9, u_9.y), mix(c_24, d_8, u_9.y), u_9.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_2 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_2));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_2));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_2));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_2));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_3 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_3));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_3));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_3));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_4 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_4));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_4));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_4));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_4));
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
    float c_25 = cos(_e0);
    float s_6 = sin(_e0);
    return vec4(c_25, s_6, -(s_6), c_25);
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
    float n2_1 = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp) + ((n2_1 * amp) * 0.38)) + ((n3_ * amp) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_2 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_2));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_10 = clamp((dot(ap, dir_1) / len_2), 0.0, 1.0);
    float _e23 = bolt_disp(len_2, u_10, seed_1, tq_1);
    float off = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_10 * len_2));
    float d_9 = length(vec2(off, along));
    float w_5 = (wid * (1.0 - (0.75 * u_10)));
    float core_1 = exp(-(pow((d_9 / w_5), 2.0)));
    float g_2 = (1.0 / (1.0 + pow((d_9 / (w_5 * 3.0)), 2.0)));
    return vec3(core_1, (g_2 * g_2), u_10);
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
    float a_18 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_11 = ((r * cos(a_18)) - (R * 0.5));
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
    vec3 q_14 = (d_2 * 140.0);
    vec3 f_5 = (fract(q_14) - vec3(0.5));
    float _e11 = fh31_((floor(q_14) + vec3(seed_2)));
    float star_1 = ((step(0.975, _e11) * exp((-(dot(f_5, f_5)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star_1) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_5 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_5));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_5));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_5));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_5));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_26 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_26, _e14, (sky_env * 0.94));
    }
    return c_26;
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
    float c_27 = cos(ang_1);
    float s_7 = sin(ang_1);
    return (((v_3 * c_27) + (cross(a_3, v_3) * s_7)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_27)));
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
    vec3 tb_1 = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta, tb_1);
    vec3 thi = max(ta, tb_1);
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
    float th_1 = (_e31 - (((3.0 + (3.0 * _e37)) * u_12) * u_12));
    float lift_1 = smoothstep(0.0, 0.45, u_12);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th_1), 0.0, sin(th_1)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_12));
    vec3 dp = (H_1 + (((E1_ * cos(th_1)) + (E2_ * sin(th_1))) * _e89));
    c_10 = (mix(gp, dp, lift_1) + vec3(0.0, (sin((lift_1 * 3.14159)) * 7.0), 0.0));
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
        vec3 tdir = ((E1_ * sin(th_1)) - (E2_ * cos(th_1)));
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
    float tc = dot(H_2, rd_1);
    float b_10 = length((H_2 - (rd_1 * tc)));
    float t0_2 = max((tc - infl), 0.0);
    if ((b_10 < infl)) {
        local_9 = ((tc + infl) > 0.0);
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
                float r_7 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_7);
                if ((r_7 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_7 > 12.5)) {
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
                float dt_1 = clamp(((r_7 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_7 * r_7);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_7))) * dt_1)));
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
                        vec2 q_15 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_15 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_8));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_3 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_3) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_3 * g_3) * g_3), 4.0)) * 1.6));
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
    vec3 i_28 = floor(p_15);
    vec3 f_6 = (p_15 - i_28);
    vec3 u_13 = (((f_6 * f_6) * f_6) * ((f_6 * ((f_6 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_28);
    float n000_ = dot(_e15, f_6);
    vec3 _e22 = grad3_((i_28 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_6 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_28 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_6 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_28 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_6 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_28 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_6 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_28 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_6 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_28 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_6 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_28 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_6 - vec3(1.0, 1.0, 1.0)));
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
    vec2 i_29 = floor(p_17);
    vec2 f_7 = (p_17 - i_29);
    vec2 u_14 = (((f_7 * f_7) * f_7) * ((f_7 * ((f_7 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_29);
    float a_19 = dot(_e15, f_7);
    vec2 _e21 = grad2_((i_29 + vec2(1.0, 0.0)));
    float b_11 = dot(_e21, (f_7 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_29 + vec2(0.0, 1.0)));
    float c_28 = dot(_e31, (f_7 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_29 + vec2(1.0, 1.0)));
    float d_12 = dot(_e41, (f_7 - vec2(1.0, 1.0)));
    return ((mix(mix(a_19, b_11, u_14.x), mix(c_28, d_12, u_14.x), u_14.y) * 0.9) + 0.5);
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
    uint i_30 = uint(fi_4);
    uint s_9 = uint(seed_11);
    float _e5 = mh(i_30, s_9, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_30, s_9, 6u);
        uint c_29 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_29, s_9, 1u);
        float ca_1 = (_e18 * TAU);
        float _e23 = mh(c_29, s_9, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_30, s_9, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_30, s_9, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca_1), sin(ca_1)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_29, s_9, 3u);
        float _e54 = mh(i_30, s_9, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_30, s_9, 1u);
    float a_20 = (_e60 * TAU);
    float _e65 = mh(i_30, s_9, 2u);
    float r_8 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_30, s_9, 3u);
    return vec3((cos(a_20) * r_8), (sin(a_20) * r_8), (2.5 + (9.5 * _e75)));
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
    uint b_12 = (PL_P + (3u * uint(min(max(i_10, 0), (_e3 - 1)))));
    float _e11 = pl_w(b_12);
    float _e14 = pl_w((b_12 + 1u));
    float _e17 = pl_w((b_12 + 2u));
    return vec3(_e11, _e14, _e17);
}

vec3 pl_head(float t_1) {
    float _e2 = pl_w(1u);
    float _e5 = pl_w(2u);
    float u_15 = ((t_1 - _e2) / max(_e5, 0.001));
    int i_31 = int(floor(u_15));
    float f_8 = (u_15 - floor(u_15));
    vec3 _e15 = pl_sample((i_31 - 1));
    vec3 _e16 = pl_sample(i_31);
    vec3 _e19 = pl_sample((i_31 + 1));
    vec3 _e22 = pl_sample((i_31 + 2));
    float f2_ = (f_8 * f_8);
    float f3_ = (f2_ * f_8);
    return (0.5 * ((((2.0 * _e16) + ((_e19 - _e15) * f_8)) + (((((2.0 * _e15) - (5.0 * _e16)) + (4.0 * _e19)) - _e22) * f2_)) + (((((3.0 * _e16) - _e15) - (3.0 * _e19)) + _e22) * f3_)));
}

vec3 pl_wind() {
    float _e1 = pl_w(3u);
    float _e3 = pl_w(4u);
    return vec3(_e1, 0.0, _e3);
}

float rd_time_at(float y) {
    int lo = 0;
    int hi = 0;
    int k_3 = 0;
    int _e1 = pl_n();
    vec3 _e3 = pl_sample(0);
    float y0_ = _e3.y;
    if ((y >= y0_)) {
        float _e7 = pl_w(1u);
        return (_e7 - ((y - y0_) / 250.0));
    }
    vec3 _e14 = pl_sample((_e1 - 1));
    if ((y <= _e14.y)) {
        float _e18 = pl_w(1u);
        float _e20 = pl_w(2u);
        return (_e18 + (_e20 * float((_e1 - 1))));
    }
    hi = (_e1 - 1);
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e49 = k_3;
            k_3 = (_e49 + 1);
        }
        loop_init_2 = false;
        int _e33 = k_3;
        if ((_e33 < 8)) {
        } else {
            break;
        }
        {
            int _e36 = hi;
            int _e37 = lo;
            if (((_e36 - _e37) <= 1)) {
                break;
            }
            int _e41 = lo;
            int _e42 = hi;
            int m_3 = ((_e41 + _e42) / 2);
            vec3 _e46 = pl_sample(m_3);
            if ((_e46.y > y)) {
                lo = m_3;
            } else {
                hi = m_3;
            }
        }
    }
    int _e52 = lo;
    vec3 _e53 = pl_sample(_e52);
    float ya = _e53.y;
    int _e55 = hi;
    vec3 _e56 = pl_sample(_e55);
    float yb = _e56.y;
    float _e59 = pl_w(1u);
    float _e61 = pl_w(2u);
    int _e62 = lo;
    return (_e59 + (_e61 * (float(_e62) + clamp(((ya - y) / max((ya - yb), 0.001)), 0.0, 1.0))));
}

vec3 pl_ray_seg(vec3 rd_3, vec3 a_6, vec3 b_4, float lo_1, float hi_1) {
    float s_2 = 0.0;
    vec3 ab_3 = (b_4 - a_6);
    float l2_2 = max(dot(ab_3, ab_3), 1e-6);
    float rab_1 = dot(rd_3, ab_3);
    float den_2 = (l2_2 - (rab_1 * rab_1));
    s_2 = clamp(((den_2 > 1e-6) ? (((rab_1 * dot(rd_3, a_6)) - dot(a_6, ab_3)) / den_2) : 0.0), lo_1, hi_1);
    float _e23 = s_2;
    float t_6 = max(dot(rd_3, (a_6 + (ab_3 * _e23))), 0.0);
    s_2 = clamp((dot(((rd_3 * t_6) - a_6), ab_3) / l2_2), lo_1, hi_1);
    float _e35 = s_2;
    float _e40 = s_2;
    return vec3(length(((rd_3 * t_6) - (a_6 + (ab_3 * _e35)))), t_6, _e40);
}

float smin(float a_7, float b_5, float k_4) {
    float h_6 = clamp((0.5 + ((0.5 * (b_5 - a_7)) / k_4)), 0.0, 1.0);
    return (mix(b_5, a_7, h_6) - ((k_4 * h_6) * (1.0 - h_6)));
}

float pl_gref(float r_4, vec3 me, vec3 C, float dme) {
    return mix(0.0, (me.y - C.y), smoothstep(0.0, max(dme, 1.0), r_4));
}

vec2 pl_land(vec2 q_3, float gref) {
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
    vec2 fc = clamp(((q_3 + vec2(_e19)) / vec2(step_)), vec2(0.0), vec2((_e3 - 1.001)));
    uvec2 i0_ = uvec2(floor(fc));
    vec2 t_7 = (fc - floor(fc));
    uint b_13 = ((1032u + (i0_.y * n_4)) + i0_.x);
    uint _e45 = md_at(b_13);
    uint _e48 = md_at((b_13 + 1u));
    uint _e50 = md_at((b_13 + n_4));
    uint _e54 = md_at(((b_13 + n_4) + 1u));
    uvec4 c_30 = uvec4(_e45, _e48, _e50, _e54);
    vec4 hv_1 = ((vec4((c_30 & uvec4(65535u))) / vec4(8.0)) - vec4(512.0));
    vec4 sv = (vec4(((c_30 >> uvec4(16u)) & uvec4(255u))) / vec4(255.0));
    float g_4 = mix(mix(hv_1.x, hv_1.y, t_7.x), mix(hv_1.z, hv_1.w, t_7.x), t_7.y);
    float sh = mix(mix(sv.x, sv.y, t_7.x), mix(sv.z, sv.w, t_7.x), t_7.y);
    float e_1 = smoothstep(-(step_), (3.0 * step_), (max(abs(q_3.x), abs(q_3.y)) - _e19));
    return vec2(g_4, (sh * (1.0 - e_1)));
}

float pl_g0_() {
    float g = 0.0;
    int i_11 = 0;
    vec2 _e3 = pl_land(vec2(0.0), 0.0);
    g = _e3.x;
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e27 = i_11;
            i_11 = (_e27 + 1);
        }
        loop_init_3 = false;
        int _e8 = i_11;
        if ((_e8 < 4)) {
        } else {
            break;
        }
        {
            int _e11 = i_11;
            float an = ((1.5708 * float(_e11)) + 0.785);
            float _e17 = g;
            vec2 _e24 = pl_land((vec2(cos(an), sin(an)) * 14.0), 0.0);
            g = (_e17 + _e24.x);
        }
    }
    float _e30 = g;
    return clamp((_e30 / 5.0), -40.0, 0.0);
}

vec2 pl_dust(vec3 p_19, vec3 C_1, float a_8, vec3 me_1, float dme_1, float side, vec4 loc) {
    bool local_18 = false;
    float n2_ = 0.5;
    vec3 q_16 = (p_19 - C_1);
    float r_9 = length(q_16.xz);
    vec4 _e12 = _group_0_binding_4_fs.camera_position;
    vec3 w_7 = (p_19 + _e12.xyz);
    float _e16 = pl_gref(r_9, me_1, C_1, dme_1);
    vec2 _e17 = pl_land(q_16.xz, _e16);
    vec2 dl = (q_16.xz - loc.xy);
    float h_7 = ((q_16.y - _e17.x) - (loc.z * exp((-(dot(dl, dl)) / loc.w))));
    float sh_1 = _e17.y;
    if (!((h_7 > 120.0))) {
        local_18 = (h_7 < -4.0);
    } else {
        local_18 = true;
    }
    bool _e41 = local_18;
    if (_e41) {
        return vec2(0.0, h_7);
    }
    float rf = (PL_V * a_8);
    float _e57 = gnoise3_(((w_7 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, (-1.2 * a_8), 0.0)));
    if (((((rf - r_9) - (0.25 * max(h_7, 0.0))) - (22.0 * sh_1)) < 170.0)) {
        float _e79 = gnoise3_(((w_7 * 0.2857143) + vec3(5.0, (-2.0 * a_8), 1.0)));
        n2_ = _e79;
    }
    float _e86 = n2_;
    float s_10 = (((((rf - r_9) + ((_e57 - 0.5) * 14.0)) + ((_e86 - 0.5) * 5.0)) - (0.25 * max(h_7, 0.0))) - (22.0 * sh_1));
    if ((s_10 < -3.0)) {
        return vec2(0.0, h_7);
    }
    float since = (max(s_10, 0.0) / PL_V);
    float _e116 = gnoise3_(((w_7 * 0.02631579) + vec3(0.0, (-0.3 * a_8), 9.0)));
    float rise = ((1.0 + (0.8 * smoothstep(0.0, 25.0, s_10))) - (0.7 * smoothstep(30.0, 140.0, s_10)));
    float hw = (((((6.5 + (0.01 * r_9)) * rise) * (0.35 + (1.2 * _e57))) * (0.6 + (0.8 * _e116))) + (1.2 * min(since, 6.0)));
    float up_1 = (smoothstep(hw, (hw * 0.35), h_7) * smoothstep(-4.0, 0.0, h_7));
    float lead = smoothstep(-3.0, 1.5, s_10);
    float wall = (((1.1 * exp((-(s_10) / (16.0 + (0.02 * r_9))))) * (0.75 + (0.25 * side))) * (1.0 - (0.6 * sh_1)));
    float _e192 = n2_;
    float haze_1 = (((0.009 * exp((-(since) / 2.5))) + (0.0025 * exp((-(since) / 6.0)))) * (0.5 + _e192));
    float mid = smoothstep(40.0, 120.0, r_9);
    float low_2 = (((((0.22 * (1.0 - (0.45 * sh_1))) * exp((-(since) / 3.0))) * smoothstep(0.0, 30.0, s_10)) * exp((-(max(h_7, 0.0)) / (2.5 + (2.0 * _e57))))) * smoothstep(0.35, 0.7, _e116));
    float _e230 = n2_;
    return vec2((((((((wall * clamp(((1.5 * _e57) + (0.25 * _e230)), 0.0, 1.0)) * (0.35 + (1.3 * _e116))) + (haze_1 * (1.0 - (0.4 * sh_1)))) * up_1) + low_2) * lead) * mid), h_7);
}

PlChunk pl_chunk(int i_12, float a_9, float eka, vec3 C_2) {
    PlChunk o_1 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    uint b_14 = (PL_DB + (PL_DW * uint(i_12)));
    float _e12 = pl_w((b_14 + 5u));
    float tau_1 = (a_9 - _e12);
    float _e17 = pl_w((b_14 + 6u));
    o_1.s = _e17;
    o_1.live = 0.0;
    if ((tau_1 <= 0.0)) {
        PlChunk _e22 = o_1;
        return _e22;
    }
    float _e23 = pl_w(b_14);
    float _e26 = pl_w((b_14 + 1u));
    vec3 dir_2 = vec3(_e23, 0.0, _e26);
    float _e31 = pl_w((b_14 + 3u));
    float _e34 = pl_w((b_14 + 4u));
    float _e38 = pl_w((b_14 + 7u));
    float ek = (eka * _e38);
    float e_2 = ((1.0 - ek) / 0.06);
    float _e47 = pl_w((b_14 + 2u));
    o_1.p = ((C_2 + (dir_2 * (_e47 + (_e31 * e_2)))) + vec3(0.0, ((2.0 + (_e34 * e_2)) - ((9.8 * (tau_1 - e_2)) / 0.06)), 0.0));
    o_1.v = ((dir_2 * (_e31 * ek)) + vec3(0.0, (((_e34 + (9.8 / 0.06)) * ek) - (9.8 / 0.06)), 0.0));
    o_1.live = 1.0;
    PlChunk _e77 = o_1;
    return _e77;
}

float pl_chunk_up(PlChunk ch, vec3 C_3, vec3 me_2, float dme_2) {
    float gref_1 = 0.0;
    float r_10 = length((ch.p - C_3).xz);
    float _e9 = pl_gref(r_10, me_2, C_3, dme_2);
    gref_1 = (C_3.y + _e9);
    float _e14 = gref_1;
    float _e17 = pl_w(1027u);
    if ((ch.p.y < (max(_e14, (C_3.y + _e17)) + 3.0))) {
        float _e27 = gref_1;
        vec2 _e30 = pl_land((ch.p - C_3).xz, (_e27 - C_3.y));
        gref_1 = (C_3.y + _e30.x);
    }
    float _e33 = gref_1;
    float _e36 = gref_1;
    return smoothstep((_e33 - 1.0), (_e36 + 2.0), ch.p.y);
}

float pl_boil(float a_10) {
    return (((14.0 * min(a_10, 2.0)) + (4.0 * clamp((a_10 - 2.0), 0.0, 4.0))) - (2.2 * max((a_10 - 7.0), 0.0)));
}

PlCol pl_column(float a_11, vec3 C_4) {
    PlCol o_2 = PlCol(0.0, vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    o_2.a = a_11;
    o_2.C = C_4;
    float rise_1 = (1.0 - exp((-(a_11) / 1.4)));
    float fall = smoothstep(4.0, 13.0, a_11);
    o_2.st = (((85.0 * rise_1) + (2.5 * a_11)) + 6.0);
    o_2.sr = vec3(((24.0 + (5.0 * clamp((a_11 / 3.0), 0.0, 1.0))) + (1.5 * a_11)), ((20.0 + (6.0 * clamp((a_11 / 4.0), 0.0, 1.0))) + (4.0 * a_11)), ((26.0 + (10.0 * clamp((a_11 / 4.0), 0.0, 1.0))) + (7.5 * a_11)));
    float _e57 = o_2.sr.z;
    o_2.rt = (((0.42 * _e57) * (0.4 + (0.6 * rise_1))) * (1.0 - (0.3 * fall)));
    float _e72 = o_2.st;
    float _e74 = o_2.rt;
    float _e79 = o_2.rt;
    o_2.hc = max((_e72 - (0.5 * _e74)), (0.6 * _e79));
    o_2.Rt = 0.0;
    o_2.ring = vec3(0.0);
    o_2.surge = vec3((30.0 + (100.0 * (1.0 - exp((-(a_11) / 8.0))))), (14.0 + (0.3 * a_11)), (5.0 + (6.0 * clamp((a_11 / 10.0), 0.0, 1.0))));
    float _e112 = o_2.st;
    float _e114 = o_2.rt;
    float top_1 = (_e112 + (0.6 * _e114));
    float _e120 = o_2.sr.z;
    float _e122 = o_2.rt;
    float _e128 = o_2.surge.x;
    float _e131 = o_2.surge.y;
    float w_8 = (max(max(_e120, (_e122 * 1.3)), (_e128 + _e131)) + 40.0);
    vec3 _e136 = pl_wind();
    vec3 lean = (_e136 * a_11);
    o_2.lo = (C_4 + vec3((-(w_8) + min(lean.x, 0.0)), -24.0, (-(w_8) + min(lean.z, 0.0))));
    o_2.hi = (C_4 + vec3((w_8 + max(lean.x, 0.0)), (top_1 + 40.0), (w_8 + max(lean.z, 0.0))));
    PlCol _e165 = o_2;
    return _e165;
}

vec3 pl_lean(inout PlCol col, float hy) {
    vec3 _e2 = pl_wind();
    float _e4 = col.a;
    float _e8 = col.st;
    return (_e2 * ((_e4 * 0.5) * pow(clamp((hy / max(_e8, 1.0)), 0.0, 1.0), 1.5)));
}

vec2 pl_col_base2_(inout PlCol col_1, vec3 p_20) {
    float d_3 = 0.0;
    vec3 C_5 = col_1.C;
    float hy0_ = (p_20.y - C_5.y);
    vec3 _e8 = pl_lean(col_1, hy0_);
    vec3 q_17 = ((p_20 - C_5) - _e8);
    float hy_1 = q_17.y;
    float rho = length(q_17.xz);
    float rt_1 = col_1.rt;
    float hc_1 = col_1.hc;
    float _e20 = col_1.a;
    vec3 eq = vec3(q_17.x, ((hy_1 - hc_1) * (1.35 + (0.18 * _e20))), q_17.z);
    float ek0_ = length((eq / vec3(rt_1)));
    d_3 = (((ek0_ - 1.0) * rt_1) * 0.85);
    float _e38 = col_1.st;
    float u_16 = clamp((hy_1 / max(_e38, 1.0)), 0.0, 1.0);
    vec3 sr = col_1.sr;
    float rs_3 = (mix(mix(sr.x, sr.y, smoothstep(0.0, 0.25, u_16)), sr.z, smoothstep(0.35, 1.0, u_16)) * (0.9 + (0.2 * sin(((hy_1 * 0.05) + 1.3)))));
    float dome = ((hc_1 + (0.35 * rt_1)) - ((0.55 * rs_3) * pow(clamp((rho / max(rs_3, 1.0)), 0.0, 1.0), 2.0)));
    float ds = (max((rho - rs_3), max((hy_1 - dome), (-(hy_1) - 24.0))) * 0.8);
    float _e88 = d_3;
    float _e90 = smin(_e88, ds, 26.0);
    d_3 = _e90;
    vec3 sg = col_1.surge;
    float a_21 = col_1.a;
    if ((a_21 > 0.2)) {
        vec2 e_3 = vec2(((rho - sg.x) / sg.y), ((hy_1 - (0.3 * sg.z)) / sg.z));
        float inner = (max((sg.x - rho), 0.0) / (sg.x * 0.9));
        float ds2_ = ((length(e_3) - 1.0) * min(sg.y, sg.z));
        float settle = ((18.0 * smoothstep(24.0, 55.0, a_21)) + (30.0 * (1.0 - smoothstep(1.0, 6.0, a_21))));
        float _e136 = d_3;
        float _e145 = smin(_e136, ((ds2_ + (12.0 * smoothstep(0.0, 0.6, inner))) + settle), 18.0);
        d_3 = _e145;
        float sheet = max((rho - sg.x), (abs((hy_1 - (0.2 * sg.z))) - (0.32 * sg.z)));
        float _e158 = d_3;
        float _e163 = smin(_e158, ((sheet + 9.0) + settle), 16.0);
        d_3 = _e163;
    }
    float _e164 = d_3;
    return vec2(_e164, 1000000.0);
}

float pl_col_base(inout PlCol col_2, vec3 p_21) {
    vec2 _e2 = pl_col_base2_(col_2, p_21);
    return min(_e2.x, _e2.y);
}

float pl_dome(vec3 p_22) {
    float hmax = 0.0;
    uint c_11 = 0u;
    vec3 b_15 = floor((p_22 - vec3(0.5)));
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
            vec3 o_7 = vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u)));
            vec3 cell = (b_15 + o_7);
            uvec3 q_18 = uvec3(ivec3(cell));
            uint _e35 = pcg((q_18.z + 81u));
            uint _e37 = pcg((q_18.y ^ _e35));
            uint _e39 = pcg((q_18.x ^ _e37));
            vec3 jit = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz_1 = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_4 = ((cell + jit) - p_22);
            float _e71 = hmax;
            hmax = max(_e71, (sz_1 * sqrt(clamp((1.0 - ((dot(e_4, e_4) * 1.7) / (sz_1 * sz_1))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec3 pl_rot(int k_5, vec3 p_23) {
    if ((k_5 == 0)) {
        return (mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222)) * p_23);
    }
    if ((k_5 == 1)) {
        return (mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971)) * p_23);
    }
    return (mat3x3(vec3(-0.9891, -0.1223, 0.0816), vec3(0.0968, -0.9594, -0.2651), vec3(0.1107, -0.2543, 0.9608)) * p_23);
}

vec4 pl_col_sdf(inout PlCol col_3, vec3 p_24, float d0_, bool fine) {
    vec3 q_4 = vec3(0.0);
    float b1_ = 0.0;
    float wsum = 0.0;
    int k_6 = 0;
    float d_4 = 0.0;
    float fray = 0.5;
    bool local_19 = false;
    bool local_20 = false;
    float a_22 = col_3.a;
    vec3 C_6 = col_3.C;
    vec3 _e12 = pl_lean(col_3, (p_24.y - C_6.y));
    q_4 = ((p_24 - C_6) - _e12);
    vec3 _e15 = q_4;
    float rho_1 = max(length(_e15.xz), 0.001);
    vec3 _e20 = q_4;
    vec2 dir_3 = (_e20.xz / vec2(rho_1));
    float _e25 = col_3.Rt;
    float _e28 = q_4.y;
    float _e30 = col_3.hc;
    vec2 uv_13 = vec2((rho_1 - _e25), (_e28 - _e30));
    float _e35 = col_3.rt;
    float wq = (dot(uv_13, uv_13) / pow((1.6 * _e35), 2.0));
    float _e45 = col_3.Rt;
    float wr = (exp((-(wq) * wq)) * smoothstep(0.0, ((0.8 * _e45) + 10.0), rho_1));
    float om = ((0.12 * exp((-(a_22) / 8.0))) + 0.02);
    float ph = fract((a_22 / PL_CHURN));
    float wA = (1.0 - abs(((2.0 * ph) - 1.0)));
    float _e73 = q_4.y;
    float _e74 = pl_boil(a_22);
    float _e82 = col_3.hc;
    float _e84 = col_3.rt;
    float _e89 = col_3.hc;
    float _e91 = col_3.rt;
    float _e96 = q_4.y;
    q_4.y = (_e73 - ((_e74 * (1.0 - exp((-(wq) * wq)))) * (1.0 - smoothstep((_e82 - (1.7 * _e84)), (_e89 - (0.5 * _e91)), _e96))));
    vec3 _e104 = q_4;
    vec3 _e110 = pl_rot(1, (_e104 * (1.0 / (55.0 * PL_S))));
    float _e111 = gnoise3_(_e110);
    vec3 _e113 = q_4;
    vec3 _e125 = pl_rot(2, ((_e113 * (1.0 / (23.0 * PL_S))) + vec3(9.2, (-0.05 * a_22), 4.4)));
    float _e126 = gnoise3_(_e125);
    int kd = ((wA < 0.5) ? 1 : 0);
    k_6 = (fine ? 0 : kd);
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e242 = k_6;
            k_6 = (_e242 + 1);
        }
        loop_init_5 = false;
        int _e139 = k_6;
        if ((_e139 < (fine ? 2 : (kd + 1)))) {
        } else {
            break;
        }
        {
            int _e145 = k_6;
            float tk = (fract((ph + (0.5 * float(_e145)))) * PL_CHURN);
            float ang_5 = ((om * tk) * wr);
            float cs = cos(ang_5);
            float sn = sin(ang_5);
            vec2 uv2_1 = vec2(((uv_13.x * cs) - (uv_13.y * sn)), ((uv_13.x * sn) + (uv_13.y * cs)));
            float _e171 = col_3.Rt;
            float _e175 = q_4.y;
            float _e183 = col_3.Rt;
            vec3 qk = vec3((dir_3.x * (uv2_1.x + _e171)), ((_e175 + uv2_1.y) - uv_13.y), (dir_3.y * (uv2_1.x + _e183)));
            int _e189 = k_6;
            float cyc = floor(((a_22 / PL_CHURN) + (0.5 * float(_e189))));
            float _e195 = wsum;
            int _e198 = k_6;
            wsum = (_e195 + ((_e198 == 0) ? wA : (1.0 - wA)));
            float _e203 = b1_;
            int _e206 = k_6;
            int _e224 = k_6;
            vec3 _e238 = pl_rot(0, (((qk * (1.0 / (36.0 * PL_S))) + vec3((3.1 + (7.3 * cyc)), 0.0, ((7.7 - (4.1 * cyc)) + (2.9 * float(_e224))))) + (0.3 * vec3((_e126 - 0.5)))));
            float _e239 = pl_dome(_e238);
            b1_ = (_e203 + (((_e206 == 0) ? wA : (1.0 - wA)) * _e239));
        }
    }
    float _e245 = b1_;
    float _e246 = wsum;
    float _e250 = b1_;
    b1_ = (fine ? (0.62 + ((_e250 - 0.62) / sqrt(((wA * wA) + ((1.0 - wA) * (1.0 - wA)))))) : (_e245 / max(_e246, 0.001)));
    float hy_2 = (p_24.y - C_6.y);
    float lump = (0.6181818 * (0.7 + (0.3 * smoothstep(20.0, 120.0, hy_2))));
    float soft = smoothstep(PL_SOFT0_, PL_SOFT1_, a_22);
    float crisp = (1.0 - (0.8 * soft));
    vec3 _e285 = q_4;
    vec3 _e297 = pl_rot(1, ((_e285 * (1.0 / (14.0 * PL_S))) + vec3(0.0, (-0.15 * a_22), 1.3)));
    float _e298 = pl_dome(_e297);
    float up_2 = smoothstep(40.0, 200.0, hy_2);
    float _e303 = col_3.Rt;
    float _e307 = col_3.Rt;
    float _e309 = col_3.rt;
    float _e317 = col_3.hc;
    float _e319 = col_3.hc;
    float _e321 = col_3.rt;
    float crown = ((1.0 - smoothstep((0.3 * _e303), (_e307 + (0.3 * _e309)), rho_1)) * smoothstep(_e317, (_e319 + (0.5 * _e321)), hy_2));
    float _e327 = b1_;
    d_4 = (d0_ - ((((((((26.0 * (_e327 - 0.45)) * crisp) * (0.4 + (0.6 * up_2))) * (1.0 - (0.2 * crown))) + ((9.0 * (_e298 - 0.45)) * (1.0 - (0.7 * soft)))) + (((18.0 + (8.0 * soft)) * (_e111 - 0.5)) * (1.0 - (0.35 * crown)))) + (8.0 * (_e126 - 0.5))) * lump));
    float ew = smoothstep(0.6, 0.82, _e126);
    float _e389 = col_3.hc;
    float _e391 = col_3.rt;
    float _e396 = col_3.hc;
    float _e398 = col_3.rt;
    float edge_1 = ((mix(1.5, 6.0, ew) + (10.0 * (1.0 - smoothstep(0.0, 60.0, hy_2)))) + (18.0 * smoothstep((_e389 - (0.6 * _e391)), (_e396 + (0.9 * _e398)), hy_2)));
    if (fine) {
        float _e410 = d_4;
        local_19 = (_e410 < 20.0);
    } else {
        local_19 = false;
    }
    bool _e414 = local_19;
    if (_e414) {
        local_20 = (soft < 0.99);
    } else {
        local_20 = false;
    }
    bool _e420 = local_20;
    if (_e420) {
        vec3 _e422 = q_4;
        vec3 _e434 = pl_rot(2, ((_e422 * (1.0 / (5.5 * PL_S))) + vec3(1.7, (-0.25 * a_22), -2.1)));
        float _e435 = pl_dome(_e434);
        float _e436 = d_4;
        d_4 = (_e436 - (((4.0 * (_e435 - 0.45)) * (1.0 - soft)) * lump));
        vec3 _e447 = q_4;
        vec3 _e453 = pl_rot(0, (_e447 * (1.0 / (1.8 * PL_S))));
        float _e460 = gnoise3_((_e453 + vec3(5.0, 1.0, (-0.4 * a_22))));
        fray = _e460;
        float _e461 = d_4;
        float _e462 = fray;
        d_4 = (_e461 - (((3.5 * (_e462 - 0.5)) * (1.0 - soft)) * (0.25 + (0.75 * ew))));
    }
    float _e476 = d_4;
    float bump = max((d0_ - _e476), 0.0);
    float _e490 = d_4;
    d_4 = ((d0_ - (bump / sqrt(sqrt((1.0 + pow((bump / PL_DM), 4.0)))))) + max((_e490 - d0_), 0.0));
    float _e495 = d_4;
    float _e496 = b1_;
    float _e502 = fray;
    return vec4(_e495, (_e496 * (0.45 + (0.55 * _e298))), edge_1, _e502);
}

vec2 pl_box(vec3 rd_4, vec3 lo_2, vec3 hi_2) {
    vec3 inv_1 = (vec3(1.0) / mix(rd_4, vec3(1e-6), lessThan(abs(rd_4), vec3(1e-6))));
    vec3 ta_1 = (lo_2 * inv_1);
    vec3 tb_2 = (hi_2 * inv_1);
    vec3 tmin = min(ta_1, tb_2);
    vec3 tmax_1 = max(ta_1, tb_2);
    return vec2(max(max(tmin.x, tmin.y), max(tmin.z, 0.0)), min(min(tmax_1.x, tmax_1.y), tmax_1.z));
}

void pl_over(inout vec4 h, vec3 c_12, float x_6) {
    vec4 _e3 = h;
    float _e11 = h.w;
    h = vec4(((_e3.xyz * (1.0 - x_6)) + (c_12 * x_6)), (_e11 * (1.0 - x_6)));
    return;
}

float rd_top_end() {
    float _e1 = block_y();
    return min(RD_TOP_END, (319.0 - (_e1 + 1.0)));
}

float rd_nose_y(float t_2) {
    if ((t_2 < PL_HIT)) {
        vec3 _e5 = pl_head(max(t_2, PL_SEEN));
        return _e5.y;
    }
    float _e7 = rd_top_end();
    return ((_e7 - RD_L) * (1.0 - exp((-((t_2 - PL_HIT)) / RD_SINK))));
}

int rd_band(float h_1) {
    bool local_21 = false;
    bool local_22 = false;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    float y_1 = (floor(h_1) - RD_DOWN);
    if (!((y_1 == (130.0 - 2.0)))) {
        local_21 = (y_1 == (130.0 - 5.0));
    } else {
        local_21 = true;
    }
    bool _e15 = local_21;
    if (!(_e15)) {
        local_22 = (y_1 == 1.0);
    } else {
        local_22 = true;
    }
    bool _e22 = local_22;
    if (!(_e22)) {
        local_23 = (y_1 == 2.0);
    } else {
        local_23 = true;
    }
    bool _e29 = local_23;
    if (_e29) {
        return 1;
    }
    if ((y_1 >= 4.0)) {
        local_24 = (y_1 < (130.0 - 8.0));
    } else {
        local_24 = false;
    }
    bool _e39 = local_24;
    if (_e39) {
        local_25 = (((y_1 - 4.0) - 9.0 * trunc((y_1 - 4.0) / 9.0)) == 0.0);
    } else {
        local_25 = false;
    }
    bool _e49 = local_25;
    if (_e49) {
        return (((int((y_1 / 9.0)) % 3) == 1) ? 1 : 2);
    }
    return 0;
}

float rd_rod_sdf(vec3 q_5) {
    bool local_26 = false;
    float rho_2 = length(q_5.xz);
    float u_17 = clamp((q_5.y / RD_NOSE), 0.0, 1.0);
    float rr = (RD_R * (1.0 - ((1.0 - u_17) * (1.0 - u_17))));
    int _e17 = rd_band(q_5.y);
    if ((_e17 != 0)) {
        local_26 = (q_5.y > RD_NOSE);
    } else {
        local_26 = false;
    }
    bool _e26 = local_26;
    float band = (_e26 ? 0.18 : 0.0);
    return max((((rho_2 - rr) - band) * 0.8), max(-(q_5.y), (q_5.y - RD_L)));
}

RdHit rd_rod_hit(vec3 rd_5, vec3 N, float px_a, float tmax) {
    RdHit o_3 = RdHit(0.0, 0.0, vec3(0.0));
    bool local_27 = false;
    float t_3 = 0.0;
    float best = 1000000000.0;
    float tb = 0.0;
    int i_13 = 0;
    o_3.cov = 0.0;
    o_3.t = 1000000000.0;
    vec3 _e16 = pl_ray_seg(rd_5, N, (N + vec3(0.0, 171.0, 0.0)), 0.0, 1.0);
    if (!((_e16.x > (6.7000003 + ((1.5 * _e16.y) * px_a))))) {
        local_27 = (_e16.y > (tmax + RD_L));
    } else {
        local_27 = true;
    }
    bool _e33 = local_27;
    if (_e33) {
        RdHit _e34 = o_3;
        return _e34;
    }
    float sn_1 = max(length(cross(rd_5, vec3(0.0, 1.0, 0.0))), 0.04);
    float span = (min(183.6, (7.3 / sn_1)) + 2.0);
    t_3 = max((_e16.y - span), 0.0);
    float t_end = min((_e16.y + span), tmax);
    tb = _e16.y;
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e96 = i_13;
            i_13 = (_e96 + 1);
        }
        loop_init_6 = false;
        int _e63 = i_13;
        if ((_e63 < 40)) {
        } else {
            break;
        }
        {
            float _e66 = t_3;
            if ((_e66 > t_end)) {
                break;
            }
            float _e68 = t_3;
            vec3 q_19 = ((rd_5 * _e68) - N);
            float _e71 = rd_rod_sdf(q_19);
            float _e72 = t_3;
            float fp = max((_e72 * px_a), 0.001);
            float _e77 = best;
            if (((_e71 / fp) < _e77)) {
                best = (_e71 / fp);
                float _e80 = t_3;
                tb = _e80;
            }
            float _e81 = t_3;
            if ((_e71 < ((0.0015 * _e81) + 0.01))) {
                best = 0.0;
                float _e88 = t_3;
                tb = _e88;
                break;
            }
            float _e89 = t_3;
            t_3 = (_e89 + max(_e71, (0.03 + (0.2 * fp))));
        }
    }
    float _e100 = best;
    o_3.cov = (1.0 - smoothstep(0.0, 0.9, _e100));
    float _e107 = tb;
    o_3.t = _e107;
    float _e109 = tb;
    o_3.q = ((rd_5 * _e109) - N);
    RdHit _e112 = o_3;
    return _e112;
}

vec3 rd_rod_normal(vec3 q_6) {
    vec2 e_5 = vec2(0.05, -0.05);
    float _e7 = rd_rod_sdf((q_6 + e_5.xyy));
    float _e12 = rd_rod_sdf((q_6 + e_5.yyx));
    float _e18 = rd_rod_sdf((q_6 + e_5.yxy));
    float _e24 = rd_rod_sdf((q_6 + e_5.xxx));
    return normalize(((((e_5.xyy * _e7) + (e_5.yyx * _e12)) + (e_5.yxy * _e18)) + (e_5.xxx * _e24)));
}

float rd_beams(vec3 dv, float time_1) {
    float _e10 = vnoise3_(((dv * 8.0) + vec3(0.0, (0.04 * time_1), 3.0)));
    float _e21 = vnoise3_(((dv * 17.0) + vec3(5.1, (-0.07 * time_1), 1.3)));
    float n_5 = ((0.75 * _e10) + (0.25 * _e21));
    return smoothstep(0.45, 0.75, n_5);
}

float rd_depth_of(vec3 P) {
    float n_6 = _group_0_binding_4_fs.view_params.x;
    float f_9 = _group_0_binding_4_fs.view_params.y;
    mat4x4 _e11 = _group_0_binding_4_fs.view;
    float zv = max((-((_e11 * vec4(P, 1.0)).z) - 6.0), n_6);
    return ((((n_6 * f_9) / zv) - n_6) / (f_9 - n_6));
}

float rd_srays(vec2 uv_3, vec3 S, float dS, float time_2, float j) {
    float lit = 0.0;
    int i_14 = 0;
    bool local_28 = false;
    if ((S.z < 0.0)) {
        return 0.0;
    }
    float _e12 = _group_0_binding_4_fs.resolution.x;
    float _e16 = _group_0_binding_4_fs.resolution.y;
    float asp = (_e12 / _e16);
    vec2 q_20 = ((uv_3 - S.xy) * vec2(asp, 1.0));
    float r_11 = length(q_20);
    vec2 dir_4 = (q_20 / vec2(max(r_11, 0.0001)));
    float _e35 = vnoise(((dir_4 * 7.0) + vec2((0.05 * time_2), 0.0)));
    float _e48 = vnoise((((dir_4 * 19.0) - vec2(0.0, (0.08 * time_2))) + vec2(11.0)));
    float pat = ((0.65 * _e35) + (0.35 * _e48));
    float streak = smoothstep(0.3, 0.85, pat);
    float fall_1 = (exp((-(r_11) / 0.4)) + (0.12 * exp((-(r_11) / 0.1))));
    if ((((0.08 + streak) * fall_1) < 0.01)) {
        return 0.0;
    }
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            int _e109 = i_14;
            i_14 = (_e109 + 1);
        }
        loop_init_7 = false;
        int _e76 = i_14;
        if ((_e76 < 8)) {
        } else {
            break;
        }
        {
            int _e80 = i_14;
            vec2 su = mix(uv_3, S.xy, ((float(_e80) + j) / 8.0));
            if (!(any(lessThan(su, vec2(0.0))))) {
                local_28 = any(greaterThan(su, vec2(1.0)));
            } else {
                local_28 = true;
            }
            bool _e98 = local_28;
            if (_e98) {
                float _e99 = lit;
                lit = (_e99 + 1.0);
                continue;
            }
            float _e102 = lit;
            float _e103 = depth_at(su);
            lit = (_e102 + ((_e103 < dS) ? 1.0 : 0.0));
        }
    }
    float _e114 = lit;
    return (((0.08 + streak) * (_e114 / 8.0)) * fall_1);
}

float rd_seen(vec3 P_1) {
    float v_6 = 0.0;
    int i_15 = 0;
    bool local_29 = false;
    bool local_30 = false;
    vec3 _e1 = project_rel(P_1);
    if ((_e1.z < 0.0)) {
        return 0.0;
    }
    float dP = length(P_1);
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e78 = i_15;
            i_15 = (_e78 + 1);
        }
        loop_init_8 = false;
        int _e11 = i_15;
        if ((_e11 < 5)) {
        } else {
            break;
        }
        {
            int _e14 = i_15;
            int _e20 = i_15;
            vec4 _e33 = _group_0_binding_4_fs.resolution;
            int _e36 = i_15;
            vec2 o_8 = (((vec2((float((_e14 % 3)) - 1.0), ((float((_e20 / 3)) * 2.0) - 1.0)) * 2.0) * _e33.zw) * ((_e36 == 4) ? 0.0 : 1.0));
            vec2 su_1 = (_e1.xy + o_8);
            if (!(any(lessThan(su_1, vec2(0.0))))) {
                local_29 = any(greaterThan(su_1, vec2(1.0)));
            } else {
                local_29 = true;
            }
            bool _e57 = local_29;
            if (_e57) {
                float _e58 = v_6;
                v_6 = (_e58 + 1.0);
                continue;
            }
            float _e61 = depth_at(su_1);
            float _e62 = v_6;
            bool _e63 = is_sky(_e61);
            if (!(_e63)) {
                vec3 _e67 = world_offset(su_1, _e61);
                local_30 = (length(_e67) > (dP - 4.0));
            } else {
                local_30 = true;
            }
            bool _e73 = local_30;
            v_6 = (_e62 + (_e73 ? 1.0 : 0.0));
        }
    }
    float _e81 = v_6;
    return (_e81 / 5.0);
}

vec3 rd_glare(vec2 uv_4, vec3 S_1, float I, float sz, float time_3) {
    bool local_31 = false;
    float star = 0.0;
    int k_7 = 0;
    vec3 c_13 = vec3(0.0);
    int g_1 = 0;
    if (!((S_1.z < 0.0))) {
        local_31 = (I <= 0.0);
    } else {
        local_31 = true;
    }
    bool _e14 = local_31;
    if (_e14) {
        return vec3(0.0);
    }
    float _e20 = _group_0_binding_4_fs.resolution.x;
    float _e24 = _group_0_binding_4_fs.resolution.y;
    float asp_1 = (_e20 / _e24);
    vec2 q_21 = ((uv_4 - S_1.xy) * vec2(asp_1, 1.0));
    float r_12 = length(q_21);
    float _e35 = _group_0_binding_4_fs.resolution.y;
    float px_3 = (1.0 / _e35);
    float rot_1 = ((0.12 * time_3) + 0.3);
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            int _e94 = k_7;
            k_7 = (_e94 + 1);
        }
        loop_init_9 = false;
        int _e46 = k_7;
        if ((_e46 < 4)) {
        } else {
            break;
        }
        {
            int _e49 = k_7;
            float an_1 = (rot_1 + (float(_e49) * 0.7854));
            vec2 dir_5 = vec2(cos(an_1), sin(an_1));
            float along_1 = abs(dot(q_21, dir_5));
            float perp = abs(dot(q_21, vec2(-(dir_5.y), dir_5.x)));
            int _e65 = k_7;
            bool main_ = ((_e65 % 2) == 0);
            float w_9 = (((main_ ? 1.8 : 1.2) * px_3) + (along_1 * 0.004));
            float _e77 = star;
            star = (_e77 + ((exp((-(perp) / w_9)) * exp((-(along_1) / (sz * (main_ ? 1.0 : 0.5))))) * (main_ ? 1.0 : 0.45)));
        }
    }
    float bloom = ((1.0 / (1.0 + pow((r_12 / (0.005 + (0.003 * sqrt(I)))), 2.0))) + (0.05 * exp((-(r_12) / 0.07))));
    float streak_1 = ((exp((-(abs(q_21.y)) / (1.5 * px_3))) * exp((-(abs(q_21.x)) / ((0.3 * sz) + 0.05)))) * 0.35);
    float _e138 = star;
    c_13 = ((RD_WGOLD * ((bloom * 1.4) + (_e138 * 1.6))) + (vec3(0.8, 0.85, 1.0) * streak_1));
    vec2 D = (vec2(0.5) - S_1.xy);
    float on_1 = (1.0 - smoothstep(0.45, 0.8, length(D)));
    if ((on_1 > 0.0)) {
        bool loop_init_10 = true;
        while(true) {
            if (!loop_init_10) {
                int _e220 = g_1;
                g_1 = (_e220 + 1);
            }
            loop_init_10 = false;
            int _e164 = g_1;
            if ((_e164 < 3)) {
            } else {
                break;
            }
            {
                int _e172 = g_1;
                float m_4 = float[4](0.55, 1.25, 1.6, 2.1)[_e172];
                int _e179 = g_1;
                float rg = float[4](0.025, 0.06, 0.018, 0.09)[_e179];
                int _e198 = g_1;
                vec3 tint_1 = vec3[4](vec3(1.0, 0.7, 0.35), vec3(0.4, 0.75, 1.0), vec3(0.9, 0.5, 1.0), vec3(0.5, 1.0, 0.7))[_e198];
                vec2 gq = ((uv_4 - (S_1.xy + (D * m_4))) * vec2(asp_1, 1.0));
                float e_6 = (length(gq) / rg);
                float disc = (1.0 - smoothstep(0.7, 1.0, e_6));
                vec3 _e214 = c_13;
                c_13 = (_e214 + (((tint_1 * disc) * 0.03) * on_1));
            }
        }
    }
    vec3 _e223 = c_13;
    return (_e223 * I);
}

vec3 rd_heat(float T) {
    vec3 a_23 = mix(vec3(0.7, 0.08, 0.02), vec3(2.4, 1.15, 0.3), clamp((T * 2.0), 0.0, 1.0));
    return (mix(a_23, vec3(3.4, 3.1, 2.6), clamp(((T * 2.0) - 1.0), 0.0, 1.0)) * T);
}

vec2 rd_ripple(float r_5, float a_12) {
    bool local_32 = false;
    bool local_33 = false;
    float e_7 = ((RD_RIP_V * a_12) - r_5);
    if (!((e_7 < -8.0))) {
        local_32 = (r_5 < 16.0);
    } else {
        local_32 = true;
    }
    bool _e13 = local_32;
    if (!(_e13)) {
        local_33 = (a_12 > 5.0);
    } else {
        local_33 = true;
    }
    bool _e20 = local_33;
    if (_e20) {
        return vec2(0.0);
    }
    float env = (((((smoothstep(-8.0, 4.0, e_7) * exp((-(max(e_7, 0.0)) / 130.0))) * exp((-(a_12) / 1.8))) * 3.8) * sqrt((60.0 / (r_5 + 60.0)))) * smoothstep(16.0, 55.0, r_5));
    float ph_1 = ((TAU * e_7) / RD_RIP_L);
    return vec2((env * sin(ph_1)), (((-(env) * cos(ph_1)) * TAU) / RD_RIP_L));
}

vec2 rd_haze(vec2 px_2, float time_4) {
    float _e8 = gnoise3_(vec3((px_2 / vec2(9.0)), (time_4 * 2.3)));
    float _e20 = gnoise3_(vec3(((px_2 / vec2(9.0)) + vec2(17.0)), ((time_4 * 2.3) + 5.0)));
    return (vec2(_e8, _e20) - vec2(0.5));
}

vec2 rd_jet(vec3 p_25, float a_13, vec3 w_3) {
    float y_2 = p_25.y;
    if ((y_2 < -4.0)) {
        return vec2(0.0);
    }
    float v_7 = ((max(y_2, 0.0) + ((30.0 * a_13) * a_13)) / a_13);
    if ((v_7 > RD_JV)) {
        return vec2(0.0);
    }
    float fv = (v_7 / RD_JV);
    float top_2 = smoothstep(0.62, 1.0, fv);
    float R_1 = ((3.0 + (a_13 * ((1.2 + (5.0 * (1.0 - fv))) + (3.6 * top_2)))) + (7.0 * max((a_13 - 3.1666667), 0.0)));
    float rho_3 = length(p_25.xz);
    float prof = exp((-(pow((rho_3 / R_1), 2.0)) * 2.0));
    if ((prof < 0.01)) {
        return vec2(0.0);
    }
    float _e71 = gnoise3_(vec3((w_3.x / ((0.45 * R_1) + 1.0)), (v_7 * 0.16), (w_3.z / ((0.45 * R_1) + 1.0))));
    float dens_1 = (((((prof * clamp(((_e71 * 1.7) - 0.35), 0.0, 1.0)) * ((0.35 + (0.65 * pow((1.0 - fv), 0.6))) + 0.4)) / (0.6 + (0.5 * a_13))) * (1.0 - ((top_2 * top_2) * (3.0 - (2.0 * top_2))))) / (1.0 + (2.0 * top_2)));
    float hot_3 = ((exp((-(a_13) / 1.1)) * (0.4 + (0.6 * prof))) + (0.25 * exp((-(a_13) / 3.0))));
    return vec2(dens_1, hot_3);
}

bool rd_if_on() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].w;
    return (((uint((_e4 + 0.5)) >> 1u) & 1u) == 0u);
}

int rd_if_style() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].w;
    int s_11 = int(((uint((_e4 + 0.5)) >> 2u) & 3u));
    return ((s_11 == 0) ? RD_IF_STYLE : (s_11 - 1));
}

float rd_if_hold() {
    int _e0 = rd_if_style();
    int _e6 = rd_if_style();
    return ((((_e6 == 0) ? 13.0 : ((_e0 == 1) ? 12.0 : 14.0)) - 0.5) / 60.0);
}

float rd_clock() {
    bool local_34 = false;
    float _e0 = now();
    float a_24 = (_e0 - PL_HIT);
    bool _e3 = rd_if_on();
    if (!(!(_e3))) {
        local_34 = (a_24 <= 0.0);
    } else {
        local_34 = true;
    }
    bool _e11 = local_34;
    if (_e11) {
        return _e0;
    }
    float _e12 = rd_if_hold();
    if ((a_24 < _e12)) {
        return 6.9995;
    }
    if ((a_24 < (_e12 + RD_IF_CATCH))) {
        return (7.08 + (((a_24 - _e12) * ((_e12 + RD_IF_CATCH) - RD_IF_JUMP)) / RD_IF_CATCH));
    }
    return _e0;
}

vec2 rd_if_point(vec3 Cb) {
    vec3 _e6 = project_rel((Cb + vec3(0.0, 2.0, 0.0)));
    return ((_e6.z > 0.0) ? _e6.xy : vec2(0.5, 1.2));
}

vec4 rd_if_cut(float a_14) {
    float _e1 = rd_if_hold();
    if ((a_14 >= _e1)) {
        float s_12 = (a_14 - _e1);
        return vec4(-1.0, (1.0 + (0.12 * exp((-(s_12) / 0.05)))), (0.014 * exp((-(s_12) / 0.09))), 9.0);
    }
    float f_10 = ((a_14 * 60.0) + 0.5);
    int _e25 = rd_if_style();
    if ((_e25 == 0)) {
        if ((f_10 < 3.0)) {
            return vec4(0.0, 1.0, 0.012, 1.0);
        }
        if ((f_10 < 6.0)) {
            return vec4(1.0, 3.0, 0.004, 2.0);
        }
        if ((f_10 < 8.0)) {
            return vec4(0.0, 1.35, 0.016, 3.0);
        }
        if ((f_10 < 11.0)) {
            return vec4(2.0, 1.12, 0.007, 3.0);
        }
        return vec4(1.0, 1.9, 0.01, 4.0);
    }
    int _e61 = rd_if_style();
    if ((_e61 == 1)) {
        if ((f_10 < 2.0)) {
            return vec4(0.0, 1.06, 0.01, 1.0);
        }
        if ((f_10 < 5.0)) {
            return vec4(1.0, 3.0, 0.004, 2.0);
        }
        if ((f_10 < 7.0)) {
            return vec4(2.0, 1.6, 0.012, 3.0);
        }
        if ((f_10 < 10.0)) {
            return vec4(0.0, 1.25, 0.02, 4.0);
        }
        return vec4(2.0, 1.9, 0.01, 5.0);
    }
    if ((f_10 < 3.0)) {
        return vec4(0.0, 1.03, 0.006, 1.0);
    }
    return vec4(1.0, (1.04 + ((0.1 * (a_14 - 0.05)) / (_e1 - 0.05))), 0.0015, 2.0);
}

vec3 rd_if_scene(vec2 uv_5) {
    vec4 _e9 = orbitalSceneLod(_group_0_binding_0_fs, vec2(clamp(uv_5, vec2(0.0), vec2(1.0))), 0.0);
    vec3 _e11 = srgb_to_linear(_e9.xyz);
    return _e11;
}

float rd_if_rod(vec2 uv_6, float ar) {
    bool local_35 = false;
    bool local_36 = false;
    vec4 _e4 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e4.xyz;
    vec2 _e6 = anchor_xz();
    float _e11 = block_y();
    float _e18 = rd_nose_y((PL_HIT + max(ar, 0.0)));
    vec3 N_1 = (vec3((floor(_e6.x) + 0.5), ((_e11 + 1.0) + _e18), (floor(_e6.y) + 0.5)) - cam_1);
    vec3 _e27 = world_offset(uv_6, RAY_DEPTH);
    vec3 rd_6 = normalize(_e27);
    vec3 _e36 = pl_ray_seg(rd_6, N_1, (N_1 + vec3(0.0, 171.0, 0.0)), 0.0, 1.0);
    float _e37 = depth_at(uv_6);
    float _e38 = block_y();
    float _e43 = pl_g0_();
    float gyr = (((_e38 + 1.0) - cam_1.y) + _e43);
    bool _e45 = is_sky(_e37);
    if (!(_e45)) {
        vec3 _e49 = world_offset(uv_6, _e37);
        local_35 = (length(_e49) < (_e36.y - RD_R));
    } else {
        local_35 = false;
    }
    bool _e56 = local_35;
    if (!(_e56)) {
        local_36 = ((N_1.y + (RD_L * _e36.z)) < gyr);
    } else {
        local_36 = true;
    }
    bool _e67 = local_36;
    if (_e67) {
        return 0.0;
    }
    float _e73 = _group_0_binding_4_fs.view_params.w;
    float _e78 = _group_0_binding_4_fs.resolution.y;
    float w_10 = ((_e36.y * _e73) / _e78);
    return (1.0 - smoothstep((RD_R - w_10), (RD_R + w_10), _e36.x));
}

vec3 rd_if_blur(vec3 col_4, vec2 uv_7, vec2 P_2, float amt, float ca, float ar_1) {
    vec3 acc_1 = vec3(0.0);
    int k_8 = 0;
    vec2 _e7 = pl_px;
    float jit_1 = fract((52.982918 * fract(dot(_e7, vec2(0.06711056, 0.00583715)))));
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e56 = k_8;
            k_8 = (_e56 + 1);
        }
        loop_init_11 = false;
        int _e21 = k_8;
        if ((_e21 < 8)) {
        } else {
            break;
        }
        {
            int _e24 = k_8;
            float f_11 = (1.0 - ((amt * (float(_e24) + jit_1)) / 8.0));
            vec2 o_9 = ((uv_7 - P_2) * f_11);
            vec3 _e38 = rd_if_scene((P_2 + (o_9 * (1.0 + ca))));
            vec3 _e41 = rd_if_scene((P_2 + o_9));
            vec3 _e47 = rd_if_scene((P_2 + (o_9 * (1.0 - ca))));
            vec3 c_31 = vec3(_e38.x, _e41.y, _e47.z);
            vec3 _e50 = acc_1;
            float _e53 = rd_if_rod((P_2 + o_9), ar_1);
            acc_1 = (_e50 + mix(c_31, RD_IF_ROD, _e53));
        }
    }
    vec3 _e59 = rd_if_scene(uv_7);
    float _e61 = rd_if_rod(uv_7, ar_1);
    vec3 sharp = mix(_e59, RD_IF_ROD, _e61);
    vec3 _e63 = acc_1;
    return max(((col_4 + (_e63 / vec3(8.0))) - sharp), vec3(0.0));
}

float rd_if_rim(vec2 uv_8) {
    vec4 _e3 = _group_0_binding_4_fs.camera_position;
    vec3 cam_2 = _e3.xyz;
    vec2 _e5 = anchor_xz();
    float _e10 = block_y();
    float _e14 = rd_nose_y(PL_HIT);
    vec3 N_2 = (vec3((floor(_e5.x) + 0.5), ((_e10 + 1.0) + _e14), (floor(_e5.y) + 0.5)) - cam_2);
    vec3 _e23 = world_offset(uv_8, RAY_DEPTH);
    vec3 rd_7 = normalize(_e23);
    vec3 _e32 = pl_ray_seg(rd_7, N_2, (N_2 + vec3(0.0, 177.0, 0.0)), 0.0, 1.0);
    float _e33 = block_y();
    float _e38 = pl_g0_();
    float gyr_1 = (((_e33 + 1.0) - cam_2.y) + _e38);
    if (((N_2.y + (177.0 * _e32.z)) < (gyr_1 + 1.0))) {
        return 0.0;
    }
    float _e53 = _group_0_binding_4_fs.view_params.w;
    float _e58 = _group_0_binding_4_fs.resolution.y;
    float w_11 = ((_e32.y * _e53) / _e58);
    float e_8 = (_e32.x - RD_R);
    return (smoothstep(-(w_11), 0.0, e_8) * (1.0 - smoothstep((3.0 * w_11), (4.0 * w_11), e_8)));
}

float rd_if_pln(float x_7, uint seed_16, uint k_9) {
    float i_32 = floor(x_7);
    float _e8 = mh(uint((int(i_32) + 65536)), seed_16, k_9);
    float _e13 = mh(uint((int(i_32) + 65537)), seed_16, k_9);
    return ((mix(_e8, _e13, (x_7 - i_32)) * 2.0) - 1.0);
}

float rd_if_bpath(float s_3, uint seed_17, uint k_10) {
    float _e5 = rd_if_pln((s_3 * 9.0), seed_17, k_10);
    float _e12 = rd_if_pln((s_3 * 27.0), seed_17, (k_10 + 1u));
    return (((0.075 * _e5) + (0.028 * _e12)) * smoothstep(0.0, 0.08, s_3));
}

vec3 rd_if_bolt1_(vec2 q_7, vec2 o_4, float ang_4, float len_1, float w0_, uint seed_18, uint k_11) {
    bool local_37 = false;
    vec2 d_13 = vec2(cos(ang_4), sin(ang_4));
    vec2 p_27 = (q_7 - o_4);
    float s_13 = dot(p_27, d_13);
    if (!((s_13 < -0.01))) {
        local_37 = (s_13 > len_1);
    } else {
        local_37 = true;
    }
    bool _e19 = local_37;
    if (_e19) {
        return vec3(1000.0, 0.0, 1.0);
    }
    float t_8 = ((d_13.x * p_27.y) - (d_13.y * p_27.x));
    float along_2 = clamp((s_13 / len_1), 0.0, 1.0);
    float _e33 = rd_if_bpath(s_13, seed_18, k_11);
    return vec3(abs((t_8 - _e33)), (w0_ * pow((1.0 - along_2), 0.7)), along_2);
}

vec3 rd_if_bolts(vec2 q_8, uint b_6, uint seed_19) {
    float core = 0.0;
    float glow = 0.0;
    float hot_1 = 0.0;
    uint i_16 = 0u;
    uint j_1 = 0u;
    float _e6 = _group_0_binding_4_fs.resolution.y;
    float px_4 = (1.0 / _e6);
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            uint _e171 = i_16;
            i_16 = (_e171 + 1u);
        }
        loop_init_12 = false;
        uint _e17 = i_16;
        if ((_e17 < 8u)) {
        } else {
            break;
        }
        {
            uint _e23 = i_16;
            uint k_12 = (20480u + (((b_6 * 16u) + _e23) * 8u));
            uint _e29 = i_16;
            uint _e31 = i_16;
            float _e32 = mh(_e31, seed_19, k_12);
            float ang_6 = ((TAU * (float(_e29) + (0.8 * _e32))) / 8.0);
            uint _e39 = i_16;
            float _e42 = mh(_e39, seed_19, (k_12 + 1u));
            float len_3 = (0.4 + (0.95 * _e42));
            uint _e47 = i_16;
            float _e50 = mh(_e47, seed_19, (k_12 + 2u));
            float w0_1 = (0.007 + (0.013 * _e50));
            uint _e55 = i_16;
            float _e58 = mh(_e55, seed_19, (k_12 + 4u));
            float sb = (len_3 * (0.2 + (0.4 * _e58)));
            vec2 d_14 = vec2(cos(ang_6), sin(ang_6));
            float _e74 = rd_if_bpath(sb, seed_19, (k_12 + 3u));
            vec2 o2_ = ((d_14 * sb) + (vec2(-(d_14.y), d_14.x) * _e74));
            uint _e77 = i_16;
            float _e80 = mh(_e77, seed_19, (k_12 + 5u));
            uint _e86 = i_16;
            float _e89 = mh(_e86, seed_19, (k_12 + 6u));
            float ang2_ = (ang_6 + (((_e80 > 0.5) ? 1.0 : -1.0) * (0.35 + (0.5 * _e89))));
            float w2_ = ((w0_1 * 0.6) * pow((1.0 - (sb / len_3)), 0.7));
            j_1 = 0u;
            bool loop_init_13 = true;
            while(true) {
                if (!loop_init_13) {
                    uint _e168 = j_1;
                    j_1 = (_e168 + 1u);
                }
                loop_init_13 = false;
                uint _e106 = j_1;
                if ((_e106 < 2u)) {
                } else {
                    break;
                }
                {
                    vec3 _e113 = rd_if_bolt1_(q_8, vec2(0.0), ang_6, len_3, w0_1, seed_19, (k_12 + 3u));
                    vec3 _e119 = rd_if_bolt1_(q_8, o2_, ang2_, ((len_3 - sb) * 0.6), w2_, seed_19, (k_12 + 7u));
                    uint _e120 = j_1;
                    vec3 bt = ((_e120 == 1u) ? _e119 : _e113);
                    if ((bt.x > 0.2)) {
                        continue;
                    }
                    float _e127 = core;
                    core = max(_e127, (1.0 - smoothstep((bt.y - px_4), (bt.y + px_4), bt.x)));
                    float _e137 = hot_1;
                    hot_1 = max(_e137, (1.0 - smoothstep(((bt.y * 0.3) - px_4), ((bt.y * 0.3) + px_4), bt.x)));
                    float _e151 = glow;
                    glow = max(_e151, (exp((-(max((bt.x - bt.y), 0.0)) / 0.022)) * (1.0 - (bt.z * bt.z))));
                }
            }
        }
    }
    float _e174 = core;
    float _e175 = glow;
    float _e176 = hot_1;
    return vec3(_e174, _e175, _e176);
}

float rd_if_tone(vec2 uv_9) {
    float _e1 = depth_at(uv_9);
    bool _e2 = is_sky(_e1);
    if (_e2) {
        return 1.0;
    }
    vec3 _e4 = world_offset(uv_9, _e1);
    float len_4 = length(_e4);
    vec4 _e9 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv_9), 0.0);
    vec3 _e11 = srgb_to_linear(_e9.xyz);
    float lum = dot(_e11, vec3(0.2126, 0.7152, 0.0722));
    return (((0.55 * lum) / (lum + 0.12)) + (0.75 * smoothstep(250.0, 1400.0, len_4)));
}

float rd_if_mask(vec2 uv_10) {
    vec4 _e3 = _group_0_binding_4_fs.resolution;
    vec2 o_10 = (2.0 * _e3.zw);
    float _e11 = rd_if_tone((uv_10 + vec2(o_10.x, o_10.y)));
    float _e17 = rd_if_tone((uv_10 + vec2(-(o_10.x), o_10.y)));
    float _e24 = rd_if_tone((uv_10 + vec2(o_10.x, -(o_10.y))));
    float _e27 = rd_if_tone((uv_10 - o_10));
    float v_8 = (0.25 * (((_e11 + _e17) + _e24) + _e27));
    return smoothstep(0.5, 0.6, v_8);
}

float rd_if_core(vec2 qj, float size) {
    float th_2 = atan(qj.y, qj.x);
    float c_32 = (size * (1.0 + ((0.18 * sin(((th_2 * 23.0) + 1.3))) * sin(((th_2 * 37.0) + 0.4)))));
    return (1.0 - smoothstep((c_32 * 0.7), c_32, length((qj * vec2(0.55, 1.6)))));
}

float rd_if_halo(vec2 qj_1, float size_1) {
    float d_15 = length((qj_1 * vec2(0.55, 1.6)));
    return exp((-(pow((d_15 / size_1), 2.0)) * 1.5));
}

float rd_if_focus(vec2 q_9, uint b_7, uint seed_20, float n_2, float wmax) {
    float r_13 = max(length(q_9), 0.0001);
    float th_3 = ((atan(q_9.y, q_9.x) / TAU) + 0.5);
    float fb = float(b_7);
    float wob = (((0.08 * sin((((r_13 * 6.0) + (fb * 2.3)) + (th_3 * 9.0)))) + (0.035 * sin(((r_13 * 17.0) - (fb * 4.1))))) * smoothstep(0.0, 0.25, r_13));
    float u_18 = ((th_3 * n_2) + wob);
    float id = floor(u_18);
    uint k_13 = (uint((int(id) + 1000)) + (977u * b_7));
    float _e51 = mh(k_13, seed_20, 1218u);
    float _e53 = mh(k_13, seed_20, 1219u);
    float _e55 = mh(k_13, seed_20, 1220u);
    if ((_e53 < 0.3)) {
        return 0.0;
    }
    float r0_3 = (0.1 + ((0.3 * _e55) * _e55));
    float w_12 = ((wmax * (0.3 + (0.7 * _e51))) * smoothstep(r0_3, ((r0_3 + 0.45) + (0.4 * _e51)), r_13));
    float f_12 = abs((fract(u_18) - 0.5));
    float _e83 = _group_0_binding_4_fs.resolution.y;
    float px_5 = ((((1.0 / _e83) / r_13) * n_2) / TAU);
    return ((1.0 - smoothstep(((w_12 * 0.5) - px_5), ((w_12 * 0.5) + px_5), f_12)) * step(r0_3, r_13));
}

vec3 rd_impact(vec3 col_5, vec2 uv_11, float a_15, vec3 Cb_1, uint seed_21) {
    vec3 c_14 = vec3(0.0);
    vec3 c_15 = vec3(0.0);
    vec3 c_16 = vec3(0.0);
    vec3 c_17 = vec3(0.0);
    vec3 c_18 = vec3(0.0);
    vec3 c_19 = vec3(0.0);
    float _e8 = _group_0_binding_4_fs.resolution.x;
    float _e12 = _group_0_binding_4_fs.resolution.y;
    float asp_2 = (_e8 / _e12);
    vec2 _e14 = rd_if_point(Cb_1);
    vec4 _e17 = rd_if_cut(max(a_15, 0.0));
    vec2 qj_2 = ((uv_11 - _e14) * vec2(asp_2, 1.0));
    vec2 q_22 = (qj_2 * max(_e17.y, (1.0 + (4.0 * _e17.z))));
    float r_14 = length(q_22);
    vec3 lw = vec3(0.2126, 0.7152, 0.0722);
    if ((a_15 < 0.0)) {
        float e_9 = smoothstep(-0.035, 0.0, a_15);
        return mix(col_5, (vec3(dot(col_5, lw)) * 0.5), ((e_9 * 0.7) * smoothstep(0.05, 0.7, r_14)));
    }
    float _e51 = rd_if_hold();
    if ((a_15 >= _e51)) {
        float s_14 = (a_15 - _e51);
        c_14 = col_5;
        float bl = exp((-(s_14) / 0.11));
        if ((bl > 0.1)) {
            vec3 _e61 = c_14;
            float _e66 = rd_clock();
            vec3 _e69 = rd_if_blur(_e61, uv_11, _e14, (0.35 * bl), (0.06 * bl), (_e66 - PL_HIT));
            c_14 = _e69;
        }
        int _e78 = rd_if_style();
        int _e86 = rd_if_style();
        vec3 tint_2 = ((_e86 == 0) ? vec3(1.0, 0.22, 0.16) : ((_e78 == 1) ? vec3(1.0, 0.74, 0.38) : vec3(1.0, 0.86, 0.68)));
        int _e90 = rd_if_style();
        float tau_2 = ((_e90 == 2) ? 0.6 : 0.35);
        float g_5 = (exp((-(s_14) / tau_2)) * smoothstep(RD_IF_END, 1.2, a_15));
        vec3 _e103 = c_14;
        return (_e103 + ((tint_2 * g_5) * (0.03 + (0.7 * exp((-(r_14) / 0.18))))));
    }
    int kind_1 = int((_e17.x + 0.5));
    uint b_16 = uint(_e17.w);
    float _e122 = rd_if_rod(uv_11, 0.0);
    float _e123 = rd_if_rim(uv_11);
    float rim = (_e123 * (1.0 - _e122));
    int _e127 = rd_if_style();
    if ((_e127 == 0)) {
        vec3 _e130 = rd_if_bolts(q_22, b_16, seed_21);
        if ((kind_1 == 2)) {
            float l_1 = dot(col_5, lw);
            c_15 = mix(vec3(0.1, 0.0, 0.015), vec3(0.95, 0.92, 0.9), smoothstep(0.04, 0.75, l_1));
            vec3 _e147 = c_15;
            c_15 = mix(_e147, vec3(0.6, 0.02, 0.03), (clamp(_e130.y, 0.0, 1.0) * 0.6));
            vec3 _e157 = c_15;
            return (_e157 * (1.0 - (0.9 * _e130.x)));
        }
        float _e164 = rd_if_mask(uv_11);
        float m_5 = max((_e164 * (1.0 - _e122)), 0.0);
        float _e171 = rd_if_core(qj_2, 0.02);
        if ((kind_1 == 0)) {
            c_16 = mix(vec3(0.02, 0.0, 0.006), vec3(0.88, 0.85, 0.82), m_5);
            vec3 _e184 = c_16;
            float _e192 = rd_if_halo(qj_2, 0.045);
            c_16 = mix(_e184, vec3(0.8, 0.02, 0.04), (clamp(((_e130.y + rim) + (0.9 * _e192)), 0.0, 1.0) * 0.9));
            vec3 _e200 = c_16;
            return (((_e200 * (1.0 - _e130.x)) * (1.0 - _e171)) * (1.0 - _e122));
        }
        c_17 = (vec3(0.012, 0.0, 0.003) + (vec3(0.035, 0.0, 0.005) * m_5));
        vec3 _e222 = c_17;
        float _e234 = rd_if_halo(qj_2, 0.05);
        c_17 = (_e222 + (vec3(1.0, 0.05, 0.04) * (((_e130.y * 0.9) + (rim * 1.4)) + (1.6 * _e234))));
        vec3 _e240 = c_17;
        c_17 = mix(_e240, vec3(1.6, 0.25, 0.15), _e130.x);
        vec3 _e247 = c_17;
        c_17 = mix(_e247, vec3(1.4, 1.2, 1.1), _e130.z);
        vec3 _e254 = c_17;
        return ((_e254 * (1.0 - _e171)) * (1.0 - (_e122 * (1.0 - _e130.x))));
    }
    int _e265 = rd_if_style();
    if ((_e265 == 1)) {
        float _e274 = rd_if_focus(q_22, b_16, seed_21, 40.0, ((kind_1 == 1) ? 0.65 : 0.8));
        float l_2 = ((_e274 * (1.0 - _e122)) * (1.0 - rim));
        float _e282 = rd_if_core(qj_2, 0.022);
        float _e283 = rd_if_mask(uv_11);
        float m_6 = max(max((_e283 * (1.0 - _e122)), rim), _e282);
        if ((kind_1 == 0)) {
            return vec3(abs((m_6 - l_2)));
        }
        if ((kind_1 == 1)) {
            vec3 base = mix(vec3(1.0, 0.96, 0.9), vec3(0.015, 0.01, 0.008), (max(m_6, rim) * (1.0 - _e282)));
            return mix(base, vec3(1.3, 0.90999997, 0.26), l_2);
        }
        vec3 gold = vec3(1.0, 0.64, 0.14);
        vec3 umb = vec3(0.07, 0.025, 0.008);
        return mix(umb, gold, abs((m_6 - l_2)));
    }
    if ((kind_1 == 0)) {
        float _e327 = rd_if_mask(uv_11);
        float _e331 = rd_if_focus(q_22, 7u, seed_21, 56.0, 0.5);
        c_18 = (mix(vec3(0.62, 0.55, 0.48), vec3(1.25, 1.2, 1.1), _e327) * (1.0 - ((0.25 * _e331) * (1.0 - (_e327 * 0.6)))));
        vec3 _e352 = c_18;
        float _e358 = rd_if_core(qj_2, 0.05);
        float _e360 = rd_if_halo(qj_2, 0.12);
        c_18 = (_e352 + (vec3(1.5, 1.3, 1.0) * (_e358 + (0.8 * _e360))));
        vec3 _e366 = c_18;
        return mix(_e366, vec3(0.01), _e122);
    }
    float s_15 = (a_15 - 0.05);
    float rr_1 = (0.03 + (s_15 * 7.5));
    float e_10 = (r_14 - rr_1);
    vec2 dir_6 = (q_22 / vec2(max(r_14, 0.0001)));
    vec2 duv = ((dir_6 * vec2((1.0 / asp_2), 1.0)) / vec2(max(_e17.y, (1.0 + (4.0 * _e17.z)))));
    float bump_1 = exp(-(pow((e_10 / 0.05), 2.0)));
    vec3 _e407 = rd_if_blur(col_5, uv_11, _e14, (0.05 + (0.25 * s_15)), 0.006, 0.0);
    c_19 = _e407;
    if ((bump_1 > 0.01)) {
        float w_13 = (0.035 * bump_1);
        vec3 _e417 = rd_if_scene((uv_11 - ((duv * w_13) * 1.6)));
        vec3 _e421 = rd_if_scene((uv_11 - (duv * w_13)));
        vec3 _e427 = rd_if_scene((uv_11 - ((duv * w_13) * 0.4)));
        vec3 rc = vec3(_e417.x, _e421.y, _e427.z);
        vec3 _e430 = c_19;
        vec3 _e432 = rd_if_scene(uv_11);
        c_19 = max(((_e430 + rc) - _e432), vec3(0.0));
    }
    vec3 _e437 = c_19;
    float l_3 = dot(_e437, lw);
    vec3 _e444 = c_19;
    c_19 = smoothstep(vec3(0.04), vec3(0.8), mix(vec3(l_3), _e444, 0.3));
    float passed = smoothstep(0.02, -0.04, e_10);
    vec3 _e451 = c_19;
    c_19 = ((_e451 * mix(vec3(0.74, 0.77, 0.86), vec3(0.86, 0.85, 0.84), passed)) * (1.0 - (0.45 * smoothstep(0.4, 1.1, r_14))));
    vec3 _e470 = c_19;
    c_19 = (((_e470 + ((vec3(1.0, 0.25, 0.1) * exp(-(pow(((e_10 + 0.012) / 0.006), 2.0)))) * 0.9)) + ((vec3(1.0, 0.95, 0.85) * exp(-(pow((e_10 / 0.005), 2.0)))) * 1.2)) + ((vec3(0.15, 0.35, 1.0) * exp(-(pow(((e_10 - 0.012) / 0.006), 2.0)))) * 0.9));
    vec3 _e517 = c_19;
    float _e523 = rd_if_core(qj_2, 0.035);
    return (_e517 + (vec3(1.5, 1.35, 1.1) * _e523));
}

PlOut rod(StageIn in_, uint stage, vec4 up, vec3 up_e) {
    vec2 uv_12 = vec2(0.0);
    float d_5 = 0.0;
    vec3 scene = vec3(0.0);
    bool local_38 = false;
    bool local_39 = false;
    vec3 col_6 = vec3(0.0);
    vec2 wuv = vec2(0.0);
    float shade = 1.0;
    float lift = 0.0;
    bool local_40 = false;
    bool local_41 = false;
    float hs_1 = 0.0;
    vec4 hc = vec4(0.0, 0.0, 0.0, 1.0);
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    vec3 skyl = vec3(0.0);
    float nsk = 1.0;
    int s_4 = 0;
    bool local_48 = false;
    bool local_49 = false;
    float th = 0.0;
    bool local_50 = false;
    bool local_51 = false;
    vec2 dirs = vec2(0.0);
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    bool local_55 = false;
    bool local_56 = false;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    float col_t = 0.0;
    bool local_60 = false;
    bool local_61 = false;
    PlCol cl = PlCol(0.0, vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    bool local_62 = false;
    float t_4 = 0.0;
    float tr = 1.0;
    vec3 acc_2 = vec3(0.0);
    float tmid = 0.0;
    float wmid = 0.0;
    int nl_1 = 0;
    float lc_face = 0.0;
    float lc_bulk = 1.0;
    float sky_occ = 0.0;
    int i_17 = 0;
    bool local_63 = false;
    float den = 0.0;
    vec4 sd = vec4(0.0);
    bool local_64 = false;
    bool local_65 = false;
    bool local_66 = false;
    vec3 alb = vec3(0.0);
    vec3 c_20 = vec3(0.0);
    bool local_67 = false;
    bool local_68 = false;
    float t0_ = 0.0;
    float t1_ = 0.0;
    float tr_1 = 1.0;
    vec3 acc_3 = vec3(0.0);
    int i_18 = 0;
    bool local_69 = false;
    float ylo = 0.0;
    float yhi = 0.0;
    vec4 loc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    float t0_1 = 0.0;
    float t1_1 = 0.0;
    bool local_70 = false;
    bool local_71 = false;
    vec2 seg[3] = vec2[3](vec2(0.0), vec2(0.0), vec2(0.0));
    int ns[3] = int[3](14, 0, 0);
    bool local_72 = false;
    float tr_2 = 1.0;
    vec3 acc_4 = vec3(0.0);
    int order[3] = int[3](0, 2, 1);
    int si = 0;
    bool local_73 = false;
    bool local_74 = false;
    int i_19 = 0;
    vec3 gr = vec3(0.0);
    bool local_75 = false;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    float Ih = 0.0;
    vec3 segA = vec3(0.0);
    vec3 segB = vec3(0.0);
    bool local_80 = false;
    bool local_81 = false;
    bool local_82 = false;
    bool local_83 = false;
    bool local_84 = false;
    vec3 c_21 = vec3(0.0);
    bool local_85 = false;
    float near = 0.0;
    float near_hi = 0.0;
    bool local_86 = false;
    bool local_87 = false;
    float low = 0.0;
    int i_20 = 0;
    bool local_88 = false;
    bool local_89 = false;
    bool local_90 = false;
    bool local_91 = false;
    bool local_92 = false;
    bool local_93 = false;
    float cov = 0.0;
    float smk = 0.0;
    vec3 hot_2 = vec3(0.0);
    float low_1 = 0.0;
    int i_21 = 0;
    PlChunk ch_1 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    bool local_94 = false;
    bool local_95 = false;
    bool local_96 = false;
    bool local_97 = false;
    bool local_98 = false;
    float keep = 1.0;
    float shine = 0.0;
    uint i_22 = 0u;
    uint j_2 = 0u;
    bool local_99 = false;
    bool local_100 = false;
    bool local_101 = false;
    bool local_102 = false;
    float up_t = up_e.x;
    uv_12 = in_.uv;
    float _e7 = rd_clock();
    vec4 _e10 = _group_0_binding_4_fs.camera_position;
    vec3 cam_3 = _e10.xyz;
    float _e12 = intensity_v();
    float _e13 = seed_v();
    uint seed_22 = uint(_e13);
    float _e18 = _group_0_binding_4_fs.view_params.w;
    float _e22 = _group_0_binding_4_fs.resolution.y;
    float px_a_1 = (_e18 / _e22);
    vec2 _e24 = anchor_xz();
    float _e25 = block_y();
    float gy_1 = (_e25 + 1.0);
    vec3 C_7 = (vec3(_e24.x, gy_1, _e24.y) - cam_3);
    float _e32 = pl_g0_();
    vec3 C_8 = (C_7 + vec3(0.0, _e32, 0.0));
    vec3 Rax = (vec3((floor(_e24.x) + 0.5), gy_1, (floor(_e24.y) + 0.5)) - cam_3);
    float _e51 = _group_0_binding_4_fs.mod_params[3].x;
    float _e56 = _group_0_binding_4_fs.mod_params[3].y;
    float _e61 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me_3 = (vec3(_e51, _e56, _e61) - cam_3);
    float dme_3 = length((me_3 - C_7).xz);
    vec4 _e69 = _group_0_binding_4_fs.sun;
    vec3 sun = _e69.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_1 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    if ((stage == 1u)) {
        vec4 _e113 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e113.xy);
        ivec2 q_23 = (ivec2(floor(in_.position.xy)) * 2);
        ivec2 q1_2 = min((q_23 + ivec2(1)), (full - ivec2(1)));
        vec4 _e135 = _group_0_binding_4_fs.resolution;
        float _e138 = depth_at(((vec2(q_23) + vec2(0.5)) * _e135.zw));
        vec4 _e149 = _group_0_binding_4_fs.resolution;
        float _e152 = depth_at(((vec2(float(q1_2.x), float(q_23.y)) + vec2(0.5)) * _e149.zw));
        vec4 _e163 = _group_0_binding_4_fs.resolution;
        float _e166 = depth_at(((vec2(float(q_23.x), float(q1_2.y)) + vec2(0.5)) * _e163.zw));
        vec4 _e173 = _group_0_binding_4_fs.resolution;
        float _e176 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e173.zw));
        ivec2 hq = ivec2(floor(in_.position.xy));
        d_5 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e138, _e152), max(_e166, _e176)) : min(min(_e138, _e152), min(_e166, _e176)));
        vec4 _e201 = _group_0_binding_4_fs.resolution;
        uv_12 = ((vec2(q_23) + vec2(1.0)) * _e201.zw);
    } else {
        vec2 _e204 = uv_12;
        float _e205 = depth_at(_e204);
        d_5 = _e205;
    }
    float _e206 = d_5;
    bool _e207 = is_sky(_e206);
    vec2 _e208 = uv_12;
    float _e209 = d_5;
    vec3 _e212 = world_offset(_e208, (_e207 ? 0.5 : _e209));
    float scene_len_1 = (!(_e207) ? length(_e212) : 1000000000.0);
    vec2 _e217 = uv_12;
    vec3 _e219 = world_offset(_e217, RAY_DEPTH);
    vec3 rd_8 = normalize(_e219);
    vec2 _e223 = uv_12;
    vec4 _e225 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e223), 0.0);
    vec3 _e227 = srgb_to_linear(_e225.xyz);
    scene = _e227;
    float fade = (1.0 - smoothstep(52.0, PL_LEN, _e7));
    float a_25 = (_e7 - PL_HIT);
    int _e236 = pl_n();
    bool have = (_e236 > 1);
    float u_19 = clamp(((_e7 - PL_SEEN) / 6.0), 0.0, 1.0);
    if (have) {
        local_38 = (_e7 > 0.9);
    } else {
        local_38 = false;
    }
    bool _e249 = local_38;
    if (_e249) {
        local_39 = (_e7 < PL_HIT);
    } else {
        local_39 = false;
    }
    bool falling = local_39;
    float I_fall = (smoothstep(0.9, 1.5, _e7) * (0.6 + (3.4 * pow(u_19, 4.0))));
    float I_post = ((a_25 > 0.0) ? ((0.3 + (0.7 * exp((-(a_25) / 10.0)))) * fade) : 0.0);
    float burst = ((a_25 > 0.0) ? exp((-(a_25) / 0.9)) : 0.0);
    float _e287 = rd_nose_y(_e7);
    vec3 N_3 = (Rax + vec3(0.0, _e287, 0.0));
    float _e292 = rd_top_end();
    vec3 Ssrc = ((_e7 < PL_HIT) ? (N_3 + vec3(0.0, 1.0, 0.0)) : (Rax + vec3(0.0, (_e292 - 1.0), 0.0)));
    vec3 _e307 = scene;
    col_6 = _e307;
    if ((stage != 1u)) {
        vec2 _e311 = uv_12;
        wuv = _e311;
        if (!(_e207)) {
            local_40 = (a_25 > 0.0);
        } else {
            local_40 = false;
        }
        bool _e323 = local_40;
        if (_e323) {
            local_41 = (a_25 < 5.0);
        } else {
            local_41 = false;
        }
        bool _e329 = local_41;
        if (_e329) {
            vec3 p_28 = (_e212 - C_7);
            float r_15 = length(p_28.xz);
            vec2 _e333 = rd_ripple(r_15, a_25);
            vec2 rh = (_e333 * _e12);
            if ((abs(rh.x) > 0.02)) {
                vec3 _e344 = project_rel((_e212 - vec3(0.0, rh.x, 0.0)));
                vec2 _e345 = wuv;
                vec2 _e347 = uv_12;
                wuv = (_e345 + (_e344.xy - _e347));
                vec3 nr = normalize(vec3(((-(rh.y) * p_28.x) / max(r_15, 1.0)), 1.0, ((-(rh.y) * p_28.z) / max(r_15, 1.0))));
                float l0_3 = (0.3 + (0.7 * max(L_1.y, 0.0)));
                shade = (((0.3 + (0.7 * max(dot(nr, L_1), 0.0))) / l0_3) * (1.0 + (1.2 * (dot(nr, -(rd_8)) - max(-(rd_8.y), 0.0)))));
                lift = (max(rh.x, 0.0) * 0.05);
            }
        }
        if (falling) {
            vec3 _e408 = pl_ray_seg(rd_8, N_3, (N_3 + vec3(0.0, 261.0, 0.0)), 0.0, 1.0);
            if ((_e408.y < scene_len_1)) {
                float _e411 = hs_1;
                hs_1 = (_e411 + (((exp((-(_e408.x) / (9.3 + (4.0 * _e408.z)))) * (0.4 + (0.6 * u_19))) * 4.0) * (1.0 - (0.6 * _e408.z))));
            }
        }
        if ((a_25 > 0.0)) {
            float _e442 = rd_top_end();
            vec3 _e451 = pl_ray_seg(rd_8, (Rax + vec3(0.0, -50.0, 0.0)), (Rax + vec3(0.0, (_e442 + 25.0), 0.0)), 0.0, 1.0);
            if ((_e451.y < (scene_len_1 + 2.0))) {
                float _e456 = hs_1;
                hs_1 = (_e456 + ((((0.3 + (0.7 * exp((-(a_25) / 12.0)))) * exp(-(pow((_e451.x / 20.0), 2.0)))) * 3.5) * fade));
            }
        }
        float _e477 = hs_1;
        if ((_e477 > 0.02)) {
            vec2 _e480 = wuv;
            vec2 _e483 = rd_haze(in_.position.xy, _e7);
            float _e484 = hs_1;
            vec4 _e489 = _group_0_binding_4_fs.resolution;
            wuv = (_e480 + (((_e483 * _e484) * _e12) * _e489.zw));
        }
        vec2 _e493 = wuv;
        vec2 _e494 = uv_12;
        if (any(notEqual(_e493, _e494))) {
            vec2 _e499 = wuv;
            vec4 _e506 = orbitalSceneLod(_group_0_binding_0_fs, vec2(clamp(_e499, vec2(0.0), vec2(1.0))), 0.0);
            vec3 _e508 = srgb_to_linear(_e506.xyz);
            col_6 = _e508;
            vec3 _e509 = col_6;
            scene = _e509;
        }
        vec3 _e510 = col_6;
        float _e511 = shade;
        float _e520 = lift;
        col_6 = ((_e510 * clamp(_e511, 0.4, 1.8)) + ((vec3(0.55, 0.5, 0.42) * _e520) * (0.3 + (0.7 * day))));
    }
    if ((stage != 1u)) {
        local_42 = !(_e207);
    } else {
        local_42 = false;
    }
    bool _e540 = local_42;
    if (_e540) {
        local_43 = (_e7 > PL_HIT);
    } else {
        local_43 = false;
    }
    bool _e546 = local_43;
    if (_e546) {
        local_44 = (_e7 < 13.0);
    } else {
        local_44 = false;
    }
    bool _e552 = local_44;
    if (_e552) {
        float rfr = (PL_V * (_e7 - PL_HIT));
        float rs_4 = length((_e212 - C_7).xz);
        float e_11 = (rfr - rs_4);
        float gust = (exp(-(pow((e_11 / 14.0), 2.0))) + ((0.4 * exp((-(max(e_11, 0.0)) / 50.0))) * step(0.0, e_11)));
        float _e580 = scene.y;
        float _e582 = scene.x;
        if ((_e580 > (_e582 * 1.1))) {
            float _e589 = scene.y;
            float _e591 = scene.z;
            local_45 = (_e589 > (_e591 * 1.05));
        } else {
            local_45 = false;
        }
        bool green = local_45;
        if ((gust > 0.03)) {
            local_46 = green;
        } else {
            local_46 = false;
        }
        bool _e602 = local_46;
        if (_e602) {
            float _e606 = _group_0_binding_4_fs.resolution.y;
            float _e610 = _group_0_binding_4_fs.view_params.w;
            float fpx0_ = (_e606 / (2.0 * tan((_e610 * 0.5))));
            float amp_1 = (min(((0.45 * fpx0_) / max(scene_len_1, 1.0)), 7.0) * gust);
            float ph_2 = dot(floor((in_.position.xy / vec2(6.0))), vec2(0.37, 0.71));
            vec2 off_1 = (vec2(sin(((_e7 * 29.0) + (ph_2 * 5.0))), cos(((_e7 * 23.0) + (ph_2 * 3.0)))) * amp_1);
            vec2 _e651 = uv_12;
            vec4 _e654 = _group_0_binding_4_fs.resolution;
            vec4 _e659 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e651 + (off_1 * _e654.zw))), 0.0);
            vec3 _e661 = srgb_to_linear(_e659.xyz);
            if ((_e661.y > (_e661.x * 1.1))) {
                local_47 = (_e661.y > (_e661.z * 1.05));
            } else {
                local_47 = false;
            }
            bool _e675 = local_47;
            if (_e675) {
                col_6 = _e661;
            }
        }
    }
    vec4 _e678 = _group_0_binding_4_fs.sky_color;
    vec3 _e680 = srgb_to_linear(_e678.xyz);
    skyl = _e680;
    bool loop_init_14 = true;
    while(true) {
        if (!loop_init_14) {
            int _e710 = s_4;
            s_4 = (_e710 + 1);
        }
        loop_init_14 = false;
        int _e686 = s_4;
        if ((_e686 < 3)) {
        } else {
            break;
        }
        {
            int _e689 = s_4;
            vec2 su_2 = vec2((0.2 + (0.3 * float(_e689))), 0.04);
            float _e697 = depth_at(su_2);
            bool _e698 = is_sky(_e697);
            if (_e698) {
                vec3 _e699 = skyl;
                vec4 _e703 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su_2), 0.0);
                vec3 _e705 = srgb_to_linear(_e703.xyz);
                skyl = (_e699 + _e705);
                float _e707 = nsk;
                nsk = (_e707 + 1.0);
            }
        }
    }
    vec3 _e713 = skyl;
    float _e714 = nsk;
    skyl = (_e713 / vec3(_e714));
    vec3 _e721 = skyl;
    vec3 amb = mix(vec3(0.03, 0.035, 0.05), ((_e721 * 0.85) + vec3(0.04)), day);
    vec3 sunc = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun.y)), warm) * sun_up) + (vec3(0.07, 0.09, 0.14) * moon));
    vec4 _e755 = _group_0_binding_4_fs.fog_color;
    vec3 _e757 = srgb_to_linear(_e755.xyz);
    vec3 _e762 = skyl;
    vec3 haze_c = mix(vec3(0.02, 0.025, 0.04), (_e762 * 1.05), day);
    float night = (1.0 + (1.2 * (1.0 - day)));
    vec3 Pb = (C_8 + vec3(0.0, 0.0, 0.0));
    if ((stage != 1u)) {
        local_48 = (a_25 > 0.0);
    } else {
        local_48 = false;
    }
    bool _e784 = local_48;
    if (_e784) {
        local_49 = (a_25 < 5.0);
    } else {
        local_49 = false;
    }
    bool _e790 = local_49;
    if (_e790) {
        float Rs = (PL_V * a_25);
        float bq = dot(rd_8, Pb);
        float cq = (dot(Pb, Pb) - (Rs * Rs));
        float disc_1 = ((bq * bq) - cq);
        if ((disc_1 > 0.0)) {
            float sq = sqrt(disc_1);
            th = (bq - sq);
            float _e804 = th;
            if ((_e804 < 0.0)) {
                th = (bq + sq);
            }
            float _e808 = th;
            vec3 hp = (rd_8 * _e808);
            float _e810 = th;
            if ((_e810 > 0.0)) {
                float _e815 = th;
                local_50 = (_e815 < (scene_len_1 + 4.0));
            } else {
                local_50 = false;
            }
            bool _e820 = local_50;
            if (_e820) {
                local_51 = (hp.y > (C_8.y - 4.0));
            } else {
                local_51 = false;
            }
            bool _e829 = local_51;
            if (_e829) {
                float edge_2 = exp((-(sq) / ((0.03 * Rs) + 5.0)));
                float sf = ((1.0 - smoothstep(2.0, 5.0, a_25)) * _e12);
                vec3 _e843 = project_rel(Pb);
                vec2 _e844 = uv_12;
                dirs = (_e844 - _e843.xy);
                if ((_e843.z < 0.0)) {
                    vec2 _e851 = dirs;
                    dirs = -(_e851);
                }
                vec2 _e853 = dirs;
                vec2 off_2 = ((normalize((_e853 + vec2(1e-5))) * ((0.016 * edge_2) + (0.003 * exp((-(sq) / (0.25 * Rs)))))) * sf);
                vec2 _e872 = uv_12;
                vec4 _e875 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e872 - off_2)), 0.0);
                vec3 _e877 = srgb_to_linear(_e875.xyz);
                vec3 _e878 = col_6;
                col_6 = mix(_e878, _e877, (clamp(((edge_2 * 4.0) + 0.5), 0.0, 1.0) * sf));
                vec3 _e886 = col_6;
                col_6 = (_e886 + ((((RD_WGOLD * ((0.3 * edge_2) + (0.04 * exp((-(sq) / (0.3 * Rs)))))) * exp((-(a_25) / 0.8))) * sf) * (0.3 + (0.7 * day))));
            }
        }
    }
    if ((stage != 1u)) {
        local_52 = !(_e207);
    } else {
        local_52 = false;
    }
    bool _e917 = local_52;
    if (_e917) {
        if (falling) {
            vec3 v_9 = (_e212 - N_3);
            float dl_1 = length(v_9);
            float Il = ((0.04 + (1.6 * pow(u_19, 6.0))) * night);
            vec3 _e927 = col_6;
            vec3 _e928 = scene;
            float _e936 = rd_beams((v_9 / vec3(max(dl_1, 1.0))), _e7);
            col_6 = (_e927 + (((((_e928 * RD_WGOLD) * Il) * (0.45 + (1.1 * _e936))) / vec3((1.0 + pow((dl_1 / 90.0), 2.0)))) * _e12));
        }
        if ((a_25 > 0.0)) {
            vec3 p_29 = (_e212 - Rax);
            float rho_4 = length(p_29.xz);
            float fl = (((4.0 * exp((-(a_25) / 0.12))) + (1.0 * exp((-(a_25) / 0.6)))) + (0.12 * exp((-(a_25) / 3.0))));
            float dl_2 = length((_e212 - (C_8 + vec3(0.0, 3.0, 0.0))));
            vec3 _e984 = col_6;
            vec3 _e985 = scene;
            col_6 = (_e984 + ((((((_e985 * mix(vec3(2.4, 1.9200001, 1.2), vec3(3.0, 3.1, 3.4), exp((-(a_25) / 0.15)))) * fl) * 0.8) / vec3((1.0 + pow((dl_2 / 140.0), 2.0)))) * _e12) * fade));
            float depth_4 = -(p_29.y);
            if ((depth_4 > 20.0)) {
                local_53 = (rho_4 < 55.0);
            } else {
                local_53 = false;
            }
            bool _e1023 = local_53;
            if (_e1023) {
                float Tc = exp((-(a_25) / 8.0));
                float m_7 = (smoothstep(30.0, 47.0, depth_4) * exp(-(pow((rho_4 / 16.0), 2.0))));
                vec3 _e1038 = col_6;
                vec3 _e1044 = rd_heat((Tc * (0.35 + (0.65 * m_7))));
                col_6 = (_e1038 + ((((_e1044 * m_7) * 1.6) * _e12) * fade));
                float lf = length((p_29 - vec3(0.0, -50.0, 0.0)));
                vec3 _e1057 = col_6;
                vec3 _e1058 = scene;
                col_6 = (_e1057 + (((((_e1058 * vec3(2.2, 1.3, 0.5)) * ((Tc * 1.5) + 0.1)) / vec3((1.0 + pow((lf / 22.0), 2.0)))) * _e12) * fade));
            }
            if ((rho_4 < 7.1000004)) {
                float _e1085 = rd_top_end();
                local_54 = (p_29.y > (_e1085 - RD_L));
            } else {
                local_54 = false;
            }
            bool _e1090 = local_54;
            if (_e1090) {
                float _e1094 = rd_top_end();
                local_55 = (p_29.y < (_e1094 + 0.7));
            } else {
                local_55 = false;
            }
            bool _e1099 = local_55;
            if (_e1099) {
                float bands_1 = (0.03 + (0.9 * pow((0.5 + (0.5 * sin(((p_29.y * 0.8) - (_e7 * 2.6))))), 16.0)));
                float _e1117 = rd_top_end();
                float _e1120 = rd_top_end();
                float tip = smoothstep((_e1117 - 2.0), _e1120, p_29.y);
                vec3 _e1123 = col_6;
                col_6 = ((_e1123 * (1.0 - (0.4 * (1.0 - tip)))) + ((((RD_GOLD * (bands_1 + (1.2 * tip))) * I_post) * night) * _e12));
            }
            vec3 q_24 = (_e212 - C_7);
            float r_16 = length(q_24.xz);
            if ((a_25 > 0.8)) {
                local_56 = (a_25 < 30.0);
            } else {
                local_56 = false;
            }
            bool _e1150 = local_56;
            if (_e1150) {
                local_57 = (r_16 > 48.0);
            } else {
                local_57 = false;
            }
            bool _e1156 = local_57;
            if (_e1156) {
                local_58 = (r_16 < 230.0);
            } else {
                local_58 = false;
            }
            bool _e1162 = local_58;
            if (_e1162) {
                local_59 = (abs(q_24.y) < 45.0);
            } else {
                local_59 = false;
            }
            bool _e1170 = local_59;
            if (_e1170) {
                vec2 cell_1 = floor((q_24.xz / vec2(2.0)));
                float _e1182 = hash21_((cell_1 + vec2(float((seed_22 % 97u)), 3.0)));
                float dens_2 = (0.2 * exp((-((r_16 - 55.0)) / 45.0)));
                if ((_e1182 < dens_2)) {
                    float _e1198 = hash21_((cell_1 + vec2(3.1)));
                    float _e1202 = hash21_((cell_1 + vec2(7.7)));
                    vec2 ctr = (((cell_1 + vec2(0.25)) + (0.5 * vec2(_e1198, _e1202))) * 2.0);
                    float _e1217 = hash21_((cell_1 + vec2(1.7)));
                    float tl = ((1.0 + ((r_16 - 48.0) / 55.0)) + (1.5 * _e1217));
                    float age = (a_25 - tl);
                    if ((age > 0.0)) {
                        float _e1227 = hash21_((cell_1 + vec2(9.1)));
                        float sz_2 = (0.35 + (0.6 * _e1227));
                        float spot = (1.0 - smoothstep((sz_2 * 0.35), sz_2, length((q_24.xz - ctr))));
                        vec3 _e1240 = col_6;
                        vec3 _e1249 = rd_heat(((0.5 * exp((-(age) / 4.0))) + 0.05));
                        col_6 = (_e1240 + (((((_e1249 * spot) * exp((-(age) / 6.0))) * 2.2) * _e12) * fade));
                    }
                }
            }
        }
    }
    if ((stage == 2u)) {
        vec3 _e1263 = col_6;
        col_6 = ((_e1263 * up.w) + up.xyz);
    }
    col_t = ((stage == 2u) ? up_t : 1000000000.0);
    if ((stage != 2u)) {
        local_60 = have;
    } else {
        local_60 = false;
    }
    bool _e1278 = local_60;
    if (_e1278) {
        float _e1289 = ign((in_.position.xy + vec2((fract((_e7 * 7.0)) * 37.0), 0.0)));
        if ((a_25 > 0.0)) {
            local_61 = (a_25 < 13.0);
        } else {
            local_61 = false;
        }
        bool _e1297 = local_61;
        if (_e1297) {
            float heat = exp((-(a_25) / 0.25));
            float glow_1 = exp((-(a_25) / 0.6));
            PlCol _e1306 = pl_column(a_25, C_8);
            cl = _e1306;
            float _e1309 = cl.hc;
            vec3 _e1314 = pl_wind();
            vec3 ctop = ((C_8 + vec3(0.0, _e1309, 0.0)) + (_e1314 * a_25));
            vec3 _e1324 = pl_ray_seg(rd_8, (C_8 - vec3(0.0, 20.0, 0.0)), ctop, 0.0, 1.0);
            float _e1327 = cl.sr.z;
            float _e1329 = cl.rt;
            float _e1333 = cl.surge.x;
            float _e1336 = cl.surge.y;
            vec3 _e1343 = pl_wind();
            float crad = (((max(max(_e1327, _e1329), (_e1333 + _e1336)) + PL_DM) + 30.0) + ((0.2 * length(_e1343)) * a_25));
            vec3 _e1350 = cl.lo;
            vec3 _e1352 = cl.hi;
            vec2 _e1353 = pl_box(rd_8, _e1350, _e1352);
            float t1_2 = min(_e1353.y, scene_len_1);
            if ((_e1324.x < crad)) {
                local_62 = (t1_2 > _e1353.x);
            } else {
                local_62 = false;
            }
            bool _e1363 = local_62;
            if (_e1363) {
                t_4 = _e1353.x;
                float ph_3 = (0.8 + ((0.5 + (1.6 * warm)) * pow(clamp(dot(rd_8, L_1), 0.0, 1.0), 5.0)));
                float soft_1 = smoothstep(PL_SOFT0_, PL_SOFT1_, a_25);
                float thin = (((0.42 - (0.2 * smoothstep(1.0, 6.0, a_25))) * exp((-(max((a_25 - PL_SOFT0_), 0.0)) / 5.0))) * (1.0 - smoothstep(8.5, 13.0, a_25)));
                vec3 sootc = mix(vec3(0.58, 0.55, 0.5), vec3(0.7, 0.68, 0.65), smoothstep(3.0, 10.0, a_25));
                bool loop_init_15 = true;
                while(true) {
                    if (!loop_init_15) {
                        int _e1914 = i_17;
                        i_17 = (_e1914 + 1);
                    }
                    loop_init_15 = false;
                    int _e1433 = i_17;
                    if ((_e1433 < 52)) {
                    } else {
                        break;
                    }
                    {
                        float _e1436 = t_4;
                        if (!((_e1436 > t1_2))) {
                            float _e1441 = tr;
                            local_63 = (_e1441 < 0.04);
                        } else {
                            local_63 = true;
                        }
                        bool _e1445 = local_63;
                        if (_e1445) {
                            break;
                        }
                        float _e1446 = t_4;
                        vec3 p_30 = (rd_8 * _e1446);
                        vec2 _e1448 = pl_col_base2_(cl, p_30);
                        float d0_1 = _e1448.x;
                        if ((d0_1 > 40.0)) {
                            float _e1452 = t_4;
                            t_4 = (_e1452 + (((d0_1 - PL_DM) - 4.0) * 0.52));
                            continue;
                        }
                        float _e1464 = t_4;
                        float st = ((max((6.0 + (4.0 * soft_1)), (_e1464 * 0.012)) * (0.75 + (0.5 * _e1289))) * (1.0 + (1.5 * (1.0 - (thin / 0.42)))));
                        den = 0.0;
                        sd = vec4(d0_1, 0.5, 4.0, 0.5);
                        if ((d0_1 < -32.0)) {
                            sd = vec4(d0_1, 0.45, 4.0, 0.5);
                            den = thin;
                        } else {
                            if ((d0_1 < 30.0)) {
                                vec4 _e1499 = pl_col_sdf(cl, p_30, d0_1, (soft_1 < 0.5));
                                sd = _e1499;
                                float _e1501 = sd.x;
                                float _e1504 = sd.z;
                                float ramp = clamp((-(_e1501) / (_e1504 + (30.0 * soft_1))), 0.0, 1.0);
                                float _e1511 = sd.w;
                                den = ((ramp * mix(clamp((0.15 + (1.7 * _e1511)), 0.0, 1.0), 1.0, (ramp * ramp))) * thin);
                            }
                        }
                        float _e1532 = cl.sr.x;
                        float _e1537 = cl.sr.x;
                        float sw = ((1.0 - smoothstep(15.0, 45.0, (p_30.y - C_8.y))) * smoothstep((0.8 * _e1532), (1.6 * _e1537), length((p_30 - C_8).xz)));
                        float _e1545 = den;
                        float _e1552 = cl.hc;
                        float _e1554 = cl.rt;
                        float _e1559 = cl.hc;
                        float _e1561 = cl.rt;
                        den = ((_e1545 * (1.0 - (0.7 * sw))) * (1.0 - (0.65 * smoothstep((_e1552 - (0.5 * _e1554)), (_e1559 + (1.2 * _e1561)), (p_30.y - C_8.y)))));
                        if ((soft_1 > 0.0)) {
                            float _e1578 = den;
                            local_64 = (_e1578 > 0.002);
                        } else {
                            local_64 = false;
                        }
                        bool _e1582 = local_64;
                        if (_e1582) {
                            vec3 _e1586 = pl_wind();
                            float _e1597 = gnoise3_(((((p_30 + cam_3) * 0.071428575) - (_e1586 * (a_25 * 0.09))) + vec3(0.0, (-0.05 * a_25), 0.0)));
                            float _e1598 = den;
                            den = (_e1598 * mix(1.0, clamp((0.2 + (1.6 * _e1597)), 0.0, 1.0), soft_1));
                        }
                        float _e1607 = den;
                        if ((_e1607 > 0.002)) {
                            int _e1610 = nl_1;
                            if (!((_e1610 == 0))) {
                                float _e1616 = tr;
                                if ((_e1616 > 0.3)) {
                                    int _e1621 = nl_1;
                                    local_66 = ((_e1621 % 3) == 0);
                                } else {
                                    local_66 = false;
                                }
                                bool _e1627 = local_66;
                                local_65 = _e1627;
                            } else {
                                local_65 = true;
                            }
                            bool _e1629 = local_65;
                            if (_e1629) {
                                vec3 fp_1 = (p_30 + (L_1 * 6.0));
                                vec2 _e1633 = pl_col_base2_(cl, fp_1);
                                vec4 _e1636 = pl_col_sdf(cl, fp_1, _e1633.x, false);
                                float _e1639 = sd.x;
                                lc_face = (_e1636.x - _e1639);
                                float _e1644 = pl_col_base(cl, (p_30 + (L_1 * 14.0)));
                                float s1_1 = clamp(((8.0 - _e1644) / 26.0), 0.0, 1.0);
                                float _e1653 = pl_col_base(cl, (p_30 + (L_1 * 40.0)));
                                float s2_ = clamp(((8.0 - _e1653) / 36.0), 0.0, 1.0);
                                lc_bulk = exp((-(((s1_1 * 10.0) + (s2_ * 18.0))) * 0.3));
                                float _e1673 = pl_col_base(cl, (p_30 + vec3(0.0, 50.0, 0.0)));
                                sky_occ = clamp(((10.0 - _e1673) / 50.0), 0.0, 1.0);
                            }
                            int _e1679 = nl_1;
                            nl_1 = (_e1679 + 1);
                            float _e1682 = lc_face;
                            float lam = mix(clamp((0.25 + (_e1682 / 6.0)), 0.0, 1.0), 0.65, soft_1);
                            float _e1690 = lc_bulk;
                            float tsun = (mix(_e1690, 0.7, soft_1) * lam);
                            float _e1698 = cl.hc;
                            float _e1700 = cl.rt;
                            float hy_3 = clamp(((p_30.y - C_8.y) / max((_e1698 + _e1700), 1.0)), 0.0, 1.0);
                            float deep = clamp((-(d0_1) / 50.0), 0.0, 1.0);
                            float _e1711 = sd.y;
                            float _e1721 = sky_occ;
                            float ao = mix((((0.55 + (0.45 * _e1711)) * (1.0 - (0.6 * deep))) * (1.0 - (0.6 * _e1721))), 0.75, soft_1);
                            float _e1730 = sd.w;
                            float _e1738 = sd.y;
                            float mv = ((0.9 + (0.2 * (_e1730 - 0.5))) + (0.25 * (_e1738 - 0.5)));
                            alb = (mix(vec3(0.4, 0.36, 0.31), sootc, smoothstep(0.05, 0.5, hy_3)) * mv);
                            vec3 _e1754 = alb;
                            alb = (_e1754 * (1.0 - (0.3 * sw)));
                            vec3 _e1760 = skyl;
                            vec3 _e1761 = skyl;
                            vec3 skyg = (mix(mix(_e1760, vec3(dot(_e1761, vec3(0.2126, 0.7152, 0.0722))), 0.45), _e757, 0.15) * (1.0 - (0.35 * warm)));
                            vec3 _e1777 = alb;
                            c_20 = (_e1777 * (((skyg * ((0.75 * ao) * (0.35 + (0.65 * hy_3)))) + (((vec3(0.3, 0.26, 0.2) * day) * (1.0 - (0.6 * warm))) * ao)) + ((sunc * vec3(0.95, 0.85, 0.72)) * ((1.05 * tsun) * ph_3))));
                            float low_3 = exp((-(max((p_30.y - C_8.y), 0.0)) / (10.0 + (8.0 * a_25))));
                            float _e1833 = sd.y;
                            float en = ((((((heat * 6.0) + (glow_1 * 0.6)) + (0.25 * I_post)) * low_3) * night) * (0.4 + (0.6 * (1.0 - _e1833))));
                            vec3 tcol = mix(vec3(2.4, 1.6, 0.7), vec3(3.4, 3.2, 3.0), heat);
                            vec3 _e1850 = c_20;
                            c_20 = ((_e1850 * (1.0 - clamp((en * 0.6), 0.0, 1.0))) + ((tcol * en) * 0.5));
                            float _e1861 = den;
                            float al_1 = (1.0 - exp(((-(_e1861) * 0.32) * st)));
                            vec3 _e1869 = acc_2;
                            float _e1870 = tr;
                            vec3 _e1872 = c_20;
                            acc_2 = (_e1869 + ((_e1870 * al_1) * _e1872));
                            float _e1875 = tmid;
                            float _e1876 = tr;
                            float _e1878 = t_4;
                            tmid = (_e1875 + ((_e1876 * al_1) * _e1878));
                            float _e1881 = wmid;
                            float _e1882 = tr;
                            wmid = (_e1881 + (_e1882 * al_1));
                            float _e1885 = tr;
                            tr = (_e1885 * (1.0 - al_1));
                        }
                        float _e1889 = t_4;
                        float _e1891 = sd.x;
                        int _e1898 = i_17;
                        float _e1909 = sd.x;
                        t_4 = (_e1889 + ((_e1909 > 0.0) ? max((0.55 * _e1891), (((0.12 * st) + 0.25) * min((1.0 + (0.06 * float(_e1898))), 2.5))) : st));
                    }
                }
                float _e1917 = tr;
                if ((_e1917 < 0.999)) {
                    float _e1920 = tmid;
                    float _e1921 = wmid;
                    float dist = (_e1920 / max(_e1921, 0.0001));
                    float _e1925 = tr;
                    if ((_e1925 < 0.5)) {
                        col_t = dist;
                    }
                    vec3 _e1928 = acc_2;
                    float _e1929 = tr;
                    vec3 ccol = mix((_e1928 / vec3(max((1.0 - _e1929), 0.0001))), haze_c, ((1.0 - exp((-(dist) / 4000.0))) * 0.75));
                    if ((stage == 0u)) {
                        vec3 _e1947 = col_6;
                        float _e1948 = tr;
                        col_6 = mix(_e1947, ccol, (((1.0 - _e1948) * _e12) * fade));
                    } else {
                        float _e1954 = tr;
                        pl_over(hc, ccol, (((1.0 - _e1954) * _e12) * fade));
                    }
                }
            }
        }
        if ((a_25 > 0.0)) {
            local_67 = (a_25 < 6.3333335);
        } else {
            local_67 = false;
        }
        bool _e1966 = local_67;
        if (_e1966) {
            float H_3 = (((RD_JV * min(a_25, 3.1666667)) - ((30.0 * min(a_25, 3.1666667)) * min(a_25, 3.1666667))) - (30.0 * pow(max((a_25 - 3.1666667), 0.0), 2.0)));
            float Rb = (((3.0 + (a_25 * 6.2)) + (7.0 * max((a_25 - 3.1666667), 0.0))) + 4.0);
            vec2 o_11 = -(Rax.xz);
            float aa = max(dot(rd_8.xz, rd_8.xz), 1e-8);
            float bb = dot(rd_8.xz, o_11);
            float cc = (dot(o_11, o_11) - (Rb * Rb));
            float disc_2 = ((bb * bb) - (aa * cc));
            if ((disc_2 > 0.0)) {
                local_68 = (H_3 > 0.0);
            } else {
                local_68 = false;
            }
            bool _e2023 = local_68;
            if (_e2023) {
                t0_ = ((-(bb) - sqrt(disc_2)) / aa);
                t1_ = ((-(bb) + sqrt(disc_2)) / aa);
                float ylo_1 = (Rax.y - 4.0);
                float yhi_1 = ((Rax.y + H_3) + 4.0);
                if ((abs(rd_8.y) > 1e-5)) {
                    float ya_1 = (ylo_1 / rd_8.y);
                    float yb_1 = (yhi_1 / rd_8.y);
                    float _e2049 = t0_;
                    t0_ = max(_e2049, min(ya_1, yb_1));
                    float _e2052 = t1_;
                    t1_ = min(_e2052, max(ya_1, yb_1));
                }
                float _e2055 = t0_;
                t0_ = max(_e2055, 0.0);
                float _e2058 = t1_;
                float _e2059 = col_t;
                t1_ = min(_e2058, min(scene_len_1, (_e2059 + 20.0)));
                float _e2064 = t1_;
                float _e2065 = t0_;
                if ((_e2064 > _e2065)) {
                    float _e2073 = t1_;
                    float _e2074 = t0_;
                    float dt_2 = ((_e2073 - _e2074) / float(20));
                    bool loop_init_16 = true;
                    while(true) {
                        if (!loop_init_16) {
                            int _e2149 = i_18;
                            i_18 = (_e2149 + 1);
                        }
                        loop_init_16 = false;
                        int _e2080 = i_18;
                        if ((_e2080 < 20)) {
                        } else {
                            break;
                        }
                        {
                            float _e2082 = t0_;
                            int _e2083 = i_18;
                            vec3 p_31 = ((rd_8 * (_e2082 + ((float(_e2083) + _e1289) * dt_2))) - Rax);
                            if ((p_31.y > (H_3 + 2.0))) {
                                continue;
                            }
                            vec2 _e2103 = rd_jet(p_31, a_25, (p_31 + vec3((float((seed_22 % 61u)) * 3.0), 0.0, 0.0)));
                            if ((_e2103.x <= 0.002)) {
                                continue;
                            }
                            float al_2 = (1.0 - exp(((-(_e2103.x) * dt_2) * 1.3)));
                            vec3 lit_1 = ((sunc * (0.35 + (0.4 * clamp((p_31.y / 60.0), 0.0, 1.0)))) + (amb * 0.7));
                            vec3 _e2133 = rd_heat(_e2103.y);
                            vec3 c_33 = ((vec3(0.3, 0.27, 0.24) * lit_1) + (_e2133 * 1.3));
                            vec3 _e2137 = acc_3;
                            float _e2138 = tr_1;
                            acc_3 = (_e2137 + ((_e2138 * al_2) * c_33));
                            float _e2142 = tr_1;
                            tr_1 = (_e2142 * (1.0 - al_2));
                            float _e2146 = tr_1;
                            if ((_e2146 < 0.03)) {
                                break;
                            }
                        }
                    }
                    if ((stage == 0u)) {
                        vec3 _e2154 = col_6;
                        float _e2155 = tr_1;
                        vec3 _e2163 = acc_3;
                        col_6 = ((_e2154 * (1.0 - (((1.0 - _e2155) * _e12) * fade))) + ((_e2163 * _e12) * fade));
                    } else {
                        float kf = (_e12 * fade);
                        vec4 _e2168 = hc;
                        float _e2172 = tr_1;
                        vec3 _e2176 = acc_3;
                        float _e2180 = hc.w;
                        float _e2183 = tr_1;
                        hc = vec4(((_e2168.xyz * ((1.0 - kf) + (kf * _e2172))) + (_e2176 * kf)), (_e2180 * ((1.0 - kf) + (kf * _e2183))));
                    }
                }
            }
        }
        if ((a_25 > 0.0)) {
            local_69 = (a_25 < 22.0);
        } else {
            local_69 = false;
        }
        bool _e2195 = local_69;
        if (_e2195) {
            float rf_1 = (PL_V * a_25);
            ylo = (min(C_7.y, me_3.y) - 6.0);
            yhi = (max(C_7.y, me_3.y) + 60.0);
            float _e2211 = pl_w(PL_HF);
            if ((_e2211 > 1.0)) {
                float _e2214 = ylo;
                float _e2217 = pl_w(1026u);
                ylo = min(_e2214, ((C_7.y + _e2217) - 6.0));
                float _e2222 = yhi;
                float _e2225 = pl_w(1027u);
                yhi = max(_e2222, ((C_7.y + _e2225) + 60.0));
            }
            if (!(_e207)) {
                vec3 sq_1 = (_e212 - C_7);
                float _e2242 = pl_gref(length(sq_1.xz), me_3, C_7, dme_3);
                vec2 _e2243 = pl_land(sq_1.xz, _e2242);
                float off_3 = (sq_1.y - _e2243.x);
                float _e2247 = pl_w(1025u);
                float stp = ((2.0 * max(_e2247, 260.0)) / 95.0);
                loc_1 = vec4(sq_1.xz, clamp(off_3, -30.0, (2.5 + (0.1 * max((off_3 - 2.5), 0.0)))), ((stp * stp) * 0.6));
            }
            float _e2271 = col_t;
            t1_1 = min(min(scene_len_1, _e2271), 3200.0);
            if ((abs(rd_8.y) > 1e-5)) {
                float _e2280 = ylo;
                float ya_2 = (_e2280 / rd_8.y);
                float _e2283 = yhi;
                float yb_2 = (_e2283 / rd_8.y);
                float _e2286 = t0_1;
                t0_1 = max(_e2286, min(ya_2, yb_2));
                float _e2289 = t1_1;
                t1_1 = min(_e2289, max(ya_2, yb_2));
            } else {
                float _e2292 = ylo;
                if (!((_e2292 > 0.0))) {
                    float _e2298 = yhi;
                    local_70 = (_e2298 < 0.0);
                } else {
                    local_70 = true;
                }
                bool _e2302 = local_70;
                if (_e2302) {
                    t1_1 = -1.0;
                }
            }
            float a2_ = max(dot(rd_8.xz, rd_8.xz), 1e-8);
            float bb_1 = -(dot(rd_8.xz, C_7.xz));
            float cc_1 = dot(C_7.xz, C_7.xz);
            float Ro = (rf_1 + 20.0);
            float Ri = max((rf_1 - 110.0), 0.0);
            float dout = ((bb_1 * bb_1) - (a2_ * (cc_1 - (Ro * Ro))));
            float din = ((bb_1 * bb_1) - (a2_ * (cc_1 - (Ri * Ri))));
            float _e2332 = t1_1;
            float _e2333 = t0_1;
            if ((_e2332 > _e2333)) {
                local_71 = (dout > 0.0);
            } else {
                local_71 = false;
            }
            bool _e2340 = local_71;
            if (_e2340) {
                float oa_1 = ((-(bb_1) - sqrt(dout)) / a2_);
                float ob = ((-(bb_1) + sqrt(dout)) / a2_);
                seg = vec2[3](vec2(oa_1, ob), vec2(0.0, -1.0), vec2(0.0, -1.0));
                if ((din > 0.0)) {
                    local_72 = (Ri > 0.0);
                } else {
                    local_72 = false;
                }
                bool _e2370 = local_72;
                if (_e2370) {
                    float ia = ((-(bb_1) - sqrt(din)) / a2_);
                    float ib = ((-(bb_1) + sqrt(din)) / a2_);
                    seg[0] = vec2(oa_1, ia);
                    seg[1] = vec2(ib, ob);
                    seg[2] = vec2(ia, ib);
                    ns = int[3](10, 8, 4);
                }
                float _e2391 = t0_1;
                float _e2392 = t1_1;
                float mid_t = clamp((-(bb_1) / a2_), _e2391, _e2392);
                vec3 pm = ((rd_8 * mid_t) - C_7);
                float side_1 = clamp((abs(dot(normalize(rd_8.xz), (pm.xz / vec2(max(length(pm.xz), 1.0))))) * 1.6), 0.0, 1.0);
                float _e2425 = ign((in_.position.xy + vec2(0.0, (fract((_e7 * 5.0)) * 53.0))));
                bool loop_init_17 = true;
                while(true) {
                    if (!loop_init_17) {
                        int _e2571 = si;
                        si = (_e2571 + 1);
                    }
                    loop_init_17 = false;
                    int _e2433 = si;
                    if ((_e2433 < 3)) {
                    } else {
                        break;
                    }
                    {
                        int _e2436 = si;
                        int k2_ = order[_e2436];
                        float _e2441 = seg[k2_].x;
                        float _e2442 = t0_1;
                        float sa = max(_e2441, _e2442);
                        float _e2446 = seg[k2_].y;
                        float _e2447 = t1_1;
                        float sb_1 = min(_e2446, _e2447);
                        int n_7 = ns[k2_];
                        if (!((n_7 == 0))) {
                            local_73 = (sb_1 <= sa);
                        } else {
                            local_73 = true;
                        }
                        bool _e2458 = local_73;
                        if (!(_e2458)) {
                            float _e2462 = tr_2;
                            local_74 = (_e2462 < 0.02);
                        } else {
                            local_74 = true;
                        }
                        bool _e2466 = local_74;
                        if (_e2466) {
                            continue;
                        }
                        i_19 = 0;
                        bool loop_init_18 = true;
                        while(true) {
                            if (!loop_init_18) {
                                int _e2568 = i_19;
                                i_19 = (_e2568 + 1);
                            }
                            loop_init_18 = false;
                            int _e2469 = i_19;
                            if ((_e2469 < n_7)) {
                            } else {
                                break;
                            }
                            {
                                int _e2471 = i_19;
                                float u0_ = ((float(_e2471) + _e2425) / float(n_7));
                                int _e2476 = i_19;
                                float u1_ = (((float(_e2476) + _e2425) + 1.0) / float(n_7));
                                float t_9 = (sa + (((sb_1 - sa) * u0_) * u0_));
                                float dt_3 = ((sb_1 - sa) * ((u1_ * u1_) - (u0_ * u0_)));
                                vec3 p_32 = (rd_8 * t_9);
                                vec4 _e2493 = loc_1;
                                vec2 _e2494 = pl_dust(p_32, C_7, a_25, me_3, dme_3, side_1, _e2493);
                                float den_3 = (((_e2494.x * smoothstep(2.0, 30.0, t_9)) * 0.75) * (1.0 - smoothstep(12.0, 22.0, a_25)));
                                if ((den_3 <= 0.001)) {
                                    continue;
                                }
                                float al_3 = (1.0 - exp(((-(den_3) * dt_3) * 0.3)));
                                float h_8 = _e2494.y;
                                vec3 wq_1 = (p_32 + cam_3);
                                float _e2532 = gnoise3_(((wq_1 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, ((-1.2 * a_25) + 0.5), 0.0)));
                                float lo_5 = ((0.45 + (0.55 * clamp((h_8 / 8.0), 0.0, 1.0))) * (0.55 + (0.7 * _e2532)));
                                vec3 dc = (vec3(0.58, 0.53, 0.44) * (((sunc * 0.75) * lo_5) + (amb * 0.6)));
                                vec3 _e2556 = acc_4;
                                float _e2557 = tr_2;
                                acc_4 = (_e2556 + ((_e2557 * al_3) * dc));
                                float _e2561 = tr_2;
                                tr_2 = (_e2561 * (1.0 - al_3));
                                float _e2565 = tr_2;
                                if ((_e2565 < 0.02)) {
                                    break;
                                }
                            }
                        }
                    }
                }
                if ((stage == 0u)) {
                    vec3 _e2576 = col_6;
                    vec3 _e2577 = col_6;
                    float _e2578 = tr_2;
                    vec3 _e2580 = acc_4;
                    col_6 = mix(_e2576, ((_e2577 * _e2578) + _e2580), (_e12 * fade));
                } else {
                    float kf_1 = (_e12 * fade);
                    vec4 _e2585 = hc;
                    float _e2589 = tr_2;
                    vec3 _e2593 = acc_4;
                    float _e2597 = hc.w;
                    float _e2600 = tr_2;
                    hc = vec4(((_e2585.xyz * ((1.0 - kf_1) + (kf_1 * _e2589))) + (_e2593 * kf_1)), (_e2597 * ((1.0 - kf_1) + (kf_1 * _e2600))));
                }
            }
        }
        float Iray = ((falling ? (I_fall * 0.07) : 0.0) + ((a_25 > 0.0) ? ((0.8 * burst) + (0.12 * I_post)) : 0.0));
        if ((Iray > 0.004)) {
            vec3 _e2624 = project_rel(Ssrc);
            vec3 _e2625 = gr;
            vec2 _e2627 = uv_12;
            float _e2628 = rd_depth_of(Ssrc);
            float _e2629 = rd_srays(_e2627, _e2624, _e2628, _e7, _e1289);
            gr = (_e2625 + (((RD_WGOLD * _e2629) * Iray) * night));
        }
        vec3 _e2634 = gr;
        gr = (((_e2634 * _e12) * fade) * (1.0 - (((0.5 * day) * (1.0 - u_19)) * ((a_25 > 0.0) ? 0.0 : 1.0))));
        if ((stage == 0u)) {
            vec3 _e2653 = col_6;
            vec3 _e2654 = gr;
            col_6 = (_e2653 + _e2654);
        } else {
            vec4 _e2656 = hc;
            vec3 _e2658 = gr;
            float _e2661 = hc.w;
            hc = vec4((_e2656.xyz + _e2658), _e2661);
        }
    }
    if ((stage != 1u)) {
        local_75 = have;
    } else {
        local_75 = false;
    }
    bool _e2668 = local_75;
    if (_e2668) {
        float appear = smoothstep(0.39999998, 1.6, _e7);
        vec3 _e2679 = pl_ray_seg(rd_8, Rax, (Rax + vec3(0.0, 7000.0, 0.0)), 0.0, 1.0);
        if ((appear > 0.0)) {
            local_76 = (_e2679.y < (scene_len_1 + 2.0));
        } else {
            local_76 = false;
        }
        bool _e2689 = local_76;
        if (_e2689) {
            local_77 = (_e2679.x < (120.0 + ((_e2679.y * px_a_1) * 4.0)));
        } else {
            local_77 = false;
        }
        bool _e2701 = local_77;
        if (_e2701) {
            float y_3 = (7000.0 * _e2679.z);
            float sn_2 = max(length(cross(rd_8, vec3(0.0, 1.0, 0.0))), 0.15);
            float _e2715 = rd_nose_y(min(_e7, PL_HIT));
            float above = smoothstep((_e2715 - 2.0), (_e2715 + 6.0), y_3);
            float _e2721 = rd_time_at(y_3);
            float age_1 = max((_e7 - _e2721), 0.0);
            float glowL = (((1.4 * exp((-(age_1) / 0.7))) + (0.5 * exp((-(age_1) / 5.0)))) + (0.12 * exp((-(age_1) / 20.0))));
            float wl0_ = (0.45 + (0.12 * age_1));
            float wl = max(wl0_, ((_e2679.y * px_a_1) * 0.7));
            float core_2 = (((exp(-(pow((_e2679.x / wl), 2.0))) * (0.45 / wl)) * glowL) * above);
            float path = (((((1.0 - above) * 0.06) * u_19) * exp(-(pow((_e2679.x / max(0.6, ((_e2679.y * px_a_1) * 0.7))), 2.0)))) * min((0.6 / max(0.6, ((_e2679.y * px_a_1) * 0.7))), 1.0));
            float Rc = ((7.0 + (0.004 * y_3)) + ((1.6 * sqrt(age_1)) * above));
            float lvl = ((a_25 > 0.0) ? ((0.55 * burst) + (0.45 * I_post)) : (0.25 + ((0.75 * u_19) * u_19)));
            float soft_2 = ((((((exp(-(pow((_e2679.x / Rc), 2.0))) * 0.35) * sqrt((7.0 * Rc))) / sn_2) / (1.0 + (y_3 / 2500.0))) * lvl) * (above + ((1.0 - above) * (0.5 + (0.5 * u_19)))));
            float _e2850 = rd_top_end();
            float _e2851 = rd_top_end();
            float inrod = ((a_25 > 0.0) ? ((1.0 - smoothstep(RD_R, 8.3, _e2679.x)) * (1.0 - smoothstep(_e2850, (_e2851 + 1.5), y_3))) : 0.0);
            vec3 _e2862 = col_6;
            col_6 = (_e2862 + (((((((vec3(2.2, 1.936, 1.408) * (core_2 + path)) + ((RD_GOLD * soft_2) * 0.1)) * _e12) * fade) * night) * appear) * (1.0 - inrod)));
        }
    }
    if ((stage != 1u)) {
        local_78 = have;
    } else {
        local_78 = false;
    }
    bool _e2887 = local_78;
    if (_e2887) {
        local_79 = (_e7 > 0.9);
    } else {
        local_79 = false;
    }
    bool _e2893 = local_79;
    if (_e2893) {
        segA = N_3;
        segB = (N_3 + vec3(0.0, 171.0, 0.0));
        if (falling) {
            Ih = I_fall;
        } else {
            if ((a_25 > 0.0)) {
                Ih = I_post;
                float _e2905 = rd_top_end();
                segA = (Rax + vec3(0.0, (_e2905 - 85.5), 0.0));
                float _e2912 = rd_top_end();
                segB = (Rax + vec3(0.0, (_e2912 + 1.0), 0.0));
            }
        }
        vec3 _e2919 = segA;
        vec3 _e2920 = segB;
        vec3 _e2923 = pl_ray_seg(rd_8, _e2919, _e2920, 0.0, 1.0);
        float _e2924 = Ih;
        if ((_e2924 > 0.0)) {
            local_80 = (_e2923.y < (scene_len_1 + 1.0));
        } else {
            local_80 = false;
        }
        bool _e2934 = local_80;
        if (_e2934) {
            float w_14 = max(7.5600004, ((_e2923.y * px_a_1) * 2.0));
            float e_12 = max((_e2923.x - 5.67), 0.0);
            float _e2961 = Ih;
            float halo = ((((exp((-(e_12) / w_14)) * 0.5) + (0.12 / (1.0 + pow((e_12 / (5.0 * w_14)), 2.0)))) * _e2961) * smoothstep(3.7800002, RD_R, _e2923.x));
            vec3 _e2968 = col_6;
            col_6 = (_e2968 + ((((RD_WGOLD * halo) * (1.0 - ((0.6 * _e2923.z) * (falling ? 0.0 : 1.0)))) * _e12) * night));
        }
        if (falling) {
            vec3 _e2991 = pl_ray_seg(rd_8, N_3, (N_3 + vec3(0.0, 160.0, 0.0)), 0.0, 1.0);
            if ((_e2991.y < scene_len_1)) {
                float s_16 = (_e2991.z * 160.0);
                float rc_1 = (7.3 + (0.21 * s_16));
                float w_15 = max((0.8 + (0.03 * s_16)), ((_e2991.y * px_a_1) * 1.5));
                float e_13 = ((exp(-(pow(((_e2991.x - rc_1) / w_15), 2.0))) * exp((-(s_16) / (12.0 + (60.0 * smoothstep(6.0, PL_HIT, _e7)))))) * min(((0.8 + (0.03 * s_16)) / w_15), 1.0));
                vec3 _e3036 = col_6;
                col_6 = (_e3036 + (((((RD_WGOLD * e_13) * (0.2 + (0.5 * smoothstep(6.0, PL_HIT, _e7)))) * I_fall) * 0.25) * _e12));
            }
        }
        float big = ((RD_L / max(length(N_3), 1.0)) / px_a_1);
        float Ig = ((falling ? ((I_fall * 0.9) / (1.0 + pow((big / 60.0), 2.0))) : 0.0) + ((a_25 > 0.0) ? (((6.0 * burst) * burst) + (0.25 * I_post)) : 0.0));
        if ((Ig > 0.003)) {
            if ((a_25 > 0.0)) {
                local_81 = (burst > 0.4);
            } else {
                local_81 = false;
            }
            bool _e3094 = local_81;
            vec3 Sw = (_e3094 ? (C_8 + vec3(0.0, 3.0, 0.0)) : Ssrc);
            float _e3096 = rd_seen(Sw);
            if ((_e3096 > 0.0)) {
                float sz_3 = (((a_25 > 0.0) ? 0.1 : 0.13) * (0.6 + (0.4 * sqrt(min(Ig, 4.0)))));
                vec3 _e3112 = col_6;
                vec2 _e3113 = uv_12;
                vec3 _e3114 = project_rel(Sw);
                vec3 _e3116 = rd_glare(_e3113, _e3114, (Ig * _e3096), sz_3, _e7);
                col_6 = (_e3112 + (((_e3116 * _e12) * fade) * mix(0.7, 1.0, (night - 1.0))));
            }
        }
    }
    if ((stage != 1u)) {
        local_82 = have;
    } else {
        local_82 = false;
    }
    bool _e3131 = local_82;
    if (_e3131) {
        local_83 = (_e7 > 0.9);
    } else {
        local_83 = false;
    }
    bool _e3137 = local_83;
    if (_e3137) {
        local_84 = (a_25 < 2.8);
    } else {
        local_84 = false;
    }
    bool _e3143 = local_84;
    if (_e3143) {
        RdHit _e3146 = rd_rod_hit(rd_8, N_3, px_a_1, (scene_len_1 + 1.0));
        if ((_e3146.cov > 0.0)) {
            vec3 _e3151 = rd_rod_normal(_e3146.q);
            vec3 v_10 = -(rd_8);
            float ndv = clamp(dot(_e3151, v_10), 0.0, 1.0);
            float fres = (0.05 + (0.95 * pow((1.0 - ndv), 5.0)));
            vec3 rf_2 = reflect(rd_8, _e3151);
            vec3 _e3173 = skyl;
            vec3 env_1 = mix((vec3(0.08, 0.09, 0.07) * (0.3 + (0.7 * day))), (_e3173 * 1.15), smoothstep(-0.25, 0.35, rf_2.y));
            vec3 spec = ((pow(clamp(dot(rf_2, L_1), 0.0, 1.0), 90.0) * 18.0) * sunc);
            int _e3190 = rd_band(_e3146.q.y);
            float band_1 = ((_e3190 == 1) ? 1.0 : 0.0);
            float carved = ((_e3190 == 2) ? 1.0 : 0.0);
            float _e3213 = vnoise(vec2((atan(_e3146.q.z, _e3146.q.x) * 6.0), (_e3146.q.y * 0.5)));
            float grain = (0.85 + (0.3 * _e3213));
            vec3 base_1 = mix(mix((vec3(0.075, 0.07, 0.08) * grain), vec3(0.16, 0.15, 0.16), carved), vec3(0.75, 0.55, 0.22), band_1);
            c_21 = ((base_1 * ((amb * 0.6) + ((sunc * max(dot(_e3151, L_1), 0.0)) * 0.7))) + (mix(vec3(0.45, 0.45, 0.48), vec3(1.0, 0.8, 0.4), band_1) * ((env_1 * (0.25 + (0.75 * fres))) + spec)));
            float glow_2 = ((a_25 > 0.0) ? ((3.0 * burst) + I_post) : I_fall);
            float nose = ((exp((-(_e3146.q.y) / 4.0)) * 2.0) + (exp((-(_e3146.q.y) / 18.0)) * 0.18));
            vec3 _e3284 = c_21;
            c_21 = (_e3284 + ((mix(vec3(1.2, 0.45, 0.12), vec3(1.3, 1.25, 1.15), clamp(exp((-(_e3146.q.y) / 5.0)), 0.0, 1.0)) * nose) * min(glow_2, 2.0)));
            vec3 _e3306 = c_21;
            c_21 = (_e3306 + (((RD_GOLD * pow((1.0 - ndv), 2.5)) * 0.5) * min(glow_2, 2.0)));
            vec3 _e3319 = c_21;
            c_21 = mix(_e3319, haze_c, ((1.0 - exp((-(_e3146.t) / 4000.0))) * 0.6));
            vec3 _e3330 = col_6;
            vec3 _e3331 = c_21;
            col_6 = mix(_e3330, _e3331, ((_e3146.cov * _e12) * (1.0 - smoothstep(RD_LET_GO, 2.8, a_25))));
        }
    }
    if ((stage != 1u)) {
        local_85 = (a_25 > 0.0);
    } else {
        local_85 = false;
    }
    bool _e3348 = local_85;
    if (_e3348) {
        vec3 Pf = (C_8 + vec3(0.0, 3.0, 0.0));
        float df = length(Pf);
        float cth = dot(rd_8, (Pf / vec3(df)));
        float th_4 = sqrt(max((2.0 * (1.0 - cth)), 0.0));
        float fl_1 = ((((7.0 * exp((-(a_25) / 0.08))) + (1.2 * exp((-(a_25) / 0.5)))) + (0.06 * exp((-(a_25) / 3.0)))) * fade);
        vec3 fc_1 = mix(vec3(2.6, 2.08, 1.3), vec3(3.0, 3.15, 3.5), exp((-(a_25) / 0.2)));
        float tp = max((4.0 / df), (px_a_1 * 1.2));
        vec3 _e3404 = col_6;
        col_6 = (_e3404 + (((fc_1 * fl_1) * (((0.6 * exp(-(pow((th_4 / tp), 2.0)))) + (0.05 / (1.0 + pow((th_4 / 0.04), 2.0)))) + (0.012 * exp((-(th_4) / 0.5))))) * _e12));
        vec3 _e3432 = col_6;
        col_6 = (_e3432 + (((vec3(0.5, 0.44, 0.32) * exp((-(a_25) / 0.2))) * _e12) * fade));
    }
    if ((stage == 1u)) {
        if ((a_25 > 0.0)) {
            local_86 = (a_25 < 28.0);
        } else {
            local_86 = false;
        }
        bool _e3458 = local_86;
        if (_e3458) {
            float _e3462 = pl_w(8u);
            local_87 = (_e3462 > 0.5);
        } else {
            local_87 = false;
        }
        bool _e3466 = local_87;
        if (_e3466) {
            low = (min(C_7.y, me_3.y) - 4.0);
            float _e3474 = pl_w(PL_HF);
            if ((_e3474 > 1.0)) {
                float _e3477 = low;
                float _e3480 = pl_w(1026u);
                low = min(_e3477, ((C_7.y + _e3480) - 4.0));
            }
            float _e3488 = _group_0_binding_4_fs.resolution.y;
            float _e3492 = _group_0_binding_4_fs.view_params.w;
            float fpx = (_e3488 / (2.0 * tan((_e3492 * 0.5))));
            float wpx = (1.0 / fpx);
            float eka_1 = exp((-0.06 * a_25));
            vec2 pxy = ((floor(in_.position.xy) * 2.0) + vec2(1.0));
            bool loop_init_19 = true;
            while(true) {
                if (!loop_init_19) {
                    int _e3627 = i_20;
                    i_20 = (_e3627 + 1);
                }
                loop_init_19 = false;
                int _e3514 = i_20;
                if ((_e3514 < PL_DEBRIS)) {
                } else {
                    break;
                }
                {
                    int _e3517 = i_20;
                    PlChunk _e3518 = pl_chunk(_e3517, a_25, eka_1, C_7);
                    if (!((_e3518.live <= 0.0))) {
                        float _e3527 = low;
                        local_88 = (_e3518.p.y < _e3527);
                    } else {
                        local_88 = true;
                    }
                    bool _e3530 = local_88;
                    if (_e3530) {
                        continue;
                    }
                    float dist_1 = length(_e3518.p);
                    float off_4 = length((_e3518.p - (rd_8 * dot(_e3518.p, rd_8))));
                    if (!((dist_1 < 1.0))) {
                        local_89 = (off_4 > ((((_e3518.s * 4.5) + (length(_e3518.v) * 0.8)) + 1.5) + ((9.0 * dist_1) * wpx)));
                    } else {
                        local_89 = true;
                    }
                    bool _e3560 = local_89;
                    if (_e3560) {
                        continue;
                    }
                    vec3 _e3562 = project_rel(_e3518.p);
                    if ((_e3562.z < 0.0)) {
                        continue;
                    }
                    float rad = max(((_e3518.s * fpx) / dist_1), 0.55);
                    float reach = ((smoothstep(0.45, 0.8, _e3518.s) > 0.0) ? (((rad * 3.0) + (((length(_e3518.v) * 0.6) * fpx) / dist_1)) + 4.0) : (((rad * 1.4) + (((length(_e3518.v) * 0.03) * fpx) / dist_1)) + 2.0));
                    vec4 _e3603 = _group_0_binding_4_fs.resolution;
                    if ((length((pxy - (_e3562.xy * _e3603.xy))) > (reach + 3.0))) {
                        continue;
                    }
                    float _e3611 = pl_chunk_up(_e3518, C_7, me_3, dme_3);
                    if ((_e3611 > 0.0)) {
                        float _e3614 = near;
                        int _e3615 = i_20;
                        float _e3619 = near;
                        near = ((_e3619 == 0.0) ? float((_e3615 + 1)) : _e3614);
                        int _e3623 = i_20;
                        near_hi = float((_e3623 + 1));
                    }
                }
            }
        }
        vec4 _e3630 = hc;
        float _e3633 = col_t;
        float _e3636 = near;
        float _e3637 = near_hi;
        return PlOut(_e3630, vec4(min(scene_len_1, 60000.0), min(_e3633, 60000.0), _e3636, _e3637));
    }
    if (!((stage == 0u))) {
        local_90 = (up_e.y > 0.0);
    } else {
        local_90 = true;
    }
    bool _e3649 = local_90;
    if (_e3649) {
        local_91 = (a_25 > 0.0);
    } else {
        local_91 = false;
    }
    bool _e3655 = local_91;
    if (_e3655) {
        local_92 = (a_25 < 28.0);
    } else {
        local_92 = false;
    }
    bool _e3661 = local_92;
    if (_e3661) {
        float _e3665 = pl_w(8u);
        local_93 = (_e3665 > 0.5);
    } else {
        local_93 = false;
    }
    bool _e3669 = local_93;
    if (_e3669) {
        int i_lo = ((stage == 2u) ? (int((up_e.y + 0.5)) - 1) : 0);
        int i_hi = ((stage == 2u) ? int((up_e.z + 0.5)) : PL_DEBRIS);
        float _e3691 = _group_0_binding_4_fs.resolution.y;
        float _e3695 = _group_0_binding_4_fs.view_params.w;
        float fpx_1 = (_e3691 / (2.0 * tan((_e3695 * 0.5))));
        vec2 pxy_1 = in_.position.xy;
        float _e3704 = col_t;
        float lim = min(scene_len_1, _e3704);
        low_1 = (min(C_7.y, me_3.y) - 4.0);
        float _e3720 = pl_w(PL_HF);
        if ((_e3720 > 1.0)) {
            float _e3723 = low_1;
            float _e3726 = pl_w(1026u);
            low_1 = min(_e3723, ((C_7.y + _e3726) - 4.0));
        }
        float wpx_1 = (1.0 / fpx_1);
        float eka_2 = exp((-0.06 * a_25));
        i_21 = i_lo;
        bool loop_init_20 = true;
        while(true) {
            if (!loop_init_20) {
                int _e4016 = i_21;
                i_21 = (_e4016 + 1);
            }
            loop_init_20 = false;
            int _e3737 = i_21;
            if ((_e3737 < i_hi)) {
            } else {
                break;
            }
            {
                int _e3739 = i_21;
                PlChunk _e3740 = pl_chunk(_e3739, a_25, eka_2, C_7);
                ch_1 = _e3740;
                float _e3743 = ch_1.live;
                if (!((_e3743 <= 0.0))) {
                    float _e3751 = ch_1.p.y;
                    float _e3752 = low_1;
                    local_94 = (_e3751 < _e3752);
                } else {
                    local_94 = true;
                }
                bool _e3755 = local_94;
                if (_e3755) {
                    continue;
                }
                vec3 _e3757 = ch_1.p;
                float dist_2 = length(_e3757);
                if (!((dist_2 > lim))) {
                    local_95 = (dist_2 < 1.0);
                } else {
                    local_95 = true;
                }
                bool _e3766 = local_95;
                if (_e3766) {
                    continue;
                }
                vec3 _e3768 = ch_1.p;
                vec3 _e3770 = ch_1.p;
                float off_5 = length((_e3768 - (rd_8 * dot(_e3770, rd_8))));
                float _e3776 = ch_1.s;
                vec3 _e3780 = ch_1.v;
                float reach_w = ((((_e3776 * 4.5) + (length(_e3780) * 0.8)) + 1.5) + ((6.0 * dist_2) * wpx_1));
                if ((off_5 > reach_w)) {
                    continue;
                }
                PlChunk _e3793 = ch_1;
                float _e3794 = pl_chunk_up(_e3793, C_7, me_3, dme_3);
                ch_1.live = _e3794;
                float _e3796 = ch_1.live;
                if ((_e3796 <= 0.0)) {
                    continue;
                }
                vec3 _e3800 = ch_1.p;
                vec3 _e3801 = project_rel(_e3800);
                if ((_e3801.z < 0.0)) {
                    continue;
                }
                vec4 _e3808 = _group_0_binding_4_fs.resolution;
                vec2 q0_ = (_e3801.xy * _e3808.xy);
                float _e3812 = ch_1.s;
                float rad_1 = max(((_e3812 * fpx_1) / dist_2), 0.55);
                float _e3818 = ch_1.s;
                float bigc = smoothstep(0.45, 0.8, _e3818);
                vec3 _e3825 = ch_1.v;
                vec3 _e3837 = ch_1.v;
                float reach_1 = ((bigc > 0.0) ? (((rad_1 * 3.0) + (((length(_e3837) * 0.6) * fpx_1) / dist_2)) + 4.0) : (((rad_1 * 1.4) + (((length(_e3825) * 0.03) * fpx_1) / dist_2)) + 2.0));
                if ((length((pxy_1 - q0_)) > reach_1)) {
                    continue;
                }
                vec3 _e3853 = ch_1.p;
                vec3 _e3855 = ch_1.v;
                vec3 _e3859 = project_rel((_e3853 - (_e3855 * 0.03)));
                vec4 _e3863 = _group_0_binding_4_fs.resolution;
                vec2 q1_3 = (_e3859.xy * _e3863.xy);
                vec2 ab_4 = (q1_3 - q0_);
                float w_16 = clamp((dot((pxy_1 - q0_), ab_4) / max(dot(ab_4, ab_4), 0.0001)), 0.0, 1.0);
                float e_14 = length((pxy_1 - (q0_ + (ab_4 * w_16))));
                int _e3880 = i_21;
                float _e3886 = pl_w(((PL_DB + (PL_DW * uint(_e3880))) + 8u));
                float spin = (a_25 * _e3886);
                float th_5 = atan((pxy_1.y - q0_.y), (pxy_1.x - q0_.x));
                int _e3897 = i_21;
                float lump_1 = ((1.0 + (0.28 * sin((((th_5 * 3.0) + float(_e3897)) + spin)))) + (0.12 * sin(((th_5 * 5.0) - (spin * 1.3)))));
                float _e3921 = ch_1.live;
                float c_34 = ((clamp((((rad_1 * lump_1) + 0.5) - e_14), 0.0, 1.0) * _e3921) * clamp((rad_1 / max((length(ab_4) * 0.5), rad_1)), 0.0, 1.0));
                int _e3930 = i_21;
                float _e3933 = mh(uint(_e3930), seed_22, 1441u);
                if ((_e3933 < 0.4)) {
                    int _e3937 = i_21;
                    float _e3940 = mh(uint(_e3937), seed_22, 1442u);
                    float T_1 = (0.62 * exp((-(a_25) / (2.5 + (3.0 * _e3940)))));
                    vec3 _e3949 = hot_2;
                    vec3 _e3950 = rd_heat(T_1);
                    hot_2 = max(_e3949, ((_e3950 * 1.6) * c_34));
                } else {
                    float _e3955 = cov;
                    cov = max(_e3955, c_34);
                }
                if ((bigc > 0.0)) {
                    vec3 _e3960 = ch_1.p;
                    vec3 _e3962 = ch_1.v;
                    vec3 _e3971 = project_rel(((_e3960 - (_e3962 * 0.6)) + vec3(0.0, 1.2, 0.0)));
                    vec4 _e3975 = _group_0_binding_4_fs.resolution;
                    vec2 q2_2 = (_e3971.xy * _e3975.xy);
                    vec2 tb_3 = (q2_2 - q0_);
                    float uu = clamp((dot((pxy_1 - q0_), tb_3) / max(dot(tb_3, tb_3), 0.0001)), 0.0, 1.0);
                    float wd = ((rad_1 * (0.6 + (1.6 * uu))) + 0.5);
                    float et = length((pxy_1 - (q0_ + (tb_3 * uu))));
                    float _e3997 = smk;
                    float _e4009 = ch_1.live;
                    smk = max(_e3997, (((((clamp((1.0 - (et / wd)), 0.0, 1.0) * (1.0 - uu)) * 0.35) * bigc) * _e4009) * step(0.5, _e3971.z)));
                }
            }
        }
        vec3 dirt = (vec3(0.06, 0.055, 0.05) * ((amb * 1.5) + (sunc * 0.35)));
        vec3 smoke = (vec3(0.28, 0.29, 0.31) * ((amb * 0.8) + (sunc * 0.25)));
        vec3 _e4039 = col_6;
        float _e4040 = smk;
        col_6 = mix(_e4039, smoke, ((_e4040 * _e12) * fade));
        vec3 _e4044 = col_6;
        float _e4045 = cov;
        col_6 = mix(_e4044, dirt, ((_e4045 * _e12) * fade));
        vec3 _e4049 = col_6;
        vec3 _e4050 = hot_2;
        col_6 = (_e4049 + ((_e4050 * _e12) * fade));
    }
    if ((a_25 > 0.0)) {
        local_96 = (a_25 < 40.0);
    } else {
        local_96 = false;
    }
    bool _e4061 = local_96;
    if (_e4061) {
        float rc_2 = length(C_7.xz);
        float tau_3 = (a_25 - (rc_2 / PL_V));
        if ((tau_3 > -0.1)) {
            local_97 = (rc_2 > 100.0);
        } else {
            local_97 = false;
        }
        bool _e4074 = local_97;
        if (_e4074) {
            float _e4077 = pl_gref(rc_2, me_3, C_7, dme_3);
            vec2 _e4078 = pl_land(-(C_7.xz), _e4077);
            float hc_2 = (-(C_7.y) - _e4078.x);
            float E = ((((((((smoothstep(-0.08, 0.05, tau_3) * ((0.6 * exp((-(tau_3) / 0.8))) + (0.4 * exp((-(tau_3) / 3.5))))) * smoothstep(60.0, 10.0, hc_2)) * smoothstep(6000.0, 2500.0, rc_2)) * smoothstep(100.0, 200.0, rc_2)) * (1.0 - (0.55 * _e4078.y))) * fade) * _e12) * 0.7);
            if ((E > 0.002)) {
                vec3 dust_c = (vec3(0.5, 0.46, 0.4) * ((sunc * 0.55) + (amb * 0.8)));
                vec3 _e4134 = col_6;
                float lum_1 = dot(_e4134, vec3(0.2126, 0.7152, 0.0722));
                vec3 _e4140 = col_6;
                col_6 = mix(_e4140, mix(vec3(lum_1), dust_c, 0.5), (0.22 * E));
                vec3 _e4147 = col_6;
                col_6 = (_e4147 * mix(vec3(1.0), vec3(1.03, 0.99, 0.93), E));
                vec2 pxy_2 = pl_px;
                vec4 _e4160 = _group_0_binding_4_fs.resolution;
                vec2 res = _e4160.xy;
                float _e4169 = gnoise3_(vec3((pxy_2 / vec2((0.15 * res.y))), 3.1));
                float _e4179 = gnoise3_(vec3((pxy_2 / vec2((0.07 * res.y))), 7.7));
                float film = ((_e4169 * 0.8) + (_e4179 * 0.2));
                vec3 _e4183 = col_6;
                col_6 = mix(_e4183, dust_c, ((0.12 * E) * smoothstep(0.35, 0.95, film)));
            }
            float vis = (((((smoothstep(60.0, 10.0, hc_2) * smoothstep(6000.0, 2500.0, rc_2)) * smoothstep(120.0, 260.0, rc_2)) * (1.0 - (0.5 * _e4078.y))) * _e12) * 0.7);
            if ((vis > 0.0)) {
                local_98 = (tau_3 > 0.2);
            } else {
                local_98 = false;
            }
            bool _e4218 = local_98;
            if (_e4218) {
                vec2 pxy_3 = pl_px;
                vec4 _e4223 = _group_0_binding_4_fs.resolution;
                vec2 res_1 = _e4223.xy;
                bool loop_init_21 = true;
                while(true) {
                    if (!loop_init_21) {
                        uint _e4475 = i_22;
                        i_22 = (_e4475 + 1u);
                    }
                    loop_init_21 = false;
                    uint _e4231 = i_22;
                    if ((_e4231 < 14u)) {
                    } else {
                        break;
                    }
                    {
                        uint _e4234 = i_22;
                        float _e4236 = mh(_e4234, seed_22, 976u);
                        float t0_3 = (0.25 + (1.4 * _e4236));
                        float age_2 = (tau_3 - t0_3);
                        if ((age_2 <= 0.0)) {
                            continue;
                        }
                        uint _e4244 = i_22;
                        float _e4246 = mh(_e4244, seed_22, 977u);
                        uint _e4251 = i_22;
                        float _e4253 = mh(_e4251, seed_22, 978u);
                        vec2 c_35 = (vec2((0.03 + (0.94 * _e4246)), (0.02 + (0.4 * pow(_e4253, 1.3)))) * res_1);
                        uint _e4262 = i_22;
                        float _e4264 = mh(_e4262, seed_22, 979u);
                        float r_17 = ((0.011 + (0.026 * pow(_e4264, 0.8))) * res_1.y);
                        vec2 d0_2 = (pxy_3 - c_35);
                        if ((dot(d0_2, d0_2) > ((16.0 * r_17) * r_17))) {
                            continue;
                        }
                        uint _e4282 = i_22;
                        float _e4284 = mh(_e4282, seed_22, 980u);
                        float life = (smoothstep(0.0, 0.08, age_2) * (1.0 - smoothstep(6.0, 16.0, (age_2 + (4.0 * _e4284)))));
                        j_2 = 0u;
                        bool loop_init_22 = true;
                        while(true) {
                            if (!loop_init_22) {
                                uint _e4472 = j_2;
                                j_2 = (_e4472 + 1u);
                            }
                            loop_init_22 = false;
                            uint _e4296 = j_2;
                            if ((_e4296 < 4u)) {
                            } else {
                                break;
                            }
                            {
                                uint _e4299 = i_22;
                                uint _e4302 = j_2;
                                float _e4305 = mh(((_e4299 * 7u) + _e4302), seed_22, 992u);
                                uint _e4306 = j_2;
                                if ((_e4306 > 0u)) {
                                    local_99 = (_e4305 > 0.3);
                                } else {
                                    local_99 = false;
                                }
                                bool _e4314 = local_99;
                                if (_e4314) {
                                    continue;
                                }
                                uint _e4315 = i_22;
                                uint _e4318 = j_2;
                                uint k2_1 = ((_e4315 * 7u) + _e4318);
                                float _e4321 = mh(k2_1, seed_22, 993u);
                                uint _e4327 = j_2;
                                float rj = ((_e4327 == 0u) ? r_17 : (r_17 * (0.22 + (0.3 * _e4321))));
                                float _e4333 = mh(k2_1, seed_22, 994u);
                                float ang_7 = (TAU * _e4333);
                                float _e4340 = mh(k2_1, seed_22, 995u);
                                uint _e4347 = j_2;
                                vec2 cj = ((_e4347 == 0u) ? c_35 : (c_35 + ((vec2(cos(ang_7), sin(ang_7)) * r_17) * (1.4 + (0.9 * _e4340)))));
                                vec2 dj = (pxy_3 - cj);
                                float _e4354 = mh(k2_1, seed_22, 996u);
                                float rot_2 = (TAU * _e4354);
                                float cr_1 = cos(rot_2);
                                float sr_1 = sin(rot_2);
                                float _e4369 = mh(k2_1, seed_22, 997u);
                                float stretch_1 = (1.0 + ((mix(0.4, 0.06, smoothstep(0.012, 0.03, (rj / res_1.y))) * 2.0) * _e4369));
                                vec2 e_15 = vec2((((dj.x * cr_1) + (dj.y * sr_1)) / stretch_1), ((-(dj.x) * sr_1) + (dj.y * cr_1)));
                                float th_6 = atan(e_15.y, e_15.x);
                                float _e4391 = mh(k2_1, seed_22, 998u);
                                float ph_4 = (TAU * _e4391);
                                float q_25 = ((length(e_15) / rj) * ((1.0 + (0.05 * sin(((3.0 * th_6) + ph_4)))) + (0.035 * sin(((5.0 * th_6) - (2.0 * ph_4))))));
                                if ((q_25 >= 1.4)) {
                                    continue;
                                }
                                float body = (1.0 - smoothstep(0.3, 1.38, q_25));
                                float ring_1 = (body * mix(0.9, 1.15, smoothstep(0.1, 0.8, q_25)));
                                float _e4435 = gnoise3_(vec3((e_15 / vec2((0.8 * rj))), float((k2_1 % 97u))));
                                float mott = (0.94 + (0.12 * _e4435));
                                float _e4441 = mh(k2_1, seed_22, 999u);
                                uint _e4448 = j_2;
                                float op = ((0.14 + (0.34 * pow(_e4441, 0.7))) * ((_e4448 == 0u) ? 1.0 : 0.85));
                                float _e4455 = keep;
                                keep = (_e4455 * (1.0 - (((ring_1 * mott) * op) * life)));
                                float _e4462 = shine;
                                shine = (_e4462 + (((body * smoothstep(0.3, -0.9, (dj.y / rj))) * op) * life));
                            }
                        }
                    }
                }
                vec3 muck = (vec3(0.42, 0.38, 0.33) * ((sunc * 0.45) + (amb * 0.9)));
                vec3 _e4488 = col_6;
                vec3 _e4489 = col_6;
                float _e4490 = keep;
                float _e4492 = keep;
                float _e4503 = shine;
                col_6 = (mix(_e4488, ((_e4489 * _e4490) + ((muck * (1.0 - _e4492)) * 0.7)), (vis * fade)) + ((((muck * 0.4) * min(_e4503, 1.0)) * vis) * fade));
            }
        }
    }
    float _e4510 = now();
    float a_if = (_e4510 - PL_HIT);
    if ((stage != 1u)) {
        bool _e4517 = rd_if_on();
        local_100 = _e4517;
    } else {
        local_100 = false;
    }
    bool _e4519 = local_100;
    if (_e4519) {
        local_101 = (a_if > -0.035);
    } else {
        local_101 = false;
    }
    bool _e4525 = local_101;
    if (_e4525) {
        local_102 = (a_if < RD_IF_END);
    } else {
        local_102 = false;
    }
    bool _e4531 = local_102;
    if (_e4531) {
        vec3 _e4532 = col_6;
        vec2 _e4533 = uv_12;
        vec3 _e4534 = rd_impact(_e4532, _e4533, a_if, C_8, seed_22);
        col_6 = _e4534;
    }
    vec3 _e4535 = col_6;
    vec3 _e4539 = linear_to_srgb(max(_e4535, vec3(0.0)));
    float _e4540 = capture();
    if ((_e4540 > 2.5)) {
        vec2 _e4544 = pl_px;
        vec2 sp = floor(_e4544);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e4539.y * 0.5) + ((_e4539.x + _e4539.z) * 0.25));
        float ycc_co = (_e4539.x - _e4539.z);
        float ycc_cg = (_e4539.y - ((_e4539.x + _e4539.z) * 0.5));
        return PlOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return PlOut(vec4(_e4539, 1.0), vec4(0.0));
}

StageIn pl_jolt(StageIn in_1) {
    StageIn o_5 = StageIn(vec4(0.0), vec2(0.0));
    bool local_103 = false;
    bool local_104 = false;
    bool local_105 = false;
    bool local_106 = false;
    vec2 q_10 = vec2(0.0);
    pl_px = in_1.position.xy;
    vec4 _e6 = _group_0_binding_4_fs.resolution;
    vec2 res_2 = _e6.xy;
    float asp_3 = (res_2.x / res_2.y);
    o_5 = in_1;
    float _e12 = now();
    float ai = (_e12 - PL_HIT);
    bool _e15 = rd_if_on();
    if (_e15) {
        local_103 = (ai > 0.0);
    } else {
        local_103 = false;
    }
    bool _e21 = local_103;
    if (_e21) {
        local_104 = (ai < RD_IF_END);
    } else {
        local_104 = false;
    }
    bool _e27 = local_104;
    if (_e27) {
        vec4 _e28 = rd_if_cut(ai);
        vec2 _e29 = anchor_xz();
        float _e31 = block_y();
        float _e34 = pl_g0_();
        vec2 _e36 = anchor_xz();
        vec4 _e41 = _group_0_binding_4_fs.camera_position;
        vec3 C_9 = (vec3(_e29.x, ((_e31 + 1.0) + _e34), _e36.y) - _e41.xyz);
        vec2 _e44 = rd_if_point(C_9);
        vec2 P_3 = clamp(_e44, vec2(0.2), vec2(0.8));
        uint fi_10 = (uint(floor((ai * 60.0))) + 300u);
        float _e56 = seed_v();
        uint sd_1 = uint(_e56);
        float _e59 = mh(fi_10, sd_1, 1265u);
        float _e61 = mh(fi_10, sd_1, 1266u);
        vec2 sh_2 = (((vec2(_e59, _e61) - vec2(0.5)) * 2.0) * _e28.z);
        float z_1 = max(_e28.y, (1.0 + (4.0 * _e28.z)));
        o_5.uv = clamp(((P_3 + ((in_1.uv - P_3) / vec2(z_1))) + (sh_2 * vec2((1.0 / asp_3), 1.0))), vec2(0.0), vec2(1.0));
        vec2 _e96 = o_5.uv;
        o_5.position = vec4((_e96 * res_2), in_1.position.zw);
    }
    vec2 _e101 = anchor_xz();
    float _e103 = block_y();
    vec2 _e108 = anchor_xz();
    vec3 tgt_1 = vec3(_e101.x, ((_e103 + 1.0) + PL_BURST), _e108.y);
    float _e115 = _group_0_binding_4_fs.mod_params[3].x;
    float _e120 = _group_0_binding_4_fs.mod_params[3].y;
    float _e125 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me_4 = vec3(_e115, _e120, _e125);
    float dist_3 = length((me_4 - tgt_1));
    float _e129 = now();
    float s_17 = ((_e129 - PL_HIT) - (dist_3 / PL_V));
    if (!((s_17 <= 0.0))) {
        local_105 = (s_17 > 7.0);
    } else {
        local_105 = true;
    }
    bool _e143 = local_105;
    if (!(_e143)) {
        float _e147 = intensity_v();
        local_106 = (_e147 <= 0.0);
    } else {
        local_106 = true;
    }
    bool _e151 = local_106;
    if (_e151) {
        StageIn _e152 = o_5;
        return _e152;
    }
    float g_6 = clamp((1.5 / (1.0 + (dist_3 / 350.0))), 0.2, 1.0);
    float hit_1 = (((0.034 * g_6) * exp((-(s_17) / 0.22))) * smoothstep(0.0, 0.015, s_17));
    vec2 ring_2 = vec2(((0.65 * sin(((s_17 * 53.0) + 0.6))) + (0.35 * sin(((s_17 * 89.0) + 2.1)))), ((0.65 * cos(((s_17 * 47.0) + 1.3))) + (0.35 * sin(((s_17 * 77.0) + 0.4)))));
    float shud = (((0.005 * g_6) * exp((-(s_17) / 1.8))) * smoothstep(0.08, 0.4, s_17));
    vec2 sh_3 = vec2((((0.55 * sin(((s_17 * 17.0) + 0.3))) + (0.3 * sin(((s_17 * 29.0) + 1.9)))) + (0.15 * sin((s_17 * 53.0)))), (((0.55 * cos(((s_17 * 15.0) + 2.2))) + (0.3 * sin(((s_17 * 31.0) + 0.7)))) + (0.15 * cos((s_17 * 59.0)))));
    vec2 off_6 = ((ring_2 * hit_1) + (sh_3 * shud));
    float roll = ((((0.018 * g_6) * exp((-(s_17) / 0.3))) * sin(((s_17 * 41.0) + 0.9))) + (((0.0025 * g_6) * exp((-(s_17) / 1.8))) * sin((s_17 * 11.0))));
    float zoom = ((1.0 + (2.2 * (hit_1 + shud))) + ((1.1 * abs(roll)) * asp_3));
    vec2 _e297 = o_5.uv;
    q_10 = (((_e297 - vec2(0.5)) * vec2(asp_3, 1.0)) / vec2(zoom));
    float _e308 = q_10.x;
    float _e312 = q_10.y;
    float _e317 = q_10.x;
    float _e321 = q_10.y;
    q_10 = (vec2(((_e308 * cos(roll)) - (_e312 * sin(roll))), ((_e317 * sin(roll)) + (_e321 * cos(roll)))) + off_6);
    vec2 _e328 = q_10;
    o_5.uv = clamp(((_e328 / vec2(asp_3, 1.0)) + vec2(0.5)), vec2(0.0), vec2(1.0));
    vec2 _e342 = o_5.uv;
    o_5.position = vec4((_e342 * res_2), in_1.position.zw);
    StageIn _e347 = o_5;
    return _e347;
}

void main() {
    StageIn in0_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    StageIn _e1 = pl_jolt(in0_);
    PlOut _e9 = rod(_e1, 0u, vec4(0.0), vec3(1000000000.0, 1.0, 0.0));
    _fs2p_location0 = _e9.c;
    return;
}

