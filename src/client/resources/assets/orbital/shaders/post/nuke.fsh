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
const float PL_SEEN = 0.8;
const float PL_COOL = 6.0;
const float PL_DIVE = 8.0;
const float PL_HIT = 11.0;
const float PL_BURST = 12.0;
const float PL_LEN = 90.0;
const float PL_FADE = 10.0;
const float PL_SOFT0_ = 48.0;
const float PL_SOFT1_ = 72.0;
const float PL_CHURN = 7.0;
const float PL_V = 343.0;
const uint PL_P = 16u;
const uint PL_PF = 400u;
const uint PL_PW = 8u;
const uint PL_HF = 1024u;
const uint PL_FR = 560u;
const uint PL_FW = 12u;
const int PL_DEBRIS = 160;
const uint PL_DB = 10496u;
const uint PL_DW = 10u;
const float NK_BS = 1.3;
const float PL_DM = 70.0;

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
    uvec4 c_17 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_17.x | (c_17.y << 8u)) | (c_17.z << 16u)) | (c_17.w << 24u));
}

uint md_len() {
    uvec2 d_7 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_7.x) - 1), (int(d_7.y) - 1)));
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
    float n_4 = _group_0_binding_4_fs.view_params.x;
    float f_2 = _group_0_binding_4_fs.view_params.y;
    return ((n_4 * f_2) / ((depth_1 * (f_2 - n_4)) + n_4));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_27 = (_e16 * ndc);
    return (p_27.xyz / vec3(p_27.w));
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
    vec2 f_3 = fract(p_2);
    vec2 u_6 = ((f_3 * f_3) * (vec2(3.0) - (2.0 * f_3)));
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
    vec3 f_4 = fract(p_4);
    vec3 u_7 = ((f_4 * f_4) * (vec3(3.0) - (2.0 * f_4)));
    float _e10 = hash31_(i_25);
    float _e16 = hash31_((i_25 + vec3(1.0, 0.0, 0.0)));
    float a_16 = mix(_e10, _e16, u_7.x);
    float _e24 = hash31_((i_25 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_25 + vec3(1.0, 1.0, 0.0)));
    float b_6 = mix(_e24, _e30, u_7.x);
    float _e38 = hash31_((i_25 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_25 + vec3(1.0, 0.0, 1.0)));
    float c_18 = mix(_e38, _e44, u_7.x);
    float _e52 = hash31_((i_25 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_25 + vec3(1.0, 1.0, 1.0)));
    float d_8 = mix(_e52, _e58, u_7.x);
    return mix(mix(a_16, b_6, u_7.y), mix(c_18, d_8, u_7.y), u_7.z);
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
    uint s_5 = ((x * 747796405u) + 2891336453u);
    uint w_3 = (((s_5 >> ((s_5 >> 28u) + 4u)) ^ s_5) * 277803737u);
    return ((w_3 >> 22u) ^ w_3);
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
    vec2 i_26 = floor(p_8);
    vec2 f_5 = fract(p_8);
    vec2 u_8 = ((f_5 * f_5) * (vec2(3.0) - (2.0 * f_5)));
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
    vec3 f_6 = fract(p_10);
    vec3 u_9 = ((f_6 * f_6) * (vec3(3.0) - (2.0 * f_6)));
    float _e10 = fh31_(i_27);
    float _e16 = fh31_((i_27 + vec3(1.0, 0.0, 0.0)));
    float a_17 = mix(_e10, _e16, u_9.x);
    float _e24 = fh31_((i_27 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_27 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_9.x);
    float _e38 = fh31_((i_27 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_27 + vec3(1.0, 0.0, 1.0)));
    float c_19 = mix(_e38, _e44, u_9.x);
    float _e52 = fh31_((i_27 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_27 + vec3(1.0, 1.0, 1.0)));
    float d_9 = mix(_e52, _e58, u_9.x);
    return mix(mix(a_17, b_7, u_9.y), mix(c_19, d_9, u_9.y), u_9.z);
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
    float c_20 = cos(_e0);
    float s_6 = sin(_e0);
    return vec4(c_20, s_6, -(s_6), c_20);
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
    float n2_2 = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_1 = ((_e36 - 0.5) * 2.0);
    return ((((n1_1 * amp) + ((n2_2 * amp) * 0.38)) + ((n3_1 * amp) * 0.12)) * smoothstep(0.0, 0.1, u));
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
    float d_10 = length(vec2(off, along));
    float w_4 = (wid * (1.0 - (0.75 * u_10)));
    float core = exp(-(pow((d_10 / w_4), 2.0)));
    float g_1 = (1.0 / (1.0 + pow((d_10 / (w_4 * 3.0)), 2.0)));
    return vec3(core, (g_1 * g_1), u_10);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_11 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_11 = length((p_14 - (a_2 + (ab_1 * u_11))));
    float ww = (w * (1.0 - (0.65 * u_11)));
    return vec2(exp(-(pow((d_11 / ww), 2.0))), (1.0 / (1.0 + pow((d_11 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_18 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_12 = ((r * cos(a_18)) - (R * 0.5));
    return (exp(-(pow((d_12 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 c_21 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_21, _e14, (sky_env * 0.94));
    }
    return c_21;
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
    float c_22 = cos(ang_1);
    float s_7 = sin(ang_1);
    return (((v_3 * c_22) + (cross(a_3, v_3) * s_7)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_22)));
}

float bh_fall(float r0_, float u_1) {
    return (r0_ * pow(max((1.0 - (u_1 * u_1)), 0.0), 0.6667));
}

float bh_tide(float r0_1, float l0_, float r_1, float u_2, float lag) {
    float _e7 = bh_fall((r0_1 + l0_), (u_2 / lag));
    return clamp(((_e7 - r_1) / l0_), 1.0, 6.0);
}

float bh_tide_max(float r0_2, float l0_1, float r_2, float u_3, float lag_1) {
    float rt_2 = ((((r0_2 + l0_1) / r0_2) * r_2) * (1.0 + ((((1.3333 * u_3) * u_3) * (1.0 - (1.0 / lag_1))) / max((1.0 - (u_3 * u_3)), 0.0001))));
    return ((u_3 > 0.97) ? 6.0 : clamp(((rt_2 - r_2) / l0_1), 1.0, 6.0));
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
    float th_1 = (_e31 - (((3.0 + (3.0 * _e37)) * u_12) * u_12));
    float lift = smoothstep(0.0, 0.45, u_12);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th_1), 0.0, sin(th_1)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_12));
    vec3 dp = (H_1 + (((E1_ * cos(th_1)) + (E2_ * sin(th_1))) * _e89));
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
                float r2_1 = (r_6 * r_6);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_1 * r2_1) * r_6))) * dt_1)));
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
                    float dr_1 = length(x_8);
                    if ((dr_1 > 2.34)) {
                        local_14 = (dr_1 < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_8, e1_), dot(x_8, e2_));
                        float rot = ((-(time) * 5.5) / pow(dr_1, 1.5));
                        vec2 q_10 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_10 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr_1 * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr_1) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr_1)));
                        vec3 tdir_1 = normalize(cross(n_1, x_8));
                        float beta = (0.62 * sqrt((DISK_IN / dr_1)));
                        vec3 _e234 = v_4;
                        float g_2 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr_1), 0.85) * (0.7 + (0.4 * _e197))) * g_2) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_2 * g_2) * g_2), 4.0)) * 1.6));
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
    vec3 i_28 = floor(p_15);
    vec3 f_8 = (p_15 - i_28);
    vec3 u_13 = (((f_8 * f_8) * f_8) * ((f_8 * ((f_8 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_28);
    float n000_ = dot(_e15, f_8);
    vec3 _e22 = grad3_((i_28 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_8 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_28 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_8 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_28 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_8 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_28 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_8 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_28 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_8 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_28 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_8 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_28 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_8 - vec3(1.0, 1.0, 1.0)));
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
    mat3x3 m_2 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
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
            q_2 = (((m_2 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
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
    vec2 f_9 = (p_17 - i_29);
    vec2 u_14 = (((f_9 * f_9) * f_9) * ((f_9 * ((f_9 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_29);
    float a_19 = dot(_e15, f_9);
    vec2 _e21 = grad2_((i_29 + vec2(1.0, 0.0)));
    float b_9 = dot(_e21, (f_9 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_29 + vec2(0.0, 1.0)));
    float c_23 = dot(_e31, (f_9 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_29 + vec2(1.0, 1.0)));
    float d_13 = dot(_e41, (f_9 - vec2(1.0, 1.0)));
    return ((mix(mix(a_19, b_9, u_14.x), mix(c_23, d_13, u_14.x), u_14.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_3 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_3 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_1 = (((m_3 * q1_1) * 2.01) + vec2(5.3, 2.8));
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
        uint c_24 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_24, s_9, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_24, s_9, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_30, s_9, 7u);
        float oa_1 = (_e29 * TAU);
        float _e33 = mh(i_30, s_9, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa_1), sin(oa_1)) * orr));
        float _e48 = mh(c_24, s_9, 3u);
        float _e54 = mh(i_30, s_9, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_30, s_9, 1u);
    float a_20 = (_e60 * TAU);
    float _e65 = mh(i_30, s_9, 2u);
    float r_7 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_30, s_9, 3u);
    return vec3((cos(a_20) * r_7), (sin(a_20) * r_7), (2.5 + (9.5 * _e75)));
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
    int i_31 = int(floor(u_15));
    float f_10 = (u_15 - floor(u_15));
    vec3 _e15 = pl_sample((i_31 - 1));
    vec3 _e16 = pl_sample(i_31);
    vec3 _e19 = pl_sample((i_31 + 1));
    vec3 _e22 = pl_sample((i_31 + 2));
    float f2_ = (f_10 * f_10);
    float f3_ = (f2_ * f_10);
    return (0.5 * ((((2.0 * _e16) + ((_e19 - _e15) * f_10)) + (((((2.0 * _e15) - (5.0 * _e16)) + (4.0 * _e19)) - _e22) * f2_)) + (((((3.0 * _e16) - _e15) - (3.0 * _e19)) + _e22) * f3_)));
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
    float c_25 = dot(p_19, n_2);
    if ((abs(r_8) < 1e-6)) {
        return ((c_25 <= 0.0) ? vec2(-1000000000.0, 1000000000.0) : vec2(1.0, 0.0));
    }
    float tc_2 = (c_25 / r_8);
    return ((r_8 > 0.0) ? vec2(tc_2, 1000000000.0) : vec2(-1000000000.0, tc_2));
}

float pl_erf(float x_6) {
    float y = clamp(x_6, -4.0, 4.0);
    return tanh(((1.1284 * y) + (((0.1009 * y) * y) * y)));
}

float smin(float a_7, float b_5, float k_4) {
    float h_6 = clamp((0.5 + ((0.5 * (b_5 - a_7)) / k_4)), 0.0, 1.0);
    return (mix(b_5, a_7, h_6) - ((k_4 * h_6) * (1.0 - h_6)));
}

float nk_rcone(vec3 p_20, float r1_, float r2_, float h) {
    vec2 q_11 = vec2(length(p_20.xz), p_20.y);
    float b_11 = ((r1_ - r2_) / h);
    float a_21 = sqrt((1.0 - (b_11 * b_11)));
    float k_7 = dot(q_11, vec2(-(b_11), a_21));
    if ((k_7 < 0.0)) {
        return (length(q_11) - r1_);
    }
    if ((k_7 > (a_21 * h))) {
        return (length((q_11 - vec2(0.0, h))) - r2_);
    }
    return (dot(q_11, vec2(a_21, b_11)) - r1_);
}

vec2 nk_bomb(vec3 p0_1, float spin, float vc) {
    float d_3 = 0.0;
    float m_1 = 0.0;
    vec2 f = vec2(0.0);
    vec3 p_28 = (p0_1 / vec3(1.3));
    float _e14 = nk_rcone((p_28 - vec3(0.0, -4.2, 0.0)), 1.3, 1.3, 7.4);
    d_3 = _e14;
    float _e16 = d_3;
    float _e25 = nk_rcone((p_28 - vec3(0.0, -6.0, 0.0)), 0.75, 1.3, 1.8);
    d_3 = min(_e16, _e25);
    float _e37 = nk_rcone((p_28 - vec3(0.0, 3.2, 0.0)), 1.3, 0.28, 2.9);
    float _e38 = d_3;
    if ((_e37 < _e38)) {
        m_1 = 2.0;
        d_3 = _e37;
    }
    float cs_1 = cos(spin);
    float sn = sin(spin);
    f = abs(vec2(((p_28.x * cs_1) - (p_28.z * sn)), ((p_28.x * sn) + (p_28.z * cs_1))));
    float _e57 = f.y;
    float _e59 = f.x;
    if ((_e57 > _e59)) {
        vec2 _e61 = f;
        f = _e61.yx;
    }
    float _e64 = f.y;
    float _e68 = f.x;
    float _e79 = f.x;
    float df = max(max((_e64 - 0.09), (_e68 - 2.9)), max((-6.5 - p_28.y), ((p_28.y + 3.4) + (0.6 * (_e79 - 1.0)))));
    float _e87 = d_3;
    if ((df < _e87)) {
        m_1 = 1.0;
        d_3 = df;
    }
    float _e90 = d_3;
    d_3 = (_e90 * NK_BS);
    if ((vc > 0.0)) {
        float yc = (3.1200001 - p0_1.y);
        float rc = length(p0_1.xz);
        float ln = (9.0 * vc);
        float dcn = (abs(dot(vec2(rc, yc), vec2(0.82, -0.57))) - 0.25);
        float dv = max(dcn, max(-(yc), (yc - ln)));
        float _e114 = d_3;
        if ((dv < _e114)) {
            m_1 = 3.0;
            d_3 = dv;
        }
    }
    float _e117 = d_3;
    float _e118 = m_1;
    return vec2(_e117, _e118);
}

float pl_cap_shade(vec3 o_1, vec3 L_1, float a_8, vec3 C, float hc, float R_1) {
    bool local_18 = false;
    float capy = (C.y + hc);
    if (!((L_1.y < 0.02))) {
        local_18 = (o_1.y > capy);
    } else {
        local_18 = true;
    }
    bool _e17 = local_18;
    if (_e17) {
        return 1.0;
    }
    float s_10 = ((capy - o_1.y) / L_1.y);
    vec3 _e26 = pl_wind();
    float r_9 = length((((o_1 + (L_1 * s_10)) - C) - (_e26 * a_8)).xz);
    float thin = (1.0 - (0.8 * smoothstep(PL_SOFT0_, PL_LEN, a_8)));
    return (1.0 - (((0.8 * (1.0 - smoothstep((0.55 * R_1), (1.1 * R_1), r_9))) * smoothstep(2.0, 6.0, a_8)) * thin));
}

float pl_gref(float r_4, vec3 me, vec3 C_1, float dme) {
    return mix(0.0, (me.y - C_1.y), smoothstep(0.0, max(dme, 1.0), r_4));
}

vec2 pl_land(vec2 q_3, float gref) {
    float _e3 = pl_w(PL_HF);
    if ((_e3 < 2.0)) {
        return vec2(gref, 0.0);
    }
    uint n_5 = uint((_e3 + 0.5));
    uint _e11 = md_len();
    if ((_e11 < (1032u + (n_5 * n_5)))) {
        return vec2(gref, 0.0);
    }
    float _e19 = pl_w(1025u);
    float step_ = ((2.0 * _e19) / (_e3 - 1.0));
    vec2 fc = clamp(((q_3 + vec2(_e19)) / vec2(step_)), vec2(0.0), vec2((_e3 - 1.001)));
    uvec2 i0_ = uvec2(floor(fc));
    vec2 t_7 = (fc - floor(fc));
    uint b_12 = ((1032u + (i0_.y * n_5)) + i0_.x);
    uint _e45 = md_at(b_12);
    uint _e48 = md_at((b_12 + 1u));
    uint _e50 = md_at((b_12 + n_5));
    uint _e54 = md_at(((b_12 + n_5) + 1u));
    uvec4 c_26 = uvec4(_e45, _e48, _e50, _e54);
    vec4 hv_1 = ((vec4((c_26 & uvec4(65535u))) / vec4(8.0)) - vec4(512.0));
    vec4 sv = (vec4(((c_26 >> uvec4(16u)) & uvec4(255u))) / vec4(255.0));
    float g_3 = mix(mix(hv_1.x, hv_1.y, t_7.x), mix(hv_1.z, hv_1.w, t_7.x), t_7.y);
    float sh = mix(mix(sv.x, sv.y, t_7.x), mix(sv.z, sv.w, t_7.x), t_7.y);
    float e_2 = smoothstep(-(step_), (3.0 * step_), (max(abs(q_3.x), abs(q_3.y)) - _e19));
    return vec2(g_3, (sh * (1.0 - e_2)));
}

float pl_g0_() {
    float g = 0.0;
    int i_13 = 0;
    vec2 _e3 = pl_land(vec2(0.0), 0.0);
    g = _e3.x;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e27 = i_13;
            i_13 = (_e27 + 1);
        }
        loop_init_2 = false;
        int _e8 = i_13;
        if ((_e8 < 4)) {
        } else {
            break;
        }
        {
            int _e11 = i_13;
            float an = ((1.5708 * float(_e11)) + 0.785);
            float _e17 = g;
            vec2 _e24 = pl_land((vec2(cos(an), sin(an)) * 14.0), 0.0);
            g = (_e17 + _e24.x);
        }
    }
    float _e30 = g;
    return clamp((_e30 / 5.0), -40.0, 0.0);
}

float pl_foot_k(float a_9) {
    return (1.0 - smoothstep(1.2, 3.8, a_9));
}

float pl_foot(float a_10, float rt, float rho, float hy) {
    float _e4 = pl_foot_k(a_10);
    float rf = ((1.3 * rt) + 6.0);
    float hf = (((hy < 0.0) ? rf : ((0.55 * rt) + 4.0)) * (0.35 + (0.65 * _e4)));
    vec2 e_3 = vec2((rho / rf), (hy / hf));
    return (((length(e_3) - 1.0) * min(rf, hf)) + ((1.0 - _e4) * ((0.6 * rt) + 40.0)));
}

float pl_foot_low(float a_11, float rt_1) {
    float _e6 = pl_foot_k(a_11);
    return ((_e6 > 0.0) ? ((1.3 * rt_1) + 6.0) : 0.0);
}

vec2 pl_dust(vec3 p_21, vec3 C_2, float a_12, vec3 me_1, float dme_1, float side, vec4 loc) {
    bool local_19 = false;
    float n2_ = 0.5;
    vec3 q_12 = (p_21 - C_2);
    float r_10 = length(q_12.xz);
    vec4 _e12 = _group_0_binding_4_fs.camera_position;
    vec3 w_6 = (p_21 + _e12.xyz);
    float _e16 = pl_gref(r_10, me_1, C_2, dme_1);
    vec2 _e17 = pl_land(q_12.xz, _e16);
    vec2 dl = (q_12.xz - loc.xy);
    float h_7 = ((q_12.y - _e17.x) - (loc.z * exp((-(dot(dl, dl)) / loc.w))));
    float sh_1 = _e17.y;
    if (!((h_7 > 120.0))) {
        local_19 = (h_7 < -4.0);
    } else {
        local_19 = true;
    }
    bool _e41 = local_19;
    if (_e41) {
        return vec2(0.0, h_7);
    }
    float rf_1 = (PL_V * a_12);
    float _e57 = gnoise3_(((w_6 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, (-1.2 * a_12), 0.0)));
    if (((((rf_1 - r_10) - (0.25 * max(h_7, 0.0))) - (22.0 * sh_1)) < 170.0)) {
        float _e79 = gnoise3_(((w_6 * 0.2857143) + vec3(5.0, (-2.0 * a_12), 1.0)));
        n2_ = _e79;
    }
    float _e86 = n2_;
    float s_11 = (((((rf_1 - r_10) + ((_e57 - 0.5) * 14.0)) + ((_e86 - 0.5) * 5.0)) - (0.25 * max(h_7, 0.0))) - (22.0 * sh_1));
    if ((s_11 < -3.0)) {
        return vec2(0.0, h_7);
    }
    float since = (max(s_11, 0.0) / PL_V);
    float _e116 = gnoise3_(((w_6 * 0.02631579) + vec3(0.0, (-0.3 * a_12), 9.0)));
    float rise = ((1.0 + (0.8 * smoothstep(0.0, 25.0, s_11))) - (0.7 * smoothstep(30.0, 140.0, s_11)));
    float hw = (((((9.0 + (0.012 * r_10)) * rise) * (0.35 + (1.2 * _e57))) * (0.6 + (0.8 * _e116))) + (1.5 * min(since, 6.0)));
    float up_1 = (smoothstep(hw, (hw * 0.35), h_7) * smoothstep(-4.0, 0.0, h_7));
    float lead = smoothstep(-3.0, 1.5, s_11);
    float wall = (((1.6 * exp((-(s_11) / (18.0 + (0.02 * r_10))))) * (0.75 + (0.25 * side))) * (1.0 - (0.6 * sh_1)));
    float _e192 = n2_;
    float haze_1 = (((0.009 * exp((-(since) / 2.5))) + (0.0025 * exp((-(since) / 6.0)))) * (0.5 + _e192));
    float mid = smoothstep(80.0, 230.0, r_10);
    float low_2 = (((((0.22 * (1.0 - (0.45 * sh_1))) * exp((-(since) / 3.0))) * smoothstep(0.0, 30.0, s_11)) * exp((-(max(h_7, 0.0)) / (2.5 + (2.0 * _e57))))) * smoothstep(0.35, 0.7, _e116));
    float _e230 = n2_;
    return vec2((((((((wall * clamp(((1.5 * _e57) + (0.25 * _e230)), 0.0, 1.0)) * (0.35 + (1.3 * _e116))) + (haze_1 * (1.0 - (0.4 * sh_1)))) * up_1) + low_2) * lead) * mid), h_7);
}

PlChunk pl_chunk(int i_14, float a_13, float eka, vec3 C_3) {
    PlChunk o_2 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    uint b_13 = (PL_DB + (PL_DW * uint(i_14)));
    float _e12 = pl_w((b_13 + 5u));
    float tau_3 = (a_13 - _e12);
    float _e17 = pl_w((b_13 + 6u));
    o_2.s = _e17;
    o_2.live = 0.0;
    if ((tau_3 <= 0.0)) {
        PlChunk _e22 = o_2;
        return _e22;
    }
    float _e23 = pl_w(b_13);
    float _e26 = pl_w((b_13 + 1u));
    vec3 dir_2 = vec3(_e23, 0.0, _e26);
    float _e31 = pl_w((b_13 + 3u));
    float _e34 = pl_w((b_13 + 4u));
    float _e38 = pl_w((b_13 + 7u));
    float ek = (eka * _e38);
    float e_4 = ((1.0 - ek) / 0.06);
    float _e47 = pl_w((b_13 + 2u));
    o_2.p = ((C_3 + (dir_2 * (_e47 + (_e31 * e_4)))) + vec3(0.0, ((2.0 + (_e34 * e_4)) - ((9.8 * (tau_3 - e_4)) / 0.06)), 0.0));
    o_2.v = ((dir_2 * (_e31 * ek)) + vec3(0.0, (((_e34 + (9.8 / 0.06)) * ek) - (9.8 / 0.06)), 0.0));
    o_2.live = 1.0;
    PlChunk _e77 = o_2;
    return _e77;
}

float pl_chunk_up(PlChunk ch, vec3 C_4, vec3 me_2, float dme_2) {
    float gref_1 = 0.0;
    float r_11 = length((ch.p - C_4).xz);
    float _e9 = pl_gref(r_11, me_2, C_4, dme_2);
    gref_1 = (C_4.y + _e9);
    float _e14 = gref_1;
    float _e17 = pl_w(1027u);
    if ((ch.p.y < (max(_e14, (C_4.y + _e17)) + 3.0))) {
        float _e27 = gref_1;
        vec2 _e30 = pl_land((ch.p - C_4).xz, (_e27 - C_4.y));
        gref_1 = (C_4.y + _e30.x);
    }
    float _e33 = gref_1;
    float _e36 = gref_1;
    return smoothstep((_e33 - 1.0), (_e36 + 2.0), ch.p.y);
}

PlCol pl_column(float a_14, vec3 C_5) {
    PlCol o_3 = PlCol(0.0, vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    o_3.a = a_14;
    vec3 _e5 = pl_wind();
    o_3.C = (C_5 + (_e5 * (0.0 * a_14)));
    o_3.rt = (((56.0 * (1.0 - exp((-(a_14) / 0.45)))) + (26.0 * (1.0 - exp((-(a_14) / 14.0))))) + (0.15 * a_14));
    o_3.hc = (PL_BURST + ((385.0 * (1.0 - exp((-(a_14) / 15.0)))) * smoothstep(0.0, 2.5, (a_14 + 0.5))));
    o_3.Rt = (((80.0 * (1.0 - exp((-(a_14) / 6.0)))) + (70.0 * (1.0 - exp((-(a_14) / 28.0))))) + (0.3 * a_14));
    float _e71 = o_3.hc;
    float _e73 = o_3.rt;
    o_3.st = min((_e71 - (0.15 * _e73)), (max((a_14 - 1.0), 0.0) * 55.0));
    float _e100 = o_3.Rt;
    o_3.sr = vec3((34.0 + (30.0 * clamp((a_14 / 6.0), 0.0, 1.0))), (20.0 + (8.0 * clamp((a_14 / 20.0), 0.0, 1.0))), (26.0 + (0.3 * _e100)));
    float _e108 = o_3.hc;
    float _e115 = o_3.sr.y;
    o_3.ring = vec3(((0.42 * _e108) + 10.0), (((_e115 * 2.0) + 30.0) + (0.6 * a_14)), (smoothstep(4.0, 9.0, a_14) * (1.0 - smoothstep(16.0, 30.0, a_14))));
    o_3.surge = vec3((30.0 + (160.0 * (1.0 - exp((-(a_14) / 12.0))))), (24.0 + (0.1 * a_14)), (8.0 + (9.0 * clamp((a_14 / 12.0), 0.0, 1.0))));
    float _e157 = o_3.hc;
    float _e159 = o_3.rt;
    float top_1 = (_e157 + (1.4 * _e159));
    float _e164 = o_3.Rt;
    float _e166 = o_3.rt;
    float _e172 = o_3.surge.x;
    float _e175 = o_3.surge.y;
    float w_7 = (max((_e164 + (_e166 * 1.6)), (_e172 + _e175)) + 90.0);
    vec3 _e180 = pl_wind();
    vec3 lean = (_e180 * a_14);
    float _e189 = o_3.rt;
    float _e190 = pl_foot_low(a_14, _e189);
    o_3.lo = (C_5 + vec3((-(w_7) + min(lean.x, 0.0)), (-20.0 - _e190), (-(w_7) + min(lean.z, 0.0))));
    o_3.hi = (C_5 + vec3((w_7 + max(lean.x, 0.0)), (top_1 + 90.0), (w_7 + max(lean.z, 0.0))));
    PlCol _e213 = o_3;
    return _e213;
}

vec3 pl_lean(inout PlCol col, float hy_1) {
    vec3 _e2 = pl_wind();
    float _e4 = col.a;
    float _e6 = col.hc;
    return (_e2 * (_e4 * pow(clamp((hy_1 / max(_e6, 1.0)), 0.0, 1.0), 1.5)));
}

vec2 pl_col_base2_(inout PlCol col_1, vec3 p_22) {
    float d_4 = 0.0;
    float dome = 0.0;
    float dr = 1000000.0;
    vec3 C_7 = col_1.C;
    float hy0_ = (p_22.y - C_7.y);
    vec3 _e8 = pl_lean(col_1, hy0_);
    vec3 q_13 = ((p_22 - C_7) - _e8);
    float hy_2 = q_13.y;
    float rho_1 = length(q_13.xz);
    float Rt = col_1.Rt;
    float rt_3 = col_1.rt;
    float hc_2 = col_1.hc;
    float _e20 = col_1.a;
    float fold = smoothstep(3.0, 14.0, _e20);
    float lo_k = mix(1.6, mix(1.9, 1.12, smoothstep((-0.4 * rt_3), (0.6 * rt_3), (rho_1 - Rt))), fold);
    vec2 tq_2 = vec2((rho_1 - Rt), ((hy_2 - hc_2) * ((hy_2 < hc_2) ? lo_k : 1.6)));
    d_4 = (length(tq_2) - rt_3);
    vec3 er = vec3((Rt + (0.8 * rt_3)), (1.0 * rt_3), (Rt + (0.8 * rt_3)));
    vec3 eq = vec3(q_13.x, ((hy_2 - hc_2) - (0.3 * rt_3)), q_13.z);
    float ek0_ = length((eq / er));
    dome = ((ek0_ * (ek0_ - 1.0)) / max(length((eq / (er * er))), 1e-6));
    float _e73 = dome;
    dome = max(_e73, ((hc_2 - (mix(0.9, 0.12, fold) * rt_3)) - hy_2));
    float _e81 = d_4;
    float _e82 = dome;
    float _e85 = smin(_e81, _e82, (0.35 * rt_3));
    d_4 = _e85;
    float _e86 = d_4;
    float _e88 = col_1.a;
    float _e89 = pl_foot(_e88, rt_3, rho_1, hy_2);
    float _e94 = smin(_e86, _e89, ((0.3 * rt_3) + 4.0));
    d_4 = _e94;
    float _e96 = col_1.st;
    if ((_e96 > 0.0)) {
        float _e100 = col_1.st;
        float u_16 = clamp((hy_2 / max(_e100, 1.0)), 0.0, 1.0);
        vec3 sr = col_1.sr;
        float rs_3 = (mix(mix(sr.x, sr.y, smoothstep(0.0, 0.3, u_16)), sr.z, smoothstep(0.65, 1.0, u_16)) * (0.92 + (0.16 * sin(((hy_2 * 0.045) + 1.3)))));
        float _e130 = col_1.st;
        float ds = max((rho_1 - rs_3), max((hy_2 - _e130), (-(hy_2) - 20.0)));
        float _e137 = d_4;
        float _e139 = smin(_e137, ds, 26.0);
        d_4 = _e139;
    }
    vec3 sg = col_1.surge;
    float _e143 = col_1.a;
    if ((_e143 > 0.2)) {
        vec2 e_5 = vec2(((rho_1 - sg.x) / sg.y), ((hy_2 - (0.3 * sg.z)) / sg.z));
        vec2 inner = vec2((max((sg.x - rho_1), 0.0) / (sg.x * 0.9)), 0.0);
        float k0_ = length(e_5);
        float ds_1 = ((k0_ - 1.0) * min(sg.y, sg.z));
        float _e175 = col_1.a;
        float _e182 = col_1.a;
        float settle = ((22.0 * smoothstep(18.0, 70.0, _e175)) + (40.0 * (1.0 - smoothstep(0.2, 2.5, _e182))));
        float _e191 = d_4;
        float _e201 = smin(_e191, ((ds_1 + (14.0 * smoothstep(0.0, 0.6, inner.x))) + settle), 22.0);
        d_4 = _e201;
        float sheet = max((rho_1 - sg.x), (abs((hy_2 - (0.2 * sg.z))) - (0.32 * sg.z)));
        float _e214 = d_4;
        float _e219 = smin(_e214, ((sheet + 11.0) + settle), 18.0);
        d_4 = _e219;
    }
    vec3 rg = col_1.ring;
    if ((rg.z > 0.01)) {
        vec2 e_6 = vec2(((rho_1 - rg.y) / 34.0), ((hy_2 - rg.x) / 13.0));
        dr = ((length(e_6) - 1.0) * 13.0);
    }
    float _e241 = d_4;
    float _e242 = dr;
    return vec2(_e241, _e242);
}

float pl_col_base(inout PlCol col_2, vec3 p_23) {
    vec2 _e2 = pl_col_base2_(col_2, p_23);
    return min(_e2.x, _e2.y);
}

float pl_dome(vec3 p_24) {
    float hmax = 0.0;
    uint c_11 = 0u;
    vec3 b_14 = floor((p_24 - vec3(0.5)));
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            uint _e83 = c_11;
            c_11 = (_e83 + 1u);
        }
        loop_init_3 = false;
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
            vec3 cell = (b_14 + o_7);
            uvec3 q_14 = uvec3(ivec3(cell));
            uint _e35 = pcg((q_14.z + 81u));
            uint _e37 = pcg((q_14.y ^ _e35));
            uint _e39 = pcg((q_14.x ^ _e37));
            vec3 jit = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_7 = ((cell + jit) - p_24);
            float _e71 = hmax;
            hmax = max(_e71, (sz * sqrt(clamp((1.0 - ((dot(e_7, e_7) * 1.7) / (sz * sz))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec3 pl_rot(int k_5, vec3 p_25) {
    if ((k_5 == 0)) {
        return (mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222)) * p_25);
    }
    if ((k_5 == 1)) {
        return (mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971)) * p_25);
    }
    return (mat3x3(vec3(-0.9891, -0.1223, 0.0816), vec3(0.0968, -0.9594, -0.2651), vec3(0.1107, -0.2543, 0.9608)) * p_25);
}

vec4 pl_col_sdf(inout PlCol col_3, vec3 p_26, float d0_, bool fine) {
    vec3 q_4 = vec3(0.0);
    float b1_ = 0.0;
    float wsum = 0.0;
    int k_6 = 0;
    float d_5 = 0.0;
    float fray = 0.5;
    bool local_20 = false;
    bool local_21 = false;
    float a_22 = col_3.a;
    vec3 C_8 = col_3.C;
    vec3 _e12 = pl_lean(col_3, (p_26.y - C_8.y));
    q_4 = ((p_26 - C_8) - _e12);
    vec3 _e15 = q_4;
    float rho_2 = max(length(_e15.xz), 0.001);
    vec3 _e20 = q_4;
    vec2 dir_3 = (_e20.xz / vec2(rho_2));
    float _e25 = col_3.Rt;
    float _e28 = q_4.y;
    float _e30 = col_3.hc;
    vec2 uv_4 = vec2((rho_2 - _e25), (_e28 - _e30));
    float _e35 = col_3.rt;
    float wq = (dot(uv_4, uv_4) / pow((1.6 * _e35), 2.0));
    float _e45 = col_3.Rt;
    float wr = (exp((-(wq) * wq)) * smoothstep(0.0, ((0.8 * _e45) + 10.0), rho_2));
    float om = (((0.25 * (1.0 - exp((-(a_22) / 2.0)))) * exp((-(a_22) / 12.0))) + 0.04);
    float ph = fract((a_22 / PL_CHURN));
    float wA = (1.0 - abs(((2.0 * ph) - 1.0)));
    float _e80 = q_4.y;
    float _e92 = col_3.hc;
    float _e94 = col_3.rt;
    float _e99 = col_3.hc;
    float _e101 = col_3.rt;
    float _e106 = q_4.y;
    q_4.y = (_e80 - (((3.5 * min(a_22, 18.0)) * (1.0 - exp((-(wq) * wq)))) * (1.0 - smoothstep((_e92 - (1.7 * _e94)), (_e99 - (0.5 * _e101)), _e106))));
    vec3 _e114 = q_4;
    vec3 _e120 = pl_rot(1, (_e114 * (1.0 / (55.0 * 2.2))));
    float _e121 = gnoise3_(_e120);
    vec3 _e123 = q_4;
    vec3 _e135 = pl_rot(2, ((_e123 * (1.0 / (23.0 * 2.2))) + vec3(9.2, (-0.05 * a_22), 4.4)));
    float _e136 = gnoise3_(_e135);
    int kd = ((wA < 0.5) ? 1 : 0);
    k_6 = (fine ? 0 : kd);
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e252 = k_6;
            k_6 = (_e252 + 1);
        }
        loop_init_4 = false;
        int _e149 = k_6;
        if ((_e149 < (fine ? 2 : (kd + 1)))) {
        } else {
            break;
        }
        {
            int _e155 = k_6;
            float tk = (fract((ph + (0.5 * float(_e155)))) * PL_CHURN);
            float ang_4 = ((om * tk) * wr);
            float cs_2 = cos(ang_4);
            float sn_1 = sin(ang_4);
            vec2 uv2_1 = vec2(((uv_4.x * cs_2) - (uv_4.y * sn_1)), ((uv_4.x * sn_1) + (uv_4.y * cs_2)));
            float _e181 = col_3.Rt;
            float _e185 = q_4.y;
            float _e193 = col_3.Rt;
            vec3 qk = vec3((dir_3.x * (uv2_1.x + _e181)), ((_e185 + uv2_1.y) - uv_4.y), (dir_3.y * (uv2_1.x + _e193)));
            int _e199 = k_6;
            float cyc = floor(((a_22 / PL_CHURN) + (0.5 * float(_e199))));
            float _e205 = wsum;
            int _e208 = k_6;
            wsum = (_e205 + ((_e208 == 0) ? wA : (1.0 - wA)));
            float _e213 = b1_;
            int _e216 = k_6;
            int _e234 = k_6;
            vec3 _e248 = pl_rot(0, (((qk * (1.0 / (36.0 * 2.2))) + vec3((3.1 + (7.3 * cyc)), 0.0, ((7.7 - (4.1 * cyc)) + (2.9 * float(_e234))))) + (0.3 * vec3((_e136 - 0.5)))));
            float _e249 = pl_dome(_e248);
            b1_ = (_e213 + (((_e216 == 0) ? wA : (1.0 - wA)) * _e249));
        }
    }
    float _e255 = b1_;
    float _e256 = wsum;
    float _e260 = b1_;
    b1_ = (fine ? (0.62 + ((_e260 - 0.62) / sqrt(((wA * wA) + ((1.0 - wA) * (1.0 - wA)))))) : (_e255 / max(_e256, 0.001)));
    float hy_3 = (p_26.y - C_8.y);
    float lump = (1.6 * (0.6 + (0.4 * smoothstep(20.0, 160.0, hy_3))));
    float soft = smoothstep(PL_SOFT0_, PL_SOFT1_, a_22);
    float crisp = (1.0 - (0.8 * soft));
    vec3 _e295 = q_4;
    vec3 _e307 = pl_rot(1, ((_e295 * (1.0 / (14.0 * 2.2))) + vec3(0.0, (-0.15 * a_22), 1.3)));
    float _e308 = pl_dome(_e307);
    float up_2 = smoothstep(40.0, 200.0, hy_3);
    float _e313 = col_3.Rt;
    float _e317 = col_3.Rt;
    float _e319 = col_3.rt;
    float _e327 = col_3.hc;
    float _e329 = col_3.hc;
    float _e331 = col_3.rt;
    float crown = ((1.0 - smoothstep((0.3 * _e313), (_e317 + (0.3 * _e319)), rho_2)) * smoothstep(_e327, (_e329 + (0.5 * _e331)), hy_3));
    float _e337 = b1_;
    d_5 = (d0_ - ((((((((26.0 * (_e337 - 0.45)) * crisp) * (0.4 + (0.6 * up_2))) * (1.0 - (0.2 * crown))) + ((9.0 * (_e308 - 0.45)) * (1.0 - (0.7 * soft)))) + (((18.0 + (8.0 * soft)) * (_e121 - 0.5)) * (1.0 - (0.35 * crown)))) + (8.0 * (_e136 - 0.5))) * lump));
    float ew = smoothstep(0.6, 0.82, _e136);
    float edge_1 = (mix(1.5, 6.0, ew) + (10.0 * (1.0 - smoothstep(0.0, 60.0, hy_3))));
    if (fine) {
        float _e402 = d_5;
        local_20 = (_e402 < 20.0);
    } else {
        local_20 = false;
    }
    bool _e406 = local_20;
    if (_e406) {
        local_21 = (soft < 0.99);
    } else {
        local_21 = false;
    }
    bool _e412 = local_21;
    if (_e412) {
        vec3 _e414 = q_4;
        vec3 _e426 = pl_rot(2, ((_e414 * (1.0 / (5.5 * 2.2))) + vec3(1.7, (-0.25 * a_22), -2.1)));
        float _e427 = pl_dome(_e426);
        float _e428 = d_5;
        d_5 = (_e428 - (((4.0 * (_e427 - 0.45)) * (1.0 - soft)) * lump));
        vec3 _e439 = q_4;
        vec3 _e445 = pl_rot(0, (_e439 * (1.0 / (1.8 * 2.2))));
        float _e452 = gnoise3_((_e445 + vec3(5.0, 1.0, (-0.4 * a_22))));
        fray = _e452;
        float _e453 = d_5;
        float _e454 = fray;
        d_5 = (_e453 - (((3.5 * (_e454 - 0.5)) * (1.0 - soft)) * (0.25 + (0.75 * ew))));
    }
    float _e468 = d_5;
    float bump = max((d0_ - _e468), 0.0);
    float _e482 = d_5;
    d_5 = ((d0_ - (bump / sqrt(sqrt((1.0 + pow((bump / PL_DM), 4.0)))))) + max((_e482 - d0_), 0.0));
    float _e487 = d_5;
    float _e488 = b1_;
    float _e494 = fray;
    return vec4(_e487, (_e488 * (0.45 + (0.55 * _e308))), edge_1, _e494);
}

vec2 pl_box(vec3 rd_5, vec3 lo_1, vec3 hi_1) {
    vec3 inv_1 = (vec3(1.0) / mix(rd_5, vec3(1e-6), lessThan(abs(rd_5), vec3(1e-6))));
    vec3 ta_1 = (lo_1 * inv_1);
    vec3 tb_1 = (hi_1 * inv_1);
    vec3 tmin = min(ta_1, tb_1);
    vec3 tmax = max(ta_1, tb_1);
    return vec2(max(max(tmin.x, tmin.y), max(tmin.z, 0.0)), min(min(tmax.x, tmax.y), tmax.z));
}

float pl_shadow(vec3 o_4, vec3 L_2, float a_15, vec3 C_6, float j_1) {
    PlCol cs = PlCol(0.0, vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    float tau_1 = 0.0;
    int i_15 = 0;
    PlCol _e5 = pl_column(a_15, C_6);
    cs = _e5;
    vec3 _e8 = cs.lo;
    vec3 _e11 = cs.hi;
    vec2 _e13 = pl_box(L_2, (_e8 - o_4), (_e11 - o_4));
    if ((_e13.y <= _e13.x)) {
        return 1.0;
    }
    float _e19 = cs.hc;
    vec3 _e24 = pl_wind();
    vec3 ctop = ((C_6 + vec3(0.0, _e19, 0.0)) + (_e24 * a_15));
    vec3 _e31 = pl_ray_seg(L_2, (C_6 - o_4), (ctop - o_4), 0.0, 1.0);
    float _e34 = cs.Rt;
    float _e36 = cs.rt;
    float _e40 = cs.surge.x;
    float _e43 = cs.surge.y;
    if ((_e31.x > (max((_e34 + _e36), (_e40 + _e43)) + 40.0))) {
        return 1.0;
    }
    float dt_2 = ((_e13.y - _e13.x) / float(14));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e79 = i_15;
            i_15 = (_e79 + 1);
        }
        loop_init_5 = false;
        int _e60 = i_15;
        if ((_e60 < 14)) {
        } else {
            break;
        }
        {
            int _e63 = i_15;
            vec2 _e70 = pl_col_base2_(cs, (o_4 + (L_2 * (_e13.x + ((float(_e63) + j_1) * dt_2)))));
            float d_14 = _e70.x;
            float _e72 = tau_1;
            tau_1 = (_e72 + clamp((0.35 - (d_14 / 45.0)), 0.0, 1.0));
        }
    }
    float thin_1 = (1.0 - (0.8 * smoothstep(PL_SOFT0_, PL_LEN, a_15)));
    float _e89 = tau_1;
    return exp(((((-(_e89) * dt_2) * 0.022) * thin_1) * smoothstep(0.3, 2.0, a_15)));
}

void pl_over(inout vec4 h_1, vec3 c_12, float x_7) {
    vec4 _e3 = h_1;
    float _e11 = h_1.w;
    h_1 = vec4(((_e3.xyz * (1.0 - x_7)) + (c_12 * x_7)), (_e11 * (1.0 - x_7)));
    return;
}

PlOut nuke(StageIn in_, uint stage, vec4 up, vec3 up_e) {
    vec2 uv_3 = vec2(0.0);
    float d_6 = 0.0;
    vec3 col_4 = vec3(0.0);
    vec4 hc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    bool local_22 = false;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    bool local_26 = false;
    bool local_27 = false;
    vec3 skyl = vec3(0.0);
    float nsk = 1.0;
    int s_4 = 0;
    bool local_28 = false;
    bool local_29 = false;
    float th = 0.0;
    bool local_30 = false;
    bool local_31 = false;
    vec2 dirs = vec2(0.0);
    bool local_32 = false;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    bool local_36 = false;
    bool local_37 = false;
    bool local_38 = false;
    bool local_39 = false;
    float tau_2 = 0.0;
    vec3 tc = vec3(0.0);
    vec3 glow = vec3(0.0);
    vec3 pa = vec3(0.0);
    vec3 pv = vec3(0.0);
    bool have_pv = true;
    vec3 pc_1 = vec3(0.0);
    bool have_pc = false;
    int i_16 = 0;
    bool local_40 = false;
    bool local_41 = false;
    vec3 pb = vec3(0.0);
    vec3 pn = vec3(0.0);
    vec3 na = vec3(0.0);
    vec3 oa = vec3(0.0);
    vec3 nb = vec3(0.0);
    vec3 ob = vec3(0.0);
    bool local_42 = false;
    vec3 lb = vec3(0.0);
    float n1_ = 0.0;
    float n2_1 = 0.0;
    float n3_ = 0.0;
    vec3 alb = vec3(0.0);
    vec3 c_13 = vec3(0.0);
    bool local_43 = false;
    bool local_44 = false;
    float ftau = 0.0;
    vec3 ftc = vec3(0.0);
    vec3 fglow = vec3(0.0);
    int f_1 = 0;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    bool local_48 = false;
    bool local_49 = false;
    vec3 qa = vec3(0.0);
    int j_2 = 0;
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    vec3 c_14 = vec3(0.0);
    float col_t = 0.0;
    bool local_53 = false;
    bool local_54 = false;
    PlCol cl = PlCol(0.0, vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    bool local_55 = false;
    float t_4 = 0.0;
    float tr = 1.0;
    vec3 acc_1 = vec3(0.0);
    float tmid = 0.0;
    float wmid = 0.0;
    int nl_1 = 0;
    float lc_face = 0.0;
    float lc_bulk = 1.0;
    float sky_occ = 0.0;
    float em_y = 0.5;
    float em_k = 0.0;
    int i_17 = 0;
    bool local_56 = false;
    float den = 0.0;
    float ringw = 0.0;
    vec4 sd = vec4(0.0);
    bool local_57 = false;
    bool local_58 = false;
    vec3 alb_1 = vec3(0.0);
    vec3 c_15 = vec3(0.0);
    bool local_59 = false;
    bool local_60 = false;
    bool local_61 = false;
    float vis = 1.0;
    bool local_62 = false;
    bool local_63 = false;
    bool local_64 = false;
    bool local_65 = false;
    float tt = 0.0;
    float best = 1000000000.0;
    float bt = 0.0;
    float bm = 0.0;
    int i_18 = 0;
    float cov = 0.0;
    vec3 n_3 = vec3(0.0);
    vec3 alb_2 = vec3(0.4, 0.41, 0.42);
    float spec = 1.0;
    vec3 c_16 = vec3(0.0);
    bool local_66 = false;
    bool local_67 = false;
    bool local_68 = false;
    float ylo = 0.0;
    float yhi = 0.0;
    vec4 loc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    float t0_ = 0.0;
    float t1_ = 0.0;
    bool local_69 = false;
    bool local_70 = false;
    vec2 seg[3] = vec2[3](vec2(0.0), vec2(0.0), vec2(0.0));
    int ns[3] = int[3](16, 0, 0);
    bool local_71 = false;
    float tr_1 = 1.0;
    vec3 acc_2 = vec3(0.0);
    int order[3] = int[3](0, 2, 1);
    int si = 0;
    bool local_72 = false;
    bool local_73 = false;
    int i_19 = 0;
    float near = 0.0;
    float near_hi = 0.0;
    bool local_74 = false;
    bool local_75 = false;
    float low = 0.0;
    int i_20 = 0;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    bool local_80 = false;
    bool local_81 = false;
    float cov_1 = 0.0;
    float smk = 0.0;
    float low_1 = 0.0;
    int i_21 = 0;
    PlChunk ch_1 = PlChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    bool local_82 = false;
    bool local_83 = false;
    bool local_84 = false;
    bool local_85 = false;
    bool local_86 = false;
    float keep = 1.0;
    float shine = 0.0;
    uint i_22 = 0u;
    uint j_3 = 0u;
    bool local_87 = false;
    bool local_88 = false;
    bool local_89 = false;
    float up_t = up_e.x;
    uv_3 = in_.uv;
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
    vec3 C_9 = (vec3(_e24.x, gy_1, _e24.y) - cam_1);
    float _e32 = pl_g0_();
    vec3 C_10 = (C_9 + vec3(0.0, _e32, 0.0));
    float _e41 = _group_0_binding_4_fs.mod_params[3].x;
    float _e46 = _group_0_binding_4_fs.mod_params[3].y;
    float _e51 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me_3 = (vec3(_e41, _e46, _e51) - cam_1);
    float dme_3 = length((me_3 - C_9).xz);
    vec4 _e59 = _group_0_binding_4_fs.sun;
    vec3 sun = _e59.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_3 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    if ((stage == 1u)) {
        vec4 _e103 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e103.xy);
        ivec2 q_15 = (ivec2(floor(in_.position.xy)) * 2);
        ivec2 q1_2 = min((q_15 + ivec2(1)), (full - ivec2(1)));
        vec4 _e125 = _group_0_binding_4_fs.resolution;
        float _e128 = depth_at(((vec2(q_15) + vec2(0.5)) * _e125.zw));
        vec4 _e139 = _group_0_binding_4_fs.resolution;
        float _e142 = depth_at(((vec2(float(q1_2.x), float(q_15.y)) + vec2(0.5)) * _e139.zw));
        vec4 _e153 = _group_0_binding_4_fs.resolution;
        float _e156 = depth_at(((vec2(float(q_15.x), float(q1_2.y)) + vec2(0.5)) * _e153.zw));
        vec4 _e163 = _group_0_binding_4_fs.resolution;
        float _e166 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e163.zw));
        ivec2 hq = ivec2(floor(in_.position.xy));
        d_6 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e128, _e142), max(_e156, _e166)) : min(min(_e128, _e142), min(_e156, _e166)));
        vec4 _e191 = _group_0_binding_4_fs.resolution;
        uv_3 = ((vec2(q_15) + vec2(1.0)) * _e191.zw);
    } else {
        vec2 _e194 = uv_3;
        float _e195 = depth_at(_e194);
        d_6 = _e195;
    }
    float _e196 = d_6;
    bool _e197 = is_sky(_e196);
    vec2 _e198 = uv_3;
    float _e199 = d_6;
    vec3 _e202 = world_offset(_e198, (_e197 ? 0.5 : _e199));
    float scene_len_1 = (!(_e197) ? length(_e202) : 1000000000.0);
    vec2 _e207 = uv_3;
    vec3 _e209 = world_offset(_e207, RAY_DEPTH);
    vec3 rd_6 = normalize(_e209);
    vec2 _e213 = uv_3;
    vec4 _e215 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e213), 0.0);
    vec3 _e217 = srgb_to_linear(_e215.xyz);
    col_4 = _e217;
    if ((stage != 1u)) {
        local_22 = !(_e197);
    } else {
        local_22 = false;
    }
    bool _e231 = local_22;
    if (_e231) {
        local_23 = (_e7 > PL_HIT);
    } else {
        local_23 = false;
    }
    bool _e237 = local_23;
    if (_e237) {
        local_24 = (_e7 < 17.0);
    } else {
        local_24 = false;
    }
    bool _e243 = local_24;
    if (_e243) {
        float rfr = (PL_V * (_e7 - PL_HIT));
        vec2 _e248 = anchor_xz();
        float _e250 = block_y();
        vec2 _e253 = anchor_xz();
        float rs_4 = length((_e202 - (vec3(_e248.x, (_e250 + 1.0), _e253.y) - cam_1)).xz);
        float e_8 = (rfr - rs_4);
        float gust = (exp(-(pow((e_8 / 14.0), 2.0))) + ((0.4 * exp((-(max(e_8, 0.0)) / 50.0))) * step(0.0, e_8)));
        if ((_e217.y > (_e217.x * 1.1))) {
            local_25 = (_e217.y > (_e217.z * 1.05));
        } else {
            local_25 = false;
        }
        bool green = local_25;
        if ((gust > 0.03)) {
            local_26 = green;
        } else {
            local_26 = false;
        }
        bool _e298 = local_26;
        if (_e298) {
            float _e302 = _group_0_binding_4_fs.resolution.y;
            float _e306 = _group_0_binding_4_fs.view_params.w;
            float fpx0_ = (_e302 / (2.0 * tan((_e306 * 0.5))));
            float amp_1 = (min(((0.45 * fpx0_) / max(scene_len_1, 1.0)), 7.0) * gust);
            float ph_1 = dot(floor((in_.position.xy / vec2(6.0))), vec2(0.37, 0.71));
            vec2 off_1 = (vec2(sin(((_e7 * 29.0) + (ph_1 * 5.0))), cos(((_e7 * 23.0) + (ph_1 * 3.0)))) * amp_1);
            vec2 _e347 = uv_3;
            vec4 _e350 = _group_0_binding_4_fs.resolution;
            vec4 _e355 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e347 + (off_1 * _e350.zw))), 0.0);
            vec3 _e357 = srgb_to_linear(_e355.xyz);
            if ((_e357.y > (_e357.x * 1.1))) {
                local_27 = (_e357.y > (_e357.z * 1.05));
            } else {
                local_27 = false;
            }
            bool _e371 = local_27;
            if (_e371) {
                col_4 = _e357;
            }
        }
    }
    float fade = (1.0 - smoothstep(80.0, PL_LEN, _e7));
    float a_23 = (_e7 - PL_HIT);
    int _e379 = pl_n();
    bool have = (_e379 > 1);
    vec4 _e384 = _group_0_binding_4_fs.sky_color;
    vec3 _e386 = srgb_to_linear(_e384.xyz);
    skyl = _e386;
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e416 = s_4;
            s_4 = (_e416 + 1);
        }
        loop_init_6 = false;
        int _e392 = s_4;
        if ((_e392 < 3)) {
        } else {
            break;
        }
        {
            int _e395 = s_4;
            vec2 su = vec2((0.2 + (0.3 * float(_e395))), 0.04);
            float _e403 = depth_at(su);
            bool _e404 = is_sky(_e403);
            if (_e404) {
                vec3 _e405 = skyl;
                vec4 _e409 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su), 0.0);
                vec3 _e411 = srgb_to_linear(_e409.xyz);
                skyl = (_e405 + _e411);
                float _e413 = nsk;
                nsk = (_e413 + 1.0);
            }
        }
    }
    vec3 _e419 = skyl;
    float _e420 = nsk;
    skyl = (_e419 / vec3(_e420));
    vec3 _e427 = skyl;
    vec3 amb = mix(vec3(0.03, 0.035, 0.05), ((_e427 * 0.85) + vec3(0.04)), day);
    vec3 sunc = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun.y)), warm) * sun_up) + (vec3(0.07, 0.09, 0.14) * moon));
    vec4 _e461 = _group_0_binding_4_fs.fog_color;
    vec3 _e463 = srgb_to_linear(_e461.xyz);
    vec3 _e468 = skyl;
    vec3 haze_c = mix(vec3(0.02, 0.025, 0.04), (_e468 * 1.05), day);
    vec3 Pb = (C_10 + vec3(0.0, 12.0, 0.0));
    if ((stage != 1u)) {
        local_28 = (a_23 > 0.0);
    } else {
        local_28 = false;
    }
    bool _e484 = local_28;
    if (_e484) {
        local_29 = (a_23 < 9.0);
    } else {
        local_29 = false;
    }
    bool _e490 = local_29;
    if (_e490) {
        float Rs = (PL_V * a_23);
        float bq = dot(rd_6, Pb);
        float cq = (dot(Pb, Pb) - (Rs * Rs));
        float disc = ((bq * bq) - cq);
        if ((disc > 0.0)) {
            float sq = sqrt(disc);
            th = (bq - sq);
            float _e504 = th;
            if ((_e504 < 0.0)) {
                th = (bq + sq);
            }
            float _e508 = th;
            vec3 hp = (rd_6 * _e508);
            float _e510 = th;
            if ((_e510 > 0.0)) {
                float _e515 = th;
                local_30 = (_e515 < (scene_len_1 + 4.0));
            } else {
                local_30 = false;
            }
            bool _e520 = local_30;
            if (_e520) {
                local_31 = (hp.y > (C_10.y - 4.0));
            } else {
                local_31 = false;
            }
            bool _e529 = local_31;
            if (_e529) {
                float edge_2 = exp((-(sq) / ((0.045 * Rs) + 8.0)));
                float sf = ((1.0 - smoothstep(4.0, 9.0, a_23)) * _e12);
                vec3 _e543 = project_rel(Pb);
                vec2 _e544 = uv_3;
                dirs = (_e544 - _e543.xy);
                if ((_e543.z < 0.0)) {
                    vec2 _e551 = dirs;
                    dirs = -(_e551);
                }
                vec2 _e553 = dirs;
                vec2 off_2 = ((normalize((_e553 + vec2(1e-5))) * ((0.012 * edge_2) + (0.003 * exp((-(sq) / (0.25 * Rs)))))) * sf);
                vec2 _e572 = uv_3;
                vec4 _e575 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e572 - off_2)), 0.0);
                vec3 _e577 = srgb_to_linear(_e575.xyz);
                vec3 _e578 = col_4;
                col_4 = mix(_e578, _e577, (clamp(((edge_2 * 4.0) + 0.5), 0.0, 1.0) * sf));
                vec3 _e586 = col_4;
                col_4 = (_e586 + ((((vec3(0.9, 0.93, 1.0) * ((0.22 * edge_2) + (0.03 * exp((-(sq) / (0.3 * Rs)))))) * exp((-(a_23) / 1.6))) * sf) * (0.3 + (0.7 * day))));
            }
        }
    }
    float fl = (((a_23 > 0.0) ? (((9.0 * exp((-(a_23) / 0.15))) + (1.0 * exp((-(a_23) / 1.2)))) + (0.15 * exp((-(a_23) / 10.0)))) : 0.0) * fade);
    if ((stage != 1u)) {
        local_32 = (a_23 > 0.0);
    } else {
        local_32 = false;
    }
    bool _e646 = local_32;
    if (_e646) {
        vec3 Pf = (C_10 + vec3(0.0, (PL_BURST + (80.0 * clamp((a_23 / 15.0), 0.0, 1.0))), 0.0));
        float df_1 = length(Pf);
        float cth = dot(rd_6, (Pf / vec3(df_1)));
        float th_2 = sqrt(max((2.0 * (1.0 - cth)), 0.0));
        vec3 fire_c = mix(vec3(3.0, 1.35, 0.42), vec3(3.2, 3.0, 2.8), exp((-(a_23) / 0.6)));
        vec3 _e682 = col_4;
        col_4 = (_e682 + (((fire_c * fl) * ((0.05 / (1.0 + pow((th_2 / 0.08), 2.0))) + (0.012 * exp((-(th_2) / 0.7))))) * _e12));
        if (_e197) {
            vec3 _e702 = col_4;
            col_4 = (_e702 + ((((vec3(1.0, 0.78, 0.52) * ((0.25 * exp((-(a_23) / 0.8))) + (0.025 * exp((-(a_23) / 8.0))))) * (0.35 + (0.65 * (1.0 - day)))) * _e12) * fade));
        } else {
            float dl_1 = length((_e202 - Pf));
            vec3 _e733 = col_4;
            col_4 = (_e733 + (((((_e217 * fire_c) * fl) * 0.9) / vec3((1.0 + pow((dl_1 / 320.0), 2.0)))) * _e12));
            float rg_1 = length((_e202 - C_10).xz);
            float rtg = (56.0 * (1.0 - exp((-(a_23) / 0.45))));
            float hot_1 = ((((2.0 * exp((-(a_23) / 0.8))) + (0.5 * exp((-(a_23) / 3.0)))) * (1.0 - smoothstep(((0.9 * rtg) + 6.0), ((1.7 * rtg) + 24.0), rg_1))) * (1.0 - smoothstep(10.0, 40.0, abs((_e202.y - C_10.y)))));
            vec3 _e794 = col_4;
            col_4 = (_e794 + ((((_e217 * vec3(3.0, 1.15, 0.32)) * hot_1) * _e12) * fade));
        }
    }
    if ((stage != 1u)) {
        local_33 = !(_e197);
    } else {
        local_33 = false;
    }
    bool _e810 = local_33;
    if (_e810) {
        local_34 = have;
    } else {
        local_34 = false;
    }
    bool _e814 = local_34;
    if (_e814) {
        local_35 = (a_23 > 0.3);
    } else {
        local_35 = false;
    }
    bool _e820 = local_35;
    if (_e820) {
        local_36 = (L_3.y > 0.02);
    } else {
        local_36 = false;
    }
    bool _e827 = local_36;
    if (_e827) {
        float _e834 = _group_0_binding_4_fs.mod_params[3].w;
        local_37 = (_e834 < 0.5);
    } else {
        local_37 = false;
    }
    bool _e838 = local_37;
    if (_e838) {
        float _e841 = ign(in_.position.xy);
        float _e842 = pl_shadow(_e202, L_3, a_23, C_10, _e841);
        vec3 _e843 = col_4;
        col_4 = (_e843 * (1.0 - ((((0.72 * (1.0 - _e842)) * sun_up) * _e12) * fade)));
    }
    if ((stage == 2u)) {
        vec3 _e856 = col_4;
        col_4 = ((_e856 * up.w) + up.xyz);
    }
    if ((stage != 2u)) {
        local_38 = have;
    } else {
        local_38 = false;
    }
    bool _e866 = local_38;
    if (_e866) {
        local_39 = (_e7 > PL_SEEN);
    } else {
        local_39 = false;
    }
    bool _e872 = local_39;
    if (_e872) {
        int _e873 = pl_n();
        float _e875 = pl_w(1u);
        float _e877 = pl_w(2u);
        float thead_1 = min(_e7, PL_HIT);
        int last_1 = min(int(floor(((thead_1 - _e875) / _e877))), (_e873 - 1));
        vec3 sd_1 = vec3((float((seed_19 % 97u)) * 3.1), (float((seed_19 % 89u)) * 1.7), 0.0);
        vec3 _e908 = pl_trail_pt(0, last_1, thead_1, _e7, seed_19);
        pa = (_e908 + C_9);
        vec3 _e911 = pa;
        pv = _e911;
        vec3 _e915 = pa;
        pc_1 = _e915;
        bool loop_init_7 = true;
        while(true) {
            if (!loop_init_7) {
                int _e1771 = i_16;
                i_16 = (_e1771 + 1);
            }
            loop_init_7 = false;
            int _e921 = i_16;
            if ((_e921 <= last_1)) {
            } else {
                break;
            }
            {
                int _e923 = i_16;
                if (((_e923 % 8) == 0)) {
                    int _e930 = i_16;
                    local_40 = ((_e930 + 8) <= last_1);
                } else {
                    local_40 = false;
                }
                bool _e935 = local_40;
                if (_e935) {
                    int _e936 = i_16;
                    vec3 _e939 = pl_trail_pt((_e936 + 8), last_1, thead_1, _e7, seed_19);
                    vec3 pg = (_e939 + C_9);
                    vec3 _e941 = pa;
                    vec3 cg = (0.5 * (_e941 + pg));
                    int _e945 = i_16;
                    float ag = max((_e7 - (_e875 + (_e877 * float(_e945)))), 0.0);
                    float tg = max(dot(cg, rd_6), 0.0);
                    vec3 _e955 = pa;
                    float rg_2 = (((0.65 * length((pg - _e955))) + (3.4 * ((6.0 + (4.8 * sqrt(ag))) + (tg * px_a)))) + 4.0);
                    if (!((length((cg - (rd_6 * tg))) > rg_2))) {
                        local_41 = ((tg - rg_2) > scene_len_1);
                    } else {
                        local_41 = true;
                    }
                    bool _e982 = local_41;
                    if (_e982) {
                        pa = pg;
                        have_pv = false;
                        have_pc = false;
                        int _e985 = i_16;
                        i_16 = (_e985 + 7);
                        continue;
                    }
                }
                bool _e988 = have_pv;
                if (!(_e988)) {
                    int _e990 = i_16;
                    vec3 _e993 = pl_trail_pt((_e990 - 1), last_1, thead_1, _e7, seed_19);
                    pv = (_e993 + C_9);
                }
                vec3 _e995 = pc_1;
                pb = _e995;
                bool _e997 = have_pc;
                if (!(_e997)) {
                    int _e999 = i_16;
                    vec3 _e1002 = pl_trail_pt((_e999 + 1), last_1, thead_1, _e7, seed_19);
                    pb = (_e1002 + C_9);
                }
                vec3 _e1004 = pb;
                vec3 _e1005 = pb;
                vec3 _e1006 = pa;
                pn = (_e1004 + (_e1005 - _e1006));
                int _e1010 = i_16;
                if ((_e1010 < last_1)) {
                    int _e1012 = i_16;
                    vec3 _e1015 = pl_trail_pt((_e1012 + 2), last_1, thead_1, _e7, seed_19);
                    pn = (_e1015 + C_9);
                }
                vec3 _e1017 = pn;
                pc_1 = _e1017;
                have_pc = true;
                vec3 pa_1 = pa;
                vec3 pv_1 = pv;
                vec3 _e1021 = pa;
                pv = _e1021;
                have_pv = true;
                vec3 _e1023 = pb;
                pa = _e1023;
                vec3 _e1024 = pb;
                vec3 ab_4 = (_e1024 - pa_1);
                float len_ab = max(length(ab_4), 0.0001);
                vec3 da = (ab_4 / vec3(len_ab));
                int _e1031 = i_16;
                float te_a = (_e875 + (_e877 * float(_e1031)));
                float age_a = max((_e7 - te_a), 0.0);
                na = da;
                oa = pa_1;
                int _e1040 = i_16;
                if ((_e1040 == 0)) {
                    oa = (pa_1 - (da * (2.0 + (2.0 * sqrt(age_a)))));
                } else {
                    na = normalize((da + normalize(((pa_1 - pv_1) + vec3(0.0, 1e-5, 0.0)))));
                }
                nb = da;
                vec3 _e1060 = pb;
                ob = _e1060;
                int _e1062 = i_16;
                if ((_e1062 < last_1)) {
                    vec3 _e1064 = pn;
                    vec3 _e1065 = pb;
                    nb = normalize((da + normalize(((_e1064 - _e1065) + vec3(0.0, 1e-5, 0.0)))));
                } else {
                    vec3 _e1075 = pb;
                    ob = (_e1075 + ((da * (12.0 + (8.0 * sqrt(max((_e7 - thead_1), 0.0))))) * step(PL_HIT, _e7)));
                }
                vec3 _e1089 = oa;
                vec3 _e1090 = na;
                vec2 _e1091 = pl_half(rd_6, _e1089, _e1090);
                vec3 _e1092 = ob;
                vec3 _e1093 = nb;
                vec2 _e1095 = pl_half(rd_6, _e1092, -(_e1093));
                float t1_1 = max(max(_e1091.x, _e1095.x), 0.0);
                float t2_ = min(min(_e1091.y, _e1095.y), scene_len_1);
                if ((t2_ <= t1_1)) {
                    continue;
                }
                vec3 _e1106 = pb;
                vec3 _e1109 = pl_ray_seg(rd_6, pa_1, _e1106, -10000.0, 10000.0);
                float tn_1 = clamp(_e1109.y, t1_1, t2_);
                float sz_1 = clamp((dot(((rd_6 * tn_1) - pa_1), da) / len_ab), 0.0, 1.0);
                vec3 cp = ((pa_1 + (ab_4 * sz_1)) + ((rd_6 * _e1109.y) - (pa_1 + (ab_4 * _e1109.z))));
                float te_1 = clamp((te_a + (_e877 * sz_1)), _e875, thead_1);
                float age_1 = max((_e7 - te_1), 0.0);
                float heat = (1.0 - smoothstep(5.4, 7.0, te_1));
                float dv_1 = smoothstep(7.0, PL_HIT, te_1);
                float rad0_ = (mix((1.2 + (3.0 * dv_1)), 5.5, heat) + (mix((1.5 + (1.5 * dv_1)), 4.5, heat) * sqrt(age_1)));
                float rad = max(rad0_, ((tn_1 * px_a) * 0.9));
                float thin_2 = (rad0_ / rad);
                if ((_e1109.x < (rad * 3.4))) {
                    local_42 = (0.0 < 1.0);
                } else {
                    local_42 = false;
                }
                bool _e1174 = local_42;
                if (_e1174) {
                    float sw = ((2.2 * rad) + 3.0);
                    int _e1179 = i_16;
                    vec3 _e1180 = pl_trail_drift(_e1179, age_a, seed_19);
                    vec3 la = (pa_1 - _e1180);
                    vec3 _e1182 = pb;
                    lb = _e1182;
                    int _e1184 = i_16;
                    if ((_e1184 < last_1)) {
                        vec3 _e1186 = pb;
                        int _e1187 = i_16;
                        vec3 _e1194 = pl_trail_drift((_e1187 + 1), max((_e7 - (te_a + _e877)), 0.0), seed_19);
                        lb = (_e1186 - _e1194);
                    }
                    vec3 _e1196 = lb;
                    vec3 laid = (mix(la, _e1196, sz_1) - C_9);
                    vec3 across = (((cp - (pa_1 + (ab_4 * sz_1))) / vec3(sw)) + sd_1);
                    float lv = log2((sw / 8.0));
                    float lk = floor(lv);
                    float lf = (lv - lk);
                    float sA = (8.0 * exp2(lk));
                    vec3 qa_1 = (((laid / vec3(sA)) + across) + vec3((lk * 17.3), (lk * 5.1), 0.0));
                    vec3 qb = (((laid / vec3((2.0 * sA))) + across) + vec3(((lk + 1.0) * 17.3), ((lk + 1.0) * 5.1), 0.0));
                    float lsp = (1.0 / sqrt(((lf * lf) + ((1.0 - lf) * (1.0 - lf)))));
                    float sn_2 = max(length(cross(rd_6, da)), 0.08);
                    float qs = (1.0 / ((2.2 * rad) + 3.0));
                    float along_1 = (((tn_1 * px_a) / sn_2) * qs);
                    float thru = (((((2.0 * sqrt(max((((2.1 * rad) * rad) - (_e1109.x * _e1109.x)), 0.0))) * abs(dot(rd_6, da))) / sn_2) * qs) + 0.001);
                    float w1_ = min(clamp((2.0 * sqrt((1.0 / thru))), 0.0, 1.0), clamp((2.0 - (10.0 * along_1)), 0.0, 1.0));
                    float w2_ = min(clamp((2.0 * sqrt((0.385 / thru))), 0.0, 1.0), clamp((2.0 - ((10.0 * along_1) * 2.6)), 0.0, 1.0));
                    float w3_ = min(clamp((2.0 * sqrt((0.164 / thru))), 0.0, 1.0), clamp((2.0 - ((10.0 * along_1) * 6.1)), 0.0, 1.0));
                    n1_ = 0.5;
                    n2_1 = 0.5;
                    n3_ = 0.5;
                    if ((w1_ > 0.0)) {
                        vec3 o_8 = vec3(0.0, 0.0, (0.06 * age_1));
                        float _e1335 = gnoise3_((qa_1 + o_8));
                        float _e1337 = gnoise3_((qb + o_8));
                        n1_ = (0.5 + ((mix(_e1335, _e1337, lf) - 0.5) * lsp));
                    }
                    if ((w2_ > 0.0)) {
                        vec3 o_9 = vec3(4.0, (0.08 * age_1), 1.0);
                        float _e1354 = gnoise3_(((qa_1 * 2.6) + o_9));
                        float _e1358 = gnoise3_(((qb * 2.6) + o_9));
                        n2_1 = (0.5 + ((mix(_e1354, _e1358, lf) - 0.5) * lsp));
                    }
                    if ((w3_ > 0.0)) {
                        vec3 o_10 = vec3(1.0, 7.0, (0.15 * age_1));
                        float _e1375 = gnoise3_(((qa_1 * 6.1) + o_10));
                        float _e1379 = gnoise3_(((qb * 6.1) + o_10));
                        n3_ = (0.5 + ((mix(_e1375, _e1379, lf) - 0.5) * lsp));
                    }
                    float _e1388 = n1_;
                    float _e1396 = n2_1;
                    float _e1403 = n3_;
                    float puff = (((0.5 + ((0.62 * w1_) * (_e1388 - 0.5))) + ((0.3 * w2_) * (_e1396 - 0.5))) + ((0.08 * w3_) * (_e1403 - 0.5)));
                    float rw = (rad * (0.45 + (1.0 * puff)));
                    float rr = (_e1109.x / rw);
                    float prof = (exp(((-(rr) * rr) * 1.4)) * smoothstep(2.3, 1.5, rr));
                    float ka = ((1.183 * sn_2) / rw);
                    float _e1430 = pl_erf(((t2_ - _e1109.y) * ka));
                    float _e1434 = pl_erf(((t1_1 - _e1109.y) * ka));
                    float gin = ((0.5 * (_e1430 - _e1434)) / max(sn_2, 0.5));
                    float thr = ((mix(0.32, 0.12, 0.0) - (0.1 * heat)) + (0.38 * smoothstep(1.5, 18.0, age_1)));
                    float m_4 = (((puff - thr) * 3.2) + (0.3 * exp((-(age_1) / 0.8))));
                    float sl = ((0.448 * sqrt((((0.384 * (1.0 - (w1_ * w1_))) + (0.09 * (1.0 - (w2_ * w2_)))) + (0.0064 * (1.0 - (w3_ * w3_)))))) + 0.001);
                    float dens_1 = clamp((sl * log((1.0 + exp(clamp((m_4 / sl), -30.0, 30.0))))), 0.0, 1.0);
                    float sig = (((((mix((0.45 + (0.35 * dv_1)), 0.8, heat) * exp((-(age_1) / mix(9.0, 16.0, heat)))) * exp((-(max((_e7 - PL_HIT), 0.0)) / 2.5))) * fade) * thin_2) * (1.0 - 0.0));
                    float dtau = (((((sig * prof) * dens_1) * 1.6) * rad) * gin);
                    vec3 axis = (pa_1 + (ab_4 * sz_1));
                    vec3 nrm_1 = normalize((((cp - axis) - (rd_6 * (0.6 * rad))) + vec3(0.0, 0.0001, 0.0)));
                    float _e1541 = n1_;
                    float ln_1 = (0.5 + (w1_ * (_e1541 - 0.5)));
                    float lit = ((0.35 + (0.65 * clamp(((dot(nrm_1, L_3) * 0.5) + 0.5), 0.0, 1.0))) * (0.6 + ((0.8 * ln_1) * ln_1)));
                    alb = mix(mix(mix(vec3(0.5, 0.5, 0.52), vec3(0.72, 0.72, 0.74), dv_1), vec3(0.74, 0.71, 0.66), heat), vec3(0.17, 0.145, 0.125), 0.0);
                    vec3 _e1583 = alb;
                    vec3 _e1584 = alb;
                    alb = mix(_e1583, ((_e1584 * 1.35) + vec3(0.03)), smoothstep(4.0, 20.0, age_1));
                    vec3 _e1594 = alb;
                    c_13 = (_e1594 * (((sunc * lit) * 0.85) + (amb * (0.6 + (0.4 * ln_1)))));
                    vec3 _e1606 = c_13;
                    c_13 = (_e1606 + ((((vec3(1.9, 0.75, 0.22) * exp((-(age_1) / 0.12))) * 0.0) * step(_e7, 11.3)) * (0.4 + (0.6 * ln_1))));
                    vec3 _e1626 = c_13;
                    c_13 = (_e1626 + (((vec3(2.2, 0.9, 0.35) * exp((-(age_1) / 0.35))) * heat) * (0.5 + (0.5 * ln_1))));
                    vec3 _e1643 = c_13;
                    c_13 = mix(_e1643, haze_c, ((1.0 - exp((-(tn_1) / 3000.0))) * 0.75));
                    vec3 _e1653 = tc;
                    vec3 _e1654 = c_13;
                    tc = (_e1653 + (_e1654 * dtau));
                    float _e1657 = tau_2;
                    tau_2 = (_e1657 + dtau);
                    float gx = length(((rd_6 * tn_1) - axis));
                    float chord = (2.0 * sqrt(max(((rad * rad) - (gx * gx)), 0.0)));
                    float fl_1 = ((0.0 * exp((-(age_1) / 0.13))) * step(_e7, 11.05));
                    float fw = (rad * (0.75 - (0.35 * clamp((age_1 / 0.3), 0.0, 1.0))));
                    float fprof = (exp((-(pow((gx / max(fw, 0.5)), 2.0)) * 1.6)) * min((fw * 0.5), 1.0));
                    vec3 _e1700 = glow;
                    glow = max(_e1700, (((mix(vec3(3.2, 1.0, 0.18), vec3(4.0, 2.6, 1.0), exp((-(age_1) / 0.06))) * fl_1) * 1.6) * fprof));
                    float fh = ((max(heat, ((0.1 * dv_1) * dv_1)) * exp((-(age_1) / mix(0.45, 0.25, dv_1)))) * step(_e7, PL_HIT));
                    float gr = (rad * 0.5);
                    float gch = sqrt(max((1.0 - ((gx * gx) / (gr * gr))), 0.0));
                    vec3 gcol = mix(mix(vec3(1.3, 0.35, 0.3), vec3(2.6, 0.95, 0.3), exp((-(age_1) / 0.4))), vec3(3.4, 3.0, 2.3), exp((-(age_1) / 0.1)));
                    vec3 _e1765 = glow;
                    glow = max(_e1765, (((gcol * fh) * gch) * 1.4));
                }
            }
        }
        float _e1774 = tau_2;
        if ((_e1774 > 0.0)) {
            float _e1777 = tau_2;
            float al_1 = (1.0 - exp(-(_e1777)));
            if ((stage == 0u)) {
                vec3 _e1784 = col_4;
                vec3 _e1785 = tc;
                float _e1786 = tau_2;
                col_4 = mix(_e1784, (_e1785 / vec3(_e1786)), (al_1 * _e12));
            } else {
                vec3 _e1791 = tc;
                float _e1792 = tau_2;
                pl_over(hc_1, (_e1791 / vec3(_e1792)), (al_1 * _e12));
            }
        }
        if ((stage == 0u)) {
            vec3 _e1798 = col_4;
            vec3 _e1799 = glow;
            col_4 = (_e1798 + (_e1799 * _e12));
        } else {
            vec4 _e1802 = hc_1;
            vec3 _e1804 = glow;
            float _e1808 = hc_1.w;
            hc_1 = vec4((_e1802.xyz + (_e1804 * _e12)), _e1808);
        }
    }
    if (have) {
        local_43 = (_e7 > PL_SEEN);
    } else {
        local_43 = false;
    }
    bool _e1815 = local_43;
    if (_e1815) {
        local_44 = (_e7 < 18.0);
    } else {
        local_44 = false;
    }
    bool _e1821 = local_44;
    if (_e1821) {
        float _e1823 = pl_w(7u);
        int nf = min(int((_e1823 + 0.5)), 32);
        bool loop_init_8 = true;
        while(true) {
            if (!loop_init_8) {
                int _e2189 = f_1;
                f_1 = (_e2189 + 1);
            }
            loop_init_8 = false;
            int _e1839 = f_1;
            if ((_e1839 < nf)) {
            } else {
                break;
            }
            {
                int _e1843 = f_1;
                uint b_15 = (PL_FR + (PL_FW * uint(_e1843)));
                float _e1847 = pl_w(b_15);
                float s_12 = (_e7 - _e1847);
                float _e1851 = pl_w((b_15 + 1u));
                if (!((s_12 <= 0.0))) {
                    local_45 = (s_12 > (_e1851 + 3.6));
                } else {
                    local_45 = true;
                }
                bool _e1861 = local_45;
                if (_e1861) {
                    continue;
                }
                float _e1864 = pl_w((b_15 + 2u));
                float _e1867 = pl_w((b_15 + 3u));
                bool spark = (_e1867 > 0.5);
                float _e1872 = pl_w((b_15 + 4u));
                float kd_1 = max(_e1872, 0.05);
                float _e1877 = pl_w((b_15 + 5u));
                float _e1880 = pl_w((b_15 + 6u));
                float _e1883 = pl_w((b_15 + 7u));
                vec3 p0_2 = (vec3(_e1877, _e1880, _e1883) + C_9);
                float _e1888 = pl_w((b_15 + 8u));
                float _e1891 = pl_w((b_15 + 9u));
                float _e1894 = pl_w((b_15 + 10u));
                vec3 v0_2 = vec3(_e1888, _e1891, _e1894);
                if ((stage != 1u)) {
                    local_46 = (s_12 < _e1851);
                } else {
                    local_46 = false;
                }
                bool _e1902 = local_46;
                if (_e1902) {
                    vec3 _e1903 = pl_frag(p0_2, v0_2, kd_1, s_12);
                    vec3 _e1910 = pl_frag(p0_2, v0_2, kd_1, max((s_12 - (spark ? 0.05 : 0.03)), 0.0));
                    vec3 _e1911 = ray_seg(rd_6, _e1903, _e1910);
                    if ((_e1911.y < ((stage == 2u) ? min((scene_len_1 + 2.0), up_t) : (scene_len_1 + 2.0)))) {
                        float w_8 = max(_e1864, ((_e1911.y * px_a) * 0.8));
                        float e_9 = min((_e1864 / w_8), 1.0);
                        float u_17 = (s_12 / _e1851);
                        vec3 hot_2 = (spark ? vec3(4.0, 3.2, 1.8) : mix(vec3(4.0, 2.3, 1.0), vec3(2.6, 0.75, 0.12), u_17));
                        int _e1947 = f_1;
                        float fl_2 = (0.75 + (0.25 * sin(((_e7 * 41.0) + (float(_e1947) * 2.3)))));
                        vec3 _e1957 = fglow;
                        fglow = (_e1957 + (((((hot_2 * ((exp(-(pow((_e1911.x / w_8), 2.0))) * 3.0) + (0.25 * exp((-(_e1911.x) / (w_8 * 4.0)))))) * e_9) * e_9) * (1.0 - (u_17 * u_17))) * fl_2));
                    }
                }
                if ((stage != 2u)) {
                    local_47 = !(spark);
                } else {
                    local_47 = false;
                }
                bool _e1990 = local_47;
                if (_e1990) {
                    float s_hi = min(s_12, _e1851);
                    float s_lo = max((s_12 - 3.5), 0.0);
                    vec3 _e1996 = pl_frag(p0_2, v0_2, kd_1, s_hi);
                    vec3 _e1997 = pl_frag(p0_2, v0_2, kd_1, s_lo);
                    vec3 cq_1 = (0.5 * (_e1997 + _e1996));
                    float rq = (((0.75 * length((_e1996 - _e1997))) + ((2.0 * _e1864) * (0.6 + (1.1 * sqrt((s_12 - s_lo)))))) + 3.0);
                    float tq_3 = max(dot(cq_1, rd_6), 0.0);
                    if ((s_hi > s_lo)) {
                        local_48 = (length((cq_1 - (rd_6 * tq_3))) < rq);
                    } else {
                        local_48 = false;
                    }
                    bool _e2028 = local_48;
                    if (_e2028) {
                        local_49 = ((tq_3 - rq) < scene_len_1);
                    } else {
                        local_49 = false;
                    }
                    bool _e2034 = local_49;
                    if (_e2034) {
                        qa = _e1997;
                        j_2 = 1;
                        bool loop_init_9 = true;
                        while(true) {
                            if (!loop_init_9) {
                                int _e2186 = j_2;
                                j_2 = (_e2186 + 1);
                            }
                            loop_init_9 = false;
                            int _e2038 = j_2;
                            if ((_e2038 <= 8)) {
                            } else {
                                break;
                            }
                            {
                                int _e2042 = j_2;
                                float sj = (s_lo + (((s_hi - s_lo) * float(_e2042)) / 8.0));
                                vec3 _e2048 = pl_frag(p0_2, v0_2, kd_1, sj);
                                vec3 _e2049 = qa;
                                vec3 _e2050 = ray_seg(rd_6, _e2049, _e2048);
                                float age_2 = (s_12 - (sj - (((s_hi - s_lo) / 8.0) * (1.0 - _e2050.z))));
                                float rad_1 = (_e1864 * (0.6 + (1.1 * sqrt(age_2))));
                                if ((_e2050.x < (rad_1 * 2.0))) {
                                    local_50 = (_e2050.y < (scene_len_1 + rad_1));
                                } else {
                                    local_50 = false;
                                }
                                bool _e2076 = local_50;
                                if (_e2076) {
                                    if (!((_e2050.z < 0.9999))) {
                                        int _e2085 = j_2;
                                        local_52 = (_e2085 == 8);
                                    } else {
                                        local_52 = true;
                                    }
                                    bool _e2089 = local_52;
                                    local_51 = _e2089;
                                } else {
                                    local_51 = false;
                                }
                                bool _e2091 = local_51;
                                if (_e2091) {
                                    vec3 cp_1 = (rd_6 * _e2050.y);
                                    int _e2101 = f_1;
                                    float _e2110 = gnoise3_((((cp_1 - C_9) / vec3(((2.5 * rad_1) + 1.0))) + vec3((float(_e2101) * 7.1), 0.0, (0.1 * age_2))));
                                    float prof_1 = exp((-(pow((_e2050.x / (rad_1 * (0.5 + _e2110))), 2.0)) * 1.4));
                                    float dens_2 = clamp((((_e2110 - 0.18) - (0.25 * smoothstep(0.5, 3.5, age_2))) * 3.0), 0.0, 1.0);
                                    float dtau_1 = ((((((0.5 * exp((-(age_2) / 1.8))) * prof_1) * dens_2) * 1.6) * rad_1) * fade);
                                    c_14 = (vec3(0.45, 0.43, 0.4) * ((sunc * 0.75) + (amb * 0.8)));
                                    vec3 _e2156 = c_14;
                                    c_14 = (_e2156 + ((vec3(1.6, 0.6, 0.15) * exp((-(age_2) / 0.1))) * step(s_12, _e1851)));
                                    vec3 _e2169 = c_14;
                                    c_14 = mix(_e2169, haze_c, ((1.0 - exp((-(_e2050.y) / 3000.0))) * 0.75));
                                    vec3 _e2180 = ftc;
                                    vec3 _e2181 = c_14;
                                    ftc = (_e2180 + (_e2181 * dtau_1));
                                    float _e2184 = ftau;
                                    ftau = (_e2184 + dtau_1);
                                }
                                qa = _e2048;
                            }
                        }
                    }
                }
            }
        }
        float _e2192 = ftau;
        if ((_e2192 > 0.0)) {
            if ((stage == 0u)) {
                vec3 _e2197 = col_4;
                vec3 _e2198 = ftc;
                float _e2199 = ftau;
                float _e2202 = ftau;
                col_4 = mix(_e2197, (_e2198 / vec3(_e2199)), ((1.0 - exp(-(_e2202))) * _e12));
            } else {
                vec3 _e2209 = ftc;
                float _e2210 = ftau;
                float _e2213 = ftau;
                pl_over(hc_1, (_e2209 / vec3(_e2210)), ((1.0 - exp(-(_e2213))) * _e12));
            }
        }
        vec3 _e2219 = col_4;
        vec3 _e2220 = fglow;
        col_4 = (_e2219 + ((_e2220 * _e12) * fade));
    }
    col_t = ((stage == 2u) ? up_t : 1000000000.0);
    {
        float heat_1 = exp((-(a_23) / 0.6));
        float glow_1 = ((1.0 * (1.0 - smoothstep(4.5, 9.0, a_23))) + (0.12 * exp((-(a_23) / 10.0))));
        if ((stage != 2u)) {
            local_53 = have;
        } else {
            local_53 = false;
        }
        bool _e2252 = local_53;
        if (_e2252) {
            local_54 = (a_23 > 0.0);
        } else {
            local_54 = false;
        }
        bool _e2258 = local_54;
        if (_e2258) {
            PlCol _e2259 = pl_column(a_23, C_10);
            cl = _e2259;
            float _e2262 = cl.hc;
            vec3 _e2267 = pl_wind();
            vec3 ctop_1 = ((C_10 + vec3(0.0, _e2262, 0.0)) + (_e2267 * a_23));
            vec3 _e2277 = pl_ray_seg(rd_6, (C_10 - vec3(0.0, 20.0, 0.0)), ctop_1, 0.0, 1.0);
            float _e2279 = cl.Rt;
            float _e2281 = cl.rt;
            float _e2285 = cl.surge.x;
            float _e2288 = cl.surge.y;
            float _e2291 = cl.rt;
            float _e2295 = cl.rt;
            vec3 _e2305 = pl_wind();
            float crad = (((max((_e2279 + _e2281), max((_e2285 + _e2288), ((0.8 * _e2291) + (0.15 * _e2295)))) + PL_DM) + 30.0) + ((0.2 * length(_e2305)) * a_23));
            vec3 _e2312 = cl.lo;
            vec3 _e2314 = cl.hi;
            vec2 _e2315 = pl_box(rd_6, _e2312, _e2314);
            float t1_2 = min(_e2315.y, scene_len_1);
            if ((_e2277.x < crad)) {
                local_55 = (t1_2 > _e2315.x);
            } else {
                local_55 = false;
            }
            bool _e2325 = local_55;
            if (_e2325) {
                t_4 = _e2315.x;
                float _e2343 = ign((in_.position.xy + vec2((fract((_e7 * 7.0)) * 37.0), 0.0)));
                float ph_2 = (0.8 + ((0.5 + (1.6 * warm)) * pow(clamp(dot(rd_6, L_3), 0.0, 1.0), 5.0)));
                float soft_1 = smoothstep(PL_SOFT0_, PL_SOFT1_, a_23);
                float thin_3 = exp((-(max(((a_23 - PL_SOFT0_) - 12.0), 0.0)) / 7.0));
                vec3 sootc = mix(mix(vec3(0.2, 0.14, 0.1), vec3(0.44, 0.37, 0.31), smoothstep(9.0, 20.0, a_23)), vec3(0.56, 0.51, 0.46), smoothstep(20.0, 45.0, a_23));
                bool loop_init_10 = true;
                while(true) {
                    if (!loop_init_10) {
                        int _e3160 = i_17;
                        i_17 = (_e3160 + 1);
                    }
                    loop_init_10 = false;
                    int _e2406 = i_17;
                    if ((_e2406 < 128)) {
                    } else {
                        break;
                    }
                    {
                        float _e2409 = t_4;
                        if (!((_e2409 > t1_2))) {
                            float _e2414 = tr;
                            local_56 = (_e2414 < 0.03);
                        } else {
                            local_56 = true;
                        }
                        bool _e2418 = local_56;
                        if (_e2418) {
                            break;
                        }
                        float _e2419 = t_4;
                        vec3 p_29 = (rd_6 * _e2419);
                        vec2 _e2421 = pl_col_base2_(cl, p_29);
                        float d0_1 = _e2421.x;
                        float dr_2 = _e2421.y;
                        float db = min(d0_1, dr_2);
                        if ((db > 84.0)) {
                            float _e2427 = t_4;
                            t_4 = (_e2427 + (((db - PL_DM) - 4.0) * 0.52));
                            continue;
                        }
                        float _e2435 = t_4;
                        float st = (max(5.0, (_e2435 * 0.009)) * (0.75 + (0.5 * _e2343)));
                        den = 0.0;
                        ringw = 0.0;
                        sd = vec4(d0_1, 0.5, 4.0, 0.5);
                        if ((d0_1 < -76.0)) {
                            sd = vec4(d0_1, 0.45, 4.0, 0.5);
                            den = thin_3;
                        } else {
                            if ((d0_1 < 74.0)) {
                                vec4 _e2463 = pl_col_sdf(cl, p_29, d0_1, true);
                                sd = _e2463;
                                float _e2465 = sd.x;
                                float _e2468 = sd.z;
                                float ramp = clamp((-(_e2465) / (_e2468 + (40.0 * soft_1))), 0.0, 1.0);
                                float _e2475 = sd.w;
                                den = ((ramp * mix(clamp((0.15 + (1.7 * _e2475)), 0.0, 1.0), 1.0, (ramp * ramp))) * thin_3);
                            }
                        }
                        if ((dr_2 < 12.0)) {
                            float _e2497 = gnoise3_((((p_29 + cam_1) * 0.14285715) + vec3(0.0, 0.0, (0.15 * a_23))));
                            float _e2510 = gnoise3_((((p_29 + cam_1) * vec3(0.025, 0.071428575, 0.025)) + vec3(3.0, 0.0, (0.05 * a_23))));
                            float _e2526 = cl.ring.z;
                            float rd0_ = (((clamp(((-(dr_2) + (12.0 * (_e2497 - 0.5))) / 14.0), 0.0, 1.0) * smoothstep(0.3, 0.7, _e2510)) * _e2526) * 0.12);
                            float _e2530 = den;
                            ringw = (rd0_ / max((rd0_ + _e2530), 0.0001));
                            float _e2535 = den;
                            den = (_e2535 + rd0_);
                        }
                        float _e2547 = cl.sr.x;
                        float _e2552 = cl.sr.x;
                        float sw_1 = ((1.0 - smoothstep(25.0, 70.0, (p_29.y - C_10.y))) * smoothstep((0.8 * _e2547), (1.6 * _e2552), length((p_29 - C_10).xz)));
                        float _e2560 = den;
                        den = (_e2560 * (1.0 - (0.7 * sw_1)));
                        if ((soft_1 > 0.0)) {
                            float _e2570 = den;
                            local_57 = (_e2570 > 0.002);
                        } else {
                            local_57 = false;
                        }
                        bool _e2574 = local_57;
                        if (_e2574) {
                            vec3 _e2578 = pl_wind();
                            float _e2589 = gnoise3_(((((p_29 + cam_1) * 0.05) - (_e2578 * (a_23 * 0.09))) + vec3(0.0, (-0.05 * a_23), 0.0)));
                            float _e2590 = den;
                            den = (_e2590 * mix(1.0, clamp((0.2 + (1.6 * _e2589)), 0.0, 1.0), soft_1));
                        }
                        float _e2599 = den;
                        if ((_e2599 > 0.002)) {
                            int _e2602 = nl_1;
                            if ((_e2602 == 0)) {
                                float _e2606 = sd.y;
                                em_y = _e2606;
                                vec3 _e2611 = pl_lean(cl, (p_29.y - C_10.y));
                                vec3 qs_1 = ((p_29 - C_10) - _e2611);
                                float _e2621 = gnoise3_(((qs_1 * 0.020833334) + vec3(2.3, (-0.03 * a_23), 5.1)));
                                em_k = smoothstep(0.42, 0.68, _e2621);
                            }
                            float _e2625 = tr;
                            if (!((_e2625 > 0.25))) {
                                int _e2631 = nl_1;
                                local_58 = (_e2631 == 0);
                            } else {
                                local_58 = true;
                            }
                            bool _e2635 = local_58;
                            if (_e2635) {
                                vec3 fp = (p_29 + (L_3 * 9.0));
                                vec2 _e2639 = pl_col_base2_(cl, fp);
                                vec4 _e2642 = pl_col_sdf(cl, fp, _e2639.x, false);
                                float _e2645 = sd.x;
                                lc_face = (_e2642.x - _e2645);
                                float _e2650 = pl_col_base(cl, (p_29 + (L_3 * 20.0)));
                                float s1_1 = clamp(((10.0 - _e2650) / 34.0), 0.0, 1.0);
                                float _e2659 = pl_col_base(cl, (p_29 + (L_3 * 55.0)));
                                float s2_ = clamp(((10.0 - _e2659) / 46.0), 0.0, 1.0);
                                float _e2668 = pl_col_base(cl, (p_29 + (L_3 * 120.0)));
                                float s3_ = clamp(((8.0 - _e2668) / 60.0), 0.0, 1.0);
                                lc_bulk = exp((-((((s1_1 * 10.0) + (s2_ * 18.0)) + (s3_ * 22.0))) * 0.3));
                                float _e2691 = pl_col_base(cl, (p_29 + vec3(0.0, 80.0, 0.0)));
                                sky_occ = clamp(((12.0 - _e2691) / 70.0), 0.0, 1.0);
                            }
                            int _e2697 = nl_1;
                            nl_1 = (_e2697 + 1);
                            float _e2700 = lc_face;
                            float lam = mix(clamp((0.25 + (_e2700 / 7.0)), 0.0, 1.0), 0.65, soft_1);
                            float _e2709 = cl.hc;
                            float _e2711 = cl.rt;
                            float _e2716 = cl.Rt;
                            float _e2718 = cl.rt;
                            float _e2720 = pl_cap_shade(p_29, L_3, a_23, C_10, (_e2709 - (0.3 * _e2711)), (_e2716 + _e2718));
                            float _e2721 = lc_bulk;
                            float _e2726 = ringw;
                            float tsun = max(((mix(_e2721, 0.7, soft_1) * lam) * _e2720), ((0.45 * _e2726) * _e2720));
                            float _e2735 = cl.hc;
                            float _e2737 = cl.rt;
                            float hy_4 = clamp(((p_29.y - C_10.y) / max((_e2735 + _e2737), 1.0)), 0.0, 1.0);
                            float deep = clamp((-(d0_1) / 70.0), 0.0, 1.0);
                            float _e2748 = sd.y;
                            float _e2758 = sky_occ;
                            float ao = mix((((0.55 + (0.45 * _e2748)) * (1.0 - (0.6 * deep))) * (1.0 - (0.6 * _e2758))), 0.75, soft_1);
                            float _e2766 = em_k;
                            float _e2767 = em_y;
                            float kb = (_e2766 * clamp((1.5 - (1.6 * _e2767)), 0.0, 1.0));
                            float _e2775 = sd.w;
                            float _e2783 = sd.y;
                            float mv = (((0.9 + (0.2 * (_e2775 - 0.5))) + (0.25 * (_e2783 - 0.5))) * (1.0 - (0.35 * kb)));
                            alb_1 = (mix(vec3(0.43, 0.38, 0.32), sootc, smoothstep(0.08, 0.45, hy_4)) * mv);
                            vec3 _e2804 = alb_1;
                            float _e2809 = ringw;
                            alb_1 = mix(_e2804, vec3(0.85, 0.86, 0.88), _e2809);
                            vec3 _e2811 = alb_1;
                            alb_1 = (_e2811 * (1.0 - (0.3 * sw_1)));
                            vec3 _e2817 = skyl;
                            vec3 _e2818 = skyl;
                            vec3 skyg = (mix(mix(_e2817, vec3(dot(_e2818, vec3(0.2126, 0.7152, 0.0722))), 0.45), _e463, 0.15) * (1.0 - (0.35 * warm)));
                            float lift_1 = smoothstep(5.0, 10.0, a_23);
                            vec3 _e2837 = alb_1;
                            c_15 = (_e2837 * ((((skyg * ((mix(0.48, 0.75, lift_1) * ao) * (0.35 + (0.65 * hy_4)))) + (((mix(vec3(0.2, 0.17, 0.13), vec3(0.3, 0.26, 0.2), lift_1) * day) * (1.0 - (0.6 * warm))) * ao)) * mix(0.55, 1.0, _e2720)) + ((sunc * vec3(0.95, 0.85, 0.72)) * ((1.05 * tsun) * ph_2))));
                            float _e2882 = cl.hc;
                            float _e2884 = cl.rt;
                            float _e2889 = cl.hc;
                            float _e2891 = cl.rt;
                            float capw = smoothstep((_e2882 - (1.8 * _e2884)), (_e2889 - (0.6 * _e2891)), (p_29.y - C_10.y));
                            vec3 _e2903 = pl_lean(cl, (p_29.y - C_10.y));
                            vec3 qg = ((p_29 - C_10) - _e2903);
                            float _e2908 = cl.Rt;
                            float _e2912 = cl.hc;
                            vec2 gv = vec2((length(qg.xz) - _e2908), ((qg.y - _e2912) * 1.2));
                            float _e2920 = cl.rt;
                            float ringc = exp((-(dot(gv, gv)) / pow((0.55 * _e2920), 2.0)));
                            float _e2930 = cl.rt;
                            float core_1 = mix((1.0 - exp((min(d0_1, 0.0) / ((0.22 * _e2930) + 6.0)))), ringc, smoothstep(2.0, 9.0, a_23));
                            float _e2944 = cl.hc;
                            float _e2946 = cl.rt;
                            float _e2951 = cl.hc;
                            float _e2953 = cl.rt;
                            float under = (1.0 - smoothstep((_e2944 - (0.6 * _e2946)), (_e2951 + (0.5 * _e2953)), (p_29.y - C_10.y)));
                            float surf = ((1.5 * (1.0 - smoothstep(4.5, 8.5, a_23))) + (0.6 * exp((-(a_23) / 1.2))));
                            float _e3000 = ringw;
                            float _e3005 = sd.y;
                            float _e3011 = sd.y;
                            float _e3017 = em_y;
                            float e_10 = ((((((heat_1 * 5.0) + surf) + ((glow_1 * (0.06 + (((3.2 * core_1) * core_1) * (exp((-(a_23) / 6.0)) + 0.12)))) * (0.3 + (1.4 * under)))) * capw) * (1.0 - _e3000)) * mix((0.1 + ((2.3 * (1.0 - _e3005)) * (1.0 - _e3011))), ((0.05 + (0.75 * smoothstep(0.2, 1.0, _e3017))) * (1.0 - (0.6 * kb))), smoothstep(0.3, 1.3, a_23)));
                            vec3 tcol = mix(mix(vec3(0.9, 0.13, 0.03), vec3(2.8, 0.95, 0.16), clamp(((glow_1 * 1.3) + (0.15 * core_1)), 0.0, 1.0)), vec3(3.4, 3.0, 2.4), heat_1);
                            float lowlit = ((((1.0 - capw) * ((heat_1 * 2.0) + (0.6 * glow_1))) * exp((-(max((p_29.y - C_10.y), 0.0)) / 90.0))) * 0.4);
                            float en = (e_10 * (1.0 + (1.6 * (1.0 - day))));
                            vec3 _e3082 = c_15;
                            c_15 = (((_e3082 * (1.0 - ((0.6 * capw) * (1.0 - smoothstep(4.0, 8.0, a_23))))) * (1.0 - clamp((en * 1.2), 0.0, 1.0))) + (tcol * ((en * 0.6) + lowlit)));
                            float _e3105 = den;
                            float ext = ((_e3105 * 0.32) * st);
                            float al_2 = (1.0 - exp(-(ext)));
                            vec3 _e3113 = acc_1;
                            float _e3114 = tr;
                            vec3 _e3116 = c_15;
                            acc_1 = (_e3113 + ((_e3114 * al_2) * _e3116));
                            float _e3119 = tmid;
                            float _e3120 = tr;
                            float _e3122 = t_4;
                            tmid = (_e3119 + ((_e3120 * al_2) * _e3122));
                            float _e3125 = wmid;
                            float _e3126 = tr;
                            wmid = (_e3125 + (_e3126 * al_2));
                            float _e3129 = tr;
                            tr = (_e3129 * (1.0 - al_2));
                        }
                        float _e3133 = t_4;
                        float _e3135 = sd.x;
                        int _e3143 = i_17;
                        float _e3154 = sd.x;
                        t_4 = (_e3133 + ((min(_e3154, dr_2) > 0.0) ? max((0.55 * min(_e3135, dr_2)), (((0.12 * st) + 0.25) * min((1.0 + (0.06 * float(_e3143))), 2.5))) : st));
                    }
                }
                float _e3163 = tr;
                if ((_e3163 < 0.999)) {
                    float _e3166 = tmid;
                    float _e3167 = wmid;
                    float dist = (_e3166 / max(_e3167, 0.0001));
                    float _e3171 = tr;
                    if ((_e3171 < 0.5)) {
                        col_t = dist;
                    }
                    float ap_1 = (1.0 - exp((-(dist) / 4000.0)));
                    vec3 _e3180 = acc_1;
                    float _e3181 = tr;
                    vec3 ccol = mix((_e3180 / vec3(max((1.0 - _e3181), 0.0001))), haze_c, ((ap_1 * 0.75) * mix(0.25, 1.0, smoothstep(5.0, 9.0, a_23))));
                    if ((stage == 0u)) {
                        vec3 _e3200 = col_4;
                        float _e3201 = tr;
                        col_4 = mix(_e3200, ccol, (((1.0 - _e3201) * _e12) * fade));
                    } else {
                        float _e3207 = tr;
                        pl_over(hc_1, ccol, (((1.0 - _e3207) * _e12) * fade));
                    }
                }
            }
        }
    }
    if ((stage != 1u)) {
        local_59 = have;
    } else {
        local_59 = false;
    }
    bool _e3217 = local_59;
    if (_e3217) {
        local_60 = (_e7 > 0.7);
    } else {
        local_60 = false;
    }
    bool _e3223 = local_60;
    if (_e3223) {
        local_61 = (_e7 < 11.03);
    } else {
        local_61 = false;
    }
    bool _e3229 = local_61;
    if (_e3229) {
        float tb_2 = min(_e7, PL_HIT);
        vec3 _e3232 = pl_head(tb_2);
        vec3 cen = (_e3232 + C_9);
        float dh = length(cen);
        vec3 hn = (cen / vec3(dh));
        float cth_1 = dot(rd_6, hn);
        float th_3 = sqrt(max((2.0 * (1.0 - cth_1)), 0.0));
        vec3 _e3245 = project_rel(cen);
        if ((_e3245.z > 0.0)) {
            local_62 = all(greaterThan(_e3245.xy, vec2(0.0)));
        } else {
            local_62 = false;
        }
        bool _e3259 = local_62;
        if (_e3259) {
            local_63 = all(lessThan(_e3245.xy, vec2(1.0)));
        } else {
            local_63 = false;
        }
        bool _e3268 = local_63;
        if (_e3268) {
            float _e3270 = depth_at(_e3245.xy);
            bool _e3271 = is_sky(_e3270);
            if (!(_e3271)) {
                vec3 _e3276 = world_offset(_e3245.xy, _e3270);
                local_64 = (length(_e3276) < (dh - 3.0));
            } else {
                local_64 = false;
            }
            bool _e3282 = local_64;
            if (_e3282) {
                vis = 0.0;
            }
        } else {
            if ((cth_1 < 0.0)) {
                vis = 0.0;
            }
        }
        float _e3290 = vis;
        float show = ((smoothstep(0.7, 1.15, _e7) * _e3290) * _e12);
        vec3 _e3295 = pl_head((tb_2 - 0.06));
        vec3 vd = normalize(((_e3232 - _e3295) + vec3(0.0, -0.0001, 0.0)));
        float heat_2 = (1.0 - smoothstep(5.4, 7.0, _e7));
        float dive = smoothstep(PL_DIVE, PL_HIT, _e7);
        float vc_1 = smoothstep(8.8, 10.7, _e7);
        vec2 sw_2 = (vec2(sin((_e7 * 1.7)), cos((_e7 * 1.3))) * mix(0.04, 0.012, dive));
        vec3 e1_1 = normalize(cross(vd, ((abs(vd.y) > 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))));
        vec3 e2_1 = cross(vd, e1_1);
        vec3 ay = normalize(((vd + (e1_1 * sw_2.x)) + (e2_1 * sw_2.y)));
        vec3 ax_2 = normalize(cross(ay, e2_1));
        vec3 az = cross(ax_2, ay);
        float sd8_ = max((_e7 - PL_COOL), 0.0);
        float spin_1 = ((_e7 * 2.3) + ((0.32 * sd8_) * sd8_));
        float bq_1 = dot(rd_6, cen);
        float disc_1 = (((bq_1 * bq_1) - dot(cen, cen)) + (13.0 * 13.0));
        if ((disc_1 > 0.0)) {
            local_65 = (show > 0.0);
        } else {
            local_65 = false;
        }
        bool _e3375 = local_65;
        if (_e3375) {
            float sq_1 = sqrt(disc_1);
            tt = max((bq_1 - sq_1), 0.0);
            float t1_3 = min((bq_1 + sq_1), scene_len_1);
            float _e3385 = tt;
            bt = _e3385;
            bool loop_init_11 = true;
            while(true) {
                if (!loop_init_11) {
                    int _e3422 = i_18;
                    i_18 = (_e3422 + 1);
                }
                loop_init_11 = false;
                int _e3391 = i_18;
                if ((_e3391 < 56)) {
                } else {
                    break;
                }
                {
                    float _e3394 = tt;
                    if ((_e3394 > t1_3)) {
                        break;
                    }
                    float _e3396 = tt;
                    float pw = (_e3396 * px_a);
                    float _e3398 = tt;
                    vec3 w_9 = ((rd_6 * _e3398) - cen);
                    vec2 _e3405 = nk_bomb(vec3(dot(w_9, ax_2), dot(w_9, ay), dot(w_9, az)), spin_1, vc_1);
                    float rr_1 = (_e3405.x / pw);
                    float _e3408 = best;
                    if ((rr_1 < _e3408)) {
                        best = rr_1;
                        float _e3410 = tt;
                        bt = _e3410;
                        bm = _e3405.y;
                    }
                    if ((_e3405.x < (0.02 * pw))) {
                        break;
                    }
                    float _e3416 = tt;
                    tt = (_e3416 + max(_e3405.x, (0.35 * pw)));
                }
            }
            float _e3425 = best;
            cov = (clamp((0.6 - _e3425), 0.0, 1.0) / 0.6);
            float _e3432 = bt;
            float pw_1 = (_e3432 * px_a);
            float _e3434 = cov;
            if ((_e3434 > 0.0)) {
                float _e3437 = bt;
                vec3 w_10 = ((rd_6 * _e3437) - cen);
                vec3 q_16 = vec3(dot(w_10, ax_2), dot(w_10, ay), dot(w_10, az));
                float ep = max(0.05, (0.4 * pw_1));
                vec2 ex = vec2(1.0, -1.0);
                vec2 _e3455 = nk_bomb((q_16 + (ex.xyy * ep)), spin_1, vc_1);
                vec2 _e3462 = nk_bomb((q_16 + (ex.yyx * ep)), spin_1, vc_1);
                vec2 _e3470 = nk_bomb((q_16 + (ex.yxy * ep)), spin_1, vc_1);
                vec2 _e3478 = nk_bomb((q_16 + (ex.xxx * ep)), spin_1, vc_1);
                vec3 nl_2 = normalize(((((ex.xyy * _e3455.x) + (ex.yyx * _e3462.x)) + (ex.yxy * _e3470.x)) + (ex.xxx * _e3478.x)));
                n_3 = normalize((((ax_2 * nl_2.x) + (ay * nl_2.y)) + (az * nl_2.z)));
                float _e3500 = bm;
                if ((_e3500 < 0.5)) {
                    float yb = (q_16.y / NK_BS);
                    vec3 _e3506 = alb_2;
                    alb_2 = ((abs((yb - 0.9)) < 0.3) ? vec3(0.07) : _e3506);
                    vec3 _e3515 = alb_2;
                    alb_2 = (_e3515 * (0.9 + (0.1 * step(0.06, abs((fract((yb / 2.2)) - 0.5))))));
                } else {
                    float _e3529 = bm;
                    if ((_e3529 < 1.5)) {
                        alb_2 = vec3(0.12, 0.12, 0.13);
                    } else {
                        float _e3536 = bm;
                        if ((_e3536 < 2.5)) {
                            alb_2 = vec3(0.09, 0.085, 0.08);
                        } else {
                            float fade_v = (1.0 - clamp(((3.1200001 - q_16.y) / ((9.0 * vc_1) + 0.01)), 0.0, 1.0));
                            alb_2 = vec3(0.95, 0.96, 1.0);
                            spec = 0.0;
                            float _e3559 = cov;
                            cov = ((((_e3559 * vc_1) * 0.35) * fade_v) * (0.75 + (0.25 * sin(((_e7 * 53.0) + (q_16.y * 3.0))))));
                            vec3 _e3576 = n_3;
                            if ((dot(_e3576, rd_6) > 0.0)) {
                                vec3 _e3580 = n_3;
                                n_3 = -(_e3580);
                            }
                        }
                    }
                }
                vec3 _e3582 = n_3;
                float ndl = dot(_e3582, L_3);
                float _e3591 = bm;
                float dif = ((_e3591 > 2.5) ? (0.5 + (0.5 * abs(ndl))) : max(ndl, 0.0));
                vec3 _e3595 = alb_2;
                float _e3600 = n_3.y;
                c_16 = (_e3595 * (((sunc * dif) * 0.95) + (amb * (0.55 + (0.45 * _e3600)))));
                vec3 _e3609 = c_16;
                float _e3610 = spec;
                vec3 _e3612 = n_3;
                vec3 _e3621 = n_3;
                c_16 = (_e3609 + ((sunc * _e3610) * ((pow(max(dot(reflect(rd_6, _e3612), L_3), 0.0), 90.0) * 5.0) + (pow(max(dot(reflect(rd_6, _e3621), L_3), 0.0), 8.0) * 0.15))));
                float warmb = max(smoothstep(8.2, 5.6, _e7), ((0.8 * dive) * dive));
                float _e3650 = bm;
                if ((_e3650 > 1.5)) {
                    float _e3655 = bm;
                    local_66 = (_e3655 < 2.5);
                } else {
                    local_66 = false;
                }
                bool _e3659 = local_66;
                float _e3662 = bm;
                float wn = ((_e3659 ? 1.0 : (0.35 * clamp((((q_16.y / NK_BS) + 3.0) / 6.0), 0.0, 1.0))) * ((_e3662 > 2.5) ? 0.0 : 1.0));
                vec3 _e3669 = c_16;
                c_16 = (_e3669 + (((mix(vec3(1.6, 0.28, 0.06), vec3(3.0, 1.6, 0.6), max(heat_2, ((0.6 * dive) * dive))) * warmb) * warmb) * wn));
                vec3 _e3687 = c_16;
                float _e3688 = bt;
                c_16 = mix(_e3687, haze_c, ((1.0 - exp((-(_e3688) / 3000.0))) * 0.75));
                vec3 _e3698 = col_4;
                vec3 _e3699 = c_16;
                float _e3700 = cov;
                col_4 = mix(_e3698, _e3699, (_e3700 * show));
            }
        }
        float thc = max((4.0 / dh), (px_a * 0.9));
        float far_1 = (smoothstep(1.2, 0.35, (((16.0 / dh) / px_a) / 6.0)) * (1.0 - heat_2));
        vec3 _e3719 = col_4;
        col_4 = mix(_e3719, (vec3(0.05, 0.05, 0.055) + (sunc * 0.05)), (((exp(-(pow((th_3 / thc), 2.0))) * far_1) * 0.85) * show));
        if ((heat_2 > 0.001)) {
            float fl_3 = (0.86 + ((0.14 * sin((_e7 * 41.0))) * sin(((_e7 * 27.0) + 1.0))));
            float tc0_ = max((3.0 / dh), (px_a * 0.9));
            float core_2 = (exp(-(pow((th_3 / tc0_), 2.0))) * 16.0);
            float bloom = ((1.1 / (1.0 + pow((th_3 / ((tc0_ * 4.0) + 0.004)), 2.0))) + (0.22 * exp((-(th_3) / 0.05))));
            float lw = (16.0 + (100.0 * heat_2));
            vec3 _e3788 = ray_seg(rd_6, cen, (cen - (vd * lw)));
            float ww_1 = mix(1.6, 6.0, sqrt(_e3788.z));
            float wpx = max(ww_1, ((_e3788.y * px_a) * 0.8));
            float sheath = (((exp(-(pow((_e3788.x / wpx), 2.0))) * pow((1.0 - _e3788.z), 1.6)) * (ww_1 / wpx)) * 5.0);
            vec3 sv_1 = (rd_6 - (hn * cth_1));
            vec3 upv = normalize((cross(cross(hn, vec3(0.0, 1.0, 0.0)), hn) + vec3(0.0, 1e-5, 0.0)));
            float streak = ((exp((-(abs(dot(sv_1, upv))) / (px_a * 1.2))) * exp((-(th_3) / 0.035))) * 0.3);
            vec3 hot_3 = ((vec3(1.0, 0.95, 0.88) * ((core_2 + bloom) + streak)) + (mix(vec3(1.0, 0.9, 0.75), vec3(1.0, 0.42, 0.16), sqrt(_e3788.z)) * sheath));
            vec3 _e3863 = col_4;
            col_4 = (_e3863 + (((hot_3 * heat_2) * fl_3) * show));
        }
        if ((dive > 0.001)) {
            vec3 _e3879 = ray_seg(rd_6, (cen + (vd * 9.0)), (cen - (vd * (4.0 + (22.0 * dive)))));
            float ww_2 = mix(0.8, 2.2, _e3879.z);
            float wpx_1 = max(ww_2, ((_e3879.y * px_a) * 0.8));
            float wake = ((exp(-(pow((_e3879.x / wpx_1), 2.0))) * pow((1.0 - _e3879.z), 2.0)) * (ww_2 / wpx_1));
            float tc1_ = max((2.0 / dh), (px_a * 0.9));
            float nose = ((exp(-(pow((th_3 / tc1_), 2.0))) * 1.2) + (0.15 / (1.0 + pow((th_3 / ((tc1_ * 4.0) + 0.002)), 2.0))));
            vec3 _e3927 = col_4;
            col_4 = (_e3927 + ((((vec3(2.4, 0.95, 0.3) * (nose + (wake * 0.8))) * dive) * dive) * show));
        }
        float gph = (pow((0.5 + (0.5 * sin(((spin_1 * 2.0) + 0.7)))), 30.0) + (0.5 * pow((0.5 + (0.5 * sin(((spin_1 * 2.0) + 2.6)))), 40.0)));
        float gtc = max((2.0 / dh), (px_a * 1.0));
        float glint = ((((exp(-(pow((th_3 / (gtc * 0.6)), 2.0))) * 2.5) + (0.1 / (1.0 + pow((th_3 / (gtc * 3.0)), 2.0)))) * gph) * sun_up);
        float blink = ((step(fract(((_e7 * 1.1) + ((0.25 * sd8_) * sd8_))), 0.14) * (1.0 - day)) * 0.8);
        float red = ((exp(-(pow((th_3 / max((px_a * 1.2), (0.8 / dh))), 2.0))) * 2.0) + (0.2 / (1.0 + pow((th_3 / (px_a * 5.0)), 2.0))));
        vec3 _e4027 = col_4;
        col_4 = (_e4027 + (((((sunc * glint) * (1.0 + dive)) + ((vec3(2.4, 0.12, 0.05) * red) * blink)) * (1.0 - heat_2)) * show));
        float pin = pow(clamp(((_e7 - 10.78) / 0.22), 0.0, 1.0), 3.0);
        if ((pin > 0.0)) {
            float pc_2 = max((2.0 / dh), (px_a * 0.9));
            vec3 _e4058 = col_4;
            col_4 = (_e4058 + (((vec3(1.0, 0.98, 0.95) * ((exp(-(pow((th_3 / pc_2), 2.0))) * 30.0) + (2.5 / (1.0 + pow((th_3 / ((0.012 * pin) + 0.002)), 2.0))))) * pin) * show));
        }
    }
    if ((stage != 2u)) {
        local_67 = (a_23 > 0.0);
    } else {
        local_67 = false;
    }
    bool _e4093 = local_67;
    if (_e4093) {
        local_68 = (a_23 < 45.0);
    } else {
        local_68 = false;
    }
    bool _e4099 = local_68;
    if (_e4099) {
        float rf_2 = (PL_V * a_23);
        ylo = (min(C_9.y, me_3.y) - 6.0);
        yhi = (max(C_9.y, me_3.y) + 90.0);
        float _e4115 = pl_w(PL_HF);
        if ((_e4115 > 1.0)) {
            float _e4118 = ylo;
            float _e4121 = pl_w(1026u);
            ylo = min(_e4118, ((C_9.y + _e4121) - 6.0));
            float _e4126 = yhi;
            float _e4129 = pl_w(1027u);
            yhi = max(_e4126, ((C_9.y + _e4129) + 90.0));
        }
        if (!(_e197)) {
            vec3 sq_2 = (_e202 - C_9);
            float _e4146 = pl_gref(length(sq_2.xz), me_3, C_9, dme_3);
            vec2 _e4147 = pl_land(sq_2.xz, _e4146);
            float off_3 = (sq_2.y - _e4147.x);
            float _e4151 = pl_w(1025u);
            float stp = ((2.0 * max(_e4151, 260.0)) / 95.0);
            loc_1 = vec4(sq_2.xz, clamp(off_3, -30.0, (2.5 + (0.1 * max((off_3 - 2.5), 0.0)))), ((stp * stp) * 0.6));
        }
        float _e4175 = col_t;
        t1_ = min(min(scene_len_1, _e4175), 3200.0);
        if ((abs(rd_6.y) > 1e-5)) {
            float _e4184 = ylo;
            float ya = (_e4184 / rd_6.y);
            float _e4187 = yhi;
            float yb_1 = (_e4187 / rd_6.y);
            float _e4190 = t0_;
            t0_ = max(_e4190, min(ya, yb_1));
            float _e4193 = t1_;
            t1_ = min(_e4193, max(ya, yb_1));
        } else {
            float _e4196 = ylo;
            if (!((_e4196 > 0.0))) {
                float _e4202 = yhi;
                local_69 = (_e4202 < 0.0);
            } else {
                local_69 = true;
            }
            bool _e4206 = local_69;
            if (_e4206) {
                t1_ = -1.0;
            }
        }
        float a2_ = max(dot(rd_6.xz, rd_6.xz), 1e-8);
        float bb = -(dot(rd_6.xz, C_9.xz));
        float cc = dot(C_9.xz, C_9.xz);
        float Ro = (rf_2 + 20.0);
        float Ri = max((rf_2 - 110.0), 0.0);
        float dout = ((bb * bb) - (a2_ * (cc - (Ro * Ro))));
        float din = ((bb * bb) - (a2_ * (cc - (Ri * Ri))));
        float _e4236 = t1_;
        float _e4237 = t0_;
        if ((_e4236 > _e4237)) {
            local_70 = (dout > 0.0);
        } else {
            local_70 = false;
        }
        bool _e4244 = local_70;
        if (_e4244) {
            float oa_2 = ((-(bb) - sqrt(dout)) / a2_);
            float ob_1 = ((-(bb) + sqrt(dout)) / a2_);
            seg = vec2[3](vec2(oa_2, ob_1), vec2(0.0, -1.0), vec2(0.0, -1.0));
            if ((din > 0.0)) {
                local_71 = (Ri > 0.0);
            } else {
                local_71 = false;
            }
            bool _e4274 = local_71;
            if (_e4274) {
                float ia = ((-(bb) - sqrt(din)) / a2_);
                float ib = ((-(bb) + sqrt(din)) / a2_);
                seg[0] = vec2(oa_2, ia);
                seg[1] = vec2(ib, ob_1);
                seg[2] = vec2(ia, ib);
                ns = int[3](12, 10, 6);
            }
            float _e4295 = t0_;
            float _e4296 = t1_;
            float mid_t = clamp((-(bb) / a2_), _e4295, _e4296);
            vec3 pm = ((rd_6 * mid_t) - C_9);
            float side_1 = clamp((abs(dot(normalize(rd_6.xz), (pm.xz / vec2(max(length(pm.xz), 1.0))))) * 1.6), 0.0, 1.0);
            float _e4329 = ign((in_.position.xy + vec2(0.0, (fract((_e7 * 5.0)) * 53.0))));
            PlCol _e4332 = pl_column(max(a_23, 0.01), C_10);
            bool loop_init_12 = true;
            while(true) {
                if (!loop_init_12) {
                    int _e4480 = si;
                    si = (_e4480 + 1);
                }
                loop_init_12 = false;
                int _e4340 = si;
                if ((_e4340 < 3)) {
                } else {
                    break;
                }
                {
                    int _e4343 = si;
                    int k2_ = order[_e4343];
                    float _e4348 = seg[k2_].x;
                    float _e4349 = t0_;
                    float sa = max(_e4348, _e4349);
                    float _e4353 = seg[k2_].y;
                    float _e4354 = t1_;
                    float sb = min(_e4353, _e4354);
                    int n_6 = ns[k2_];
                    if (!((n_6 == 0))) {
                        local_72 = (sb <= sa);
                    } else {
                        local_72 = true;
                    }
                    bool _e4365 = local_72;
                    if (!(_e4365)) {
                        float _e4369 = tr_1;
                        local_73 = (_e4369 < 0.02);
                    } else {
                        local_73 = true;
                    }
                    bool _e4373 = local_73;
                    if (_e4373) {
                        continue;
                    }
                    i_19 = 0;
                    bool loop_init_13 = true;
                    while(true) {
                        if (!loop_init_13) {
                            int _e4477 = i_19;
                            i_19 = (_e4477 + 1);
                        }
                        loop_init_13 = false;
                        int _e4376 = i_19;
                        if ((_e4376 < n_6)) {
                        } else {
                            break;
                        }
                        {
                            int _e4378 = i_19;
                            float u0_ = ((float(_e4378) + _e4329) / float(n_6));
                            int _e4383 = i_19;
                            float u1_ = (((float(_e4383) + _e4329) + 1.0) / float(n_6));
                            float t_8 = (sa + (((sb - sa) * u0_) * u0_));
                            float dt_3 = ((sb - sa) * ((u1_ * u1_) - (u0_ * u0_)));
                            vec3 p_30 = (rd_6 * t_8);
                            vec4 _e4400 = loc_1;
                            vec2 _e4401 = pl_dust(p_30, C_9, a_23, me_3, dme_3, side_1, _e4400);
                            float den_3 = (_e4401.x * smoothstep(2.0, 30.0, t_8));
                            if ((den_3 <= 0.001)) {
                                continue;
                            }
                            float al_3 = (1.0 - exp(((-(den_3) * dt_3) * 0.3)));
                            float h_8 = _e4401.y;
                            vec3 wq_1 = (p_30 + cam_1);
                            float _e4431 = gnoise3_(((wq_1 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, ((-1.2 * a_23) + 0.5), 0.0)));
                            float lo_4 = ((0.45 + (0.55 * clamp((h_8 / 8.0), 0.0, 1.0))) * (0.55 + (0.7 * _e4431)));
                            float _e4459 = pl_cap_shade(p_30, L_3, a_23, C_9, (_e4332.hc - (0.3 * _e4332.rt)), (_e4332.Rt + _e4332.rt));
                            vec3 dc = (vec3(0.56, 0.49, 0.37) * ((((sunc * 0.75) * lo_4) * _e4459) + (amb * 0.6)));
                            vec3 _e4465 = acc_2;
                            float _e4466 = tr_1;
                            acc_2 = (_e4465 + ((_e4466 * al_3) * dc));
                            float _e4470 = tr_1;
                            tr_1 = (_e4470 * (1.0 - al_3));
                            float _e4474 = tr_1;
                            if ((_e4474 < 0.02)) {
                                break;
                            }
                        }
                    }
                }
            }
            if ((stage == 0u)) {
                vec3 _e4485 = col_4;
                vec3 _e4486 = col_4;
                float _e4487 = tr_1;
                vec3 _e4489 = acc_2;
                col_4 = mix(_e4485, ((_e4486 * _e4487) + _e4489), (_e12 * fade));
            } else {
                float kf = (_e12 * fade);
                vec4 _e4494 = hc_1;
                float _e4498 = tr_1;
                vec3 _e4502 = acc_2;
                float _e4506 = hc_1.w;
                float _e4509 = tr_1;
                hc_1 = vec4(((_e4494.xyz * ((1.0 - kf) + (kf * _e4498))) + (_e4502 * kf)), (_e4506 * ((1.0 - kf) + (kf * _e4509))));
            }
        }
    }
    if ((stage == 1u)) {
        if ((a_23 > 0.0)) {
            local_74 = (a_23 < 24.0);
        } else {
            local_74 = false;
        }
        bool _e4527 = local_74;
        if (_e4527) {
            float _e4531 = pl_w(8u);
            local_75 = (_e4531 > 0.5);
        } else {
            local_75 = false;
        }
        bool _e4535 = local_75;
        if (_e4535) {
            low = (min(C_9.y, me_3.y) - 4.0);
            float _e4543 = pl_w(PL_HF);
            if ((_e4543 > 1.0)) {
                float _e4546 = low;
                float _e4549 = pl_w(1026u);
                low = min(_e4546, ((C_9.y + _e4549) - 4.0));
            }
            float _e4557 = _group_0_binding_4_fs.resolution.y;
            float _e4561 = _group_0_binding_4_fs.view_params.w;
            float fpx = (_e4557 / (2.0 * tan((_e4561 * 0.5))));
            float wpx_2 = (1.0 / fpx);
            float eka_1 = exp((-0.06 * a_23));
            vec2 pxy = ((floor(in_.position.xy) * 2.0) + vec2(1.0));
            bool loop_init_14 = true;
            while(true) {
                if (!loop_init_14) {
                    int _e4696 = i_20;
                    i_20 = (_e4696 + 1);
                }
                loop_init_14 = false;
                int _e4583 = i_20;
                if ((_e4583 < PL_DEBRIS)) {
                } else {
                    break;
                }
                {
                    int _e4586 = i_20;
                    PlChunk _e4587 = pl_chunk(_e4586, a_23, eka_1, C_9);
                    if (!((_e4587.live <= 0.0))) {
                        float _e4596 = low;
                        local_76 = (_e4587.p.y < _e4596);
                    } else {
                        local_76 = true;
                    }
                    bool _e4599 = local_76;
                    if (_e4599) {
                        continue;
                    }
                    float dist_1 = length(_e4587.p);
                    float off_4 = length((_e4587.p - (rd_6 * dot(_e4587.p, rd_6))));
                    if (!((dist_1 < 1.0))) {
                        local_77 = (off_4 > ((((_e4587.s * 4.5) + (length(_e4587.v) * 0.8)) + 1.5) + ((9.0 * dist_1) * wpx_2)));
                    } else {
                        local_77 = true;
                    }
                    bool _e4629 = local_77;
                    if (_e4629) {
                        continue;
                    }
                    vec3 _e4631 = project_rel(_e4587.p);
                    if ((_e4631.z < 0.0)) {
                        continue;
                    }
                    float rad_2 = max(((_e4587.s * fpx) / dist_1), 0.55);
                    float reach = ((smoothstep(0.45, 0.8, _e4587.s) > 0.0) ? (((rad_2 * 3.0) + (((length(_e4587.v) * 0.6) * fpx) / dist_1)) + 4.0) : (((rad_2 * 1.4) + (((length(_e4587.v) * 0.03) * fpx) / dist_1)) + 2.0));
                    vec4 _e4672 = _group_0_binding_4_fs.resolution;
                    if ((length((pxy - (_e4631.xy * _e4672.xy))) > (reach + 3.0))) {
                        continue;
                    }
                    float _e4680 = pl_chunk_up(_e4587, C_9, me_3, dme_3);
                    if ((_e4680 > 0.0)) {
                        float _e4683 = near;
                        int _e4684 = i_20;
                        float _e4688 = near;
                        near = ((_e4688 == 0.0) ? float((_e4684 + 1)) : _e4683);
                        int _e4692 = i_20;
                        near_hi = float((_e4692 + 1));
                    }
                }
            }
        }
        vec4 _e4699 = hc_1;
        float _e4702 = col_t;
        float _e4705 = near;
        float _e4706 = near_hi;
        return PlOut(_e4699, vec4(min(scene_len_1, 60000.0), min(_e4702, 60000.0), _e4705, _e4706));
    }
    if (!((stage == 0u))) {
        local_78 = (up_e.y > 0.0);
    } else {
        local_78 = true;
    }
    bool _e4718 = local_78;
    if (_e4718) {
        local_79 = (a_23 > 0.0);
    } else {
        local_79 = false;
    }
    bool _e4724 = local_79;
    if (_e4724) {
        local_80 = (a_23 < 24.0);
    } else {
        local_80 = false;
    }
    bool _e4730 = local_80;
    if (_e4730) {
        float _e4734 = pl_w(8u);
        local_81 = (_e4734 > 0.5);
    } else {
        local_81 = false;
    }
    bool _e4738 = local_81;
    if (_e4738) {
        int i_lo = ((stage == 2u) ? (int((up_e.y + 0.5)) - 1) : 0);
        int i_hi = ((stage == 2u) ? int((up_e.z + 0.5)) : PL_DEBRIS);
        float _e4760 = _group_0_binding_4_fs.resolution.y;
        float _e4764 = _group_0_binding_4_fs.view_params.w;
        float fpx_1 = (_e4760 / (2.0 * tan((_e4764 * 0.5))));
        vec2 pxy_1 = in_.position.xy;
        float _e4773 = col_t;
        float lim = min(scene_len_1, _e4773);
        low_1 = (min(C_9.y, me_3.y) - 4.0);
        float _e4786 = pl_w(PL_HF);
        if ((_e4786 > 1.0)) {
            float _e4789 = low_1;
            float _e4792 = pl_w(1026u);
            low_1 = min(_e4789, ((C_9.y + _e4792) - 4.0));
        }
        float wpx_3 = (1.0 / fpx_1);
        float eka_2 = exp((-0.06 * a_23));
        i_21 = i_lo;
        bool loop_init_15 = true;
        while(true) {
            if (!loop_init_15) {
                int _e5057 = i_21;
                i_21 = (_e5057 + 1);
            }
            loop_init_15 = false;
            int _e4803 = i_21;
            if ((_e4803 < i_hi)) {
            } else {
                break;
            }
            {
                int _e4805 = i_21;
                PlChunk _e4806 = pl_chunk(_e4805, a_23, eka_2, C_9);
                ch_1 = _e4806;
                float _e4809 = ch_1.live;
                if (!((_e4809 <= 0.0))) {
                    float _e4817 = ch_1.p.y;
                    float _e4818 = low_1;
                    local_82 = (_e4817 < _e4818);
                } else {
                    local_82 = true;
                }
                bool _e4821 = local_82;
                if (_e4821) {
                    continue;
                }
                vec3 _e4823 = ch_1.p;
                float dist_2 = length(_e4823);
                if (!((dist_2 > lim))) {
                    local_83 = (dist_2 < 1.0);
                } else {
                    local_83 = true;
                }
                bool _e4832 = local_83;
                if (_e4832) {
                    continue;
                }
                vec3 _e4834 = ch_1.p;
                vec3 _e4836 = ch_1.p;
                float off_5 = length((_e4834 - (rd_6 * dot(_e4836, rd_6))));
                float _e4842 = ch_1.s;
                vec3 _e4846 = ch_1.v;
                float reach_w = ((((_e4842 * 4.5) + (length(_e4846) * 0.8)) + 1.5) + ((6.0 * dist_2) * wpx_3));
                if ((off_5 > reach_w)) {
                    continue;
                }
                PlChunk _e4859 = ch_1;
                float _e4860 = pl_chunk_up(_e4859, C_9, me_3, dme_3);
                ch_1.live = _e4860;
                float _e4862 = ch_1.live;
                if ((_e4862 <= 0.0)) {
                    continue;
                }
                vec3 _e4866 = ch_1.p;
                vec3 _e4867 = project_rel(_e4866);
                if ((_e4867.z < 0.0)) {
                    continue;
                }
                vec4 _e4874 = _group_0_binding_4_fs.resolution;
                vec2 q0_ = (_e4867.xy * _e4874.xy);
                float _e4878 = ch_1.s;
                float rad_3 = max(((_e4878 * fpx_1) / dist_2), 0.55);
                float _e4884 = ch_1.s;
                float bigc = smoothstep(0.45, 0.8, _e4884);
                vec3 _e4891 = ch_1.v;
                vec3 _e4903 = ch_1.v;
                float reach_1 = ((bigc > 0.0) ? (((rad_3 * 3.0) + (((length(_e4903) * 0.6) * fpx_1) / dist_2)) + 4.0) : (((rad_3 * 1.4) + (((length(_e4891) * 0.03) * fpx_1) / dist_2)) + 2.0));
                if ((length((pxy_1 - q0_)) > reach_1)) {
                    continue;
                }
                vec3 _e4919 = ch_1.p;
                vec3 _e4921 = ch_1.v;
                vec3 _e4925 = project_rel((_e4919 - (_e4921 * 0.03)));
                vec4 _e4929 = _group_0_binding_4_fs.resolution;
                vec2 q1_3 = (_e4925.xy * _e4929.xy);
                vec2 ab_5 = (q1_3 - q0_);
                float w_11 = clamp((dot((pxy_1 - q0_), ab_5) / max(dot(ab_5, ab_5), 0.0001)), 0.0, 1.0);
                float e_11 = length((pxy_1 - (q0_ + (ab_5 * w_11))));
                int _e4946 = i_21;
                float _e4952 = pl_w(((PL_DB + (PL_DW * uint(_e4946))) + 8u));
                float spin_2 = (a_23 * _e4952);
                float th_4 = atan((pxy_1.y - q0_.y), (pxy_1.x - q0_.x));
                int _e4963 = i_21;
                float lump_1 = ((1.0 + (0.28 * sin((((th_4 * 3.0) + float(_e4963)) + spin_2)))) + (0.12 * sin(((th_4 * 5.0) - (spin_2 * 1.3)))));
                float _e4987 = ch_1.live;
                float c_27 = ((clamp((((rad_3 * lump_1) + 0.5) - e_11), 0.0, 1.0) * _e4987) * clamp((rad_3 / max((length(ab_5) * 0.5), rad_3)), 0.0, 1.0));
                float _e4996 = cov_1;
                cov_1 = max(_e4996, c_27);
                if ((bigc > 0.0)) {
                    vec3 _e5001 = ch_1.p;
                    vec3 _e5003 = ch_1.v;
                    vec3 _e5012 = project_rel(((_e5001 - (_e5003 * 0.6)) + vec3(0.0, 1.2, 0.0)));
                    vec4 _e5016 = _group_0_binding_4_fs.resolution;
                    vec2 q2_2 = (_e5012.xy * _e5016.xy);
                    vec2 tb_3 = (q2_2 - q0_);
                    float u_18 = clamp((dot((pxy_1 - q0_), tb_3) / max(dot(tb_3, tb_3), 0.0001)), 0.0, 1.0);
                    float wd = ((rad_3 * (0.6 + (1.6 * u_18))) + 0.5);
                    float et = length((pxy_1 - (q0_ + (tb_3 * u_18))));
                    float _e5038 = smk;
                    float _e5050 = ch_1.live;
                    smk = max(_e5038, (((((clamp((1.0 - (et / wd)), 0.0, 1.0) * (1.0 - u_18)) * 0.45) * bigc) * _e5050) * step(0.5, _e5012.z)));
                }
            }
        }
        vec3 dirt = (vec3(0.035, 0.03, 0.026) * ((amb * 1.5) + (sunc * 0.3)));
        vec3 smoke = (vec3(0.28, 0.29, 0.31) * ((amb * 0.8) + (sunc * 0.25)));
        vec3 _e5080 = col_4;
        float _e5081 = smk;
        col_4 = mix(_e5080, smoke, ((_e5081 * _e12) * fade));
        vec3 _e5085 = col_4;
        float _e5086 = cov_1;
        col_4 = mix(_e5085, dirt, ((_e5086 * _e12) * fade));
    }
    if ((a_23 > 0.0)) {
        local_84 = (a_23 < 40.0);
    } else {
        local_84 = false;
    }
    bool _e5097 = local_84;
    if (_e5097) {
        float rc_1 = length(C_9.xz);
        float tau_4 = (a_23 - (rc_1 / PL_V));
        if ((tau_4 > -0.1)) {
            local_85 = (rc_1 > 100.0);
        } else {
            local_85 = false;
        }
        bool _e5110 = local_85;
        if (_e5110) {
            float _e5113 = pl_gref(rc_1, me_3, C_9, dme_3);
            vec2 _e5114 = pl_land(-(C_9.xz), _e5113);
            float hc_3 = (-(C_9.y) - _e5114.x);
            float E = (((((((smoothstep(-0.08, 0.05, tau_4) * ((0.6 * exp((-(tau_4) / 0.8))) + (0.4 * exp((-(tau_4) / 3.5))))) * smoothstep(60.0, 10.0, hc_3)) * smoothstep(6000.0, 2500.0, rc_1)) * smoothstep(100.0, 200.0, rc_1)) * (1.0 - (0.55 * _e5114.y))) * fade) * _e12);
            if ((E > 0.002)) {
                vec3 dust_c = (vec3(0.5, 0.46, 0.4) * ((sunc * 0.55) + (amb * 0.8)));
                vec3 _e5168 = col_4;
                float lum = dot(_e5168, vec3(0.2126, 0.7152, 0.0722));
                vec3 _e5174 = col_4;
                col_4 = mix(_e5174, mix(vec3(lum), dust_c, 0.5), (0.22 * E));
                vec3 _e5181 = col_4;
                col_4 = (_e5181 * mix(vec3(1.0), vec3(1.03, 0.99, 0.93), E));
                vec2 pxy_2 = pl_px;
                vec4 _e5194 = _group_0_binding_4_fs.resolution;
                vec2 res = _e5194.xy;
                float _e5203 = gnoise3_(vec3((pxy_2 / vec2((0.15 * res.y))), 3.1));
                float _e5213 = gnoise3_(vec3((pxy_2 / vec2((0.07 * res.y))), 7.7));
                float film = ((_e5203 * 0.8) + (_e5213 * 0.2));
                vec3 _e5217 = col_4;
                col_4 = mix(_e5217, dust_c, ((0.12 * E) * smoothstep(0.35, 0.95, film)));
            }
            float vis_1 = ((((smoothstep(60.0, 10.0, hc_3) * smoothstep(6000.0, 2500.0, rc_1)) * smoothstep(120.0, 260.0, rc_1)) * (1.0 - (0.5 * _e5114.y))) * _e12);
            if ((vis_1 > 0.0)) {
                local_86 = (tau_4 > 0.2);
            } else {
                local_86 = false;
            }
            bool _e5250 = local_86;
            if (_e5250) {
                vec2 pxy_3 = pl_px;
                vec4 _e5255 = _group_0_binding_4_fs.resolution;
                vec2 res_1 = _e5255.xy;
                bool loop_init_16 = true;
                while(true) {
                    if (!loop_init_16) {
                        uint _e5507 = i_22;
                        i_22 = (_e5507 + 1u);
                    }
                    loop_init_16 = false;
                    uint _e5263 = i_22;
                    if ((_e5263 < 14u)) {
                    } else {
                        break;
                    }
                    {
                        uint _e5266 = i_22;
                        float _e5268 = mh(_e5266, seed_19, 976u);
                        float t0_2 = (0.25 + (1.4 * _e5268));
                        float age_3 = (tau_4 - t0_2);
                        if ((age_3 <= 0.0)) {
                            continue;
                        }
                        uint _e5276 = i_22;
                        float _e5278 = mh(_e5276, seed_19, 977u);
                        uint _e5283 = i_22;
                        float _e5285 = mh(_e5283, seed_19, 978u);
                        vec2 c_28 = (vec2((0.03 + (0.94 * _e5278)), (0.02 + (0.4 * pow(_e5285, 1.3)))) * res_1);
                        uint _e5294 = i_22;
                        float _e5296 = mh(_e5294, seed_19, 979u);
                        float r_12 = ((0.011 + (0.026 * pow(_e5296, 0.8))) * res_1.y);
                        vec2 d0_2 = (pxy_3 - c_28);
                        if ((dot(d0_2, d0_2) > ((16.0 * r_12) * r_12))) {
                            continue;
                        }
                        uint _e5314 = i_22;
                        float _e5316 = mh(_e5314, seed_19, 980u);
                        float life = (smoothstep(0.0, 0.08, age_3) * (1.0 - smoothstep(6.0, 16.0, (age_3 + (4.0 * _e5316)))));
                        j_3 = 0u;
                        bool loop_init_17 = true;
                        while(true) {
                            if (!loop_init_17) {
                                uint _e5504 = j_3;
                                j_3 = (_e5504 + 1u);
                            }
                            loop_init_17 = false;
                            uint _e5328 = j_3;
                            if ((_e5328 < 4u)) {
                            } else {
                                break;
                            }
                            {
                                uint _e5331 = i_22;
                                uint _e5334 = j_3;
                                float _e5337 = mh(((_e5331 * 7u) + _e5334), seed_19, 992u);
                                uint _e5338 = j_3;
                                if ((_e5338 > 0u)) {
                                    local_87 = (_e5337 > 0.3);
                                } else {
                                    local_87 = false;
                                }
                                bool _e5346 = local_87;
                                if (_e5346) {
                                    continue;
                                }
                                uint _e5347 = i_22;
                                uint _e5350 = j_3;
                                uint k2_1 = ((_e5347 * 7u) + _e5350);
                                float _e5353 = mh(k2_1, seed_19, 993u);
                                uint _e5359 = j_3;
                                float rj = ((_e5359 == 0u) ? r_12 : (r_12 * (0.22 + (0.3 * _e5353))));
                                float _e5365 = mh(k2_1, seed_19, 994u);
                                float ang_5 = (TAU * _e5365);
                                float _e5372 = mh(k2_1, seed_19, 995u);
                                uint _e5379 = j_3;
                                vec2 cj = ((_e5379 == 0u) ? c_28 : (c_28 + ((vec2(cos(ang_5), sin(ang_5)) * r_12) * (1.4 + (0.9 * _e5372)))));
                                vec2 dj = (pxy_3 - cj);
                                float _e5386 = mh(k2_1, seed_19, 996u);
                                float rot_1 = (TAU * _e5386);
                                float cr_1 = cos(rot_1);
                                float sr_1 = sin(rot_1);
                                float _e5401 = mh(k2_1, seed_19, 997u);
                                float stretch_1 = (1.0 + ((mix(0.4, 0.06, smoothstep(0.012, 0.03, (rj / res_1.y))) * 2.0) * _e5401));
                                vec2 e_12 = vec2((((dj.x * cr_1) + (dj.y * sr_1)) / stretch_1), ((-(dj.x) * sr_1) + (dj.y * cr_1)));
                                float th_5 = atan(e_12.y, e_12.x);
                                float _e5423 = mh(k2_1, seed_19, 998u);
                                float ph_3 = (TAU * _e5423);
                                float q_17 = ((length(e_12) / rj) * ((1.0 + (0.05 * sin(((3.0 * th_5) + ph_3)))) + (0.035 * sin(((5.0 * th_5) - (2.0 * ph_3))))));
                                if ((q_17 >= 1.4)) {
                                    continue;
                                }
                                float body = (1.0 - smoothstep(0.3, 1.38, q_17));
                                float ring_1 = (body * mix(0.9, 1.15, smoothstep(0.1, 0.8, q_17)));
                                float _e5467 = gnoise3_(vec3((e_12 / vec2((0.8 * rj))), float((k2_1 % 97u))));
                                float mott = (0.94 + (0.12 * _e5467));
                                float _e5473 = mh(k2_1, seed_19, 999u);
                                uint _e5480 = j_3;
                                float op = ((0.14 + (0.34 * pow(_e5473, 0.7))) * ((_e5480 == 0u) ? 1.0 : 0.85));
                                float _e5487 = keep;
                                keep = (_e5487 * (1.0 - (((ring_1 * mott) * op) * life)));
                                float _e5494 = shine;
                                shine = (_e5494 + (((body * smoothstep(0.3, -0.9, (dj.y / rj))) * op) * life));
                            }
                        }
                    }
                }
                vec3 muck = (vec3(0.42, 0.38, 0.33) * ((sunc * 0.45) + (amb * 0.9)));
                vec3 _e5520 = col_4;
                vec3 _e5521 = col_4;
                float _e5522 = keep;
                float _e5524 = keep;
                float _e5535 = shine;
                col_4 = (mix(_e5520, ((_e5521 * _e5522) + ((muck * (1.0 - _e5524)) * 0.7)), (vis_1 * fade)) + ((((muck * 0.4) * min(_e5535, 1.0)) * vis_1) * fade));
            }
        }
    }
    if ((stage != 1u)) {
        local_88 = (a_23 > -0.02);
    } else {
        local_88 = false;
    }
    bool _e5549 = local_88;
    if (_e5549) {
        local_89 = (a_23 < 4.0);
    } else {
        local_89 = false;
    }
    bool _e5555 = local_89;
    if (_e5555) {
        float wo = (clamp((1.6 * exp((-(max(a_23, 0.0)) / 0.11))), 0.0, 1.0) * smoothstep(-0.02, 0.02, a_23));
        vec3 _e5569 = col_4;
        col_4 = (_e5569 * (1.0 + (0.4 * exp((-(max(a_23, 0.0)) / 0.22)))));
        float ow = (smoothstep(0.04, 0.14, a_23) * (1.0 - smoothstep(0.3, 0.6, a_23)));
        vec3 _e5590 = col_4;
        vec3 _e5591 = col_4;
        col_4 = mix(_e5590, ((_e5591 * vec3(1.5, 0.8, 0.35)) + vec3(0.38, 0.14, 0.02)), ((ow * _e12) * 0.7));
        vec3 _e5606 = col_4;
        col_4 = (_e5606 * (1.0 - ((0.18 * exp(-(pow(((a_23 - 0.75) / 0.25), 2.0)))) * _e12)));
        vec3 _e5621 = col_4;
        col_4 = mix(_e5621, vec3(1.4, 1.24, 1.32), (wo * _e12));
    }
    vec3 _e5628 = col_4;
    vec3 _e5632 = linear_to_srgb(max(_e5628, vec3(0.0)));
    float _e5633 = capture();
    if ((_e5633 > 2.5)) {
        vec2 _e5637 = pl_px;
        vec2 sp = floor(_e5637);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e5632.y * 0.5) + ((_e5632.x + _e5632.z) * 0.25));
        float ycc_co = (_e5632.x - _e5632.z);
        float ycc_cg = (_e5632.y - ((_e5632.x + _e5632.z) * 0.5));
        return PlOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return PlOut(vec4(_e5632, 1.0), vec4(0.0));
}

StageIn pl_jolt(StageIn in_1) {
    bool local_90 = false;
    bool local_91 = false;
    vec2 q_5 = vec2(0.0);
    StageIn o_5 = StageIn(vec4(0.0), vec2(0.0));
    pl_px = in_1.position.xy;
    vec2 _e4 = anchor_xz();
    float _e6 = block_y();
    vec2 _e11 = anchor_xz();
    vec3 tgt_1 = vec3(_e4.x, ((_e6 + 1.0) + PL_BURST), _e11.y);
    float _e18 = _group_0_binding_4_fs.mod_params[3].x;
    float _e23 = _group_0_binding_4_fs.mod_params[3].y;
    float _e28 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me_4 = vec3(_e18, _e23, _e28);
    float dist_3 = length((me_4 - tgt_1));
    float _e32 = now();
    float s_13 = ((_e32 - PL_HIT) - (dist_3 / PL_V));
    if (!((s_13 <= 0.0))) {
        local_90 = (s_13 > 10.0);
    } else {
        local_90 = true;
    }
    bool _e46 = local_90;
    if (!(_e46)) {
        float _e50 = intensity_v();
        local_91 = (_e50 <= 0.0);
    } else {
        local_91 = true;
    }
    bool _e54 = local_91;
    if (_e54) {
        return in_1;
    }
    float g_4 = clamp((1.7 / (1.0 + (dist_3 / 450.0))), 0.2, 1.0);
    float hit_1 = (((0.03 * g_4) * exp((-(s_13) / 0.3))) * smoothstep(0.0, 0.02, s_13));
    vec2 ring_2 = vec2(((0.65 * sin(((s_13 * 47.0) + 0.6))) + (0.35 * sin(((s_13 * 83.0) + 2.1)))), ((0.65 * cos(((s_13 * 41.0) + 1.3))) + (0.35 * sin(((s_13 * 71.0) + 0.4)))));
    float shud = (((0.0065 * g_4) * exp((-(s_13) / 2.6))) * smoothstep(0.1, 0.5, s_13));
    vec2 sh_2 = vec2((((0.55 * sin(((s_13 * 17.0) + 0.3))) + (0.3 * sin(((s_13 * 29.0) + 1.9)))) + (0.15 * sin((s_13 * 53.0)))), (((0.55 * cos(((s_13 * 15.0) + 2.2))) + (0.3 * sin(((s_13 * 31.0) + 0.7)))) + (0.15 * cos((s_13 * 59.0)))));
    vec2 off_6 = ((ring_2 * hit_1) + (sh_2 * shud));
    float roll = ((((0.018 * g_4) * exp((-(s_13) / 0.4))) * sin(((s_13 * 37.0) + 0.9))) + (((0.003 * g_4) * exp((-(s_13) / 2.6))) * sin((s_13 * 11.0))));
    vec4 _e190 = _group_0_binding_4_fs.resolution;
    vec2 res_2 = _e190.xy;
    float asp = (res_2.x / res_2.y);
    float zoom = ((1.0 + (2.2 * (hit_1 + shud))) + ((1.1 * abs(roll)) * asp));
    q_5 = (((in_1.uv - vec2(0.5)) * vec2(asp, 1.0)) / vec2(zoom));
    float _e216 = q_5.x;
    float _e220 = q_5.y;
    float _e225 = q_5.x;
    float _e229 = q_5.y;
    q_5 = (vec2(((_e216 * cos(roll)) - (_e220 * sin(roll))), ((_e225 * sin(roll)) + (_e229 * cos(roll)))) + off_6);
    o_5 = in_1;
    vec2 _e237 = q_5;
    o_5.uv = clamp(((_e237 / vec2(asp, 1.0)) + vec2(0.5)), vec2(0.0), vec2(1.0));
    vec2 _e251 = o_5.uv;
    o_5.position = vec4((_e251 * res_2), in_1.position.zw);
    StageIn _e256 = o_5;
    return _e256;
}

void main() {
    StageIn in0_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    StageIn _e1 = pl_jolt(in0_);
    PlOut _e9 = nuke(_e1, 0u, vec4(0.0), vec3(1000000000.0, 1.0, 0.0));
    _fs2p_location0 = _e9.c;
    return;
}

