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
const int PK_N = 7;
const float PK_H = 300.0;
const float PK_RING_R = 220.0;
const float PK_RING_T = 150.0;
const float PK_RING_TILT = 0.22;
const float PK_RING_V = 2.6;
const float PK_SRC_R = 1100.0;
const float PK_TOWER_H = 420.0;
const float PK_TOWER_R = 62.0;
const float PK_BULGE = 0.7;
const float PK_STRUGGLE = 1.1;
const float PK_THRUST = 0.8;
const float PK_RAISE = 2.25;
const float PK_IGN0_ = 3.05;
const float PK_IGN1_ = 5.45;
const float PK_CREEP = 1.0;
const float PK_SHOOT = 1.14;
const float PK_SHAKE = 6.9;
const float PK_MERGE = 7.6;
const float PK_DROP = 8.4;
const float PK_HIT = 8.5;
const float PK_BURST = 9.0;
const float PK_CUT = 17.65;
const float PK_DRAIN = 0.4;
const float PK_FALL = 18.15;
const float PK_POP = 18.55;
const float PK_END = 28.15;
const float PK_BLAST = 340.0;
const float PK_ABOVE = 24.0;
const float PK_BOWL = 240.0;
const float PK_FLOOR = 145.0;
const float PK_WALL_D = 60.0;
const float PK_SAG = 20.0;
const float PK_SHAFT = 40.0;
const float PK_SHAFT_D = 123.0;
const float PK_CORE = 64.0;
const float PK_DIG0_ = 2.0;
const float PK_RATE = 1500000.0;
const float PK_LAND = 268.0;
const int PK_CRACKS = 12;
const float PK_RIM = 236.0;
const float PK_SEG = 12.0;
const float PK_CRACK_V = 90.0;
const float PK_CRACK_T = 0.9;
const vec3 PK_WHITE = vec3(7.0, 8.0, 10.0);
const vec3 PK_HOT = vec3(0.9, 2.2, 6.0);
const vec3 PK_DEEP = vec3(0.08, 0.22, 1.8);
const vec3 PK_ARC = vec3(0.55, 0.75, 2.4);
const float PK_T0_ = 64.0;
const float PK_T1_ = 336.0;
const float PK_TIER = 45.333;
const float PK_TB = 136.0;
const float PK_CORE_Y = 397.0;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

float pk_lift_g = 0.0;

float pk_heap_g = 0.0;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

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
    float n_5 = _group_0_binding_4_fs.view_params.x;
    float f_1 = _group_0_binding_4_fs.view_params.y;
    return ((n_5 * f_1) / ((depth_1 * (f_1 - n_5)) + n_5));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_23 = (_e16 * ndc);
    return (p_23.xyz / vec3(p_23.w));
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
    int i_21 = int((_e5 + 0.5));
    if ((i_21 <= 0)) {
        return c_3;
    }
    switch(i_21) {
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
    vec2 i_22 = floor(p_2);
    vec2 f_2 = fract(p_2);
    vec2 u_7 = ((f_2 * f_2) * (vec2(3.0) - (2.0 * f_2)));
    float _e10 = hash21_(i_22);
    float _e15 = hash21_((i_22 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_22 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_22 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_7.x), mix(_e20, _e25, u_7.x), u_7.y);
}

float fbm(vec2 p_3) {
    vec2 o_3 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_3);
    vec2 q2_ = ((q1_ * 2.03) + o_3);
    vec2 q3_ = ((q2_ * 2.03) + o_3);
    vec2 q4_ = ((q3_ * 2.03) + o_3);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_23 = floor(p_4);
    vec3 f_3 = fract(p_4);
    vec3 u_8 = ((f_3 * f_3) * (vec3(3.0) - (2.0 * f_3)));
    float _e10 = hash31_(i_23);
    float _e16 = hash31_((i_23 + vec3(1.0, 0.0, 0.0)));
    float a_9 = mix(_e10, _e16, u_8.x);
    float _e24 = hash31_((i_23 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_23 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_8.x);
    float _e38 = hash31_((i_23 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_23 + vec3(1.0, 0.0, 1.0)));
    float c_16 = mix(_e38, _e44, u_8.x);
    float _e52 = hash31_((i_23 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_23 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_8.x);
    return mix(mix(a_9, b_7, u_8.y), mix(c_16, d_7, u_8.y), u_8.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_5 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_8 = ((q_5 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_5);
    float _e22 = vnoise3_(r_8);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_9 = ((x * 747796405u) + 2891336453u);
    uint w_4 = (((s_9 >> ((s_9 >> 28u) + 4u)) ^ s_9) * 277803737u);
    return ((w_4 >> 22u) ^ w_4);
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
    vec2 i_24 = floor(p_8);
    vec2 f_4 = fract(p_8);
    vec2 u_9 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = fh21_(i_24);
    float _e15 = fh21_((i_24 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_24 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_24 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e22, _e27, u_9.x), u_9.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_25 = floor(p_10);
    vec3 f_5 = fract(p_10);
    vec3 u_10 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = fh31_(i_25);
    float _e16 = fh31_((i_25 + vec3(1.0, 0.0, 0.0)));
    float a_10 = mix(_e10, _e16, u_10.x);
    float _e24 = fh31_((i_25 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_25 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_10.x);
    float _e38 = fh31_((i_25 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_25 + vec3(1.0, 0.0, 1.0)));
    float c_17 = mix(_e38, _e44, u_10.x);
    float _e52 = fh31_((i_25 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_25 + vec3(1.0, 1.0, 1.0)));
    float d_8 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_10, b_8, u_10.y), mix(c_17, d_8, u_10.y), u_10.z);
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
    float c_18 = cos(_e0);
    float s_10 = sin(_e0);
    return vec4(c_18, s_10, -(s_10), c_18);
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
    float amp_2 = (len * 0.2);
    float _e10 = vnoise(vec2(((u * 4.0) + seed), tq));
    float n1_ = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_ = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp_2) + ((n2_ * amp_2) * 0.38)) + ((n3_ * amp_2) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_1 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_1));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_11 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_11, seed_1, tq_1);
    float off_2 = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_11 * len_1));
    float d_9 = length(vec2(off_2, along));
    float w_5 = (wid * (1.0 - (0.75 * u_11)));
    float core = exp(-(pow((d_9 / w_5), 2.0)));
    float g = (1.0 / (1.0 + pow((d_9 / (w_5 * 3.0)), 2.0)));
    return vec3(core, (g * g), u_11);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_12 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_10 = length((p_14 - (a_2 + (ab_1 * u_12))));
    float ww = (w * (1.0 - (0.65 * u_12)));
    return vec2(exp(-(pow((d_10 / ww), 2.0))), (1.0 / (1.0 + pow((d_10 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_11 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_11 = ((r * cos(a_11)) - (R * 0.5));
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
    float star_1 = ((step(0.975, _e11) * exp((-(dot(f_6, f_6)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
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
    vec3 c_19 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_19, _e14, (sky_env * 0.94));
    }
    return c_19;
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
    float c_20 = cos(ang_1);
    float s_11 = sin(ang_1);
    return (((v_3 * c_20) + (cross(a_3, v_3) * s_11)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_20)));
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
    float fi_11 = float(i_3);
    float _e24 = debris_t(fi_11);
    float s_12 = (min(ft, BH_END) - _e24);
    if ((s_12 <= 0.0)) {
        Piece _e30 = pc;
        return _e30;
    }
    float _e31 = debris_angle(fi_11, seed_7);
    float _e32 = debris_r0_(fi_11, seed_7);
    bool _e33 = debris_big(fi_11, seed_7);
    float _e37 = fh21_(vec2(fi_11, (seed_7 + 5.0)));
    float _e41 = fh21_(vec2(fi_11, (seed_7 + 9.0)));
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
    float lift_2 = smoothstep(0.0, 0.45, u_13);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_13));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift_2) + vec3(0.0, (sin((lift_2 * 3.14159)) * 7.0), 0.0));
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
                float ring_1 = fract((length((px - vec2(7.5))) * 0.35));
                return (mix(vec3(0.68, 0.55, 0.34), vec3(0.5, 0.38, 0.22), step(0.5, ring_1)) * (0.9 + (0.2 * _e12)));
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
    float t0_3 = max((tc_1 - infl), 0.0);
    if ((b_9 < infl)) {
        local_9 = ((tc_1 + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_3);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_3) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_3;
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
                float r_9 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_9);
                if ((r_9 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_9 > 12.5)) {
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
                float dt_1 = clamp(((r_9 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev_1 = pp;
                float r2_ = (r_9 * r_9);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_9))) * dt_1)));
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
                float s0_ = dot(prev_1, n_1);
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
                    vec3 x_8 = mix(prev_1, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_8);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_8, e1_), dot(x_8, e2_));
                        float rot_2 = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_9 = vec2(((dx.x * cos(rot_2)) - (dx.y * sin(rot_2))), ((dx.x * sin(rot_2)) + (dx.y * cos(rot_2))));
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
    vec3 i_26 = floor(p_15);
    vec3 f_7 = (p_15 - i_26);
    vec3 u_14 = (((f_7 * f_7) * f_7) * ((f_7 * ((f_7 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_26);
    float n000_ = dot(_e15, f_7);
    vec3 _e22 = grad3_((i_26 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_7 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_26 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_7 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_26 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_7 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_26 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_7 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_26 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_7 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_26 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_7 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_26 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_7 - vec3(1.0, 1.0, 1.0)));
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
    vec2 i_27 = floor(p_17);
    vec2 f_8 = (p_17 - i_27);
    vec2 u_15 = (((f_8 * f_8) * f_8) * ((f_8 * ((f_8 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_27);
    float a_12 = dot(_e15, f_8);
    vec2 _e21 = grad2_((i_27 + vec2(1.0, 0.0)));
    float b_10 = dot(_e21, (f_8 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_27 + vec2(0.0, 1.0)));
    float c_21 = dot(_e31, (f_8 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_27 + vec2(1.0, 1.0)));
    float d_12 = dot(_e41, (f_8 - vec2(1.0, 1.0)));
    return ((mix(mix(a_12, b_10, u_15.x), mix(c_21, d_12, u_15.x), u_15.y) * 0.9) + 0.5);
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
    uint i_28 = uint(fi_4);
    uint s_13 = uint(seed_11);
    float _e5 = mh(i_28, s_13, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_28, s_13, 6u);
        uint c_22 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_22, s_13, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_22, s_13, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_28, s_13, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_28, s_13, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_22, s_13, 3u);
        float _e54 = mh(i_28, s_13, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_28, s_13, 1u);
    float a_13 = (_e60 * TAU);
    float _e65 = mh(i_28, s_13, 2u);
    float r_10 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_28, s_13, 3u);
    return vec3((cos(a_13) * r_10), (sin(a_13) * r_10), (2.5 + (9.5 * _e75)));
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
    float den = (l2_1 - (rab * rab));
    s_1 = clamp(((den > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_6 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_6) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_6) - (a_5 + (ab_2 * _e37)))), t_6, _e42);
}

vec4 pk_emitter(int i_8, float seed_16) {
    uint s_14 = uint(seed_16);
    float side = (((i_8 % 2) == 1) ? 1.0 : -1.0);
    float _e10 = wing_a();
    float _e26 = mh(uint(i_8), s_14, 31u);
    float a_14 = (((_e10 + 3.1415927) + (((side * float(((i_8 + 1) / 2))) * TAU) / 7.0)) + ((_e26 - 0.5) * 0.5));
    float _e35 = mh(uint(i_8), s_14, 32u);
    float r_11 = (PK_SRC_R * (0.8 + (0.4 * _e35)));
    float _e50 = mh(uint(i_8), s_14, 33u);
    float t_7 = ((PK_IGN0_ + ((2.3999999 * float(i_8)) / 6.0)) + ((_e50 - 0.5) * 0.12));
    vec3 _e56 = target_pos();
    return vec4((_e56.x + (cos(a_14) * r_11)), (_e56.y - 2.0), (_e56.z + (sin(a_14) * r_11)), t_7);
}

vec2 pk_crack(int i_9, float seed_17) {
    uint s_15 = uint(seed_17);
    float _e6 = mh(uint(i_9), s_15, 21u);
    float _e16 = mh(99u, s_15, 22u);
    float a_15 = ((((float(i_9) + (0.7 * _e6)) * TAU) / 12.0) + (_e16 * TAU));
    float _e22 = mh(uint(i_9), s_15, 23u);
    return vec2(a_15, (110.0 + (50.0 * _e22)));
}

float pk_crack_off(int i_10, int j, float seed_18) {
    float _e9 = mh(uint(((i_10 * 32) + j)), uint(seed_18), 24u);
    return ((j == 0) ? 0.0 : ((_e9 - 0.5) * 0.12));
}

float pk_depth0_(float r_4) {
    if ((r_4 < PK_SHAFT)) {
        return PK_SHAFT_D;
    }
    if ((r_4 < PK_FLOOR)) {
        return (PK_WALL_D + ((PK_SAG * (PK_FLOOR - r_4)) / 105.0));
    }
    float u_16 = clamp(((r_4 - PK_FLOOR) / 95.0), 0.0, 1.0);
    return (PK_WALL_D * (1.0 - (u_16 * u_16)));
}

float pk_vol(float r_5) {
    float v_6 = 0.0;
    float rs_3 = min(r_5, PK_SHAFT);
    v_6 = (((3.1415927 * rs_3) * rs_3) * PK_SHAFT_D);
    if ((r_5 > PK_SHAFT)) {
        float rf = min(r_5, PK_FLOOR);
        float _e15 = v_6;
        v_6 = (_e15 + (TAU * ((((PK_WALL_D + (0.1904762 * PK_FLOOR)) * ((rf * rf) - 1600.0)) * 0.5) - ((0.1904762 * (((rf * rf) * rf) - 64000.0)) / 3.0))));
    }
    if ((r_5 > PK_FLOOR)) {
        float u_17 = min(((r_5 - PK_FLOOR) / 95.0), 1.0);
        float _e44 = v_6;
        v_6 = (_e44 + ((376.99112 * 95.0) * ((PK_FLOOR * (u_17 - (((u_17 * u_17) * u_17) / 3.0))) + (95.0 * (((u_17 * u_17) * 0.5) - ((((u_17 * u_17) * u_17) * u_17) * 0.25))))));
    }
    float _e67 = v_6;
    return _e67;
}

float pk_dig_t(float r_6) {
    float rc_2 = min(r_6, PK_CORE);
    float _e9 = pk_vol(rc_2);
    float core_1 = (11.0 + (((((3.1415927 * rc_2) * rc_2) * PK_ABOVE) + _e9) / PK_RATE));
    if ((r_6 <= PK_CORE)) {
        return core_1;
    }
    float _e18 = pk_vol(r_6);
    float _e20 = pk_vol(PK_CORE);
    return ((core_1 + 3.4043806) + ((_e18 - _e20) / PK_RATE));
}

float pk_open(vec2 rel2_, float r_7, float time_1, float seed_19) {
    float ang_4 = atan(rel2_.y, rel2_.x);
    float _e17 = gnoise2_(((vec2(cos(ang_4), sin(ang_4)) * 4.4) + vec2((seed_19 * 0.37), 11.0)));
    float w_7 = (_e17 - 0.5);
    float _e25 = gnoise2_(((rel2_ * 0.06) + vec2(seed_19, 3.0)));
    float rag = (_e25 - 0.5);
    float edge_1 = ((PK_BOWL * (1.0 + (0.14 * w_7))) + (10.0 * rag));
    float inside = (1.0 - smoothstep((edge_1 - 8.0), (edge_1 + 2.0), r_7));
    float _e49 = pk_dig_t(max((r_7 + (14.0 * rag)), 0.0));
    float front = (time_1 - _e49);
    return (inside * smoothstep(0.0, 0.8, front));
}

float pk_shock_r(float t_1) {
    return (90.0 + (820.0 * (1.0 - exp((-(t_1) * 0.55)))));
}

float pk_pop_r(float t_2) {
    return (30.0 + (540.0 * (1.0 - exp((-(t_2) * 0.6)))));
}

float pk_crack_front(float t_3) {
    float q_10 = (max((t_3 - PK_CRACK_T), 0.0) * 4.0);
    return (((floor(q_10) + smoothstep(0.0, 0.35, fract(q_10))) / 4.0) * PK_CRACK_V);
}

float pk_occ(float t_4, float scene_len_1, bool sky_1, bool cloud) {
    bool local_18 = false;
    if (!(sky_1)) {
        local_18 = (t_4 < scene_len_1);
    } else {
        local_18 = true;
    }
    bool _e12 = local_18;
    return (_e12 ? 1.0 : (cloud ? 0.5 : 0.0));
}

vec3 pk_ring(vec3 rd_3, vec3 C, vec3 e1_1, vec3 e2_1, float R_1) {
    vec3 X = vec3(0.0);
    vec3 n_6 = cross(e1_1, e2_1);
    X = ((rd_3 * max(dot(C, rd_3), 0.0)) - C);
    float dn = dot(rd_3, n_6);
    if ((abs(dn) > 0.08)) {
        float tp = (dot(C, n_6) / dn);
        if ((tp > 0.0)) {
            X = ((rd_3 * tp) - C);
        }
    }
    vec3 _e22 = X;
    vec3 _e24 = X;
    float a_16 = atan(dot(_e22, e2_1), dot(_e24, e1_1));
    vec3 P_1 = (C + (((e1_1 * cos(a_16)) + (e2_1 * sin(a_16))) * R_1));
    float tq_2 = max(dot(P_1, rd_3), 0.0);
    return vec3(length((P_1 - (rd_3 * tq_2))), tq_2, a_16);
}

vec3 pk_heat(float h) {
    vec3 c_11 = vec3(0.0);
    c_11 = mix(vec3(0.02, 0.05, 0.45), vec3(0.12, 0.45, 3.0), smoothstep(0.0, 0.35, h));
    vec3 _e14 = c_11;
    c_11 = mix(_e14, vec3(0.7, 2.8, 5.2), smoothstep(0.3, 0.7, h));
    vec3 _e23 = c_11;
    return mix(_e23, vec3(6.5, 7.8, 9.5), smoothstep(0.65, 1.0, h));
}

vec3 pk_band(vec3 rd_4, vec3 C_1, vec3 e1_2, vec3 e2_2, float R_2, float w_3) {
    vec3 n_7 = cross(e1_2, e2_2);
    float dn_1 = dot(rd_4, n_7);
    float tp_1 = (dot(C_1, n_7) / ((abs(dn_1) < 0.0001) ? 0.0001 : dn_1));
    if ((tp_1 <= 0.0)) {
        return vec3(0.0);
    }
    vec3 X_2 = ((rd_4 * tp_1) - C_1);
    float ww_1 = (max(w_3, (tp_1 * 0.0013)) / max(abs(dn_1), 0.12));
    return vec3((exp(-(pow(((length(X_2) - R_2) / ww_1), 2.0))) * (w_3 / max(w_3, (tp_1 * 0.0013)))), tp_1, atan(dot(X_2, e2_2), dot(X_2, e1_2)));
}

float pk_hex(vec2 p_19, float a_6) {
    vec2 q_3 = vec2(0.0);
    vec3 k_7 = vec3(-0.8660254, 0.5, 0.57735026);
    q_3 = abs(p_19);
    vec2 _e8 = q_3;
    vec2 _e10 = q_3;
    q_3 = (_e8 - ((2.0 * min(dot(k_7.xy, _e10), 0.0)) * k_7.xy));
    vec2 _e19 = q_3;
    float _e21 = q_3.x;
    q_3 = (_e19 - vec2(clamp(_e21, (-(k_7.z) * a_6), (k_7.z * a_6)), a_6));
    vec2 _e30 = q_3;
    float _e33 = q_3.y;
    return (length(_e30) * sign(_e33));
}

vec2 pk_fold(vec2 p_20, float n_2, float off) {
    float s_16 = (TAU / n_2);
    float a_17 = (atan(p_20.y, p_20.x) - off);
    float b_11 = (a_17 - (s_16 * floor(((a_17 / s_16) + 0.5))));
    return (vec2(cos(b_11), sin(b_11)) * length(p_20));
}

float pk_cone(vec3 p_21, vec3 a_7, vec3 b_4, float ra, float rb) {
    vec3 pa_1 = (p_21 - a_7);
    vec3 ba = (b_4 - a_7);
    float h_6 = clamp((dot(pa_1, ba) / dot(ba, ba)), 0.0, 1.0);
    return (length((pa_1 - (ba * h_6))) - mix(ra, rb, h_6));
}

float pk_shaft_a(float y) {
    float u_18 = clamp(((y - PK_T0_) / 272.0), 0.0, 1.0);
    return mix(46.0, 19.0, (u_18 * (0.55 + (0.45 * u_18))));
}

vec2 pk_tsdf(vec3 p_22) {
    float d_3 = 0.0;
    float m_1 = 0.0;
    float y_1 = p_22.y;
    float pa_2 = ((mix(76.0, 60.0, clamp((y_1 / PK_T0_), 0.0, 1.0)) - (7.0 * smoothstep(20.0, 22.0, y_1))) - (6.0 * smoothstep(42.0, 44.0, y_1)));
    float _e21 = pk_hex(p_22.xz, pa_2);
    d_3 = max((_e21 * 0.9), max((-60.0 - y_1), (y_1 - PK_T0_)));
    float ti = clamp(floor(((y_1 - PK_T0_) / PK_TIER)), 0.0, 5.0);
    float tt = (((y_1 - PK_T0_) / PK_TIER) - ti);
    float _e46 = pk_shaft_a(y_1);
    float a_18 = (_e46 * (1.04 - (0.08 * tt)));
    float tw = (((ti - (2.0 * floor((ti * 0.5)))) > 0.5) ? 0.5235988 : 0.0);
    vec2 pr = vec2(((cos(tw) * p_22.x) + (sin(tw) * p_22.z)), ((-(sin(tw)) * p_22.x) + (cos(tw) * p_22.z)));
    float _e79 = d_3;
    float _e80 = pk_hex(pr, a_18);
    d_3 = min(_e79, max(_e80, max((62.0 - y_1), (y_1 - PK_T1_))));
    float yj = (PK_T0_ + (clamp(roundEven(((y_1 - PK_T0_) / PK_TIER)), 1.0, 5.0) * PK_TIER));
    float _e102 = pk_shaft_a(yj);
    float dc = max(((length(p_22.xz) - (_e102 * 1.12)) - 5.0), (abs(((y_1 - yj) + 1.0)) - 3.5));
    float _e115 = d_3;
    if ((dc < _e115)) {
        d_3 = dc;
        m_1 = 1.0;
    }
    vec2 _e120 = pk_fold(pr, 6.0, 0.0);
    float dr_1 = max(max((abs(_e120.y) - 1.8), ((_e120.x - (a_18 * 1.1547)) - 3.5)), max((PK_T0_ - y_1), ((y_1 - PK_T1_) + 30.0)));
    float _e140 = d_3;
    if ((dr_1 < _e140)) {
        d_3 = dr_1;
        m_1 = 1.0;
    }
    vec2 _e146 = pk_fold(p_22.xz, 3.0, 0.0);
    float df = max(max((abs(_e146.y) - 4.5), (((_e146.x + (0.38 * y_1)) - 104.0) * 0.935)), max((-60.0 - y_1), (y_1 - 236.0)));
    float _e166 = d_3;
    if ((df < _e166)) {
        d_3 = df;
        m_1 = 3.0;
    }
    float _e170 = pk_heap_g;
    if ((_e170 > 0.0)) {
        float rr = length(p_22.xz);
        float _e178 = pk_lift_g;
        float yg = ((y_1 - PK_TOWER_H) + _e178);
        float _e181 = pk_heap_g;
        float _e207 = gnoise2_((p_22.xz * 0.09));
        float hh = (((_e181 * ((16.0 * exp(-(pow(((rr - 82.0) / 26.0), 2.0)))) + (7.0 * exp(-(pow(((rr - 112.0) / 14.0), 2.0)))))) * (0.6 + (0.8 * _e207))) - 2.0);
        float dm = max(((yg - hh) * 0.45), ((rr - PK_TB) + 2.0));
        float _e223 = d_3;
        if ((dm < _e223)) {
            d_3 = dm;
            m_1 = 6.0;
        }
    }
    if ((y_1 > 312.0)) {
        float _e230 = pk_hex(p_22.xz, 14.0);
        float dn_2 = max(_e230, max((332.0 - y_1), (y_1 - 360.0)));
        float dh = max((abs((y_1 - 352.0)) - 2.2), (abs((length(p_22.xz) - 31.0)) - 9.0));
        vec2 _e253 = pk_fold(p_22.xz, 4.0, 0.7853982);
        vec3 qc = vec3(_e253.x, y_1, _e253.y);
        float _e267 = pk_cone(qc, vec3(15.0, 346.0, 0.0), vec3(37.0, 380.0, 0.0), 6.0, 4.0);
        float _e278 = pk_cone(qc, vec3(37.0, 380.0, 0.0), vec3(13.0, 416.0, 0.0), 4.0, 1.2);
        float dk = min(_e267, _e278);
        float _e290 = pk_cone(p_22, vec3(0.0, 352.0, 0.0), vec3(0.0, 420.0, 0.0), 5.0, 0.8);
        float dcr = min(min(dn_2, dh), min(dk, _e290));
        float _e294 = d_3;
        if ((dcr < _e294)) {
            d_3 = dcr;
            m_1 = 2.0;
        }
        float de = (length((p_22 - vec3(0.0, 397.0, 0.0))) - 8.5);
        float _e305 = d_3;
        if ((de < _e305)) {
            d_3 = de;
            m_1 = 5.0;
        }
    }
    float _e308 = d_3;
    float _e309 = m_1;
    return vec2(_e308, _e309);
}

vec3 pk_tlocal(vec3 X_1, vec3 S, float lift, vec2 lean, float rot) {
    vec3 rel = (X_1 - S);
    vec2 xz = (rel.xz - (lean * rel.y));
    float c_23 = cos(rot);
    float s_17 = sin(rot);
    return vec3(((c_23 * xz.x) - (s_17 * xz.y)), ((rel.y + PK_TOWER_H) - lift), ((s_17 * xz.x) + (c_23 * xz.y)));
}

vec2 pk_tower(vec3 S_1, float lift_1, vec2 lean_1, float rot_1, vec3 rd_5, float tmax) {
    float t0_ = 0.0;
    float t1_ = 0.0;
    float t_5 = 0.0;
    int k_3 = 0;
    vec2 o_4 = (-(S_1.xz) + (lean_1 * S_1.y));
    vec2 v_7 = (rd_5.xz - (lean_1 * rd_5.y));
    float a_19 = max(dot(v_7, v_7), 1e-8);
    float b_12 = dot(o_4, v_7);
    float disc = ((b_12 * b_12) - (a_19 * (dot(o_4, o_4) - 18496.0)));
    if ((disc <= 0.0)) {
        return vec2(-1.0);
    }
    t0_ = ((-(b_12) - sqrt(disc)) / a_19);
    t1_ = ((-(b_12) + sqrt(disc)) / a_19);
    float ylo = (S_1.y - 30.0);
    float yhi = ((S_1.y + lift_1) + 2.0);
    if ((abs(rd_5.y) > 1e-5)) {
        float _e50 = t0_;
        t0_ = max(_e50, min((ylo / rd_5.y), (yhi / rd_5.y)));
        float _e57 = t1_;
        t1_ = min(_e57, max((ylo / rd_5.y), (yhi / rd_5.y)));
    }
    float _e64 = t0_;
    t0_ = max(_e64, 0.0);
    float _e67 = t1_;
    t1_ = min(_e67, tmax);
    float _e69 = t1_;
    float _e70 = t0_;
    if ((_e69 <= _e70)) {
        return vec2(-1.0);
    }
    float _e74 = t0_;
    t_5 = _e74;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e103 = k_3;
            k_3 = (_e103 + 1);
        }
        loop_init_2 = false;
        int _e78 = k_3;
        if ((_e78 < 80)) {
        } else {
            break;
        }
        {
            float _e81 = t_5;
            vec3 _e83 = pk_tlocal((rd_5 * _e81), S_1, lift_1, lean_1, rot_1);
            vec2 _e84 = pk_tsdf(_e83);
            float _e86 = t_5;
            if ((_e84.x < max(0.05, (_e86 * 0.0009)))) {
                float _e92 = t_5;
                return vec2(_e92, _e84.y);
            }
            float _e95 = t_5;
            t_5 = (_e95 + (_e84.x * 0.8));
            float _e100 = t_5;
            float _e101 = t1_;
            if ((_e100 > _e101)) {
                break;
            }
        }
    }
    return vec2(-1.0);
}

vec3 pk_tnormal(vec3 q_4, float e) {
    vec2 k_8 = vec2(1.0, -1.0);
    vec2 _e9 = pk_tsdf((q_4 + (k_8.xyy * e)));
    vec2 _e16 = pk_tsdf((q_4 + (k_8.yyx * e)));
    vec2 _e24 = pk_tsdf((q_4 + (k_8.yxy * e)));
    vec2 _e32 = pk_tsdf((q_4 + (k_8.xxx * e)));
    return normalize(((((k_8.xyy * _e9.x) + (k_8.yyx * _e16.x)) + (k_8.yxy * _e24.x)) + (k_8.xxx * _e32.x)));
}

float pk_ease(float a_8, float b_5, float x_6) {
    float y_2 = (1.0 - clamp(x_6, 0.0, 1.0));
    return mix(a_8, b_5, (1.0 - (y_2 * y_2)));
}

float pk_jolt(float s_2, float at, float k_4) {
    return ((s_2 > at) ? exp((-((s_2 - at)) * k_4)) : 0.0);
}

vec2 pk_rise(float s_3) {
    float h_1 = 0.162;
    if ((s_3 <= 0.0)) {
        return vec2(0.0);
    }
    if ((s_3 < 0.12)) {
        float _e13 = pk_ease(0.0, 0.055, (s_3 / 0.12));
        h_1 = _e13;
    } else {
        if ((s_3 < 0.38)) {
            h_1 = mix(0.055, 0.066, ((s_3 - 0.12) / 0.26));
        } else {
            if ((s_3 < 0.45)) {
                float _e31 = pk_ease(0.066, 0.104, ((s_3 - 0.38) / 0.07));
                h_1 = _e31;
            } else {
                if ((s_3 < 0.52)) {
                    h_1 = mix(0.104, 0.097, smoothstep(0.45, 0.52, s_3));
                } else {
                    if ((s_3 < 0.76)) {
                        h_1 = mix(0.097, 0.118, ((s_3 - 0.52) / 0.24));
                    } else {
                        if ((s_3 < 0.82)) {
                            float _e57 = pk_ease(0.118, 0.17, ((s_3 - 0.76) / 0.06));
                            h_1 = _e57;
                        } else {
                            if ((s_3 < 0.9)) {
                                h_1 = mix(0.17, 0.162, smoothstep(0.82, 0.9, s_3));
                            } else {
                                if ((s_3 >= PK_STRUGGLE)) {
                                    float x_9 = ((s_3 - PK_STRUGGLE) / PK_THRUST);
                                    if ((x_9 < 1.0)) {
                                        h_1 = mix(0.162, 1.035, (1.0 - pow((1.0 - x_9), 2.4)));
                                    } else {
                                        float y_3 = clamp((((x_9 - 1.0) * PK_THRUST) / 0.34999996), 0.0, 1.0);
                                        h_1 = (mix(1.035, 1.0, y_3) + ((0.008 * sin((y_3 * 9.0))) * (1.0 - y_3)));
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    float strain = (smoothstep(0.88, PK_STRUGGLE, s_3) * float((s_3 < PK_STRUGGLE)));
    float _e116 = pk_jolt(s_3, 0.0, 8.0);
    float _e122 = pk_jolt(s_3, 0.38, 10.0);
    float _e128 = pk_jolt(s_3, 0.45, 9.0);
    float _e134 = pk_jolt(s_3, 0.76, 10.0);
    float _e140 = pk_jolt(s_3, 0.82, 9.0);
    float _e149 = pk_jolt(s_3, PK_STRUGGLE, 2.6);
    float sh = ((((((((0.35 * float((s_3 < PK_STRUGGLE))) + (2.2 * _e116)) + (1.4 * _e122)) + (1.6 * _e128)) + (1.8 * _e134)) + (1.5 * _e140)) + (1.6 * strain)) + (3.2 * _e149));
    float _e153 = h_1;
    return vec2(_e153, sh);
}

float pk_lead(float et, float fi_9) {
    if ((et <= 0.0)) {
        return 0.0;
    }
    if ((et < PK_CREEP)) {
        float q_11 = (et / PK_CREEP);
        float w_8 = (q_11 + (0.035 * sin(((q_11 * 11.0) + (fi_9 * 2.3)))));
        float st = ((floor((w_8 * 14.0)) + smoothstep(0.0, 0.3, fract((w_8 * 14.0)))) / 14.0);
        return (0.36 * pow(clamp(st, 0.0, 1.0), 1.35));
    }
    float x_10 = clamp(((et - PK_CREEP) / 0.13999999), 0.0, 1.0);
    return (0.36 + ((0.64 * x_10) * (0.7 + (0.3 * x_10))));
}

float pk_jg(float x_7, uint so) {
    uint i_29 = uint((int(floor(x_7)) + 4096));
    uint _e8 = pcg((i_29 ^ so));
    uint _e13 = pcg(((i_29 + 1u) ^ so));
    return ((mix(float(_e8), float(_e13), fract(x_7)) * 4.656613e-10) - 1.0);
}

vec3 pk_bolt(vec3 rd_6, vec3 A, vec3 B, float head, uint s_4, int n_3, float amp, float jit, float rc, float time_2, float scene_len_2, bool sky_2, bool cloud_1) {
    bool local_19 = false;
    vec3 cprev = vec3(0.0);
    vec3 prev = vec3(0.0);
    float best = 1000000000.0;
    float bt = 0.0;
    float bu = 0.0;
    int c_12 = 1;
    vec2 o_1 = vec2(0.0);
    int j_1 = 0;
    vec2 o_2 = vec2(0.0);
    vec3 P = vec3(0.0);
    vec3 AB = (B - A);
    float L_1 = max(length(AB), 0.001);
    vec3 D = (AB / vec3(L_1));
    vec3 _e21 = ray_seg(rd_6, A, (A + (AB * head)));
    float wc = max(rc, (_e21.y * 0.0013));
    float margin = (((L_1 * amp) * 0.13) + (wc * 30.0));
    if (!((head <= 0.0))) {
        local_19 = (_e21.x > margin);
    } else {
        local_19 = true;
    }
    bool _e40 = local_19;
    if (_e40) {
        return vec3(0.0);
    }
    vec3 e1_3 = normalize(cross(D, ((abs(D.y) > 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))));
    vec3 e2_3 = cross(D, e1_3);
    uint _e61 = pcg((s_4 ^ 2654435769u));
    uint _e62 = pcg(_e61);
    uint _e63 = pcg(_e62);
    uint _e64 = pcg(_e63);
    uint _e65 = pcg(_e64);
    uint _e66 = pcg(_e65);
    uint _e67 = pcg(_e66);
    uint _e68 = pcg(_e67);
    uint _e74 = pcg((s_4 ^ uint(int((time_2 * 24.0)))));
    float fn = float(n_3);
    int nc = ((n_3 + 3) / 4);
    float fnc = (float(n_3) / 4.0);
    float fine = ((L_1 * amp) * 0.05);
    cprev = A;
    prev = A;
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e303 = c_12;
            c_12 = (_e303 + 1);
        }
        loop_init_3 = false;
        int _e96 = c_12;
        if ((_e96 <= nc)) {
        } else {
            break;
        }
        {
            int _e98 = c_12;
            int j0_ = ((_e98 - 1) * 4);
            int _e103 = c_12;
            int j1_ = min((_e103 * 4), n_3);
            float cu0_ = (float(j0_) / fn);
            if ((cu0_ >= head)) {
                break;
            }
            float cu = (float(j1_) / fn);
            float cenv = sqrt(max(sin((cu * 3.1415927)), 0.0));
            float _e121 = pk_jg(((cu * fnc) * 0.5), _e61);
            float _e125 = pk_jg(((cu * fnc) * 0.5), _e62);
            float _e130 = pk_jg((cu * fnc), _e63);
            float _e132 = pk_jg((cu * fnc), _e64);
            vec2 co = ((vec2(_e121, _e125) * 0.065) + (vec2(_e130, _e132) * 0.035));
            vec3 CP = ((A + (AB * cu)) + (((e1_3 * co.x) + (e2_3 * co.y)) * ((L_1 * amp) * cenv)));
            vec3 _e148 = cprev;
            vec3 _e149 = ray_seg(rd_6, _e148, CP);
            cprev = CP;
            if ((_e149.x > (fine + (max(rc, (_e149.y * 0.0013)) * 40.0)))) {
                if ((cu > head)) {
                    break;
                }
                float x_11 = (cu * fn);
                float _e163 = pk_jg((x_11 * 0.5), _e65);
                float _e166 = pk_jg((x_11 * 0.5), _e66);
                float _e171 = pk_jg(x_11, _e67);
                float _e172 = pk_jg(x_11, _e68);
                o_1 = ((co + (vec2(_e163, _e166) * 0.018)) + (vec2(_e171, _e172) * 0.009));
                vec2 _e178 = o_1;
                float _e179 = pk_jg(x_11, _e74);
                float _e182 = pk_jg(x_11, (_e74 ^ 85u));
                o_1 = (_e178 + ((vec2(_e179, _e182) * 0.0035) * jit));
                float _e191 = o_1.x;
                float _e194 = o_1.y;
                prev = ((A + (AB * cu)) + (((e1_3 * _e191) + (e2_3 * _e194)) * ((L_1 * amp) * cenv)));
                continue;
            }
            j_1 = (j0_ + 1);
            bool loop_init_4 = true;
            while(true) {
                if (!loop_init_4) {
                    int _e300 = j_1;
                    j_1 = (_e300 + 1);
                }
                loop_init_4 = false;
                int _e204 = j_1;
                if ((_e204 <= j1_)) {
                } else {
                    break;
                }
                {
                    int _e206 = j_1;
                    float u0_ = (float((_e206 - 1)) / fn);
                    if ((u0_ >= head)) {
                        break;
                    }
                    int _e212 = j_1;
                    float u_19 = (float(_e212) / fn);
                    float env = sqrt(max(sin((u_19 * 3.1415927)), 0.0));
                    float x_12 = (u_19 * fn);
                    float _e225 = pk_jg(((u_19 * fnc) * 0.5), _e61);
                    float _e229 = pk_jg(((u_19 * fnc) * 0.5), _e62);
                    float _e234 = pk_jg((u_19 * fnc), _e63);
                    float _e236 = pk_jg((u_19 * fnc), _e64);
                    float _e243 = pk_jg((x_12 * 0.5), _e65);
                    float _e246 = pk_jg((x_12 * 0.5), _e66);
                    float _e251 = pk_jg(x_12, _e67);
                    float _e252 = pk_jg(x_12, _e68);
                    o_2 = ((((vec2(_e225, _e229) * 0.065) + (vec2(_e234, _e236) * 0.035)) + (vec2(_e243, _e246) * 0.018)) + (vec2(_e251, _e252) * 0.009));
                    vec2 _e258 = o_2;
                    float _e259 = pk_jg(x_12, _e74);
                    float _e262 = pk_jg(x_12, (_e74 ^ 85u));
                    o_2 = (_e258 + ((vec2(_e259, _e262) * 0.0035) * jit));
                    float _e271 = o_2.x;
                    float _e274 = o_2.y;
                    P = ((A + (AB * u_19)) + (((e1_3 * _e271) + (e2_3 * _e274)) * ((L_1 * amp) * env)));
                    if ((u_19 > head)) {
                        vec3 _e283 = prev;
                        vec3 _e284 = P;
                        P = mix(_e283, _e284, ((head - u0_) * fn));
                    }
                    vec3 _e288 = prev;
                    vec3 _e289 = P;
                    vec3 _e290 = ray_seg(rd_6, _e288, _e289);
                    float _e292 = best;
                    if ((_e290.x < _e292)) {
                        best = _e290.x;
                        bt = _e290.y;
                        bu = mix(u0_, min(u_19, head), _e290.z);
                    }
                    vec3 _e299 = P;
                    prev = _e299;
                }
            }
        }
    }
    float _e306 = best;
    if ((_e306 > 100000000.0)) {
        return vec3(0.0);
    }
    float _e311 = bt;
    float w_9 = max(rc, (_e311 * 0.0013));
    float en = (rc / w_9);
    float _e316 = bt;
    float _e317 = pk_occ(_e316, scene_len_2, sky_2, cloud_1);
    float _e318 = best;
    float core_2 = (exp(-(pow((_e318 / (w_9 * 0.6)), 2.0))) * en);
    float _e327 = best;
    float _e335 = best;
    float glow_2 = ((((exp((-(_e327) / (w_9 * 3.5))) * 0.55) + (exp((-(_e335) / (w_9 * 14.0))) * 0.12)) * en) * (1.0 - smoothstep(0.4, 1.0, (_e21.x / margin))));
    float _e355 = bu;
    return vec3((core_2 * _e317), (glow_2 * _e317), _e355);
}

vec3 pk_bolt_at(vec3 A_1, vec3 B_1, float u_6, uint s_5, int n_4, float amp_1) {
    vec3 AB_1 = (B_1 - A_1);
    float L_2 = max(length(AB_1), 0.001);
    vec3 D_1 = (AB_1 / vec3(L_2));
    vec3 e1_4 = normalize(cross(D_1, ((abs(D_1.y) > 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))));
    vec3 e2_4 = cross(D_1, e1_4);
    uint _e30 = pcg((s_5 ^ 2654435769u));
    uint _e31 = pcg(_e30);
    uint _e32 = pcg(_e31);
    uint _e33 = pcg(_e32);
    uint _e34 = pcg(_e33);
    uint _e35 = pcg(_e34);
    uint _e36 = pcg(_e35);
    uint _e37 = pcg(_e36);
    float x_13 = (u_6 * float(n_4));
    float fnc_1 = (float(n_4) / 4.0);
    float env_1 = sqrt(max(sin((u_6 * 3.1415927)), 0.0));
    float _e52 = pk_jg(((u_6 * fnc_1) * 0.5), _e30);
    float _e56 = pk_jg(((u_6 * fnc_1) * 0.5), _e31);
    float _e61 = pk_jg((u_6 * fnc_1), _e32);
    float _e63 = pk_jg((u_6 * fnc_1), _e33);
    float _e70 = pk_jg((x_13 * 0.5), _e34);
    float _e73 = pk_jg((x_13 * 0.5), _e35);
    float _e78 = pk_jg(x_13, _e36);
    float _e79 = pk_jg(x_13, _e37);
    vec2 o_5 = ((((vec2(_e52, _e56) * 0.065) + (vec2(_e61, _e63) * 0.035)) + (vec2(_e70, _e73) * 0.018)) + (vec2(_e78, _e79) * 0.009));
    return ((A_1 + (AB_1 * u_6)) + (((e1_4 * o_5.x) + (e2_4 * o_5.y)) * ((L_2 * amp_1) * env_1)));
}

float pk_bolt_light(float et_1, int i_11, float seed_20, float time_3) {
    bool local_20 = false;
    if ((et_1 <= 0.0)) {
        return 0.0;
    }
    float tc_2 = (et_1 - PK_SHOOT);
    if ((tc_2 < 0.0)) {
        return (0.12 + (0.25 * smoothstep(0.95, PK_SHOOT, et_1)));
    }
    uint s_18 = (uint(seed_20) + (uint(i_11) * 977u));
    float _e27 = mh(uint((time_3 * 30.0)), s_18, 51u);
    float fl = (0.72 + (0.28 * _e27));
    float b_13 = floor((time_3 * 4.0));
    float _e46 = mh(uint(b_13), s_18, 52u);
    if ((_e46 > 0.72)) {
        local_20 = (tc_2 > 0.6);
    } else {
        local_20 = false;
    }
    bool _e54 = local_20;
    float rs_4 = (_e54 ? (exp((-(fract((time_3 * 4.0))) * 7.0)) * 2.2) : 0.0);
    float _e62 = mh(uint(i_11), uint(seed_20), 34u);
    float ct = ((time_3 - PK_CUT) - (0.08 * _e62));
    float _e70 = mh(uint((time_3 * 22.0)), s_18, 53u);
    float end = ((ct > 0.0) ? ((step(0.45, _e70) * (1.0 + (1.5 * exp((-(ct) * 12.0))))) * (1.0 - smoothstep(0.05, PK_DRAIN, ct))) : 1.0);
    return (((fl + rs_4) + (7.0 * exp((-(tc_2) * 9.0)))) * end);
}

vec4 pk_dust(vec3 rd_7, vec3 F, float s_6, float sb, float fi_10, float seed_21, float tmax_1, vec2 px_2, vec3 amb, vec3 glow, float time_4) {
    float t0_1 = 0.0;
    float t1_1 = 0.0;
    float T = 1.0;
    vec3 acc_1 = vec3(0.0);
    int k_5 = 0;
    float d_4 = 0.0;
    bool local_21 = false;
    float tb_1 = (s_6 - PK_STRUGGLE);
    bool up = (tb_1 > 0.0);
    float _e17 = pk_jolt(s_6, 0.0, 2.0);
    float _e20 = pk_jolt(s_6, 0.45, 2.5);
    float _e24 = pk_jolt(s_6, 0.82, 2.5);
    float vent = (0.6 * ((_e17 + _e20) + _e24));
    float Rf = (up ? (90.0 + (120.0 * (1.0 - exp((-(tb_1) * 0.5))))) : ((14.0 + (40.0 * sb)) + (50.0 * clamp((s_6 / PK_STRUGGLE), 0.0, 1.0))));
    float Hf = (up ? (80.0 + (90.0 * (1.0 - exp((-(tb_1) * 0.55))))) : ((10.0 + (14.0 * sb)) + (36.0 * clamp((s_6 / PK_STRUGGLE), 0.0, 1.0))));
    float af = ((up ? (1.15 - (0.5 * smoothstep(2.0, 14.0, tb_1))) : (((0.3 * sb) + (0.45 * clamp((s_6 * 2.0), 0.0, 1.0))) + vent)) * (1.0 - smoothstep(21.65, PK_END, time_4)));
    float Rs = (60.0 + (340.0 * (1.0 - exp((-(tb_1) * 0.9)))));
    float aS = (26.0 + (75.0 * (1.0 - exp((-(tb_1) * 0.7)))));
    float as = (up ? exp((-(tb_1) / 3.5)) : 0.0);
    float as2_ = (as * smoothstep(0.04, 0.12, as));
    float Hc = (40.0 + (430.0 * (1.0 - exp((-(tb_1) * 1.4)))));
    float ac = (up ? (1.2 * exp((-(max((tb_1 - 0.8), 0.0)) / 1.8))) : 0.0);
    float ac2_ = (ac * smoothstep(0.04, 0.12, ac));
    float Rb = max((Rf * 1.05), max(((as > 0.04) ? (Rs + (aS * 1.4)) : 0.0), ((ac > 0.04) ? (120.0 + (Hc * 0.3)) : 0.0)));
    float Hb = max((Hf * 1.1), max(((as > 0.04) ? (aS * 2.0) : 0.0), ((ac > 0.04) ? Hc : 0.0)));
    if ((((af + as) + ac) < 0.02)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    vec2 v_8 = rd_7.xz;
    float a_20 = max(dot(v_8, v_8), 1e-8);
    float b_14 = -(dot(v_8, F.xz));
    float c_24 = (dot(F.xz, F.xz) - (Rb * Rb));
    float disc_1 = ((b_14 * b_14) - (a_20 * c_24));
    if ((disc_1 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    t0_1 = ((-(b_14) - sqrt(disc_1)) / a_20);
    t1_1 = ((-(b_14) + sqrt(disc_1)) / a_20);
    if ((abs(rd_7.y) > 1e-5)) {
        float ya = ((F.y - 2.0) / rd_7.y);
        float yb = ((F.y + Hb) / rd_7.y);
        float _e236 = t0_1;
        t0_1 = max(_e236, min(ya, yb));
        float _e239 = t1_1;
        t1_1 = min(_e239, max(ya, yb));
    }
    float _e242 = t0_1;
    t0_1 = max(_e242, 0.0);
    float _e245 = t1_1;
    t1_1 = min(_e245, tmax_1);
    float _e247 = t1_1;
    float _e248 = t0_1;
    if ((_e247 <= _e248)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e256 = t1_1;
    float _e257 = t0_1;
    float dt_2 = ((_e256 - _e257) / float(9));
    float _e266 = ign(px_2);
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e463 = k_5;
            k_5 = (_e463 + 1);
        }
        loop_init_5 = false;
        int _e269 = k_5;
        if ((_e269 < 9)) {
        } else {
            break;
        }
        {
            float _e271 = t0_1;
            int _e272 = k_5;
            vec3 q_12 = ((rd_7 * (_e271 + ((float(_e272) + _e266) * dt_2))) - F);
            float r_12 = length(q_12.xz);
            float y_4 = max(q_12.y, 0.0);
            d_4 = (af * smoothstep(1.0, 0.1, length(vec2((r_12 / Rf), (y_4 / Hf)))));
            if (up) {
                if ((abs((r_12 - Rs)) < (aS * 1.5))) {
                    local_21 = (as2_ > 0.0);
                } else {
                    local_21 = false;
                }
                bool _e303 = local_21;
                if (_e303) {
                    float _e315 = gnoise2_(vec2(((atan(q_12.z, q_12.x) * 5.0) + (fi_10 * 3.0)), (tb_1 * 0.3)));
                    float lump = (0.55 + (0.9 * _e315));
                    float aL = (aS * lump);
                    float _e321 = d_4;
                    d_4 = (_e321 + ((as2_ * smoothstep(1.0, 0.1, (length(vec2((r_12 - Rs), (y_4 - (aL * 0.55)))) / aL))) * smoothstep((Rs * 0.2), (Rs * 0.75), r_12)));
                }
                float Rc = ((80.0 + (0.35 * y_4)) + (60.0 * (1.0 - exp((-(tb_1) * 1.2)))));
                float _e353 = d_4;
                d_4 = (_e353 + (((ac2_ * smoothstep(1.0, 0.2, (r_12 / Rc))) * smoothstep(Hc, (Hc * 0.5), y_4)) * (0.6 + (0.4 * smoothstep((Hc * 0.25), 0.0, y_4)))));
            }
            float _e373 = d_4;
            if ((_e373 < 0.135)) {
                continue;
            }
            vec3 nq = (((q_12 * 0.022) + vec3(((fi_10 * 17.0) + seed_21), (-(time_4) * 0.3), (fi_10 * 5.0))) - (((vec3(q_12.x, 0.0, q_12.z) * (0.005 / max(r_12, 1.0))) * time_4) * 6.0));
            float _e402 = gfbm3_(nq, 2);
            float _e403 = d_4;
            d_4 = smoothstep(0.0, 1.0, clamp((((_e403 * (0.4 + (2.2 * _e402))) - 0.35) * 2.0), 0.0, 1.0));
            float _e417 = d_4;
            if ((_e417 > 0.002)) {
                float _e420 = d_4;
                float al_1 = (1.0 - exp(((-(_e420) * 0.07) * dt_2)));
                vec3 lit_1 = (((amb * (0.3 + (1.0 * smoothstep(0.4, 0.8, _e402)))) * (0.55 + (0.45 * clamp((y_4 / max(Hf, 20.0)), 0.0, 1.0)))) + (glow * exp((-(r_12) / 70.0))));
                vec3 _e451 = acc_1;
                float _e452 = T;
                acc_1 = (_e451 + ((_e452 * al_1) * lit_1));
                float _e456 = T;
                T = (_e456 * (1.0 - al_1));
                float _e460 = T;
                if ((_e460 < 0.02)) {
                    break;
                }
            }
        }
    }
    vec3 _e466 = acc_1;
    float _e467 = T;
    return vec4(_e466, _e467);
}

vec4 pk_mushroom(vec3 rd_8, vec3 C_2, float mt, float seed_22, float tmax_2, vec2 px_3, vec3 amb_1, float time_5) {
    float t0_2 = 0.0;
    float t1_2 = 0.0;
    float T_1 = 1.0;
    vec3 acc_2 = vec3(0.0);
    int k_6 = 0;
    float d_5 = 0.0;
    float hc = (90.0 + (640.0 * (1.0 - exp((-(mt) * 0.2)))));
    float rx = (90.0 + (340.0 * (1.0 - exp((-(mt) * 0.28)))));
    float ry = (rx * 0.42);
    float Rb_1 = (rx * 1.25);
    float Hb_1 = (hc + (ry * 1.3));
    vec2 v_9 = rd_8.xz;
    float a_21 = max(dot(v_9, v_9), 1e-8);
    float b_15 = -(dot(v_9, C_2.xz));
    float c_25 = (dot(C_2.xz, C_2.xz) - (Rb_1 * Rb_1));
    float disc_2 = ((b_15 * b_15) - (a_21 * c_25));
    if ((disc_2 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    t0_2 = ((-(b_15) - sqrt(disc_2)) / a_21);
    t1_2 = ((-(b_15) + sqrt(disc_2)) / a_21);
    if ((abs(rd_8.y) > 1e-5)) {
        float ya_1 = ((C_2.y - 2.0) / rd_8.y);
        float yb_1 = ((C_2.y + Hb_1) / rd_8.y);
        float _e80 = t0_2;
        t0_2 = max(_e80, min(ya_1, yb_1));
        float _e83 = t1_2;
        t1_2 = min(_e83, max(ya_1, yb_1));
    }
    float _e86 = t0_2;
    t0_2 = max(_e86, 0.0);
    float _e89 = t1_2;
    t1_2 = min(_e89, tmax_2);
    float _e91 = t1_2;
    float _e92 = t0_2;
    if ((_e91 <= _e92)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e100 = t1_2;
    float _e101 = t0_2;
    float dt_3 = ((_e100 - _e101) / float(12));
    float _e110 = ign(px_3);
    float fresh = exp((-(mt) / 6.0));
    float fb = floor((time_5 * 9.0));
    float _e119 = fh21_(vec2(fb, seed_22));
    float flick = (step(0.8, _e119) * exp((-(mt) / 8.0)));
    float _e129 = fh21_(vec2(fb, 3.0));
    float _e138 = fh21_(vec2(fb, 5.0));
    float _e145 = fh21_(vec2(fb, 7.0));
    vec3 fq = vec3(((_e129 - 0.5) * rx), ((hc - (ry * 0.3)) + ((_e138 - 0.5) * ry)), ((_e145 - 0.5) * rx));
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e364 = k_6;
            k_6 = (_e364 + 1);
        }
        loop_init_6 = false;
        int _e152 = k_6;
        if ((_e152 < 12)) {
        } else {
            break;
        }
        {
            float _e154 = t0_2;
            int _e155 = k_6;
            vec3 q_13 = ((rd_8 * (_e154 + ((float(_e155) + _e110) * dt_3))) - C_2);
            float r_13 = length(q_13.xz);
            float y_5 = q_13.y;
            float ring_2 = length(vec2(((r_13 - (rx * 0.55)) / (rx * 0.5)), ((y_5 - hc) / ry)));
            float dome = length(vec2((r_13 / (rx * 0.75)), (((y_5 - hc) - (ry * 0.2)) / (ry * 1.1))));
            d_5 = smoothstep(1.0, 0.25, min(ring_2, dome));
            float Rs_1 = ((36.0 + (4.5 * mt)) * ((1.0 + (0.7 * exp((-(y_5) / 25.0)))) + (0.8 * smoothstep((hc - (ry * 2.5)), (hc - (ry * 0.5)), y_5))));
            float _e215 = d_5;
            d_5 = max(_e215, ((smoothstep(1.0, 0.3, (r_13 / Rs_1)) * smoothstep((hc + (ry * 0.2)), (hc - (ry * 0.6)), y_5)) * 0.9));
            float _e231 = d_5;
            if ((_e231 < 0.13)) {
                continue;
            }
            vec3 roll = (vec3(q_13.x, 0.0, q_13.z) / vec3(max(r_13, 1.0)));
            vec3 nq_1 = (((q_13 * (0.9 / rx)) + vec3(seed_22, (-(mt) * 0.35), (seed_22 * 0.7))) + ((roll * mt) * 0.15));
            float _e259 = gfbm3_((nq_1 * 3.0), 3);
            float _e260 = d_5;
            d_5 = smoothstep(0.0, 1.0, clamp((((_e260 * (0.4 + (2.2 * _e259))) - 0.35) * 2.0), 0.0, 1.0));
            float _e274 = d_5;
            if ((_e274 > 0.002)) {
                float _e277 = d_5;
                float al_2 = (1.0 - exp(((-(_e277) * (2.4 / rx)) * dt_3)));
                float under = (smoothstep((hc + (ry * 0.3)), (hc - (ry * 0.8)), y_5) * smoothstep(0.35, 0.75, (1.0 - _e259)));
                vec3 _e305 = lava_ramp((0.35 + (0.35 * (1.0 - _e259))));
                vec3 glow_3 = ((_e305 * ((exp((-(max(y_5, 0.0)) / 40.0)) * 1.4) + (under * 0.5))) * fresh);
                vec3 lit_2 = ((((amb_1 * (0.3 + (1.0 * smoothstep(0.45, 0.85, _e259)))) * (0.6 + (0.4 * clamp((((y_5 - hc) + ry) / (2.0 * ry)), 0.0, 1.0)))) + glow_3) + (((PK_ARC * flick) * exp((-(length((q_13 - fq))) / (rx * 0.35)))) * 0.6));
                vec3 _e352 = acc_2;
                float _e353 = T_1;
                acc_2 = (_e352 + ((_e353 * al_2) * lit_2));
                float _e357 = T_1;
                T_1 = (_e357 * (1.0 - al_2));
                float _e361 = T_1;
                if ((_e361 < 0.02)) {
                    break;
                }
            }
        }
    }
    vec3 _e367 = acc_2;
    float _e368 = T_1;
    return vec4(_e367, _e368);
}

vec4 planet_killer(StageIn in_1) {
    vec4 em[7] = vec4[7](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));
    float fa[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float fed = 0.0;
    float lock = 0.0;
    float blt[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float strike_fl = 0.0;
    int i_12 = 0;
    bool local_22 = false;
    vec2 off_1 = vec2(0.0);
    bool local_23 = false;
    bool local_24 = false;
    int i_13 = 0;
    bool local_25 = false;
    bool local_26 = false;
    bool local_27 = false;
    bool sky_3 = false;
    bool solid = false;
    float scene_len_3 = 0.0;
    bool local_28 = false;
    bool cloud_2 = false;
    vec3 col = vec3(0.0);
    bool local_29 = false;
    vec3 add = vec3(0.0);
    vec4 tS[7] = vec4[7](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));
    vec4 tst[7] = vec4[7](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));
    float near_t = 0.0;
    vec3 near_col = vec3(0.0);
    vec3 near_add = vec3(0.0);
    float near_a = 0.0;
    int i_14 = 0;
    bool local_30 = false;
    bool local_31 = false;
    bool local_32 = false;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    vec3 alb = vec3(0.0);
    bool local_36 = false;
    bool local_37 = false;
    bool local_38 = false;
    vec3 tc = vec3(0.0);
    float glow_1 = 0.0;
    bool local_39 = false;
    bool local_40 = false;
    vec3 em_1 = vec3(0.0);
    bool local_41 = false;
    int order[7] = int[7](0, 0, 0, 0, 0, 0, 0);
    int i_15 = 0;
    int i_16 = 0;
    int j_2 = 0;
    int oi = 0;
    bool local_42 = false;
    bool local_43 = false;
    int j_3 = 0;
    int j_4 = 0;
    bool local_44 = false;
    int i_17 = 0;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    bool local_48 = false;
    bool local_49 = false;
    float crack = 0.0;
    float pulse = 0.0;
    int di = -1;
    float da = 0.0;
    int i_18 = 0;
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    bool local_55 = false;
    bool local_56 = false;
    float dust = 0.0;
    int s_7 = 0;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    int i_19 = 0;
    bool local_60 = false;
    vec3 c_13 = vec3(0.0);
    int j_5 = 0;
    vec3 ck = vec3(0.0);
    int j_6 = 0;
    bool local_61 = false;
    bool local_62 = false;
    float lit = 0.0;
    float lit_soft = 0.0;
    float lead = 0.0;
    int i_20 = 0;
    float d_6 = 0.0;
    float arcs = 0.0;
    int f = 0;
    vec3 c_14 = vec3(0.0);
    bool local_63 = false;
    bool local_64 = false;
    vec3 star = vec3(0.0);
    bool local_65 = false;
    float ring = 0.0;
    bool local_66 = false;
    vec3 c_15 = vec3(0.0);
    int j_7 = 0;
    int j_8 = 0;
    float rc_1 = 0.0;
    float strands = 0.0;
    int s_8 = 0;
    vec3 b_6 = vec3(0.0);
    bool local_67 = false;
    bool local_68 = false;
    bool local_69 = false;
    int j_9 = 0;
    bool local_70 = false;
    bool local_71 = false;
    bool local_72 = false;
    bool local_73 = false;
    vec3 pa = vec3(0.0);
    vec3 pb = vec3(0.0);
    bool local_74 = false;
    bool local_75 = false;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    vec3 outc = vec3(0.0);
    vec2 uv_3 = in_1.uv;
    float _e5 = _group_0_binding_4_fs.resolution.x;
    float _e9 = _group_0_binding_4_fs.resolution.y;
    float aspect = (_e5 / _e9);
    float _e11 = now();
    vec4 _e14 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e14.xyz;
    vec3 _e16 = target_pos();
    vec3 crel = (_e16 - cam_1);
    float _e18 = intensity_v();
    float _e19 = seed_v();
    float dark = (smoothstep(0.0, 1.5, _e11) * (1.0 - smoothstep(20.05, PK_END, _e11)));
    float charge = (smoothstep(4.19, PK_MERGE, _e11) * float((_e11 < PK_FALL)));
    float unstable = (smoothstep(PK_SHAKE, PK_MERGE, _e11) * float((_e11 < PK_MERGE)));
    float merge_t = (_e11 - PK_MERGE);
    bool merged = (merge_t > 0.0);
    float burn = (smoothstep(PK_DROP, 8.45, _e11) * (1.0 - smoothstep(18.05, 18.449999, _e11)));
    float hit_t = (_e11 - PK_HIT);
    float bt_1 = (_e11 - PK_BURST);
    bool burst = (bt_1 > 0.0);
    float mt_1 = (_e11 - PK_POP);
    bool popped = (mt_1 > 0.0);
    float flash = ((((burst ? exp((-(bt_1) * 5.0)) : 0.0) + (merged ? (exp((-(merge_t) * 9.0)) * 0.3) : 0.0)) + (popped ? (exp((-(mt_1) * 9.0)) * 0.4) : 0.0)) + ((hit_t > 0.0) ? (exp((-(hit_t) * 12.0)) * 0.25) : 0.0));
    float after = (1.0 - smoothstep(27.65, 30.15, _e11));
    float power = (1.0 - smoothstep(PK_CUT, 18.449999, _e11));
    vec4 _e111 = wing_dirs();
    vec2 tw_1 = _e111.xy;
    vec3 rn = normalize(vec3((-(tw_1.x) * PK_RING_TILT), 1.0, (-(tw_1.y) * PK_RING_TILT)));
    vec3 re1_ = normalize(cross(rn, vec3(0.0, 0.0, 1.0)));
    vec3 re2_ = cross(rn, re1_);
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            int _e206 = i_12;
            i_12 = (_e206 + 1);
        }
        loop_init_7 = false;
        int _e142 = i_12;
        if ((_e142 < PK_N)) {
        } else {
            break;
        }
        {
            int _e145 = i_12;
            int _e147 = i_12;
            vec4 _e148 = pk_emitter(_e147, _e19);
            em[_e145] = _e148;
            int _e149 = i_12;
            int _e151 = i_12;
            float _e154 = em[_e151].w;
            int _e156 = i_12;
            float _e157 = pk_bolt_light((_e11 - _e154), _e156, _e19, _e11);
            blt[_e149] = (_e157 * power);
            float _e159 = strike_fl;
            int _e160 = i_12;
            float _e162 = blt[_e160];
            strike_fl = (_e159 + max((_e162 - 1.0), 0.0));
            int _e168 = i_12;
            vec4 _e170 = em[_e168];
            vec3 fv = (_e170.xyz - _e16);
            int _e173 = i_12;
            fa[_e173] = atan(dot(fv, re2_), dot(fv, re1_));
            int _e178 = i_12;
            float _e181 = em[_e178].w;
            float lt = ((_e11 - _e181) - PK_SHOOT);
            float _e185 = fed;
            fed = (_e185 + smoothstep(-0.1, 0.2, lt));
            float _e190 = lock;
            if ((lt > 0.0)) {
                local_22 = (_e11 < PK_CUT);
            } else {
                local_22 = false;
            }
            bool _e202 = local_22;
            lock = (_e190 + (_e202 ? exp((-(lt) * 7.0)) : 0.0));
        }
    }
    float tight = smoothstep(PK_SHAKE, PK_MERGE, _e11);
    float crush = clamp((((_e11 - PK_CUT) - 0.1) / 0.4), 0.0, 1.0);
    float RR = ((mix(PK_RING_R, PK_RING_T, (tight * tight)) * (1.0 + ((0.015 * sin((_e11 * 9.0))) * burn))) * (1.0 - (crush * crush)));
    float fall = clamp(((_e11 - PK_FALL) / 0.39999962), 0.0, 1.0);
    vec3 NX0_ = ((crel + vec3(0.0, 300.0, 0.0)) + ((vec3(sin((_e11 * 41.0)), sin(((_e11 * 37.0) + 1.0)), cos((_e11 * 43.0))) * 2.5) * unstable));
    vec3 NX = (NX0_ - vec3(0.0, ((294.0 * fall) * fall), 0.0));
    float fuse = smoothstep(7.2, PK_MERGE, _e11);
    float _e290 = lock;
    float Rn = ((((((fuse * (6.0 + (8.0 * (merged ? exp((-(merge_t) * 3.0)) : 0.0)))) * (1.0 - crush)) + ((14.0 * crush) * crush)) + ((2.0 * _e290) * fuse)) * ((0.94 + (0.06 * sin((_e11 * 31.0)))) + (0.04 * sin((_e11 * 53.0))))) * float(!(popped)));
    float _e312 = fed;
    float glow_n = (((clamp((_e312 / 7.0), 0.0, 1.0) * ((0.5 + (0.7 * charge)) + (0.6 * burn))) * (1.0 - crush)) * float(!(popped)));
    float spin = (((_e11 * 1.5) + ((((9.0 * charge) * charge) * charge) * max(((_e11 - PK_IGN0_) - PK_SHOOT), 0.0))) + ((6.0 * burn) * max((_e11 - PK_DROP), 0.0)));
    vec4 _e354 = _group_0_binding_4_fs.sun;
    vec3 sun = _e354.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    vec3 _e362 = project_rel(crel);
    vec3 _e363 = project_rel(NX);
    float _e364 = depth_at(uv_3);
    bool _e365 = is_sky(_e364);
    vec3 _e368 = world_offset(uv_3, (_e365 ? 0.5 : _e364));
    vec3 p0_ = (cam_1 + _e368);
    if ((_e363.z > 0.0)) {
        local_23 = (glow_n > 0.01);
    } else {
        local_23 = false;
    }
    bool _e381 = local_23;
    if (_e381) {
        vec3 _e383 = world_offset(uv_3, RAY_DEPTH);
        vec3 r0d = normalize(_e383);
        float dn0_ = dot(r0d, rn);
        float tp0_ = (dot(NX0_, rn) / ((abs(dn0_) < 0.0001) ? 0.0001 : dn0_));
        if ((tp0_ > 0.0)) {
            float in_2 = clamp((1.0 - (length(((r0d * tp0_) - NX0_)) / max(RR, 1.0))), 0.0, 1.0);
            vec2 dv = (uv_3 - _e363.xy);
            float tw_2 = (((in_2 * in_2) * ((0.04 + (0.08 * charge)) + (0.1 * unstable))) * glow_n);
            vec2 _e416 = off_1;
            float _e442 = gnoise2_(((uv_3 * 90.0) + vec2(0.0, (_e11 * 3.0))));
            float _e450 = gnoise2_(((uv_3 * 90.0) + vec2(17.0, (_e11 * 2.5))));
            off_1 = (((_e416 - ((((dv * in_2) * in_2) * ((0.05 + (0.08 * charge)) + (0.1 * unstable))) * glow_n)) + (vec2(-(dv.y), dv.x) * tw_2)) + ((((vec2(_e442, _e450) - vec2(0.5)) * 0.004) * in_2) * glow_n));
            vec2 _e460 = off_1;
            off_1 = (_e460 * _e18);
        }
    }
    if ((_e362.z > 0.0)) {
        local_24 = !(_e365);
    } else {
        local_24 = false;
    }
    bool _e469 = local_24;
    if (_e469) {
        float r0_3 = length((p0_.xz - _e16.xz));
        if (burst) {
            float _e474 = pk_shock_r(bt_1);
            float m_4 = ((exp(-(pow(((r0_3 - _e474) / 7.0), 2.0))) + ((0.5 * exp(-(pow(((r0_3 - (_e474 * 0.8)) / 5.0), 2.0)))) * sin(((r0_3 * 0.15) - (bt_1 * 20.0))))) * exp((-(bt_1) * 0.4)));
            vec2 _e506 = off_1;
            off_1 = (_e506 + (((normalize(((uv_3 - _e362.xy) + vec2(1e-5))) * m_4) * 0.03) * _e18));
        }
        if (popped) {
            float _e518 = pk_pop_r(mt_1);
            vec2 _e519 = off_1;
            off_1 = (_e519 + ((((normalize(((uv_3 - _e362.xy) + vec2(1e-5))) * exp(-(pow(((r0_3 - _e518) / 6.0), 2.0)))) * exp((-(mt_1) * 0.6))) * 0.02) * _e18));
        }
    }
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e613 = i_13;
            i_13 = (_e613 + 1);
        }
        loop_init_8 = false;
        int _e545 = i_13;
        if ((_e545 < PK_N)) {
        } else {
            break;
        }
        {
            int _e548 = i_13;
            float _e551 = em[_e548].w;
            float rt_1 = (_e11 - ((_e551 - PK_RAISE) + PK_STRUGGLE));
            if ((rt_1 > 0.0)) {
                local_25 = (rt_1 < 2.0);
            } else {
                local_25 = false;
            }
            bool _e564 = local_25;
            if (_e564) {
                local_26 = !(_e365);
            } else {
                local_26 = false;
            }
            bool _e569 = local_26;
            if (_e569) {
                int _e570 = i_13;
                vec4 _e572 = em[_e570];
                vec3 _e575 = project_rel((_e572.xyz - cam_1));
                int _e577 = i_13;
                vec4 _e579 = em[_e577];
                float rr_1 = length((p0_.xz - _e579.xz));
                float rs_5 = (260.0 * sqrt(rt_1));
                if ((_e575.z > 0.0)) {
                    vec2 _e589 = off_1;
                    off_1 = (_e589 + ((((normalize(((uv_3 - _e575.xy) + vec2(1e-5))) * exp(-(pow(((rr_1 - rs_5) / 14.0), 2.0)))) * exp((-(rt_1) * 1.8))) * 0.012) * _e18));
                }
            }
        }
    }
    if ((burn > 0.001)) {
        local_27 = (_e362.z > 0.0);
    } else {
        local_27 = false;
    }
    bool _e624 = local_27;
    if (_e624) {
        float m_5 = exp((-(length(((uv_3 - _e362.xy) * vec2(aspect, 1.0)))) / 0.1));
        float _e645 = gnoise2_(((uv_3 * vec2(120.0, 45.0)) + vec2(0.0, (-(_e11) * 8.0))));
        float _e656 = gnoise2_(((uv_3 * vec2(120.0, 45.0)) + vec2(31.0, (-(_e11) * 7.0))));
        vec2 hw = (vec2(_e645, _e656) - vec2(0.5));
        vec2 _e661 = off_1;
        off_1 = (_e661 + ((((hw * 0.006) * m_5) * burn) * _e18));
    }
    vec2 _e668 = off_1;
    vec2 uv2_1 = clamp((uv_3 + _e668), vec2(0.002), vec2(0.998));
    float _e675 = depth_at(uv2_1);
    bool _e676 = is_sky(_e675);
    sky_3 = _e676;
    bool _e680 = sky_3;
    vec3 _e683 = world_offset(uv2_1, (_e680 ? 0.5 : _e675));
    bool _e685 = sky_3;
    scene_len_3 = (!(_e685) ? length(_e683) : 1000000000.0);
    vec3 _e691 = world_offset(uv2_1, RAY_DEPTH);
    vec3 rd_9 = normalize(_e691);
    vec3 _e694 = world_offset(uv_3, RAY_DEPTH);
    vec3 rdb = normalize(_e694);
    vec3 P_2 = (cam_1 + _e683);
    bool _e697 = sky_3;
    if (!(_e697)) {
        local_28 = (abs(((P_2.y - CLOUD_Y) - 2.0)) < 6.0);
    } else {
        local_28 = false;
    }
    bool _e710 = local_28;
    cloud_2 = _e710;
    float ca_1 = ((flash * 0.015) * _e18);
    vec2 ca_dir = ((uv2_1 - vec2(0.5)) * ca_1);
    vec4 _e723 = orbitalSceneLod(_group_0_binding_0_fs, vec2((uv2_1 + ca_dir)), 0.0);
    vec4 _e728 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv2_1), 0.0);
    vec4 _e734 = orbitalSceneLod(_group_0_binding_0_fs, vec2((uv2_1 - ca_dir)), 0.0);
    vec3 _e737 = srgb_to_linear(vec3(_e723.x, _e728.y, _e734.z));
    col = _e737;
    vec3 night = (vec3(0.004, 0.007, 0.022) + (((vec3(0.03, 0.05, 0.16) * exp((-(abs(rd_9.y)) / 0.06))) * power) * clamp((_e11 - PK_IGN0_), 0.0, 1.0)));
    bool _e760 = sky_3;
    if (_e760) {
        vec3 _e761 = col;
        col = mix(_e761, night, ((0.88 * dark) * _e18));
    } else {
        vec3 _e766 = col;
        col = (_e766 * (1.0 - ((0.62 * dark) * _e18)));
    }
    bool _e773 = cloud_2;
    if (_e773) {
        local_29 = merged;
    } else {
        local_29 = false;
    }
    bool _e777 = local_29;
    if (_e777) {
        float dcl = length((P_2.xz - (NX + cam_1).xz));
        float Rh = (1100.0 * (1.0 - exp((-(merge_t) * 0.9))));
        vec3 _e791 = col;
        col = mix(_e791, ((night * dark) + (vec3(0.2, 0.3, 0.5) * (1.0 - dark))), ((smoothstep(Rh, (Rh - 90.0), dcl) * 0.95) * _e18));
        vec3 _e808 = col;
        col = (_e808 + ((((PK_HOT * exp(-(pow(((dcl - Rh) / 45.0), 2.0)))) * 0.5) * exp((-(merge_t) * 0.5))) * _e18));
    }
    float _e832 = scene_len_3;
    near_t = _e832;
    vec4 _e844 = _group_0_binding_4_fs.fog_color;
    vec3 _e846 = srgb_to_linear(_e844.xyz);
    vec3 hazec = ((_e846 * (0.3 + (0.7 * day))) * (1.0 - (0.8 * dark)));
    vec3 amb_t = (mix(vec3(0.012, 0.018, 0.045), vec3(0.2, 0.24, 0.32), day) * (1.0 - (0.7 * dark)));
    vec3 sun_c = ((vec3(1.6, 1.5, 1.35) * day) * (1.0 - (0.85 * dark)));
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            int _e2012 = i_14;
            i_14 = (_e2012 + 1);
        }
        loop_init_9 = false;
        int _e883 = i_14;
        if ((_e883 < PK_N)) {
        } else {
            break;
        }
        {
            int _e886 = i_14;
            vec4 e_2 = em[_e886];
            int _e889 = i_14;
            float fi_12 = float(_e889);
            float r0_4 = (e_2.w - PK_RAISE);
            float bt0_ = (_e11 - (r0_4 - PK_BULGE));
            int _e897 = i_14;
            tS[_e897] = vec4((e_2.xyz - cam_1), 0.0);
            int _e903 = i_14;
            tst[_e903] = vec4(-99.0, 0.0, 0.0, 0.0);
            if ((bt0_ <= 0.0)) {
                continue;
            }
            float s_19 = (_e11 - r0_4);
            float tb_2 = (s_19 - PK_STRUGGLE);
            vec2 _e915 = pk_rise(s_19);
            vec3 S0_ = (e_2.xyz - cam_1);
            float ds = length(S0_);
            vec3 sdir = (S0_ / vec3(ds));
            float et_2 = (_e11 - e_2.w);
            float c_26 = (1.0 - dot(rd_9, sdir));
            float sb_1 = smoothstep(0.0, PK_BULGE, bt0_);
            float shk = (_e915.y + ((0.5 * sb_1) * float((s_19 < 0.0))));
            vec3 S_2 = (S0_ + ((vec3((sin(((_e11 * 43.0) + (fi_12 * 1.3))) + (0.5 * sin(((_e11 * 71.0) + fi_12)))), 0.0, (sin(((_e11 * 37.0) + (fi_12 * 2.1))) + (0.5 * sin(((_e11 * 67.0) + (fi_12 * 0.7)))))) * shk) * 0.6));
            int _e971 = i_14;
            float _e975 = mh(uint(_e971), uint(_e19), 35u);
            float la = (_e975 * TAU);
            int _e981 = i_14;
            float _e985 = mh(uint(_e981), uint(_e19), 36u);
            vec2 lean_2 = ((vec2(cos(la), sin(la)) * (((0.05 + (0.02 * _e985)) * (1.0 - smoothstep(PK_STRUGGLE, 1.7, s_19))) + (0.004 * shk))) * float((s_19 > 0.0)));
            float sk_1 = clamp((((_e11 - PK_CUT) - 1.5) / 3.5), 0.0, 1.0);
            float lift_3 = (((PK_TOWER_H * _e915.x) * (1.0 - (sk_1 * sk_1))) + (((sin((_e11 * 31.0)) * shk) * 0.3) * float((s_19 > 0.0))));
            float lit_3 = (smoothstep(-0.5, 0.15, et_2) * power);
            float wake = (smoothstep(0.0, 0.5, tb_2) * power);
            float fire = ((et_2 > PK_SHOOT) ? exp((-((et_2 - PK_SHOOT)) * 2.2)) : 0.0);
            int _e1047 = i_14;
            tS[_e1047] = vec4(S_2, lift_3);
            int _e1050 = i_14;
            tst[_e1050] = vec4(s_19, sb_1, lit_3, wake);
            float low = exp((-(abs(((rd_9.y - sdir.y) - 0.05))) / 0.07));
            vec3 _e1063 = add;
            bool _e1086 = sky_3;
            if (!(_e1086)) {
                float _e1090 = scene_len_3;
                local_30 = (_e1090 > (ds * 0.6));
            } else {
                local_30 = true;
            }
            bool _e1095 = local_30;
            add = (_e1063 + (((((PK_ARC * ((exp((-(c_26) / 0.004)) * 0.6) + (exp((-(c_26) / 0.02)) * 0.08))) * low) * ((0.5 * fire) + (0.08 * lit_3))) * (_e1095 ? 1.0 : 0.15)) * _e18));
            vec3 _e1107 = ray_seg(rd_9, S0_, (S0_ + vec3(0.0, 450.0, 0.0)));
            if ((_e1107.x > 264.0)) {
                continue;
            }
            float haze_1 = (1.0 - exp((-(ds) / 6000.0)));
            if ((tb_2 < 0.3)) {
                vec3 Cd = (S0_ + vec3(0.0, ((((34.0 * sb_1) * sb_1) + (8.0 * clamp((s_19 / PK_STRUGGLE), 0.0, 1.0))) - 150.0), 0.0));
                float tcd = dot(Cd, rd_9);
                float dc2_ = (dot(Cd, Cd) - (tcd * tcd));
                if ((tcd > 0.0)) {
                    local_31 = (dc2_ < (150.0 * 150.0));
                } else {
                    local_31 = false;
                }
                bool _e1145 = local_31;
                if (_e1145) {
                    float td = (tcd - sqrt(((150.0 * 150.0) - dc2_)));
                    vec3 pd = ((rd_9 * td) - Cd);
                    if ((((pd.y + Cd.y) - S0_.y) > -0.5)) {
                        bool _e1161 = sky_3;
                        if (!(_e1161)) {
                            float _e1165 = scene_len_3;
                            local_33 = (td < (_e1165 + 6.0));
                        } else {
                            local_33 = true;
                        }
                        bool _e1170 = local_33;
                        local_32 = _e1170;
                    } else {
                        local_32 = false;
                    }
                    bool _e1172 = local_32;
                    if (_e1172) {
                        float _e1175 = near_t;
                        local_34 = (td < _e1175);
                    } else {
                        local_34 = false;
                    }
                    bool _e1178 = local_34;
                    if (_e1178) {
                        vec3 nd = (pd / vec3(150.0));
                        float ang_5 = atan(nd.z, nd.x);
                        float pw = ((td * 0.0013) / 5.0);
                        float w1_ = max(0.007, (pw * 0.7));
                        float w2_ = max(0.005, (pw * 0.5));
                        float _e1206 = gnoise2_((vec2((ang_5 * 9.0), (nd.y * 30.0)) + vec2((fi_12 * 5.0))));
                        float cn = abs((_e1206 - 0.5));
                        float _e1221 = gnoise2_((vec2((ang_5 * 23.0), (nd.y * 70.0)) + vec2((fi_12 * 3.0), 9.0)));
                        float cn2_ = abs((_e1221 - 0.5));
                        float open = (sb_1 * (1.0 - smoothstep(0.0, 0.3, tb_2)));
                        float cracks = (((exp((-(cn) / w1_)) * pow((0.007 / w1_), 1.5)) + (((0.5 * exp((-(cn2_) / w2_))) * pow((0.005 / w2_), 1.5)) * clamp((s_19 * 2.0), 0.0, 1.0))) * open);
                        float torn = (((exp((-(cn) / (w1_ * 6.0))) * 0.7) + (smoothstep(0.985, 0.995, nd.y) * clamp((s_19 * 3.0), 0.0, 1.0))) * open);
                        float slope = (0.55 + (0.6 * clamp(dot(nd, vec3(0.28221625, 0.94072086, 0.18814416)), 0.0, 1.0)));
                        vec3 land = (((vec3(0.12, 0.15, 0.08) * (0.25 + (0.75 * day))) * (1.0 - (0.55 * dark))) * slope);
                        vec3 dome_1 = mix(land, ((vec3(0.06, 0.048, 0.038) * (0.3 + (0.6 * day))) * (1.0 - (0.5 * dark))), clamp(torn, 0.0, 1.0));
                        near_t = td;
                        vec3 _e1313 = col;
                        near_col = mix(dome_1, _e1313, (clamp((td / 2500.0), 0.0, 1.0) * 0.85));
                        vec3 _e1325 = pk_heat((0.45 + (0.35 * clamp(cracks, 0.0, 1.0))));
                        near_add = (((_e1325 * cracks) * (0.4 + (1.2 * clamp(s_19, 0.0, 1.0)))) * _e18);
                        near_a = open;
                    }
                }
            }
            if ((lift_3 > 1.0)) {
                int _e1338 = i_14;
                float _e1342 = mh(uint(_e1338), uint(_e19), 37u);
                float rot_3 = ((fi_12 * 0.9) + (_e1342 * 1.0));
                pk_lift_g = lift_3;
                pk_heap_g = (smoothstep(0.0, 0.4, tb_2) * (1.0 - smoothstep(19.65, 23.65, _e11)));
                float _e1357 = near_t;
                vec2 _e1358 = pk_tower(S_2, lift_3, lean_2, rot_3, rd_9, _e1357);
                if ((_e1358.x > 0.0)) {
                    vec3 X_3 = (rd_9 * _e1358.x);
                    vec3 _e1364 = pk_tlocal(X_3, S_2, lift_3, lean_2, rot_3);
                    vec3 _e1370 = pk_tnormal(_e1364, max(0.4, (_e1358.x * 0.0008)));
                    float cr_1 = cos(rot_3);
                    float sr = sin(rot_3);
                    vec3 n_8 = normalize(vec3(((cr_1 * _e1370.x) + (sr * _e1370.z)), _e1370.y, ((-(sr) * _e1370.x) + (cr_1 * _e1370.z))));
                    float m_6 = _e1358.y;
                    float yp = _e1364.y;
                    vec2 _e1392 = pk_fold(_e1364.xz, 6.0, 0.5235988);
                    float course = floor((yp / 17.0));
                    float pu = ((_e1392.y / 13.0) + (0.5 * (course - (2.0 * floor((course / 2.0))))));
                    if (!((m_6 < 0.5))) {
                        local_35 = (m_6 > 2.5);
                    } else {
                        local_35 = true;
                    }
                    bool _e1433 = local_35;
                    float groove = (max(smoothstep(0.45, 0.49, abs((fract(pu) - 0.5))), smoothstep(0.46, 0.49, abs((fract((yp / 17.0)) - 0.5)))) * float(_e1433));
                    float _e1450 = fh21_(vec2((floor(pu) + (floor((atan(_e1364.z, _e1364.x) * 0.955)) * 17.0)), (course + (fi_12 * 31.0))));
                    float inset = ((step(0.8, _e1450) * float((m_6 < 0.5))) * step(PK_T0_, yp));
                    alb = (((vec3(0.042, 0.046, 0.056) * (0.7 + (0.6 * _e1450))) * (1.0 - (0.6 * groove))) * (1.0 - (0.5 * inset)));
                    if ((m_6 > 0.5)) {
                        local_36 = (m_6 < 1.5);
                    } else {
                        local_36 = false;
                    }
                    bool _e1487 = local_36;
                    if (_e1487) {
                        alb = vec3(0.065, 0.066, 0.072);
                    } else {
                        if ((m_6 > 1.5)) {
                            local_37 = (m_6 < 2.5);
                        } else {
                            local_37 = false;
                        }
                        bool _e1499 = local_37;
                        if (_e1499) {
                            alb = vec3(0.06, 0.062, 0.075);
                        } else {
                            if ((m_6 > 2.5)) {
                                local_38 = (m_6 < 3.5);
                            } else {
                                local_38 = false;
                            }
                            bool _e1511 = local_38;
                            if (_e1511) {
                                alb = (vec3(0.038, 0.04, 0.05) * (0.85 + (0.3 * _e1450)));
                            } else {
                                if ((m_6 > 5.5)) {
                                    float _e1530 = gnoise2_((_e1364.xz * 0.3));
                                    alb = (vec3(0.075, 0.062, 0.05) * (0.6 + (0.6 * _e1530)));
                                }
                            }
                        }
                    }
                    vec2 _e1539 = pk_tsdf((_e1364 + (_e1370 * 6.0)));
                    float ao = (0.3 + (0.7 * clamp((_e1539.x / 6.0), 0.0, 1.0)));
                    vec4 _e1550 = _group_0_binding_4_fs.sun;
                    vec3 L_3 = _e1550.xyz;
                    vec3 Lr = normalize((NX - X_3));
                    vec3 Lb = normalize((crel - X_3));
                    vec3 qe = (vec3(0.0, 397.0, 0.0) - _e1364);
                    float de2_ = dot(qe, qe);
                    float emi = ((((((0.3 * lit_3) + (3.0 * fire)) + (0.1 * wake)) * 900.0) / (900.0 + de2_)) * max(dot(_e1370, (qe * inversesqrt(de2_))), 0.0));
                    vec3 _e1582 = pk_heat(0.55);
                    vec3 ringc = (((_e1582 * glow_n) * 0.4) + ((vec3(0.5, 0.7, 1.2) * burn) * 0.3));
                    vec3 _e1606 = pk_heat(0.55);
                    vec3 diff = (((((amb_t * (0.35 + (0.65 * n_8.y))) + (sun_c * max(dot(n_8, L_3), 0.0))) + (((_e1606 * glow_n) * 0.22) * max(dot(n_8, Lr), 0.0))) + (((vec3(0.5, 0.7, 1.2) * burn) * 0.3) * max(dot(n_8, Lb), 0.0))) + (PK_HOT * emi));
                    vec3 spec = (((sun_c * pow(max(dot(n_8, normalize((L_3 - rd_9))), 0.0), 48.0)) * 0.35) + ((ringc * pow(max(dot(n_8, normalize((Lr - rd_9))), 0.0), 24.0)) * 0.6));
                    float rim = (pow((1.0 - max(dot(n_8, -(rd_9)), 0.0)), 5.0) * ((m_6 > 5.5) ? 0.15 : 1.0));
                    vec3 _e1665 = alb;
                    tc = (((((_e1665 * diff) * ao) * (0.6 + (0.4 * smoothstep(0.0, 200.0, yp)))) + ((spec * ao) * (1.0 - (0.6 * groove)))) + ((((amb_t * 1.5) + (vec3(0.0095999995, 0.0264, 0.21599999) * (0.2 + lit_3))) * rim) * ao));
                    float yj_1 = (PK_T0_ + (clamp(roundEven(((yp - PK_T0_) / PK_TIER)), 1.0, 5.0) * PK_TIER));
                    float surge = (0.3 + (pow((0.5 + (0.5 * sin((((yp * 0.03) - (_e11 * 10.0)) + fi_12)))), 6.0) * 1.8));
                    float _e1740 = fh21_(vec2((floor((yp / 23.0)) + (floor((atan(_e1364.z, _e1364.x) * 0.955)) * 7.0)), (fi_12 + _e19)));
                    float run = step(0.55, _e1740);
                    glow_1 = 0.0;
                    if ((m_6 < 0.5)) {
                        glow_1 = (((exp(-(pow((((yp - yj_1) - 3.6) / 0.8), 2.0))) * 0.7) + (((exp(-(pow((_e1392.y / 0.7), 2.0))) * run) * step(PK_T0_, yp)) * 0.6)) + ((inset * exp(-(pow(((fract((yp / 17.0)) - 0.5) / 0.04), 2.0)))) * 0.5));
                    } else {
                        if ((m_6 > 2.5)) {
                            local_39 = (m_6 < 3.5);
                        } else {
                            local_39 = false;
                        }
                        bool _e1794 = local_39;
                        if (_e1794) {
                            vec2 _e1798 = pk_fold(_e1364.xz, 3.0, 0.0);
                            glow_1 = ((exp(-(pow((((104.0 - (0.38 * yp)) - _e1798.x) / 1.2), 2.0))) * smoothstep(0.0, 20.0, yp)) * 0.9);
                        } else {
                            if ((m_6 > 1.5)) {
                                local_40 = (m_6 < 2.5);
                            } else {
                                local_40 = false;
                            }
                            bool _e1824 = local_40;
                            if (_e1824) {
                                glow_1 = (((exp(-(pow(((length(_e1364.xz) - 37.0) / 1.0), 2.0))) * smoothstep(356.0, 350.0, yp)) * 1.2) + ((exp(-(pow(((length(_e1364.xz) - 25.0) / 1.0), 2.0))) * smoothstep(356.0, 350.0, yp)) * 0.6));
                            }
                        }
                    }
                    if ((m_6 > 5.5)) {
                        float _e1867 = gnoise2_(((_e1364.xz * 0.12) + vec2((fi_12 * 7.0))));
                        float cn_1 = abs((_e1867 - 0.5));
                        glow_1 = ((exp((-(cn_1) / 0.015)) * 0.35) * (1.0 - smoothstep(0.0, 6.0, tb_2)));
                    }
                    float _e1884 = glow_1;
                    em_1 = ((((PK_HOT * _e1884) * surge) * ((0.12 * wake) + lit_3)) * 0.9);
                    if ((m_6 > 4.5)) {
                        local_41 = (m_6 < 5.5);
                    } else {
                        local_41 = false;
                    }
                    bool _e1901 = local_41;
                    if (_e1901) {
                        em_1 = ((PK_WHITE * (((0.15 * wake) + (0.8 * lit_3)) + (2.5 * fire))) + ((PK_HOT * ((0.3 * wake) + lit_3)) * (0.6 + (0.4 * rim))));
                        tc = vec3(0.02, 0.03, 0.06);
                    }
                    float _e1937 = gnoise2_(vec2((atan(_e1364.z, _e1364.x) * 11.0), ((yp * 0.012) + fi_12)));
                    float earth = ((clamp(((smoothstep((348.6 - 30.0), (348.6 + 10.0), yp) * ((tb_2 > 0.0) ? clamp(((1.0 - (tb_2 * 0.35)) - ((1.0 - _e1937) * 0.7)), 0.0, 1.0) : 1.0)) + (smoothstep(90.0, 0.0, yp) * 0.7)), 0.0, 1.0) * 0.9) * float((m_6 < 5.5)));
                    vec3 _e1971 = tc;
                    tc = mix(_e1971, ((((vec3(0.07, 0.056, 0.042) * (0.6 + (0.5 * _e1937))) * (0.3 + (0.6 * day))) * (1.0 - (0.4 * dark))) * (0.5 + (0.5 * ao))), earth);
                    vec3 _e1997 = em_1;
                    em_1 = (_e1997 * (1.0 - earth));
                    near_t = _e1358.x;
                    vec3 _e2002 = tc;
                    near_col = mix(_e2002, hazec, haze_1);
                    vec3 _e2004 = em_1;
                    near_add = ((_e2004 * (1.0 - (haze_1 * 0.7))) * _e18);
                    near_a = 1.0;
                }
            }
        }
    }
    float _e2015 = near_a;
    if ((_e2015 > 0.0)) {
        vec3 _e2018 = col;
        vec3 _e2019 = near_col;
        float _e2020 = near_a;
        col = mix(_e2018, _e2019, _e2020);
        vec3 _e2022 = add;
        float _e2023 = near_a;
        vec3 _e2027 = near_add;
        add = ((_e2022 * (1.0 - _e2023)) + _e2027);
        float _e2029 = near_t;
        scene_len_3 = _e2029;
        float _e2030 = near_a;
        if ((_e2030 > 0.5)) {
            sky_3 = false;
            cloud_2 = false;
            solid = true;
        }
    }
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            int _e2045 = i_15;
            i_15 = (_e2045 + 1);
        }
        loop_init_10 = false;
        int _e2039 = i_15;
        if ((_e2039 < PK_N)) {
        } else {
            break;
        }
        {
            int _e2042 = i_15;
            int _e2044 = i_15;
            order[_e2042] = _e2044;
        }
    }
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e2100 = i_16;
            i_16 = (_e2100 + 1);
        }
        loop_init_11 = false;
        int _e2050 = i_16;
        if ((_e2050 < PK_N)) {
        } else {
            break;
        }
        {
            int _e2053 = i_16;
            j_2 = (_e2053 + 1);
            bool loop_init_12 = true;
            while(true) {
                if (!loop_init_12) {
                    int _e2097 = j_2;
                    j_2 = (_e2097 + 1);
                }
                loop_init_12 = false;
                int _e2057 = j_2;
                if ((_e2057 < PK_N)) {
                } else {
                    break;
                }
                {
                    int _e2060 = j_2;
                    int _e2062 = order[_e2060];
                    vec4 _e2064 = tS[_e2062];
                    int _e2066 = j_2;
                    int _e2068 = order[_e2066];
                    vec4 _e2070 = tS[_e2068];
                    int _e2073 = i_16;
                    int _e2075 = order[_e2073];
                    vec4 _e2077 = tS[_e2075];
                    int _e2079 = i_16;
                    int _e2081 = order[_e2079];
                    vec4 _e2083 = tS[_e2081];
                    if ((dot(_e2064.xyz, _e2070.xyz) > dot(_e2077.xyz, _e2083.xyz))) {
                        int _e2087 = i_16;
                        int o_6 = order[_e2087];
                        int _e2090 = i_16;
                        int _e2092 = j_2;
                        int _e2094 = order[_e2092];
                        order[_e2090] = _e2094;
                        int _e2095 = j_2;
                        order[_e2095] = o_6;
                    }
                }
            }
        }
    }
    bool loop_init_13 = true;
    while(true) {
        if (!loop_init_13) {
            int _e2525 = oi;
            oi = (_e2525 + 1);
        }
        loop_init_13 = false;
        int _e2105 = oi;
        if ((_e2105 < PK_N)) {
        } else {
            break;
        }
        {
            int _e2108 = oi;
            int i_30 = order[_e2108];
            vec4 st_1 = tst[i_30];
            float s_20 = st_1.x;
            if ((s_20 < -1.2)) {
                continue;
            }
            float fi_13 = float(i_30);
            vec4 _e2118 = em[i_30];
            vec3 S0_1 = (_e2118.xyz - cam_1);
            vec4 _e2122 = tS[i_30];
            vec3 S_3 = _e2122.xyz;
            float lift_4 = tS[i_30].w;
            float sb_2 = st_1.y;
            float lit_4 = st_1.z;
            float wake_1 = st_1.w;
            float tb_3 = (s_20 - PK_STRUGGLE);
            float _e2134 = em[i_30].w;
            float et_3 = (_e11 - _e2134);
            float fire_1 = ((et_3 > PK_SHOOT) ? exp((-((et_3 - PK_SHOOT)) * 2.2)) : 0.0);
            vec3 _e2151 = ray_seg(rd_9, S0_1, (S0_1 + vec3(0.0, 650.0, 0.0)));
            if ((_e2151.x > 480.0)) {
                continue;
            }
            vec3 amb_2 = (((vec3(0.4, 0.36, 0.31) * (0.15 + (0.85 * day))) * (1.0 - (0.6 * dark))) + (vec3(0.0023999999, 0.0066, 0.053999998) * lit_4));
            vec3 _e2188 = lava_ramp(0.4);
            vec3 dg = ((PK_HOT * ((0.05 * lit_4) + ((0.06 * wake_1) * exp(-(max(tb_3, 0.0)))))) + (((_e2188 * 0.05) * float((s_20 > 0.0))) * exp((-(max(s_20, 0.0)) * 0.8))));
            float _e2203 = scene_len_3;
            bool _e2204 = sky_3;
            vec4 _e2209 = pk_dust(rd_9, S0_1, s_20, sb_2, fi_13, _e19, (_e2204 ? 1000000000.0 : _e2203), in_1.position.xy, amb_2, dg, _e11);
            vec3 _e2210 = col;
            vec3 _e2216 = col;
            col = (((_e2210 * _e2209.w) + (_e2209.xyz * _e18)) + ((_e2216 * (1.0 - _e18)) * (1.0 - _e2209.w)));
            vec3 _e2225 = add;
            add = (_e2225 * mix(1.0, _e2209.w, 0.85));
            if ((tb_3 > 0.0)) {
                local_42 = (tb_3 < 6.0);
            } else {
                local_42 = false;
            }
            bool _e2238 = local_42;
            if (_e2238) {
                vec3 _e2247 = ray_seg(rd_9, S0_1, (S0_1 + vec3(0.0, (130.0 * tb_3), 0.0)));
                local_43 = (_e2247.x < ((100.0 * tb_3) + 60.0));
            } else {
                local_43 = false;
            }
            bool _e2255 = local_43;
            if (_e2255) {
                j_3 = 0;
                bool loop_init_14 = true;
                while(true) {
                    if (!loop_init_14) {
                        int _e2383 = j_3;
                        j_3 = (_e2383 + 1);
                    }
                    loop_init_14 = false;
                    int _e2258 = j_3;
                    if ((_e2258 < 14)) {
                    } else {
                        break;
                    }
                    {
                        int _e2261 = j_3;
                        uvec3 _e2266 = pcg3d(uvec3(uint(_e2261), uint(i_30), uint(_e19)));
                        vec3 hv_1 = (vec3(_e2266) * 2.3283064e-10);
                        float az = (hv_1.x * TAU);
                        float vh = (25.0 + (70.0 * hv_1.y));
                        float vy = (45.0 + ((85.0 * hv_1.z) * hv_1.z));
                        vec3 s3_ = (S0_1 + vec3((cos(az) * 40.0), 6.0, (sin(az) * 40.0)));
                        float a1_ = max((tb_3 - 0.05), 0.0);
                        vec3 pa_3 = (s3_ + vec3(((cos(az) * vh) * tb_3), ((vy * tb_3) - ((16.0 * tb_3) * tb_3)), ((sin(az) * vh) * tb_3)));
                        vec3 pb_1 = (s3_ + vec3(((cos(az) * vh) * a1_), ((vy * a1_) - ((16.0 * a1_) * a1_)), ((sin(az) * vh) * a1_)));
                        if ((pa_3.y < (S0_1.y - 2.0))) {
                            continue;
                        }
                        vec3 _e2329 = ray_seg(rd_9, pa_3, pb_1);
                        float wj = (2.0 + (4.5 * hv_1.y));
                        float cov = (smoothstep(1.0, 0.5, (_e2329.x / max(wj, (_e2329.y * 0.0013)))) * (wj / max(wj, (_e2329.y * 0.0013))));
                        float _e2350 = scene_len_3;
                        float _e2353 = scene_len_3;
                        bool _e2360 = sky_3;
                        float vj = (!(_e2360) ? (1.0 - smoothstep((_e2350 - 1.0), (_e2353 + 1.0), _e2329.y)) : 1.0);
                        vec3 _e2364 = col;
                        col = mix(_e2364, (vec3(0.035, 0.03, 0.026) * (0.4 + (0.6 * day))), (cov * vj));
                        vec3 _e2376 = add;
                        add = (_e2376 * (1.0 - ((cov * vj) * 0.8)));
                    }
                }
            }
            vec3 tip = (S_3 + vec3(0.0, ((lift_4 - PK_TOWER_H) + PK_CORE_Y), 0.0));
            float ct_1 = (1.0 - dot(rd_9, normalize(tip)));
            vec3 _e2398 = add;
            float _e2423 = scene_len_3;
            bool _e2424 = sky_3;
            bool _e2425 = cloud_2;
            float _e2426 = pk_occ((length(tip) - 12.0), _e2423, _e2424, _e2425);
            add = (_e2398 + ((((((PK_WHITE * exp((-(ct_1) / 3e-6))) * 0.6) + ((PK_HOT * exp((-(ct_1) / 6e-5))) * 0.4)) * (lit_4 + (2.0 * fire_1))) * _e2426) * _e18));
            float corona = ((smoothstep(-0.7, -0.1, et_3) * (1.0 - smoothstep(PK_SHOOT, 1.64, et_3))) * power);
            if ((corona > 0.01)) {
                j_4 = 0;
                bool loop_init_15 = true;
                while(true) {
                    if (!loop_init_15) {
                        int _e2522 = j_4;
                        j_4 = (_e2522 + 1);
                    }
                    loop_init_15 = false;
                    int _e2444 = j_4;
                    if ((_e2444 < 2)) {
                    } else {
                        break;
                    }
                    {
                        int _e2452 = j_4;
                        uint _e2463 = pcg((((uint(_e19) + (uint(i_30) * 131u)) + (uint(_e2452) * 7u)) + (uint((_e11 * 16.0)) * 1009u)));
                        uvec3 _e2467 = pcg3d(uvec3(_e2463, 3u, 5u));
                        vec3 hv_2 = (vec3(_e2467) * 2.3283064e-10);
                        vec3 a0_ = (tip + vec3(0.0, (6.0 * hv_2.x), 0.0));
                        vec3 dir_2 = normalize(vec3(cos((hv_2.y * TAU)), ((0.6 * hv_2.z) - 0.1), sin((hv_2.y * TAU))));
                        float _e2505 = scene_len_3;
                        bool _e2506 = sky_3;
                        bool _e2507 = cloud_2;
                        vec3 _e2508 = pk_bolt(rd_9, a0_, (a0_ + (dir_2 * (30.0 + (30.0 * hv_2.z)))), 1.0, _e2463, 6, 1.6, 0.0, 0.5, _e11, _e2505, _e2506, _e2507);
                        vec3 _e2509 = add;
                        add = (_e2509 + (((((PK_WHITE * _e2508.x) * 0.8) + (PK_HOT * _e2508.y)) * corona) * _e18));
                    }
                }
            }
        }
    }
    vec2 rel2_1 = (P_2.xz - _e16.xz);
    float r_14 = length(rel2_1);
    float dy = (P_2.y - _e16.y);
    bool _e2535 = sky_3;
    if (!(_e2535)) {
        bool _e2539 = solid;
        local_44 = !(_e2539);
    } else {
        local_44 = false;
    }
    bool _e2542 = local_44;
    if (_e2542) {
        float on_ground = (1.0 - smoothstep(25.0, 40.0, dy));
        vec3 pr_1 = ((P_2 - cam_1) - NX0_);
        vec3 pp_1 = (pr_1 - (rn * dot(pr_1, rn)));
        vec3 ql = (pr_1 - ((pp_1 / vec3(max(length(pp_1), 0.001))) * RR));
        vec3 _e2560 = col;
        vec3 _e2561 = col;
        col = (_e2560 + (((((_e2561 * vec3(0.45, 0.6, 0.95)) * glow_n) * 50000.0) / vec3((dot(ql, ql) + 60000.0))) * _e18));
        bool loop_init_16 = true;
        while(true) {
            if (!loop_init_16) {
                int _e2642 = i_17;
                i_17 = (_e2642 + 1);
            }
            loop_init_16 = false;
            int _e2579 = i_17;
            if ((_e2579 < PK_N)) {
            } else {
                break;
            }
            {
                int _e2582 = i_17;
                float _e2584 = blt[_e2582];
                if ((_e2584 > 0.01)) {
                    int _e2587 = i_17;
                    vec4 _e2589 = em[_e2587];
                    vec3 A_2 = ((_e2589.xyz - cam_1) + vec3(0.0, 420.0, 0.0));
                    int _e2597 = i_17;
                    float _e2599 = fa[_e2597];
                    int _e2602 = i_17;
                    float _e2604 = fa[_e2602];
                    vec3 F_1 = (NX0_ + (((re1_ * cos(_e2599)) + (re2_ * sin(_e2604))) * RR));
                    vec3 ab_3 = (F_1 - A_2);
                    vec3 pa_4 = ((P_2 - cam_1) - A_2);
                    float dl = length((pa_4 - (ab_3 * clamp((dot(pa_4, ab_3) / dot(ab_3, ab_3)), 0.0, 1.0))));
                    vec3 _e2620 = col;
                    vec3 _e2621 = col;
                    int _e2627 = i_17;
                    float _e2629 = blt[_e2627];
                    col = (_e2620 + (((((_e2621 * vec3(0.8, 0.85, 1.1)) * _e2629) * 0.2) / vec3((1.0 + ((dl * dl) / 90000.0)))) * _e18));
                }
            }
        }
        vec3 _e2645 = col;
        vec3 _e2646 = col;
        col = (_e2645 + (((((_e2646 * vec3(1.6, 2.2, 3.6)) * burn) * 22000.0) / vec3((((r_14 * r_14) + (dy * dy)) + 7500.0))) * _e18));
        if ((charge > 0.0)) {
            local_45 = (hit_t < 0.5);
        } else {
            local_45 = false;
        }
        bool _e2671 = local_45;
        if (_e2671) {
            float fade = (1.0 - smoothstep(0.0, 0.5, hit_t));
            float _e2682 = mh(uint((_e11 * 24.0)), uint(_e19), 61u);
            float fl_1 = (0.6 + (0.4 * _e2682));
            vec3 _e2687 = add;
            add = (_e2687 + ((((((((PK_ARC * exp((-(r_14) / 24.0))) * charge) * charge) * 0.5) * fl_1) * on_ground) * fade) * _e18));
        }
        if (burst) {
            float _e2703 = pk_shock_r(bt_1);
            vec3 _e2704 = add;
            add = (_e2704 + ((((vec3(1.74, 2.3200002, 4.4) * exp(-(pow(((r_14 - _e2703) / 4.0), 2.0)))) * exp((-(bt_1) * 3.0))) * on_ground) * _e18));
            vec3 _e2725 = col;
            col = mix(_e2725, ((vec3(0.3, 0.27, 0.24) * (0.3 + (0.7 * day))) * (1.0 - (0.5 * dark))), ((((exp(-(pow((((r_14 - _e2703) + 8.0) / 14.0), 2.0))) * 0.45) * exp((-(bt_1) * 0.35))) * on_ground) * _e18));
            float behind = ((smoothstep(_e2703, (_e2703 - 30.0), r_14) * smoothstep((_e2703 - 160.0), (_e2703 - 50.0), r_14)) * exp((-(bt_1) * 0.3)));
            vec3 _e2773 = col;
            col = mix(_e2773, ((vec3(0.16, 0.13, 0.11) * (0.3 + (0.7 * day))) * (1.0 - (0.6 * dark))), (((behind * 0.55) * on_ground) * _e18));
        }
        if (popped) {
            float _e2793 = pk_pop_r(mt_1);
            vec3 _e2794 = add;
            add = (_e2794 + (((((PK_HOT * exp(-(pow(((r_14 - _e2793) / 3.0), 2.0)))) * exp((-(mt_1) * 3.0))) * 0.8) * on_ground) * _e18));
            vec3 _e2814 = col;
            col = mix(_e2814, ((vec3(0.3, 0.27, 0.24) * (0.3 + (0.7 * day))) * (1.0 - (0.5 * dark))), ((((exp(-(pow((((r_14 - _e2793) + 6.0) / 10.0), 2.0))) * 0.35) * exp((-(mt_1) * 0.5))) * on_ground) * _e18));
        }
        if (burst) {
            local_46 = (r_14 < 268.8);
        } else {
            local_46 = false;
        }
        bool _e2853 = local_46;
        if (_e2853) {
            float deep = max(-(dy), 0.0);
            float _e2857 = pk_dig_t(r_14);
            float dug = (_e11 - _e2857);
            float _e2859 = pk_open(rel2_1, r_14, _e11, _e19);
            float fresh_1 = ((exp((-(max(dug, 0.0)) / 7.0)) * smoothstep(1.0, 3.0, deep)) * _e2859);
            float core_3 = (clamp(((deep - 30.0) / 60.0), 0.0, 1.0) * _e2859);
            float _e2882 = gnoise2_(((rel2_1 * 0.11) + vec2(_e19, 0.0)));
            float hotf = clamp((1.0 - ((r_14 - PK_SHAFT) / 200.0)), 0.0, 1.0);
            float th_1 = (0.66 - ((0.22 * hotf) * hotf));
            float mpatch = ((smoothstep(th_1, (th_1 + 0.1), _e2882) * smoothstep(36.0, PK_WALL_D, deep)) * _e2859);
            float bottom = ((smoothstep(107.0, 119.0, deep) * smoothstep(0.42, 0.56, _e2882)) * _e2859);
            float heat = ((max(max((fresh_1 * 0.85), (core_3 * 0.6)), max((mpatch * 0.8), (bottom * 0.9))) * (1.0 - smoothstep(235.20001, 264.0, r_14))) + (burn * exp((-(r_14) / 35.0))));
            float _e2944 = gfbm2_(((rel2_1 * 0.06) + vec2(((P_2.y * 0.2) + (_e11 * 0.05)), _e19)));
            float veins = exp(-(pow(((_e2944 - 0.5) / 0.07), 2.0)));
            float molten = mix((veins * 0.9), 1.0, clamp(((heat * heat) + max(mpatch, bottom)), 0.0, 1.0));
            float _e2969 = gnoise2_(((rel2_1 * 0.15) + vec2((_e11 * 0.3), P_2.y)));
            float hh_1 = ((heat * molten) * (0.8 + (0.4 * _e2969)));
            vec3 _e2975 = add;
            vec3 _e2976 = lava_ramp(hh_1);
            add = (_e2975 + (((((_e2976 * smoothstep(0.03, 0.25, (heat * molten))) * on_ground) * after) * 2.6) * _e18));
        }
        float _e2988 = pk_open(rel2_1, r_14, _e11, _e19);
        float unopened = (1.0 - _e2988);
        if (burst) {
            local_47 = (r_14 > PK_SHAFT);
        } else {
            local_47 = false;
        }
        bool _e2996 = local_47;
        if (_e2996) {
            local_48 = (r_14 < 406.0);
        } else {
            local_48 = false;
        }
        bool _e3002 = local_48;
        if (_e3002) {
            local_49 = (unopened > 0.01);
        } else {
            local_49 = false;
        }
        bool _e3008 = local_49;
        if (_e3008) {
            float ang_6 = atan(rel2_1.y, rel2_1.x);
            float _e3019 = mh(99u, uint(_e19), 22u);
            float base = (_e3019 * TAU);
            float x_14 = ((ang_6 - base) / 0.5235988);
            int i0_ = int(floor((x_14 - (floor((x_14 / 12.0)) * 12.0))));
            bool loop_init_17 = true;
            while(true) {
                if (!loop_init_17) {
                    int _e3125 = di;
                    di = (_e3125 + 1);
                }
                loop_init_17 = false;
                int _e3035 = di;
                if ((_e3035 <= 1)) {
                } else {
                    break;
                }
                {
                    int _e3038 = di;
                    int i_31 = (((i0_ + _e3038) + PK_CRACKS) % PK_CRACKS);
                    vec2 _e3044 = pk_crack(i_31, _e19);
                    float u_20 = max((r_14 - PK_RIM), 0.0);
                    if ((u_20 > _e3044.y)) {
                        continue;
                    }
                    int j_10 = int(floor((u_20 / PK_SEG)));
                    float f_9 = fract((u_20 / PK_SEG));
                    float _e3059 = pk_crack_off(i_31, j_10, _e19);
                    float _e3062 = pk_crack_off(i_31, (j_10 + 1), _e19);
                    float a_22 = (_e3044.x + mix(_e3059, _e3062, f_9));
                    da = (ang_6 - a_22);
                    float _e3067 = da;
                    float _e3069 = da;
                    da = (_e3067 - (TAU * floor(((_e3069 / TAU) + 0.5))));
                    float _e3077 = da;
                    float lat = (abs(_e3077) * r_14);
                    float hw_1 = (1.0 + (4.5 * (1.0 - (u_20 / _e3044.y))));
                    float _e3088 = pk_crack_front(bt_1);
                    float open_1 = clamp(((_e3088 - u_20) / 6.0), 0.0, 1.0);
                    float c1_ = (((1.0 - smoothstep((hw_1 - 0.4), (hw_1 + 0.8), lat)) + (exp((-(lat) / (hw_1 * 2.5))) * 0.35)) * open_1);
                    float _e3109 = crack;
                    if ((c1_ > _e3109)) {
                        crack = c1_;
                        pulse = pow((0.5 + (0.5 * sin((((u_20 * 0.1) - (_e11 * 5.0)) + float(i_31))))), 4.0);
                    }
                }
            }
            float _e3128 = crack;
            crack = (_e3128 * unopened);
            float _e3130 = crack;
            if ((_e3130 > 0.01)) {
                float _e3141 = pulse;
                float _e3153 = gnoise2_(((rel2_1 * 0.3) + vec2((_e11 * 0.3), 0.0)));
                float hh_2 = (((0.55 + (0.35 * exp((-(bt_1) / 14.0)))) + ((0.25 * _e3141) * power)) * (0.85 + (0.3 * _e3153)));
                vec3 _e3159 = add;
                vec3 _e3160 = lava_ramp(hh_2);
                float _e3162 = pulse;
                float _e3168 = crack;
                add = (_e3159 + ((((((_e3160 + (((PK_HOT * _e3162) * 0.4) * power)) * _e3168) * on_ground) * after) * 2.2) * _e18));
            }
        }
    }
    bool _e3176 = cloud_2;
    if (_e3176) {
        vec3 pr_2 = ((P_2 - cam_1) - NX0_);
        vec3 pp_2 = (pr_2 - (rn * dot(pr_2, rn)));
        float dn_3 = length((pr_2 - ((pp_2 / vec3(max(length(pp_2), 0.001))) * RR)));
        vec3 _e3190 = add;
        vec3 _e3192 = pk_heat(0.4);
        add = (_e3190 + ((_e3192 * (((glow_n * 0.45) * exp((-(dn_3) / 140.0))) + ((burn * 0.12) * exp((-(length(rel2_1)) / 80.0))))) * _e18));
        bool loop_init_18 = true;
        while(true) {
            if (!loop_init_18) {
                int _e3275 = i_18;
                i_18 = (_e3275 + 1);
            }
            loop_init_18 = false;
            int _e3214 = i_18;
            if ((_e3214 < PK_N)) {
            } else {
                break;
            }
            {
                int _e3217 = i_18;
                float _e3219 = blt[_e3217];
                if ((_e3219 > 0.01)) {
                    int _e3222 = i_18;
                    vec4 _e3224 = em[_e3222];
                    vec3 A_3 = ((_e3224.xyz - cam_1) + vec3(0.0, 420.0, 0.0));
                    int _e3232 = i_18;
                    float _e3234 = fa[_e3232];
                    int _e3237 = i_18;
                    float _e3239 = fa[_e3237];
                    vec3 F_2 = (NX0_ + (((re1_ * cos(_e3234)) + (re2_ * sin(_e3239))) * RR));
                    vec3 ab_4 = (F_2 - A_3);
                    vec3 pa_5 = ((P_2 - cam_1) - A_3);
                    float dl_1 = length((pa_5 - (ab_4 * clamp((dot(pa_5, ab_4) / dot(ab_4, ab_4)), 0.0, 1.0))));
                    vec3 _e3255 = add;
                    int _e3260 = i_18;
                    float _e3262 = blt[_e3260];
                    add = (_e3255 + ((((vec3(0.5, 0.6, 1.2) * _e3262) * 0.35) / vec3((1.0 + ((dl_1 * dl_1) / 40000.0)))) * _e18));
                }
            }
        }
    }
    if ((hit_t > 0.0)) {
        local_50 = !(burst);
    } else {
        local_50 = false;
    }
    bool _e3284 = local_50;
    if (_e3284) {
        float s_21 = pow(clamp((hit_t / 0.5), 0.0, 1.0), 2.2);
        float Rd = (40.0 + (140.0 * s_21));
        vec3 Cd_1 = (crel - vec3(0.0, (Rd * 0.62), 0.0));
        float tcd_1 = dot(Cd_1, rd_9);
        float dc2_1 = (dot(Cd_1, Cd_1) - (tcd_1 * tcd_1));
        if ((tcd_1 > 0.0)) {
            local_51 = (dc2_1 < (Rd * Rd));
        } else {
            local_51 = false;
        }
        bool _e3311 = local_51;
        if (_e3311) {
            local_52 = (dot(Cd_1, Cd_1) > (Rd * Rd));
        } else {
            local_52 = false;
        }
        bool _e3318 = local_52;
        if (_e3318) {
            float td_1 = (tcd_1 - sqrt(((Rd * Rd) - dc2_1)));
            vec3 pd_1 = ((rd_9 * td_1) - Cd_1);
            if ((((pd_1.y + Cd_1.y) - crel.y) > -1.0)) {
                bool _e3334 = sky_3;
                if (!(_e3334)) {
                    float _e3338 = scene_len_3;
                    local_54 = (td_1 < (_e3338 + 4.0));
                } else {
                    local_54 = true;
                }
                bool _e3343 = local_54;
                local_53 = _e3343;
            } else {
                local_53 = false;
            }
            bool _e3345 = local_53;
            if (_e3345) {
                vec3 nd_1 = (pd_1 / vec3(Rd));
                float ang_7 = atan(nd_1.z, nd_1.x);
                float pw_1 = ((td_1 * 0.0013) / max((Rd / 6.0), 1.0));
                float w1_1 = max(0.012, (pw_1 * 0.7));
                float w2_1 = max(0.008, (pw_1 * 0.5));
                float _e3374 = gnoise2_((vec2((ang_7 * 4.0), (nd_1.y * 6.0)) + vec2(_e19)));
                float cn_2 = abs((_e3374 - 0.5));
                float _e3388 = gnoise2_((vec2((ang_7 * 11.0), (nd_1.y * 15.0)) + vec2((_e19 + 7.0))));
                float cn2_1 = abs((_e3388 - 0.5));
                float cracks_1 = (((exp((-(cn_2) / w1_1)) * pow((0.012 / w1_1), 1.5)) + ((0.6 * exp((-(cn2_1) / w2_1))) * pow((0.008 / w2_1), 1.5))) * smoothstep(0.1, 0.8, s_21));
                float torn_1 = (exp((-(cn_2) / (w1_1 * 5.0))) * smoothstep(0.0, 0.6, s_21));
                float top_1 = exp((-((1.0 - nd_1.y)) * 14.0));
                float slope_1 = (0.5 + (0.7 * clamp(dot(nd_1, vec3(0.28221625, 0.94072086, 0.18814416)), 0.0, 1.0)));
                vec3 land_1 = ((((vec3(0.12, 0.15, 0.08) * (0.25 + (0.75 * day))) * (1.0 - (0.55 * dark))) * slope_1) * (1.0 + ((1.2 * max(nd_1.y, 0.0)) * glow_n)));
                col = mix(land_1, (vec3(0.05, 0.04, 0.035) * (0.3 + (0.6 * day))), clamp(torn_1, 0.0, 1.0));
                vec3 _e3481 = lava_ramp((0.55 + (0.4 * clamp(cracks_1, 0.0, 1.0))));
                add = ((((mix(_e3481, vec3(1.0500001, 1.2, 1.5), 0.3) * cracks_1) * 2.5) + (((PK_HOT * top_1) * 1.5) * s_21)) * _e18);
                float _e3498 = scene_len_3;
                scene_len_3 = min(_e3498, td_1);
            }
        }
    }
    if (burst) {
        local_55 = (bt_1 < 18.0);
    } else {
        local_55 = false;
    }
    bool _e3505 = local_55;
    if (_e3505) {
        float Rw = (120.0 + (520.0 * (1.0 - exp((-(bt_1) * 0.3)))));
        float Hw = (30.0 + (170.0 * (1.0 - exp((-(bt_1) * 0.45)))));
        vec2 c2_ = (cam_1.xz - _e16.xz);
        vec2 v2_1 = rd_9.xz;
        float a2_ = dot(v2_1, v2_1);
        float b2_ = dot(c2_, v2_1);
        float disc_3 = ((b2_ * b2_) - (a2_ * (dot(c2_, c2_) - (Rw * Rw))));
        if ((a2_ > 1e-6)) {
            local_56 = (disc_3 > 0.0);
        } else {
            local_56 = false;
        }
        bool _e3545 = local_56;
        if (_e3545) {
            float sq = sqrt(disc_3);
            bool loop_init_19 = true;
            while(true) {
                if (!loop_init_19) {
                    int _e3618 = s_7;
                    s_7 = (_e3618 + 1);
                }
                loop_init_19 = false;
                int _e3551 = s_7;
                if ((_e3551 < 2)) {
                } else {
                    break;
                }
                {
                    int _e3556 = s_7;
                    float tw_3 = ((-(b2_) + ((_e3556 == 1) ? sq : -(sq))) / a2_);
                    if (!((tw_3 <= 0.0))) {
                        bool _e3567 = sky_3;
                        if (!(_e3567)) {
                            float _e3571 = scene_len_3;
                            local_58 = (tw_3 > _e3571);
                        } else {
                            local_58 = false;
                        }
                        bool _e3574 = local_58;
                        local_57 = _e3574;
                    } else {
                        local_57 = true;
                    }
                    bool _e3576 = local_57;
                    if (_e3576) {
                        continue;
                    }
                    vec3 pw_2 = (cam_1 + (rd_9 * tw_3));
                    float hy = (pw_2.y - _e16.y);
                    float aw = atan((pw_2.z - _e16.z), (pw_2.x - _e16.x));
                    float _e3598 = gfbm2_(vec2(((aw * 7.0) + _e19), ((hy * 0.03) - (bt_1 * 0.3))));
                    float top_2 = (Hw * (0.55 + (0.8 * _e3598)));
                    float _e3604 = dust;
                    dust = max(_e3604, ((smoothstep(top_2, (top_2 * 0.3), hy) * smoothstep(-6.0, 2.0, hy)) * (0.5 + (0.6 * _e3598))));
                }
            }
            float fade_1 = (exp((-(bt_1) / 4.0)) * smoothstep(0.0, 0.3, bt_1));
            vec3 lit_5 = (((vec3(0.2, 0.18, 0.16) * (0.25 + (0.75 * day))) * (1.0 - (0.6 * dark))) + (((vec3(0.2, 0.28, 0.5) * burn) * 0.6) * exp((-(Rw) / 500.0))));
            vec3 _e3656 = col;
            float _e3657 = dust;
            col = mix(_e3656, lit_5, ((clamp((_e3657 * fade_1), 0.0, 1.0) * 0.85) * _e18));
            vec3 _e3664 = add;
            float _e3665 = dust;
            add = (_e3664 * (1.0 - (clamp((_e3665 * fade_1), 0.0, 1.0) * 0.6)));
        }
    }
    if (burst) {
        local_59 = (bt_1 < 14.0);
    } else {
        local_59 = false;
    }
    bool _e3678 = local_59;
    if (_e3678) {
        float He = (60.0 + (460.0 * (1.0 - exp((-(bt_1) * 0.9)))));
        float Re = (45.0 + (70.0 * (1.0 - exp((-(bt_1) * 0.6)))));
        vec3 _e3703 = ray_seg(rd_9, crel, (crel + vec3(0.0, He, 0.0)));
        if ((_e3703.x < (Re * 1.6))) {
            vec3 X_4 = ((rd_9 * _e3703.y) - crel);
            float side_1 = dot(X_4, normalize((cross(rd_9, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0))));
            float _e3735 = gfbm2_(vec2((((side_1 / Re) * 1.5) + _e19), (((X_4.y / Re) * 0.6) - (bt_1 * 0.8))));
            float shell = ((exp(-(pow(((_e3703.x - (Re * 0.6)) / (Re * 0.5)), 2.0))) * (0.4 + (0.9 * _e3735))) * smoothstep(He, (He * 0.7), X_4.y));
            float dens_1 = (((clamp((shell * 1.1), 0.0, 1.0) * exp((-(max((bt_1 - 5.0), 0.0)) / 3.0))) * (1.0 - smoothstep(11.0, 14.0, bt_1))) * smoothstep((Re * 1.2), (Re * 2.6), length(crel.xz)));
            float _e3783 = scene_len_3;
            float _e3786 = scene_len_3;
            bool _e3793 = sky_3;
            float vis = (!(_e3793) ? (1.0 - smoothstep((_e3783 - 1.0), (_e3786 + 1.0), _e3703.y)) : 1.0);
            vec3 _e3821 = lava_ramp(0.55);
            vec3 lit_6 = ((((vec3(0.09, 0.075, 0.065) * (0.3 + (0.7 * day))) * (1.0 - (0.5 * dark))) + ((vec3(0.018, 0.044, 0.12) * burn) * (0.5 + _e3735))) + ((_e3821 * exp((-(max(X_4.y, 0.0)) / 25.0))) * 0.15));
            vec3 _e3833 = col;
            col = mix(_e3833, lit_6, (((dens_1 * 0.9) * vis) * _e18));
            vec3 _e3839 = add;
            add = (_e3839 * (1.0 - ((dens_1 * 0.5) * vis)));
        }
    }
    if (popped) {
        vec3 amb_3 = ((vec3(0.2, 0.19, 0.19) * (0.2 + (0.8 * day))) * (1.0 - (0.5 * dark)));
        float _e3860 = scene_len_3;
        bool _e3861 = sky_3;
        vec4 _e3866 = pk_mushroom(rd_9, crel, mt_1, _e19, (_e3861 ? 1000000000.0 : _e3860), in_1.position.xy, amb_3, _e11);
        float f_10 = ((after * smoothstep(0.0, 0.8, mt_1)) * _e18);
        vec3 _e3872 = col;
        vec3 _e3873 = col;
        col = mix(_e3872, ((_e3873 * _e3866.w) + _e3866.xyz), f_10);
        vec3 _e3879 = add;
        add = (_e3879 * mix(1.0, _e3866.w, (0.85 * f_10)));
    }
    bool loop_init_20 = true;
    while(true) {
        if (!loop_init_20) {
            int _e4330 = i_19;
            i_19 = (_e4330 + 1);
        }
        loop_init_20 = false;
        int _e3888 = i_19;
        if ((_e3888 < PK_N)) {
        } else {
            break;
        }
        {
            int _e3891 = i_19;
            vec4 e_3 = em[_e3891];
            float et_4 = (_e11 - e_3.w);
            int _e3896 = i_19;
            float Lb_1 = blt[_e3896];
            if (!((et_4 <= 0.0))) {
                local_60 = (Lb_1 < 0.002);
            } else {
                local_60 = true;
            }
            bool _e3907 = local_60;
            if (_e3907) {
                continue;
            }
            int _e3908 = i_19;
            float fi_14 = float(_e3908);
            vec3 A_4 = ((e_3.xyz - cam_1) + vec3(0.0, 406.0, 0.0));
            int _e3917 = i_19;
            float _e3919 = fa[_e3917];
            int _e3922 = i_19;
            float _e3924 = fa[_e3922];
            vec3 F_3 = (NX0_ + (((re1_ * cos(_e3919)) + (re2_ * sin(_e3924))) * RR));
            float _e3930 = pk_lead(et_4, fi_14);
            int _e3934 = i_19;
            uint _e3939 = pcg(((uint(_e19) * 31u) + (uint(_e3934) * 7919u)));
            float tc_3 = (et_4 - PK_SHOOT);
            bool held = (tc_3 > 0.0);
            float rc_3 = ((held ? (2.0 + (2.5 * exp((-(tc_3) * 6.0)))) : 1.0) * _e18);
            float _e3960 = scene_len_3;
            bool _e3961 = sky_3;
            bool _e3962 = cloud_2;
            vec3 _e3963 = pk_bolt(rdb, A_4, F_3, _e3930, _e3939, 32, 1.0, (held ? 1.0 : 0.0), rc_3, _e11, _e3960, _e3961, _e3962);
            float gl = (min(Lb_1, 2.0) / max(Lb_1, 0.001));
            c_13 = (((PK_WHITE * _e3963.x) * 1.1) + ((PK_ARC * _e3963.y) * gl));
            if (!(held)) {
                vec3 _e3983 = pk_bolt_at(A_4, F_3, _e3930, _e3939, 32, 1.0);
                float th_2 = max(dot(_e3983, rdb), 0.0);
                float dh_1 = length((_e3983 - (rdb * th_2)));
                float wh = max(2.0, (th_2 * 0.0013));
                vec3 _e3994 = c_13;
                float _e4019 = scene_len_3;
                bool _e4020 = sky_3;
                bool _e4021 = cloud_2;
                float _e4022 = pk_occ(th_2, _e4019, _e4020, _e4021);
                c_13 = (_e3994 + ((((((PK_WHITE * exp(-(pow((dh_1 / (wh * 1.2)), 2.0)))) * 1.5) + ((PK_ARC * exp((-(dh_1) / (wh * 6.0)))) * 0.5)) * (2.0 / wh)) * _e4022) * 3.0));
            }
            float br = (held ? (0.5 * exp((-(tc_3) * 7.0))) : 1.0);
            if ((br > 0.01)) {
                j_5 = 0;
                bool loop_init_21 = true;
                while(true) {
                    if (!loop_init_21) {
                        int _e4140 = j_5;
                        j_5 = (_e4140 + 1);
                    }
                    loop_init_21 = false;
                    int _e4039 = j_5;
                    if ((_e4039 < 4)) {
                    } else {
                        break;
                    }
                    {
                        int _e4042 = j_5;
                        uint _e4047 = pcg((_e3939 + (uint(_e4042) * 9541u)));
                        uvec3 _e4051 = pcg3d(uvec3(_e4047, 9u, 1u));
                        vec3 hv_3 = (vec3(_e4051) * 2.3283064e-10);
                        float ub_1 = (0.04 + (0.27 * hv_3.x));
                        float bh = clamp(((min(_e3930, 0.36) - ub_1) / (0.07 + (0.08 * hv_3.y))), 0.0, 1.0);
                        if ((bh <= 0.0)) {
                            continue;
                        }
                        vec3 _e4074 = pk_bolt_at(A_4, F_3, ub_1, _e3939, 32, 1.0);
                        vec3 D_2 = normalize((F_3 - A_4));
                        vec3 e1_5 = normalize(cross(D_2, vec3(0.0, 1.0, 0.0)));
                        vec3 e2_5 = cross(D_2, e1_5);
                        float ba_1 = (hv_3.z * TAU);
                        vec3 dir_3 = normalize((D_2 + (((e1_5 * cos(ba_1)) + (e2_5 * sin(ba_1))) * (0.5 + (0.5 * hv_3.y)))));
                        float lb = (length((F_3 - A_4)) * (0.06 + (0.1 * hv_3.y)));
                        float _e4115 = scene_len_3;
                        bool _e4116 = sky_3;
                        bool _e4117 = cloud_2;
                        vec3 _e4118 = pk_bolt(rdb, _e4074, (_e4074 + (dir_3 * lb)), bh, _e4047, 8, 1.5, 0.0, (rc_3 * 0.6), _e11, _e4115, _e4116, _e4117);
                        vec3 _e4119 = c_13;
                        c_13 = (_e4119 + (((((PK_WHITE * _e4118.x) * 0.7) + (((PK_ARC * _e4118.y) * 0.8) * gl)) * br) * (1.0 - (0.6 * _e4118.z))));
                    }
                }
            }
            vec3 _e4146 = ray_seg(rdb, A_4, (A_4 + ((F_3 - A_4) * _e3930)));
            vec3 _e4147 = c_13;
            float _e4166 = scene_len_3;
            bool _e4167 = sky_3;
            bool _e4168 = cloud_2;
            float _e4169 = pk_occ(_e4146.y, _e4166, _e4167, _e4168);
            c_13 = (_e4147 + ((((vec3(0.5, 0.55, 1.0) * exp((-(_e4146.x) / max(50.0, (_e4146.y * 0.03))))) * 0.025) * gl) * _e4169));
            ck = vec3(0.0);
            if (held) {
                float tf_1 = max(dot(F_3, rdb), 0.0);
                float df_1 = length((F_3 - (rdb * tf_1)));
                float wf = max(5.0, (tf_1 * 0.0016));
                float _e4185 = scene_len_3;
                bool _e4186 = sky_3;
                bool _e4187 = cloud_2;
                float _e4188 = pk_occ(tf_1, _e4185, _e4186, _e4187);
                float fan = (df_1 / max(tf_1, 1.0));
                ck = ((((((PK_WHITE * exp(-(pow((df_1 / (wf * 1.1)), 2.0)))) * 1.4) + ((PK_ARC * exp((-(df_1) / (wf * 3.0)))) * 0.6)) * (5.0 / wf)) + (((PK_ARC * exp((-(fan) / 0.006))) * 0.12) * ((tf_1 > 0.0) ? 1.0 : 0.0))) * _e4188);
                j_6 = 0;
                bool loop_init_22 = true;
                while(true) {
                    if (!loop_init_22) {
                        int _e4317 = j_6;
                        j_6 = (_e4317 + 1);
                    }
                    loop_init_22 = false;
                    int _e4234 = j_6;
                    if ((_e4234 < 3)) {
                    } else {
                        break;
                    }
                    {
                        int _e4237 = j_6;
                        uint _e4248 = pcg(((_e3939 + (uint(_e4237) * 977u)) + (uint((_e11 * 20.0)) * 40503u)));
                        uvec3 _e4252 = pcg3d(uvec3(_e4248, 4u, 2u));
                        vec3 hv_4 = (vec3(_e4252) * 2.3283064e-10);
                        int _e4256 = i_19;
                        float _e4258 = fa[_e4256];
                        float ta_1 = (_e4258 + ((hv_4.x - 0.5) * 0.9));
                        vec3 dir_4 = normalize((((((re1_ * cos(ta_1)) + (re2_ * sin(ta_1))) * RR) + ((rn * (hv_4.y - 0.5)) * 60.0)) - (F_3 - NX0_)));
                        float _e4294 = scene_len_3;
                        bool _e4295 = sky_3;
                        bool _e4296 = cloud_2;
                        vec3 _e4297 = pk_bolt(rdb, F_3, (F_3 + (dir_4 * (40.0 + (70.0 * hv_4.z)))), 1.0, _e4248, 7, 1.4, 0.0, (0.8 * _e18), _e11, _e4294, _e4295, _e4296);
                        vec3 _e4298 = ck;
                        ck = (_e4298 + ((((PK_WHITE * _e4297.x) * 0.8) + ((PK_ARC * _e4297.y) * 0.8)) * (1.0 - (_e4297.z * 0.7))));
                    }
                }
            }
            vec3 _e4320 = add;
            vec3 _e4321 = c_13;
            vec3 _e4323 = ck;
            add = (_e4320 + (((_e4321 * Lb_1) + (_e4323 * min(Lb_1, 2.5))) * _e18));
        }
    }
    float _e4333 = fed;
    float ring_vis = ((clamp((_e4333 * 2.0), 0.0, 1.0) * (1.0 - smoothstep(18.1, 18.199999, _e11))) * float(!(popped)));
    float tcn = dot(NX, rd_9);
    float lum_n = (Rn / 14.0);
    if ((ring_vis > 0.0)) {
        local_61 = (RR > 1.0);
    } else {
        local_61 = false;
    }
    bool _e4356 = local_61;
    if (_e4356) {
        float dn_4 = dot(rd_9, rn);
        float tpl = (dot(NX0_, rn) / ((abs(dn_4) < 0.0001) ? 0.0001 : dn_4));
        if ((tpl > 0.0)) {
            vec3 X_5 = ((rd_9 * tpl) - NX0_);
            float rr_2 = length(X_5);
            float th_3 = atan(dot(X_5, re2_), dot(X_5, re1_));
            float fp = (max((tpl * 0.0013), 0.3) / max(abs(dn_4), 0.1));
            float rho = (rr_2 - RR);
            float _e4392 = gnoise2_(vec2(((th_3 * 4.0) + (spin * 0.5)), _e19));
            float W = ((24.0 + (10.0 * charge)) * (0.7 + (0.6 * _e4392)));
            if ((rho > ((-(W) - 40.0) - (fp * 4.0)))) {
                local_62 = (rho < (90.0 + (fp * 4.0)));
            } else {
                local_62 = false;
            }
            bool _e4413 = local_62;
            if (_e4413) {
                bool loop_init_23 = true;
                while(true) {
                    if (!loop_init_23) {
                        int _e4522 = i_20;
                        i_20 = (_e4522 + 1);
                    }
                    loop_init_23 = false;
                    int _e4422 = i_20;
                    if ((_e4422 < PK_N)) {
                    } else {
                        break;
                    }
                    {
                        int _e4425 = i_20;
                        float _e4428 = em[_e4425].w;
                        float dt_4 = (_e11 - ((_e4428 + PK_SHOOT) - 0.03));
                        if ((dt_4 <= 0.0)) {
                            continue;
                        }
                        float reach = ((PK_RING_V * dt_4) * (1.0 + (0.6 * dt_4)));
                        int _e4443 = i_20;
                        float _e4445 = fa[_e4443];
                        d_6 = (th_3 - _e4445);
                        float _e4448 = d_6;
                        float _e4450 = d_6;
                        d_6 = (_e4448 - (TAU * floor((_e4450 / TAU))));
                        float _e4456 = lit;
                        float _e4461 = d_6;
                        lit = max(_e4456, smoothstep((reach + 0.03), (reach - 0.03), _e4461));
                        float _e4464 = d_6;
                        float _e4465 = d_6;
                        float _e4468 = d_6;
                        float ds_1 = ((_e4468 > 5.8831854) ? (_e4465 - TAU) : _e4464);
                        float _e4472 = lit_soft;
                        lit_soft = max(_e4472, (smoothstep(-0.35, 0.0, ds_1) * smoothstep((reach + 0.35), (reach - 0.05), ds_1)));
                        float _e4483 = lead;
                        float _e4484 = d_6;
                        lead = max(_e4483, (exp(-(pow(((_e4484 - reach) / 0.05), 2.0))) * (1.0 - smoothstep(3.7699115, TAU, reach))));
                        float _e4499 = lead;
                        float _e4500 = d_6;
                        float _e4502 = d_6;
                        lead = max(_e4499, ((exp(-(pow((min(_e4500, (TAU - _e4502)) / 0.04), 2.0))) * (0.35 + (1.5 * exp((-(dt_4) * 4.0))))) * power));
                    }
                }
                float lw = max(2.2, fp);
                float edge_2 = (exp(-(pow((rho / lw), 2.0))) * (2.2 / lw));
                float iw = max(1.4, fp);
                float inner = (exp(-(pow(((rho + W) / iw), 2.0))) * (1.4 / iw));
                float body = (smoothstep((-(W) - fp), (-(W) + fp), rho) * smoothstep(fp, -(fp), rho));
                float _e4564 = gnoise2_(vec2((((th_3 * RR) * 0.03) - (spin * 4.0)), ((rho * 0.08) + _e19)));
                float fw = max(0.9, fp);
                bool loop_init_24 = true;
                while(true) {
                    if (!loop_init_24) {
                        int _e4639 = f;
                        f = (_e4639 + 1);
                    }
                    loop_init_24 = false;
                    int _e4571 = f;
                    if ((_e4571 < 3)) {
                    } else {
                        break;
                    }
                    {
                        int _e4575 = f;
                        int _e4582 = f;
                        uint _e4591 = pcg(((uint(_e19) + (uint(_e4575) * 81u)) + (uint(((_e11 * 14.0) + (float(_e4582) * 0.33))) * 40503u)));
                        float x_15 = ((th_3 * RR) / 16.0);
                        float _e4600 = pk_jg(x_15, _e4591);
                        float _e4607 = pk_jg((x_15 * 3.1), (_e4591 ^ 119u));
                        float y_6 = ((-(W) * 0.5) + ((W * 0.45) * ((_e4600 * 0.7) + (_e4607 * 0.3))));
                        float _e4617 = pk_jg((x_15 * 0.09), (_e4591 ^ 4660u));
                        float on_1 = smoothstep(0.1, 0.3, (((_e4617 * 0.5) + 0.5) - 0.2));
                        float _e4627 = arcs;
                        arcs = (_e4627 + ((exp(-(pow(((rho - y_6) / fw), 2.0))) * (0.9 / fw)) * on_1));
                    }
                }
                float haze_2 = (exp((-(max(rho, 0.0)) / 45.0)) * exp((-(max((-(rho) - W), 0.0)) / 30.0)));
                float level = ((((0.55 + (0.6 * charge)) + (0.5 * burn)) + ((0.5 * unstable) * (0.5 + (0.5 * sin((_e11 * 47.0)))))) * ring_vis);
                vec3 _e4677 = pk_heat(1.0);
                vec3 _e4686 = pk_heat(0.75);
                vec3 _e4695 = pk_heat((0.25 + (0.35 * _e4564)));
                float _e4708 = arcs;
                float _e4717 = lock;
                c_14 = (((((_e4677 * edge_2) * (0.35 + ((1.0 * _e4564) * _e4564))) + ((_e4686 * inner) * 0.25)) + ((_e4695 * body) * (0.2 + ((0.4 * _e4564) * _e4564)))) + ((vec3(3.35, 3.95, 6.4) * _e4708) * (((0.5 + (0.8 * charge)) + (0.5 * burn)) + (1.5 * _e4717))));
                vec3 _e4724 = c_14;
                float _e4725 = lit;
                vec3 _e4728 = pk_heat(0.1);
                float _e4732 = lit_soft;
                float _e4736 = lead;
                vec3 _e4748 = pk_heat(0.2);
                float _e4749 = lit;
                float _e4756 = fed;
                c_14 = ((((_e4724 * _e4725) + (((_e4728 * haze_2) * 0.35) * _e4732)) + (((PK_WHITE * _e4736) * ((edge_2 * 0.4) + (body * 0.25))) * 2.0)) + ((((_e4748 * (1.0 - _e4749)) * edge_2) * 0.08) * clamp(_e4756, 0.0, 1.0)));
                vec3 _e4760 = add;
                vec3 _e4761 = c_14;
                float _e4763 = scene_len_3;
                bool _e4764 = sky_3;
                bool _e4765 = cloud_2;
                float _e4766 = pk_occ(tpl, _e4763, _e4764, _e4765);
                add = (_e4760 + (((_e4761 * level) * _e4766) * _e18));
            }
            float fill = ((fuse * ((0.9 * (merged ? exp((-(merge_t) * 1.2)) : 1.0)) + (0.22 * burn))) * (1.0 - crush));
            if ((fill > 0.001)) {
                local_63 = (rho < -(W));
            } else {
                local_63 = false;
            }
            bool _e4792 = local_63;
            if (_e4792) {
                float _e4807 = gfbm2_(vec2((((th_3 * 2.0) + (rr_2 * 0.02)) - (_e11 * 1.4)), ((rr_2 * 0.03) - (_e11 * 0.9))));
                float dsc = (((fill * (0.3 + (0.7 * _e4807))) * (0.35 + (0.65 * clamp((1.0 - (rr_2 / RR)), 0.0, 1.0)))) * smoothstep(-(W), (-(W) - 15.0), rho));
                vec3 _e4828 = add;
                vec3 _e4834 = pk_heat((0.25 + ((0.45 * _e4807) * fill)));
                float _e4839 = scene_len_3;
                bool _e4840 = sky_3;
                bool _e4841 = cloud_2;
                float _e4842 = pk_occ(tpl, _e4839, _e4840, _e4841);
                add = (_e4828 + (((((_e4834 * dsc) * 0.5) * ring_vis) * _e4842) * _e18));
            }
        }
    }
    if ((Rn > 0.01)) {
        local_64 = (tcn > 0.0);
    } else {
        local_64 = false;
    }
    bool _e4853 = local_64;
    if (_e4853) {
        float dcn = length((NX - (rd_9 * tcn)));
        float _e4858 = scene_len_3;
        bool _e4859 = sky_3;
        bool _e4860 = cloud_2;
        float _e4861 = pk_occ((tcn - Rn), _e4858, _e4859, _e4860);
        float wpx = max(Rn, (tcn * 0.0016));
        float en_1 = (Rn / wpx);
        vec3 hx = normalize((cross(rd_9, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
        vec3 hy_1 = cross(hx, rd_9);
        vec3 o_7 = ((rd_9 * tcn) - NX);
        float ang_8 = atan(dot(o_7, hy_1), dot(o_7, hx));
        float _e4893 = gfbm2_(vec2(((ang_8 * 2.5) + _e19), (((dcn / wpx) * 1.5) - (_e11 * 3.0))));
        float core_4 = (1.0 - smoothstep((wpx * 0.9), (wpx * 1.0), (dcn * (0.94 + (0.12 * _e4893)))));
        float rim_1 = exp(-(pow(((dcn - wpx) / (wpx * 0.12)), 2.0)));
        vec3 _e4915 = pk_heat(1.0);
        vec3 _e4920 = pk_heat(0.7);
        vec3 _e4930 = pk_heat(0.45);
        vec3 _e4948 = pk_heat(0.1);
        star = (((((_e4915 * 0.9) * core_4) + (((_e4920 * rim_1) * (0.6 + (0.5 * _e4893))) * en_1)) + (((_e4930 * exp((-(max((dcn - wpx), 0.0)) / (wpx * 0.35)))) * (0.3 + (0.4 * _e4893))) * en_1)) + (((_e4948 * exp((-(dcn) / (wpx * 3.0)))) * 0.5) * en_1));
        if ((fall > 0.0)) {
            vec3 _e4968 = ray_seg(rd_9, NX, (NX + vec3(0.0, (120.0 * fall), 0.0)));
            float wq = max(2.0, (_e4968.y * 0.0013));
            vec3 _e4974 = star;
            vec3 _e4976 = pk_heat(0.6);
            star = (_e4974 + ((((_e4976 * exp(-(pow((_e4968.x / wq), 2.0)))) * (3.0 / wq)) * (1.0 - _e4968.z)) * fall));
        }
        vec3 _e4993 = add;
        vec3 _e4994 = star;
        add = (_e4993 + ((_e4994 * _e4861) * _e18));
    }
    if (merged) {
        local_65 = (merge_t < 6.0);
    } else {
        local_65 = false;
    }
    bool _e5003 = local_65;
    if (_e5003) {
        float tp_2 = (NX.y / ((abs(rd_9.y) < 1e-5) ? 1e-5 : rd_9.y));
        if ((tp_2 > 0.0)) {
            vec3 pp_3 = (rd_9 * tp_2);
            float rr_3 = length((pp_3.xz - NX.xz));
            float ap_1 = atan((pp_3.z - NX.z), (pp_3.x - NX.x));
            float R_3 = (1400.0 * (1.0 - exp((-(merge_t) * 0.9))));
            float th_4 = (5.0 + (22.0 * merge_t));
            float _e5056 = gfbm2_(vec2((ap_1 * 9.0), ((rr_3 * 0.004) + _e19)));
            ring = ((exp(-(pow(((rr_3 - R_3) / th_4), 2.0))) * exp((-(merge_t) * 1.5))) * clamp((0.2 + (1.1 * _e5056)), 0.0, 1.0));
            float sec = floor((ap_1 / 0.44879895));
            float _e5070 = fh21_(vec2(sec, _e19));
            float ac_1 = ((((sec + 0.5) + (0.5 * (_e5070 - 0.5))) * TAU) / 14.0);
            float k1_ = (rr_3 / 90.0);
            float k2_ = (rr_3 / 25.0);
            float _e5089 = fh21_(vec2(((sec * 7.0) + floor(k1_)), _e19));
            float _e5097 = fh21_(vec2((((sec * 7.0) + floor(k1_)) + 1.0), _e19));
            float _e5109 = fh21_(vec2(((sec * 5.0) + floor(k2_)), (_e19 + 3.0)));
            float _e5119 = fh21_(vec2((((sec * 5.0) + floor(k2_)) + 1.0), (_e19 + 3.0)));
            float kink = (((mix(_e5089, _e5097, fract(k1_)) * 60.0) + (mix(_e5109, _e5119, fract(k2_)) * 14.0)) - 37.0);
            float lat_1 = abs((((ap_1 - ac_1) * rr_3) - (kink * smoothstep(40.0, 200.0, rr_3))));
            float wc_1 = (1.5 + (rr_3 * 0.002));
            float reach_1 = (1600.0 * (1.0 - exp((-(merge_t) * 2.5))));
            float _e5147 = ring;
            ring = (_e5147 + ((((exp(-(pow((lat_1 / wc_1), 2.0))) * smoothstep(reach_1, (reach_1 - 200.0), rr_3)) * smoothstep((RR * 0.9), (RR * 1.3), rr_3)) * exp((-(merge_t) * 1.8))) * 1.6));
            float wfar = max(1.0, (tp_2 * 0.002));
            vec3 _e5175 = add;
            float _e5180 = ring;
            float _e5193 = scene_len_3;
            bool _e5194 = sky_3;
            bool _e5195 = cloud_2;
            float _e5196 = pk_occ(tp_2, _e5193, _e5194, _e5195);
            add = (_e5175 + (((((vec3(1.2249999, 1.4849999, 2.88) * _e5180) * min(1.0, (30.0 / wfar))) * smoothstep(0.03, 0.12, abs(rd_9.y))) * _e5196) * _e18));
        }
    }
    float dl_t = (_e11 - 7.75);
    if ((dl_t > 0.0)) {
        local_66 = (_e11 < 8.7);
    } else {
        local_66 = false;
    }
    bool _e5209 = local_66;
    if (_e5209) {
        vec3 G = (crel - vec3(0.0, 1.0, 0.0));
        float dl_2 = ((dl_t * PK_SHOOT) / 0.64999974);
        float _e5220 = pk_lead(dl_2, 3.0);
        uint _e5226 = pcg(((uint(_e19) * 13u) + 77u));
        float lv = ((_e11 > PK_DROP) ? (3.0 * exp((-((_e11 - PK_DROP)) * 9.0))) : (0.3 + (0.4 * smoothstep(PK_CREEP, PK_SHOOT, dl_2))));
        float _e5250 = scene_len_3;
        bool _e5251 = sky_3;
        bool _e5252 = cloud_2;
        vec3 _e5253 = pk_bolt(rdb, NX, G, _e5220, _e5226, 24, 0.7, 0.0, (1.6 * _e18), _e11, _e5250, _e5251, _e5252);
        c_15 = ((PK_WHITE * _e5253.x) + (PK_ARC * _e5253.y));
        if ((_e11 < PK_DROP)) {
            vec3 _e5266 = pk_bolt_at(NX, G, _e5220, _e5226, 24, 0.7);
            float th_5 = max(dot(_e5266, rdb), 0.0);
            float dh_2 = length((_e5266 - (rdb * th_5)));
            float wh_1 = max(2.0, (th_5 * 0.0013));
            vec3 _e5277 = c_15;
            float _e5302 = scene_len_3;
            bool _e5303 = sky_3;
            bool _e5304 = cloud_2;
            float _e5305 = pk_occ(th_5, _e5302, _e5303, _e5304);
            c_15 = (_e5277 + ((((((PK_WHITE * exp(-(pow((dh_2 / (wh_1 * 1.2)), 2.0)))) * 1.5) + ((PK_ARC * exp((-(dh_2) / (wh_1 * 6.0)))) * 0.5)) * (2.0 / wh_1)) * _e5305) * 3.0));
        }
        bool loop_init_25 = true;
        while(true) {
            if (!loop_init_25) {
                int _e5403 = j_7;
                j_7 = (_e5403 + 1);
            }
            loop_init_25 = false;
            int _e5312 = j_7;
            if ((_e5312 < 3)) {
            } else {
                break;
            }
            {
                int _e5315 = j_7;
                uint _e5320 = pcg((_e5226 + (uint(_e5315) * 9541u)));
                uvec3 _e5324 = pcg3d(uvec3(_e5320, 9u, 1u));
                vec3 hv_5 = (vec3(_e5324) * 2.3283064e-10);
                float ub_2 = (0.05 + (0.28 * hv_5.x));
                float bh_1 = clamp(((min(_e5220, 0.36) - ub_2) / (0.07 + (0.08 * hv_5.y))), 0.0, 1.0);
                if ((bh_1 > 0.0)) {
                    vec3 _e5347 = pk_bolt_at(NX, G, ub_2, _e5226, 24, 0.7);
                    float ba_2 = (hv_5.z * TAU);
                    vec3 dir_5 = normalize(vec3((cos(ba_2) * (0.6 + (0.6 * hv_5.y))), -1.0, (sin(ba_2) * (0.6 + (0.6 * hv_5.y)))));
                    float _e5380 = scene_len_3;
                    bool _e5381 = sky_3;
                    bool _e5382 = cloud_2;
                    vec3 _e5383 = pk_bolt(rdb, _e5347, (_e5347 + (dir_5 * (40.0 + (70.0 * hv_5.y)))), bh_1, _e5320, 8, 1.5, 0.0, (1.0 * _e18), _e11, _e5380, _e5381, _e5382);
                    vec3 _e5384 = c_15;
                    c_15 = (_e5384 + ((((PK_WHITE * _e5383.x) * 0.7) + ((PK_ARC * _e5383.y) * 0.8)) * (1.0 - (0.6 * _e5383.z))));
                }
            }
        }
        float st_2 = (smoothstep(7.9999995, 8.299999, _e11) * (1.0 - smoothstep(PK_DROP, 8.5, _e11)));
        if ((st_2 > 0.0)) {
            bool loop_init_26 = true;
            while(true) {
                if (!loop_init_26) {
                    int _e5505 = j_8;
                    j_8 = (_e5505 + 1);
                }
                loop_init_26 = false;
                int _e5419 = j_8;
                if ((_e5419 < 4)) {
                } else {
                    break;
                }
                {
                    int _e5425 = j_8;
                    uint _e5430 = pcg(((uint(_e19) * 7u) + (uint(_e5425) * 97u)));
                    uvec3 _e5434 = pcg3d(uvec3(_e5430, 2u, 8u));
                    vec3 hv_6 = (vec3(_e5434) * 2.3283064e-10);
                    float a0_1 = (hv_6.x * TAU);
                    vec3 O = (crel + (vec3(cos(a0_1), 0.0, sin(a0_1)) * (6.0 + (30.0 * hv_6.y))));
                    float _e5456 = mh(uint((_e11 * 30.0)), _e5430, 3u);
                    float fl_2 = step(0.3, _e5456);
                    float _e5481 = scene_len_3;
                    bool _e5482 = sky_3;
                    bool _e5483 = cloud_2;
                    vec3 _e5484 = pk_bolt(rdb, O, (O + vec3(((hv_6.z - 0.5) * 20.0), (20.0 + (35.0 * hv_6.z)), ((hv_6.y - 0.5) * 20.0))), st_2, _e5430, 8, 2.2, 1.0, (0.3 * _e18), _e11, _e5481, _e5482, _e5483);
                    vec3 _e5485 = c_15;
                    c_15 = (_e5485 + (((((PK_WHITE * _e5484.x) * 0.5) + ((PK_ARC * _e5484.y) * 0.6)) * fl_2) * (1.0 - (0.6 * _e5484.z))));
                }
            }
        }
        vec3 _e5508 = add;
        vec3 _e5509 = c_15;
        add = (_e5508 + ((_e5509 * lv) * _e18));
    }
    if ((burn > 0.001)) {
        vec3 G_1 = (crel - vec3(0.0, 14.0, 0.0));
        float xh = clamp(((_e11 - PK_DROP) / 0.10000038), 0.0, 1.0);
        float xt = clamp((((_e11 - PK_CUT) - 0.2) / 0.4), 0.0, 1.0);
        float u_head = (xh * xh);
        float u_top = (xt * xt);
        vec3 A_5 = (NX + ((G_1 - NX) * u_top));
        vec3 B_2 = (NX + ((G_1 - NX) * u_head));
        vec3 _e5540 = ray_seg(rdb, A_5, B_2);
        float lenb = length((G_1 - NX));
        float qz = mix(u_top, u_head, _e5540.z);
        float along_1 = (qz * lenb);
        float hgt = ((NX.y + ((G_1.y - NX.y) * qz)) - crel.y);
        rc_1 = (((11.0 + (1.2 * sin((_e11 * 23.0)))) + (0.9 * sin(((_e11 * 37.0) + 1.0)))) * (1.0 + (0.6 * exp((-(max(hit_t, 0.0)) * 2.0)))));
        float _e5581 = rc_1;
        rc_1 = ((_e5581 * (1.0 + (0.5 * exp((-(max(hgt, 0.0)) / 12.0))))) * _e18);
        float _e5594 = rc_1;
        float w_10 = max(_e5594, (_e5540.y * 0.0013));
        float _e5599 = rc_1;
        float e_4 = (_e5599 / w_10);
        float dd = _e5540.x;
        if ((dd < (w_10 * 40.0))) {
            float _e5605 = scene_len_3;
            float _e5608 = scene_len_3;
            bool _e5615 = sky_3;
            float vis_1 = (!(_e5615) ? (1.0 - smoothstep((_e5605 - 0.8), (_e5608 + 0.8), _e5540.y)) : 1.0);
            float vis_mix = mix(0.15, 1.0, vis_1);
            vec3 bdir = ((G_1 - NX) / vec3(max(lenb, 0.001)));
            vec3 e1_6 = normalize(cross(bdir, vec3(1.0, 0.0, 0.0)));
            vec3 e2_6 = cross(bdir, e1_6);
            vec3 ofs = ((rdb * _e5540.y) - (A_5 + ((B_2 - A_5) * _e5540.z)));
            float ang_9 = atan(dot(ofs, e2_6), dot(ofs, e1_6));
            float _e5652 = gnoise2_(vec2((ang_9 * 1.6), ((along_1 * 0.04) - (_e11 * 18.0))));
            float _e5663 = gnoise2_(vec2(((ang_9 * 2.3) + 7.0), ((along_1 * 0.09) - (_e11 * 25.0))));
            float pulse_1 = pow((0.5 + (0.5 * sin(((along_1 * 0.03) - (_e11 * 60.0))))), 6.0);
            float core_5 = exp(-(pow((dd / (w_10 * 0.42)), 2.0)));
            float inner_1 = (exp(-(pow((dd / (w_10 * 1.2)), 2.0))) * (0.6 + (0.8 * _e5652)));
            float outer = (exp(-(pow((dd / (w_10 * 2.6)), 2.0))) * (0.4 + (0.9 * _e5663)));
            float _e5708 = rc_1;
            float halo = ((exp((-(dd) / (_e5708 * 4.0))) + (exp(((-(dd) / max(_e5540.y, 1.0)) / 0.05)) * 0.1)) * (1.0 - smoothstep((w_10 * 25.0), (w_10 * 40.0), dd)));
            vec3 axis = (A_5 + ((B_2 - A_5) * _e5540.z));
            bool loop_init_27 = true;
            while(true) {
                if (!loop_init_27) {
                    int _e5864 = s_8;
                    s_8 = (_e5864 + 1);
                }
                loop_init_27 = false;
                int _e5740 = s_8;
                if ((_e5740 < 4)) {
                } else {
                    break;
                }
                {
                    int _e5746 = s_8;
                    int _e5753 = s_8;
                    uint _e5762 = pcg((((uint(_e19) * 3u) + (uint(_e5746) * 2529u)) + (uint(((_e11 * 18.0) + (float(_e5753) * 0.27))) * 25387u)));
                    uvec3 _e5766 = pcg3d(uvec3(_e5762, 6u, 6u));
                    vec3 hv_7 = (vec3(_e5766) * 2.3283064e-10);
                    float a0_2 = (hv_7.x * lenb);
                    float al_3 = (50.0 + (130.0 * hv_7.y));
                    float on_2 = (smoothstep(a0_2, (a0_2 + 8.0), along_1) * smoothstep((a0_2 + al_3), ((a0_2 + al_3) - 8.0), along_1));
                    if ((on_2 <= 0.0)) {
                        continue;
                    }
                    float _e5803 = pk_jg((along_1 / 9.0), _e5762);
                    float ph = (((hv_7.z * TAU) + ((along_1 * 0.02) * ((hv_7.x > 0.5) ? 1.0 : -1.0))) + (_e5803 * 0.9));
                    float _e5812 = rc_1;
                    float _e5818 = pk_jg((along_1 / 6.0), (_e5762 ^ 91u));
                    vec3 hp = (axis + ((((e1_6 * cos(ph)) + (e2_6 * sin(ph))) * _e5812) * (1.35 + (0.45 * _e5818))));
                    float th_6 = max(dot(hp, rdb), 0.0);
                    float _e5828 = rc_1;
                    float wh_2 = max((_e5828 * 0.1), (th_6 * 0.0012));
                    float _e5834 = strands;
                    float _e5843 = rc_1;
                    float _e5849 = scene_len_3;
                    float _e5852 = scene_len_3;
                    bool _e5858 = sky_3;
                    strands = (_e5834 + (((exp(-(pow((length((hp - (rdb * th_6))) / wh_2), 2.0))) * ((_e5843 * 0.1) / wh_2)) * on_2) * (!(_e5858) ? (1.0 - smoothstep((_e5849 - 0.8), (_e5852 + 0.8), th_6)) : 1.0)));
                }
            }
            b_6 = (((((PK_WHITE * core_5) * (1.0 + (0.6 * pulse_1))) + ((PK_HOT * inner_1) * (0.28 + (0.6 * pulse_1)))) + ((PK_DEEP * outer) * 0.4)) * e_4);
            vec3 _e5889 = b_6;
            b_6 = (_e5889 + ((((PK_WHITE * exp(-(pow(((((_e5540.z - 1.0) * (u_head - u_top)) * lenb) / 10.0), 2.0)))) * core_5) * 1.5) * (1.0 - step(1.0, u_head))));
            float _e5913 = strands;
            strands = (_e5913 * smoothstep(40.0, 110.0, along_1));
            vec3 _e5918 = add;
            vec3 _e5919 = b_6;
            float _e5932 = strands;
            add = (_e5918 + (((((_e5919 * vis_1) + ((((halo * PK_DEEP) * 0.12) * e_4) * vis_mix)) + ((vec3(3.59, 4.2, 6.42) * _e5932) * 2.2)) * burn) * _e18));
        }
        if (burst) {
            float Rf_1 = ((70.0 + ((130.0 * exp((-(bt_1) * 0.6))) * (1.0 - exp((-(bt_1) * 6.0))))) * (0.93 + (0.07 * sin((_e11 * 13.0)))));
            vec3 cf = (crel + vec3(0.0, (Rf_1 * 0.25), 0.0));
            float tcp = dot(cf, rd_9);
            float dc_1 = length((((rd_9 * max(tcp, 0.0)) - cf) * vec3(1.0, 1.7, 1.0)));
            if ((dc_1 < (Rf_1 * 4.0))) {
                local_67 = (tcp > 0.0);
            } else {
                local_67 = false;
            }
            bool _e5988 = local_67;
            if (_e5988) {
                vec3 hx_1 = normalize((cross(rd_9, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
                vec3 hy_2 = cross(hx_1, rd_9);
                vec3 on_3 = ((rd_9 * tcp) - cf);
                float ang_10 = atan(dot(on_3, hy_2), dot(on_3, hx_1));
                float _e6016 = gfbm2_(vec2(((ang_10 * 1.3) + _e19), (((dc_1 / Rf_1) * 2.0) - (_e11 * 2.5))));
                float fire_2 = exp(-(pow((dc_1 / (Rf_1 * (0.75 + (0.5 * _e6016)))), 2.0)));
                float heat_1 = (fire_2 * (0.4 + (0.6 * exp((-(dc_1) / (Rf_1 * 0.3))))));
                float low_1 = exp((-(max(((rd_9 * max(tcp, 0.0)) - crel).y, 0.0)) / 12.0));
                float _e6054 = scene_len_3;
                bool _e6056 = sky_3;
                float visf = ((!(_e6056) ? smoothstep((tcp - (Rf_1 * 1.3)), (tcp - (Rf_1 * 0.2)), _e6054) : 1.0) * mix(smoothstep(0.0, 0.5, heat_1), 1.0, smoothstep((Rf_1 * 0.8), (Rf_1 * 1.8), length(cf))));
                vec3 _e6072 = col;
                col = mix(_e6072, vec3(0.04, 0.04, 0.05), (((((smoothstep(0.05, 0.5, fire_2) * (1.0 - heat_1)) * 0.6) * visf) * burn) * _e18));
                vec3 _e6089 = add;
                vec3 _e6116 = lava_ramp((0.45 + (0.5 * heat_1)));
                add = (_e6089 + ((((((((vec3(1.75, 2.0, 2.5) * heat_1) * heat_1) + ((vec3(0.40499997, 0.99, 2.6999998) * heat_1) * (1.0 + (0.6 * _e6016)))) + ((PK_DEEP * fire_2) * 0.3)) + (((_e6116 * fire_2) * low_1) * 1.4)) * visf) * burn) * _e18));
                vec3 _e6126 = add;
                add = (_e6126 + (((((((vec3(1.2, 1.2, 1.6) * exp((-(dc_1) / Rf_1))) * 0.12) * (1.0 - smoothstep((Rf_1 * 2.5), (Rf_1 * 4.0), dc_1))) * smoothstep(Rf_1, (Rf_1 * 3.0), length(cf))) * burn) * visf) * _e18));
            }
        }
    }
    if (popped) {
        local_68 = (mt_1 < 5.0);
    } else {
        local_68 = false;
    }
    bool _e6159 = local_68;
    if (_e6159) {
        float Rp = ((45.0 + (135.0 * (1.0 - exp((-(mt_1) * 3.0))))) * (0.95 + (0.05 * sin((_e11 * 17.0)))));
        vec3 cf_1 = (crel + vec3(0.0, ((Rp * 0.3) + (40.0 * mt_1)), 0.0));
        float tcp_1 = dot(cf_1, rd_9);
        float dc_2 = length((((rd_9 * max(tcp_1, 0.0)) - cf_1) * vec3(1.0, 1.3, 1.0)));
        if ((dc_2 < (Rp * 2.0))) {
            vec3 hx_2 = normalize((cross(rd_9, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
            vec3 on_4 = ((rd_9 * tcp_1) - cf_1);
            float _e6228 = gfbm2_(vec2(((atan(dot(on_4, cross(hx_2, rd_9)), dot(on_4, hx_2)) * 1.4) + _e19), (((dc_2 / Rp) * 2.0) - (_e11 * 2.0))));
            float fire_3 = ((exp(-(pow((dc_2 / (Rp * (0.7 + (0.5 * _e6228)))), 2.0))) * exp((-(mt_1) / 1.2))) * (1.0 - smoothstep(3.5, 5.0, mt_1)));
            float _e6256 = scene_len_3;
            bool _e6258 = sky_3;
            float visf_1 = (((!(_e6258) ? smoothstep((tcp_1 - (Rp * 1.3)), (tcp_1 - (Rp * 0.2)), _e6256) : 1.0) * ((tcp_1 > 0.0) ? 1.0 : 0.0)) * mix(smoothstep(0.3, 0.8, fire_3), 1.0, smoothstep((Rp * 0.8), (Rp * 1.8), length(cf_1))));
            vec3 _e6280 = add;
            vec3 _e6285 = lava_ramp((0.35 + (0.6 * fire_3)));
            add = (_e6280 + ((((((_e6285 * fire_3) * 2.4) + ((((PK_HOT * fire_3) * fire_3) * 1.5) * exp((-(mt_1) * 2.0)))) * visf_1) * _e18) * mix(0.35, 1.0, smoothstep((Rp * 0.8), (Rp * 1.8), length(cf_1)))));
        }
    }
    vec3 _e6318 = ray_seg(rd_9, crel, (crel + vec3(0.0, 300.0, 0.0)));
    if (burst) {
        local_69 = (_e6318.x < 340.0);
    } else {
        local_69 = false;
    }
    bool _e6325 = local_69;
    if (_e6325) {
        bool loop_init_28 = true;
        while(true) {
            if (!loop_init_28) {
                int _e6629 = j_9;
                j_9 = (_e6629 + 1);
            }
            loop_init_28 = false;
            int _e6328 = j_9;
            if ((_e6328 < 30)) {
            } else {
                break;
            }
            {
                int _e6331 = j_9;
                float fj = float(_e6331);
                float life = (2.2 + (1.6 * fract((fj * 0.618034))));
                float ph_1 = (fract((fj * 0.754878)) * life);
                float gen = floor(((_e11 + ph_1) / life));
                float tb_4 = ((gen * life) - ph_1);
                float a_23 = (_e11 - tb_4);
                if ((tb_4 > PK_CUT)) {
                    local_70 = (fract((fj * 0.31)) > 0.6);
                } else {
                    local_70 = false;
                }
                bool erupting = local_70;
                if (!((tb_4 < PK_BURST))) {
                    if ((tb_4 > PK_CUT)) {
                        local_72 = !(erupting);
                    } else {
                        local_72 = false;
                    }
                    bool _e6372 = local_72;
                    local_71 = _e6372;
                } else {
                    local_71 = true;
                }
                bool _e6374 = local_71;
                if (!(_e6374)) {
                    local_73 = (tb_4 > 24.15);
                } else {
                    local_73 = true;
                }
                bool _e6381 = local_73;
                if (_e6381) {
                    continue;
                }
                int _e6382 = j_9;
                uvec3 _e6387 = pcg3d(uvec3(uint(_e6382), uint(gen), uint(_e19)));
                vec3 hv_8 = (vec3(_e6387) * 2.3283064e-10);
                pa = vec3(0.0);
                pb = vec3(0.0);
                int _e6397 = j_9;
                if (((_e6397 % 2) == 0)) {
                    local_74 = (tb_4 < PK_CUT);
                } else {
                    local_74 = false;
                }
                bool _e6407 = local_74;
                if (_e6407) {
                    float rr_4 = (30.0 + (50.0 * hv_8.x));
                    float w0_ = ((1.2 + (1.5 * hv_8.y)) * ((hv_8.z > 0.5) ? 1.0 : -1.0));
                    float vy_1 = (35.0 + (50.0 * hv_8.z));
                    float a1_1 = max((a_23 - 0.08), 0.0);
                    pa = (crel + vec3((cos(((hv_8.y * TAU) + (w0_ * a_23))) * rr_4), (vy_1 * a_23), (sin(((hv_8.y * TAU) + (w0_ * a_23))) * rr_4)));
                    pb = (crel + vec3((cos(((hv_8.y * TAU) + (w0_ * a1_1))) * rr_4), (vy_1 * a1_1), (sin(((hv_8.y * TAU) + (w0_ * a1_1))) * rr_4)));
                } else {
                    float az_1 = (hv_8.x * TAU);
                    float vh_1 = (25.0 + (60.0 * hv_8.y));
                    float vy_2 = (35.0 + (55.0 * hv_8.z));
                    vec3 s3_1 = (crel + vec3((cos(az_1) * 20.0), 2.0, (sin(az_1) * 20.0)));
                    float a1_2 = max((a_23 - 0.07), 0.0);
                    pa = (s3_1 + vec3(((cos(az_1) * vh_1) * a_23), ((vy_2 * a_23) - ((16.0 * a_23) * a_23)), ((sin(az_1) * vh_1) * a_23)));
                    pb = (s3_1 + vec3(((cos(az_1) * vh_1) * a1_2), ((vy_2 * a1_2) - ((16.0 * a1_2) * a1_2)), ((sin(az_1) * vh_1) * a1_2)));
                    float _e6521 = pa.y;
                    if (((_e6521 + cam_1.y) < (_e16.y - 20.0))) {
                        continue;
                    }
                }
                vec3 _e6528 = pa;
                vec3 _e6529 = pb;
                vec3 _e6530 = ray_seg(rd_9, _e6528, _e6529);
                float _e6531 = scene_len_3;
                float _e6534 = scene_len_3;
                bool _e6541 = sky_3;
                float vis_2 = (!(_e6541) ? (1.0 - smoothstep((_e6531 - 0.4), (_e6534 + 0.4), _e6530.y)) : 1.0);
                int _e6545 = j_9;
                if (((_e6545 % 3) == 0)) {
                    float w_11 = (0.8 + (1.2 * hv_8.y));
                    vec3 _e6555 = col;
                    col = mix(_e6555, vec3(0.04, 0.035, 0.03), ((exp(-(pow((_e6530.x / max(w_11, (_e6530.y * 0.0012))), 4.0))) * (w_11 / max(w_11, (_e6530.y * 0.0012)))) * vis_2));
                    vec3 _e6578 = add;
                    add = (_e6578 * (1.0 - ((exp(-(pow((_e6530.x / max(w_11, (_e6530.y * 0.0012))), 4.0))) * vis_2) * 0.8)));
                } else {
                    float w_12 = max(0.4, (_e6530.y * 0.0012));
                    vec3 _e6600 = add;
                    add = (_e6600 + (((((mix(vec3(4.0, 3.4, 2.6), vec3(2.6, 0.7, 0.12), clamp((a_23 / life), 0.0, 1.0)) * exp(-(pow((_e6530.x / w_12), 2.0)))) * (0.4 / w_12)) * (1.0 - (a_23 / life))) * vis_2) * _e18));
                }
            }
        }
    }
    if (burst) {
        local_75 = (bt_1 < 5.0);
    } else {
        local_75 = false;
    }
    bool _e6637 = local_75;
    if (_e6637) {
        float _e6638 = pk_shock_r(bt_1);
        float tcs = dot(crel, rd_9);
        vec3 ps = ((rd_9 * max(tcs, 0.0)) - crel);
        float dcs = length(ps);
        float th_7 = (8.0 + (25.0 * bt_1));
        float wpx_1 = max(th_7, (max(tcs, 1.0) * 0.002));
        float _e6664 = gnoise2_(vec2((atan(ps.z, ps.x) * 6.0), ((ps.y * 0.02) + _e19)));
        float brk = (0.5 + (0.8 * _e6664));
        float limb = (((exp(-(pow(((dcs - _e6638) / wpx_1), 2.0))) * (th_7 / wpx_1)) * smoothstep(-5.0, 10.0, ps.y)) * brk);
        vec3 _e6683 = add;
        float _e6696 = scene_len_3;
        bool _e6697 = sky_3;
        bool _e6698 = cloud_2;
        float _e6699 = pk_occ(tcs, _e6696, _e6697, _e6698);
        add = (_e6683 + (((((vec3(0.4, 0.43, 0.5) * limb) * 0.35) * exp((-(bt_1) * 1.6))) * _e6699) * _e18));
    }
    if ((_e363.z > 0.0)) {
        local_76 = (Rn > 0.01);
    } else {
        local_76 = false;
    }
    bool _e6711 = local_76;
    if (_e6711) {
        vec2 dd_1 = ((uv_3 - _e363.xy) * vec2(aspect, 1.0));
        float _e6734 = lock;
        float l_1 = (((lum_n * ((0.6 + (0.5 * charge)) + (0.6 * burn))) + (merged ? (exp((-(merge_t) * 4.0)) * 1.5) : 0.0)) + (_e6734 * 0.8));
        vec3 _e6738 = add;
        add = (_e6738 + ((((PK_HOT * l_1) / vec3((1.0 + (dot(dd_1, dd_1) * 600.0)))) * 0.25) * _e18));
    }
    if ((_e362.z > 0.0)) {
        if (!((burn > 0.001))) {
            if (popped) {
                local_79 = (mt_1 < 2.0);
            } else {
                local_79 = false;
            }
            bool _e6767 = local_79;
            local_78 = _e6767;
        } else {
            local_78 = true;
        }
        bool _e6769 = local_78;
        local_77 = _e6769;
    } else {
        local_77 = false;
    }
    bool _e6771 = local_77;
    if (_e6771) {
        vec2 dd_2 = ((uv_3 - _e362.xy) * vec2(aspect, 1.0));
        float l_2 = (burn + (popped ? (exp((-(mt_1) * 2.0)) * 2.0) : 0.0));
        vec3 _e6786 = add;
        add = (_e6786 + ((((vec3(1.2, 1.6, 2.6) * l_2) / vec3((1.0 + (dot(dd_2, dd_2) * 400.0)))) * 0.25) * _e18));
    }
    vec3 _e6803 = add;
    add = (_e6803 + (((vec3(2.2, 2.5, 3.2) * flash) * flash) * _e18));
    vec3 _e6812 = add;
    float _e6817 = strike_fl;
    bool _e6823 = sky_3;
    add = (_e6812 + ((((vec3(0.6, 0.65, 1.0) * min(_e6817, 8.0)) * 0.006) * (_e6823 ? 1.0 : 0.5)) * _e18));
    vec3 _e6830 = col;
    vec3 _e6831 = add;
    outc = (_e6830 + _e6831);
    float vg = length(((uv_3 - vec2(0.5)) * vec2(aspect, 1.0)));
    vec3 _e6841 = outc;
    outc = (_e6841 * (1.0 - ((smoothstep(0.3, 1.0, vg) * (0.2 + (0.3 * dark))) * _e18)));
    vec3 _e6854 = outc;
    float _e6857 = luminance((_e6854 * 0.9));
    float lum_o = max(_e6857, 1e-5);
    vec3 _e6860 = outc;
    vec3 _e6864 = aces(vec3(lum_o));
    vec3 hue = ((_e6860 * 0.9) * (_e6864.x / lum_o));
    vec3 _e6868 = outc;
    vec3 _e6871 = aces((_e6868 * 0.9));
    outc = mix(_e6871, (hue / vec3(max(1.0, max(hue.x, max(hue.y, hue.z))))), 0.45);
    vec3 _e6883 = outc;
    vec3 _e6884 = linear_to_srgb(_e6883);
    float _e6885 = capture();
    if ((_e6885 > 2.5)) {
        vec2 sp = floor(in_1.position.xy);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e6884.y * 0.5) + ((_e6884.x + _e6884.z) * 0.25));
        float ycc_co = (_e6884.x - _e6884.z);
        float ycc_cg = (_e6884.y - ((_e6884.x + _e6884.z) * 0.5));
        return vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0);
    }
    return vec4(_e6884, 1.0);
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    vec4 _e1 = planet_killer(in_);
    _fs2p_location0 = _e1;
    return;
}

