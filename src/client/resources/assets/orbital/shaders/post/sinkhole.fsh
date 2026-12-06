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
struct ShPose {
    vec3 o;
    vec3 pv;
    vec3 er;
    vec3 et;
    float phi;
    float psi;
    vec3 drop;
};
struct ShMat {
    vec3 top;
    vec3 side;
    uint kind;
    uint tint;
    float var;
};
struct ShVox {
    float t;
    vec3 n;
    vec3 c;
};
struct ShEdge {
    float k;
    float d;
    float first;
    float along;
    vec2 n;
    float t;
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
const float SH_R = 112.0;
const float SH_GIVE = 6.0;
const float SH_SAG = 7.3;
const float SH_C0_ = 8.6;
const float SH_LEAD = 0.45;
const float SH_FALL = 3.2;
const float SH_DEEP0_ = 16.0;
const float SH_END = 34.0;
const float SH_LEN = 40.0;
const float SH_FADE = 9.0;
const float SH_DIG = 0.1;
const int SH_SPURTS = 10;
const float SH_SPURT = 0.2;
const int SH_BIRDS = 28;
const uint SH_RG = 8u;
const uint SH_RW = 5u;
const uint SH_WF = 64u;
const uint SH_SB = 96u;
const uint SH_SW = 24u;
const uint SH_MAT = 7936u;
const uint SH_GRID = 8192u;
const int SH_G = 134;
const int SH_GW = 269;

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
    uvec4 c_15 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_15.x | (c_15.y << 8u)) | (c_15.z << 16u)) | (c_15.w << 24u));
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
    float n_5 = _group_0_binding_4_fs.view_params.x;
    float f_1 = _group_0_binding_4_fs.view_params.y;
    return ((n_5 * f_1) / ((depth_1 * (f_1 - n_5)) + n_5));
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
    int i_16 = int((_e5 + 0.5));
    if ((i_16 <= 0)) {
        return c_3;
    }
    switch(i_16) {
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
    vec2 i_17 = floor(p_2);
    vec2 f_2 = fract(p_2);
    vec2 u_6 = ((f_2 * f_2) * (vec2(3.0) - (2.0 * f_2)));
    float _e10 = hash21_(i_17);
    float _e15 = hash21_((i_17 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_17 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_17 + vec2(1.0, 1.0)));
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
    vec3 i_18 = floor(p_4);
    vec3 f_3 = fract(p_4);
    vec3 u_7 = ((f_3 * f_3) * (vec3(3.0) - (2.0 * f_3)));
    float _e10 = hash31_(i_18);
    float _e16 = hash31_((i_18 + vec3(1.0, 0.0, 0.0)));
    float a_11 = mix(_e10, _e16, u_7.x);
    float _e24 = hash31_((i_18 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_18 + vec3(1.0, 1.0, 0.0)));
    float b_9 = mix(_e24, _e30, u_7.x);
    float _e38 = hash31_((i_18 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_18 + vec3(1.0, 0.0, 1.0)));
    float c_16 = mix(_e38, _e44, u_7.x);
    float _e52 = hash31_((i_18 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_18 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_7.x);
    return mix(mix(a_11, b_9, u_7.y), mix(c_16, d_7, u_7.y), u_7.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_7 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_8 = ((q_7 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_7);
    float _e22 = vnoise3_(r_8);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_3 = ((x * 747796405u) + 2891336453u);
    uint w_12 = (((s_3 >> ((s_3 >> 28u) + 4u)) ^ s_3) * 277803737u);
    return ((w_12 >> 22u) ^ w_12);
}

float fh21_(vec2 p_6) {
    uvec2 q_8 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_8.y);
    uint _e8 = pcg((q_8.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_9 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_9.z);
    uint _e9 = pcg((q_9.y ^ _e7));
    uint _e11 = pcg((q_9.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_19 = floor(p_8);
    vec2 f_4 = fract(p_8);
    vec2 u_8 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = fh21_(i_19);
    float _e15 = fh21_((i_19 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_19 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_19 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_8.x), mix(_e22, _e27, u_8.x), u_8.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_20 = floor(p_10);
    vec3 f_5 = fract(p_10);
    vec3 u_9 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = fh31_(i_20);
    float _e16 = fh31_((i_20 + vec3(1.0, 0.0, 0.0)));
    float a_12 = mix(_e10, _e16, u_9.x);
    float _e24 = fh31_((i_20 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_20 + vec3(1.0, 1.0, 0.0)));
    float b_10 = mix(_e24, _e30, u_9.x);
    float _e38 = fh31_((i_20 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_20 + vec3(1.0, 0.0, 1.0)));
    float c_17 = mix(_e38, _e44, u_9.x);
    float _e52 = fh31_((i_20 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_20 + vec3(1.0, 1.0, 1.0)));
    float d_8 = mix(_e52, _e58, u_9.x);
    return mix(mix(a_12, b_10, u_9.y), mix(c_17, d_8, u_9.y), u_9.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_1 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_1));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_1));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_1));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_2 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_2));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_2));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_2));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_2));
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
    float s_4 = sin(_e0);
    return vec4(c_18, s_4, -(s_4), c_18);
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
    float n2_2 = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp) + ((n2_2 * amp) * 0.38)) + ((n3_ * amp) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_1 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_1));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_10 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_10, seed_1, tq_1);
    float off_1 = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_10 * len_1));
    float d_9 = length(vec2(off_1, along));
    float w_13 = (wid * (1.0 - (0.75 * u_10)));
    float core = exp(-(pow((d_9 / w_13), 2.0)));
    float g = (1.0 / (1.0 + pow((d_9 / (w_13 * 3.0)), 2.0)));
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
    float a_13 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_11 = ((r * cos(a_13)) - (R * 0.5));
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
    vec3 q_10 = (d_2 * 140.0);
    vec3 f_6 = (fract(q_10) - vec3(0.5));
    float _e11 = fh31_((floor(q_10) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_6, f_6)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint_1 = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint_1 * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_3 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_3));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_3));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_3));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_3));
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
    float s_5 = sin(ang_1);
    return (((v_3 * c_20) + (cross(a_3, v_3) * s_5)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_20)));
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
    float s_6 = (min(ft, BH_END) - _e24);
    if ((s_6 <= 0.0)) {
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
    float ub = (s_6 / T_in);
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
    alive = smoothstep(0.0, 0.05, s_6);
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
    float b_11 = length((H_2 - (rd_1 * tc)));
    float t0_2 = max((tc - infl), 0.0);
    if ((b_11 < infl)) {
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
                vec3 prev = pp;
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
                        vec2 q_11 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_11 * 0.9) + vec2(seed_9, 3.0)));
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
        float w_14 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_14));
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
            vec2 uvb = mix(uv2_, _e311.xy, w_14);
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
                local_17 = (w_14 < 0.01);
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
        L.w = w_14;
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
    vec3 i_21 = floor(p_15);
    vec3 f_7 = (p_15 - i_21);
    vec3 u_13 = (((f_7 * f_7) * f_7) * ((f_7 * ((f_7 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_21);
    float n000_ = dot(_e15, f_7);
    vec3 _e22 = grad3_((i_21 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_7 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_21 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_7 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_21 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_7 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_21 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_7 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_21 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_7 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_21 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_7 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_21 + vec3(1.0, 1.0, 1.0)));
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
    mat3x3 m_7 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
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
            q_2 = (((m_7 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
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
    vec2 i_22 = floor(p_17);
    vec2 f_8 = (p_17 - i_22);
    vec2 u_14 = (((f_8 * f_8) * f_8) * ((f_8 * ((f_8 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_22);
    float a_14 = dot(_e15, f_8);
    vec2 _e21 = grad2_((i_22 + vec2(1.0, 0.0)));
    float b_12 = dot(_e21, (f_8 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_22 + vec2(0.0, 1.0)));
    float c_21 = dot(_e31, (f_8 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_22 + vec2(1.0, 1.0)));
    float d_12 = dot(_e41, (f_8 - vec2(1.0, 1.0)));
    return ((mix(mix(a_14, b_12, u_14.x), mix(c_21, d_12, u_14.x), u_14.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_8 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_8 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_1 = (((m_8 * q1_1) * 2.01) + vec2(5.3, 2.8));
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
    uint i_23 = uint(fi_4);
    uint s_7 = uint(seed_11);
    float _e5 = mh(i_23, s_7, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_23, s_7, 6u);
        uint c_22 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_22, s_7, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_22, s_7, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_23, s_7, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_23, s_7, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_22, s_7, 3u);
        float _e54 = mh(i_23, s_7, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_23, s_7, 1u);
    float a_15 = (_e60 * TAU);
    float _e65 = mh(i_23, s_7, 2u);
    float r_10 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_23, s_7, 3u);
    return vec3((cos(a_15) * r_10), (sin(a_15) * r_10), (2.5 + (9.5 * _e75)));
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
    float t_4 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_4) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_4) - (a_5 + (ab_2 * _e37)))), t_4, _e42);
}

float sh_w(uint i_8) {
    uint _e1 = md_len();
    if ((i_8 < _e1)) {
        uint _e3 = md_at(i_8);
        return uintBitsToFloat(_e3);
    }
    return 0.0;
}

int sh_count() {
    uint _e0 = md_len();
    if ((_e0 < SH_SB)) {
        return 0;
    }
    float _e5 = sh_w(0u);
    return int(_e5);
}

float sh_rim(float a_6) {
    float _e5 = sh_w(2u);
    float _e15 = sh_w(3u);
    float _e24 = sh_w(4u);
    float _e33 = sh_w(5u);
    return (SH_R * ((((1.0 + (0.07 * sin(((3.0 * a_6) + _e5)))) + (0.04 * sin(((5.0 * a_6) + _e15)))) + (0.025 * sin(((11.0 * a_6) + _e24)))) + (0.012 * sin(((23.0 * a_6) + _e33)))));
}

float sh_ring_r(int j, float a_7, float rim) {
    float _e4 = sh_w(1u);
    int nr = int(_e4);
    if ((j <= 0)) {
        return 0.0;
    }
    if ((j >= nr)) {
        return rim;
    }
    uint b_13 = (SH_RG + (uint(j) * SH_RW));
    float _e15 = sh_w(b_13);
    float _e23 = sh_w((b_13 + 1u));
    return (((_e15 * rim) / SH_R) + (2.0 * sin(((7.0 * a_7) + _e23))));
}

float sh_front(float r_4) {
    if ((r_4 < 30.0)) {
        return (SH_C0_ + ((0.9 * r_4) / 30.0));
    }
    return (10.6 + (4.4 * pow(clamp(((r_4 - 30.0) / 82.0), 0.0, 1.4), 0.75)));
}

float sh_reached(float t_1) {
    if ((t_1 < SH_C0_)) {
        return 0.0;
    }
    if ((t_1 < 9.5)) {
        return ((30.0 * (t_1 - SH_C0_)) / 0.9);
    }
    if ((t_1 < 10.6)) {
        return 30.0;
    }
    return (30.0 + (82.0 * pow((((t_1 - SH_C0_) - 2.0) / 4.4), 1.3333334)));
}

vec3 sh_slab_at(float r_5, float a_8, float rim_1, uint seed_16) {
    int j_1 = 0;
    bool local_18 = false;
    int m_1 = 0;
    float e0_ = 0.0;
    float e1_1 = 0.0;
    if ((r_5 >= rim_1)) {
        return vec3(-1.0, (r_5 - rim_1), 0.0);
    }
    float _e10 = sh_w(1u);
    int nr_1 = int(_e10);
    while(true) {
        int _e14 = j_1;
        if (!(((_e14 + 1) >= nr_1))) {
            int _e21 = j_1;
            float _e24 = sh_ring_r((_e21 + 1), a_8, rim_1);
            local_18 = (r_5 < _e24);
        } else {
            local_18 = true;
        }
        bool _e27 = local_18;
        if (_e27) {
            break;
        }
        int _e28 = j_1;
        j_1 = (_e28 + 1);
    }
    int _e31 = j_1;
    float _e32 = sh_ring_r(_e31, a_8, rim_1);
    int _e33 = j_1;
    float _e36 = sh_ring_r((_e33 + 1), a_8, rim_1);
    int _e38 = j_1;
    uint b_14 = (SH_RG + (uint(_e38) * SH_RW));
    float _e45 = sh_w((b_14 + 2u));
    int n_6 = int(_e45);
    float _e49 = sh_w((b_14 + 3u));
    float _e52 = sh_w((b_14 + 4u));
    int off_2 = int(_e52);
    float u_15 = (fract(((a_8 - _e49) / TAU)) * float(n_6));
    int m0_ = min(int(floor(u_15)), (n_6 - 1));
    int _e68 = j_1;
    float _e71 = mh(uint((m0_ % n_6)), seed_16, (1808u + uint(_e68)));
    float jit0_ = (0.35 * (_e71 - 0.5));
    int _e81 = j_1;
    float _e84 = mh(uint(((m0_ + 1) % n_6)), seed_16, (1808u + uint(_e81)));
    float jit1_ = (0.35 * (_e84 - 0.5));
    m_1 = m0_;
    e0_ = (float(m0_) + jit0_);
    e1_1 = (float((m0_ + 1)) + jit1_);
    float _e98 = e0_;
    if ((u_15 < _e98)) {
        m_1 = (((m0_ + n_6) - 1) % n_6);
        float _e104 = e0_;
        e1_1 = _e104;
        int _e114 = j_1;
        float _e117 = mh(uint((((m0_ + n_6) - 1) % n_6)), seed_16, (1808u + uint(_e114)));
        e0_ = (float((m0_ - 1)) + (0.35 * (_e117 - 0.5)));
    } else {
        float _e123 = e1_1;
        if ((u_15 >= _e123)) {
            m_1 = ((m0_ + 1) % n_6);
            float _e128 = e1_1;
            e0_ = _e128;
            int _e137 = j_1;
            float _e140 = mh(uint(((m0_ + 2) % n_6)), seed_16, (1808u + uint(_e137)));
            e1_1 = (float((m0_ + 2)) + (0.35 * (_e140 - 0.5)));
        }
    }
    float _e146 = e0_;
    float _e148 = e1_1;
    float side_1 = (((min((u_15 - _e146), (_e148 - u_15)) / float(n_6)) * TAU) * r_5);
    int _e160 = j_1;
    float ring_1 = ((_e160 == 0) ? (_e36 - r_5) : min((r_5 - _e32), (_e36 - r_5)));
    int _e164 = m_1;
    int k_8 = (off_2 + _e164);
    float _e175 = sh_w(((SH_SB + (uint(k_8) * SH_SW)) + 6u));
    return vec3(float(k_8), min(side_1, ring_1), _e175);
}

vec2 sh_corner(float r_6, float th) {
    return (vec2(cos(th), sin(th)) * max(r_6, 0.6));
}

ShPose sh_pose(uint b_4, int k_3, float s_2, vec3 C) {
    ShPose p_19 = ShPose(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, vec3(0.0));
    float _e6 = sh_w((b_4 + 2u));
    float _e7 = sh_w(b_4);
    vec2 _e8 = sh_corner(_e6, _e7);
    float _e11 = sh_w((b_4 + 3u));
    float _e14 = sh_w((b_4 + 1u));
    vec2 _e15 = sh_corner(_e11, _e14);
    float _e18 = sh_w((b_4 + 5u));
    float _e21 = sh_w((b_4 + 1u));
    vec2 _e22 = sh_corner(_e18, _e21);
    float _e25 = sh_w((b_4 + 4u));
    float _e26 = sh_w(b_4);
    vec2 _e27 = sh_corner(_e25, _e26);
    vec2 m_9 = ((((_e8 + _e15) + _e22) + _e27) * 0.25);
    float _e33 = sh_w(b_4);
    float _e36 = sh_w((b_4 + 1u));
    float am = (0.5 * (_e33 + _e36));
    vec2 er2_ = vec2(cos(am), sin(am));
    p_19.er = vec3(er2_.x, 0.0, er2_.y);
    p_19.et = vec3(-(er2_.y), 0.0, er2_.x);
    float _e57 = sh_w((b_4 + 7u));
    float _e60 = sh_w((b_4 + 10u));
    float _e63 = sh_w((b_4 + 4u));
    float _e66 = sh_w((b_4 + 5u));
    float _e72 = sh_w((b_4 + 2u));
    float _e75 = sh_w((b_4 + 3u));
    float half_r = (0.5 * ((0.5 * (_e63 + _e66)) - (0.5 * (_e72 + _e75))));
    vec3 O = (C + vec3(m_9.x, _e57, m_9.y));
    vec3 _e88 = p_19.er;
    p_19.pv = ((O + (_e88 * half_r)) - vec3(0.0, _e60, 0.0));
    float fk = float(k_3);
    if ((s_2 < 0.0)) {
        p_19.phi = 0.0;
        p_19.psi = 0.0;
        p_19.drop = vec3(0.0);
    } else {
        float l_1 = smoothstep(0.0, 0.3, s_2);
        float _e113 = sh_w((b_4 + 12u));
        p_19.phi = min(((0.03 * l_1) + (((0.5 * _e113) * s_2) * s_2)), 1.5);
        float _e124 = sh_w((b_4 + 13u));
        p_19.psi = ((_e124 * s_2) * s_2);
        float _e132 = sh_w((b_4 + 11u));
        vec3 _e142 = p_19.er;
        float _e145 = sh_w((b_4 + 14u));
        p_19.drop = (vec3(0.0, ((-0.45 * l_1) - (((0.5 * _e132) * s_2) * s_2)), 0.0) - (((_e142 * _e145) * s_2) * s_2));
    }
    p_19.o = O;
    ShPose _e151 = p_19;
    return _e151;
}

vec3 sh_to(ShPose p_20, vec3 x_6) {
    vec3 _e9 = rot_axis(((x_6 - p_20.drop) - p_20.pv), p_20.et, -(p_20.phi));
    vec3 q_12 = ((_e9 + p_20.pv) - p_20.o);
    vec3 _e20 = rot_axis(q_12, vec3(0.0, 1.0, 0.0), -(p_20.psi));
    return _e20;
}

vec3 sh_from(ShPose p_21, vec3 q_3) {
    vec3 _e7 = rot_axis(q_3, vec3(0.0, 1.0, 0.0), p_21.psi);
    vec3 _e14 = rot_axis(((_e7 + p_21.o) - p_21.pv), p_21.et, p_21.phi);
    return ((_e14 + p_21.pv) + p_21.drop);
}

vec3 sh_dir_to(ShPose p_22, vec3 v_6) {
    vec3 _e5 = rot_axis(v_6, p_22.et, -(p_22.phi));
    vec3 _e12 = rot_axis(_e5, vec3(0.0, 1.0, 0.0), -(p_22.psi));
    return _e12;
}

vec3 sh_dir_from(ShPose p_23, vec3 v_7) {
    vec3 _e7 = rot_axis(v_7, vec3(0.0, 1.0, 0.0), p_23.psi);
    vec3 _e10 = rot_axis(_e7, p_23.et, p_23.phi);
    return _e10;
}

vec3 sh_hit(uint b_5, vec3 o_1, vec3 d_3) {
    float t0_ = -1000000000.0;
    float t1_ = 1000000000.0;
    float face = -1.0;
    int i_9 = 0;
    vec3 n_2 = vec3(0.0);
    float w_3 = 0.0;
    vec2 n2_ = vec2(0.0);
    float _e5 = sh_w((b_5 + 2u));
    float _e6 = sh_w(b_5);
    vec2 _e7 = sh_corner(_e5, _e6);
    float _e10 = sh_w((b_5 + 3u));
    float _e13 = sh_w((b_5 + 1u));
    vec2 _e14 = sh_corner(_e10, _e13);
    float _e17 = sh_w((b_5 + 5u));
    float _e20 = sh_w((b_5 + 1u));
    vec2 _e21 = sh_corner(_e17, _e20);
    float _e24 = sh_w((b_5 + 4u));
    float _e25 = sh_w(b_5);
    vec2 _e26 = sh_corner(_e24, _e25);
    vec2 c_23[4] = vec2[4](_e7, _e14, _e21, _e26);
    vec2 m_10 = ((((c_23[0] + c_23[1]) + c_23[2]) + c_23[3]) * 0.25);
    float _e45 = sh_w((b_5 + 8u));
    float _e48 = sh_w((b_5 + 9u));
    vec3 nt = vec3(-(_e45), 1.0, -(_e48));
    float _e55 = sh_w((b_5 + 10u));
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e154 = i_9;
            i_9 = (_e154 + 1);
        }
        loop_init_2 = false;
        int _e58 = i_9;
        if ((_e58 < 6)) {
        } else {
            break;
        }
        {
            n_2 = nt;
            w_3 = 0.0;
            int _e64 = i_9;
            if ((_e64 == 1)) {
                n_2 = vec3(0.0, -1.0, 0.0);
                w_3 = _e55;
            } else {
                int _e71 = i_9;
                if ((_e71 >= 2)) {
                    int _e74 = i_9;
                    vec2 a_16 = (c_23[(_e74 - 2)] - m_10);
                    int _e79 = i_9;
                    vec2 e_2 = ((c_23[((_e79 - 1) % 4)] - m_10) - a_16);
                    n2_ = normalize((vec2(e_2.y, -(e_2.x)) + vec2(1e-7)));
                    vec2 _e96 = n2_;
                    if ((dot(_e96, a_16) < 0.0)) {
                        vec2 _e100 = n2_;
                        n2_ = -(_e100);
                    }
                    float _e104 = sh_w((b_5 + 16u));
                    int _e105 = i_9;
                    float _e114 = sh_w((b_5 + 17u));
                    int _e115 = i_9;
                    float grow = ((1.0 + ((_e105 == 2) ? _e104 : 0.0)) + ((_e115 == 4) ? _e114 : 0.0));
                    float _e122 = n2_.x;
                    float _e124 = n2_.y;
                    n_2 = vec3(_e122, 0.0, _e124);
                    vec2 _e127 = n2_;
                    w_3 = (dot(_e127, a_16) + grow);
                }
            }
            vec3 _e130 = n_2;
            float den_1 = dot(_e130, d_3);
            float _e132 = w_3;
            vec3 _e133 = n_2;
            float num = (_e132 - dot(_e133, o_1));
            if ((abs(den_1) < 1e-7)) {
                if ((num < 0.0)) {
                    return vec3(1.0, 0.0, -1.0);
                }
                continue;
            }
            float tt = (num / den_1);
            if ((den_1 < 0.0)) {
                float _e148 = t0_;
                if ((tt > _e148)) {
                    t0_ = tt;
                    int _e150 = i_9;
                    face = float(_e150);
                }
            } else {
                float _e152 = t1_;
                t1_ = min(_e152, tt);
            }
        }
    }
    float _e157 = t0_;
    float _e158 = t1_;
    float _e159 = face;
    return vec3(_e157, _e158, _e159);
}

ShMat sh_mat(uint m_2) {
    ShMat o_2 = ShMat(vec3(0.0), vec3(0.0), 0u, 0u, 0.0);
    uint a_9 = 6581882u;
    uint b_6 = 778333818u;
    uint i_24 = (SH_MAT + (2u * m_2));
    uint _e12 = md_len();
    if (((i_24 + 1u) < _e12)) {
        uint _e14 = md_at(i_24);
        a_9 = _e14;
        uint _e17 = md_at((i_24 + 1u));
        b_6 = _e17;
    }
    uint _e19 = a_9;
    uint _e23 = a_9;
    uint _e29 = a_9;
    o_2.top = (vec3(float((_e19 & 255u)), float(((_e23 >> 8u) & 255u)), float(((_e29 >> 16u) & 255u))) / vec3(255.0));
    uint _e40 = b_6;
    uint _e44 = b_6;
    uint _e50 = b_6;
    o_2.side = (vec3(float((_e40 & 255u)), float(((_e44 >> 8u) & 255u)), float(((_e50 >> 16u) & 255u))) / vec3(255.0));
    uint _e61 = a_9;
    o_2.kind = ((_e61 >> 24u) & 7u);
    uint _e67 = a_9;
    o_2.tint = ((_e67 >> 27u) & 3u);
    uint _e73 = b_6;
    o_2.var = (float((_e73 >> 24u)) / 255.0);
    ShMat _e79 = o_2;
    return _e79;
}

vec3 sh_565_(uint c_11, vec3 def) {
    if ((c_11 == 0u)) {
        return def;
    }
    return vec3((float(((c_11 >> 11u) & 31u)) / 31.0), (float(((c_11 >> 5u) & 63u)) / 63.0), (float((c_11 & 31u)) / 31.0));
}

vec3 sh_ground_albedo(uvec3 w_4) {
    ShMat m_3 = ShMat(vec3(0.0), vec3(0.0), 0u, 0u, 0.0);
    if ((((w_4.x >> 30u) & 1u) == 1u)) {
        return vec3(0.95, 0.98, 0.99);
    }
    ShMat _e17 = sh_mat(((w_4.x >> 9u) & 63u));
    m_3 = _e17;
    uint _e20 = m_3.tint;
    if ((_e20 == 1u)) {
        vec3 _e25 = m_3.top;
        vec3 _e33 = sh_565_((w_4.z & 65535u), vec3(0.569, 0.741, 0.349));
        m_3.top = (_e25 * _e33);
    }
    vec3 _e36 = m_3.top;
    return _e36;
}

vec4 sh_top_albedo(uvec3 w_5) {
    ShMat m_4 = ShMat(vec3(0.0), vec3(0.0), 0u, 0u, 0.0);
    uint leaf = ((w_5.y >> 16u) & 63u);
    if ((leaf > 0u)) {
        ShMat _e8 = sh_mat(leaf);
        m_4 = _e8;
        uint _e11 = m_4.tint;
        if ((_e11 == 2u)) {
            vec3 _e16 = m_4.top;
            vec3 _e24 = sh_565_((w_5.z >> 16u), vec3(0.467, 0.671, 0.184));
            m_4.top = (_e16 * _e24);
        }
        vec3 _e27 = m_4.top;
        return vec4((_e27 * 0.82), float(((w_5.y >> 26u) & 15u)));
    }
    vec3 _e37 = sh_ground_albedo(w_5);
    return vec4(_e37, 0.0);
}

uvec3 sh_colw(int ci, int ck) {
    bool local_19 = false;
    bool local_20 = false;
    bool local_21 = false;
    if (!((ci < 0))) {
        local_19 = (ck < 0);
    } else {
        local_19 = true;
    }
    bool _e10 = local_19;
    if (!(_e10)) {
        local_20 = (ci >= SH_GW);
    } else {
        local_20 = true;
    }
    bool _e17 = local_20;
    if (!(_e17)) {
        local_21 = (ck >= SH_GW);
    } else {
        local_21 = true;
    }
    bool _e24 = local_21;
    if (_e24) {
        return uvec3(0u);
    }
    uint i_25 = (SH_GRID + (3u * uint(((ck * SH_GW) + ci))));
    uint _e37 = md_len();
    if (((i_25 + 2u) >= _e37)) {
        return uvec3(0u);
    }
    uint _e41 = md_at(i_25);
    uint _e44 = md_at((i_25 + 1u));
    uint _e47 = md_at((i_25 + 2u));
    return uvec3(_e41, _e44, _e47);
}

int sh_col_h(uvec3 w_6) {
    return (int((w_6.x & 511u)) - 256);
}

vec4 sh_calib(uint b_7, vec3 C_1, float dy0_) {
    vec3 acc_1 = vec3(0.0);
    float n_3 = 0.0;
    int j_2 = 0;
    bool local_22 = false;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    bool local_26 = false;
    float _e3 = sh_w(b_7);
    float _e6 = sh_w((b_7 + 1u));
    float am_1 = (0.5 * (_e3 + _e6));
    float _e12 = sh_w((b_7 + 1u));
    float _e13 = sh_w(b_7);
    float span = (_e12 - _e13);
    float _e17 = sh_w((b_7 + 4u));
    float _e20 = sh_w((b_7 + 5u));
    float ro_1 = (0.5 * (_e17 + _e20));
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e173 = j_2;
            j_2 = (_e173 + 1);
        }
        loop_init_3 = false;
        int _e31 = j_2;
        if ((_e31 < 16)) {
        } else {
            break;
        }
        {
            int _e34 = j_2;
            float a_17 = (am_1 + ((((float((_e34 % 4)) / 3.0) - 0.5) * span) * 1.1));
            int _e48 = j_2;
            float r_11 = ((ro_1 + 2.5) + (3.0 * float((_e48 / 4))));
            int ci_1 = (int(floor(((r_11 * cos(a_17)) + 0.5))) + SH_G);
            int ck_1 = (int(floor(((r_11 * sin(a_17)) + 0.5))) + SH_G);
            uvec3 _e71 = sh_colw(ci_1, ck_1);
            if (!(((_e71.x >> 31u) == 0u))) {
                local_22 = (((_e71.y >> 30u) & 1u) == 1u);
            } else {
                local_22 = true;
            }
            bool _e88 = local_22;
            if (_e88) {
                continue;
            }
            vec4 _e89 = sh_top_albedo(_e71);
            int _e93 = sh_col_h(_e71);
            vec3 top_1 = (C_1 + vec3(float((ci_1 - SH_G)), ((float(_e93) - dy0_) + _e89.w), float((ck_1 - SH_G))));
            vec3 _e103 = project_rel(top_1);
            if (!((_e103.z < 0.0))) {
                local_23 = (_e103.x < 0.0);
            } else {
                local_23 = true;
            }
            bool _e114 = local_23;
            if (!(_e114)) {
                local_24 = (_e103.y < 0.0);
            } else {
                local_24 = true;
            }
            bool _e122 = local_24;
            if (!(_e122)) {
                local_25 = (_e103.x > 1.0);
            } else {
                local_25 = true;
            }
            bool _e130 = local_25;
            if (!(_e130)) {
                local_26 = (_e103.y > 1.0);
            } else {
                local_26 = true;
            }
            bool _e138 = local_26;
            if (_e138) {
                continue;
            }
            float _e140 = depth_at(_e103.xy);
            bool _e141 = is_sky(_e140);
            if (_e141) {
                continue;
            }
            vec3 _e143 = world_offset(_e103.xy, _e140);
            if ((length((_e143 - top_1)) > (1.0 + (0.008 * length(top_1))))) {
                continue;
            }
            vec4 _e156 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e103.xy), 0.0);
            vec3 sc = _e156.xyz;
            vec3 _e158 = acc_1;
            acc_1 = (_e158 + clamp((sc / max(_e89.xyz, vec3(0.03))), vec3(0.0), vec3(1.6)));
            float _e170 = n_3;
            n_3 = (_e170 + 1.0);
        }
    }
    vec3 _e176 = acc_1;
    float _e177 = n_3;
    float _e182 = n_3;
    return vec4((_e176 / vec3(max(_e177, 1.0))), _e182);
}

uvec2 sh_cell(uvec3 w_7, int k_4, vec3 c_12, float ylo) {
    bool local_27 = false;
    bool local_28 = false;
    bool local_29 = false;
    bool local_30 = false;
    if (!(((w_7.x >> 31u) == 0u))) {
        local_27 = (int(((w_7.x >> 21u) & 511u)) != (k_4 + 1));
    } else {
        local_27 = true;
    }
    bool _e22 = local_27;
    if (_e22) {
        return uvec2(0u);
    }
    int y_1 = int(c_12.y);
    int _e27 = sh_col_h(w_7);
    int g_2 = (_e27 - 1);
    float _e32 = fh21_(c_12.xz);
    int lo_2 = (int(ylo) + int((_e32 * 2.5)));
    if ((y_1 < lo_2)) {
        return uvec2(0u);
    }
    if ((y_1 <= g_2)) {
        int dd = (g_2 - y_1);
        if ((dd == 0)) {
            return uvec2((1u + ((w_7.x >> 9u) & 63u)), 0u);
        }
        if ((dd <= 3)) {
            return uvec2((1u + ((w_7.x >> 15u) & 63u)), 1u);
        }
        if ((dd <= 7)) {
            return uvec2((1u + (w_7.y & 63u)), 1u);
        }
        float _e79 = fh21_((c_12.xz + vec2(5.0)));
        return uvec2(((dd > (16 + int((_e79 * 4.0)))) ? 19u : 13u), 1u);
    }
    int up = (y_1 - g_2);
    uint log_ = ((w_7.y >> 6u) & 63u);
    if ((log_ > 0u)) {
        local_28 = (up <= int(((w_7.y >> 12u) & 15u)));
    } else {
        local_28 = false;
    }
    bool _e107 = local_28;
    if (_e107) {
        return uvec2((1u + log_), 2u);
    }
    uint leaf_1 = ((w_7.y >> 16u) & 63u);
    if ((leaf_1 > 0u)) {
        local_29 = (up >= int(((w_7.y >> 22u) & 15u)));
    } else {
        local_29 = false;
    }
    bool _e129 = local_29;
    if (_e129) {
        local_30 = (up <= int(((w_7.y >> 26u) & 15u)));
    } else {
        local_30 = false;
    }
    bool _e140 = local_30;
    if (_e140) {
        float _e146 = fh31_((c_12 + vec3(0.0, 31.0, 0.0)));
        if ((_e146 < 0.16)) {
            return uvec2(0u);
        }
        return uvec2((1u + leaf_1), 3u);
    }
    return uvec2(0u);
}

vec3 sh_block_col(uvec2 cell, uvec3 w_8, vec3 c_13, vec3 fnrm, vec3 f, float pw) {
    ShMat m_5 = ShMat(vec3(0.0), vec3(0.0), 0u, 0u, 0.0);
    bool local_31 = false;
    vec3 col = vec3(0.0);
    vec2 uv_3 = vec2(0.0);
    bool local_32 = false;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    bool local_36 = false;
    bool local_37 = false;
    bool local_38 = false;
    ShMat _e9 = sh_mat((cell.x - 1u));
    m_5 = _e9;
    uint _e12 = m_5.tint;
    if ((_e12 == 1u)) {
        vec3 _e17 = m_5.top;
        vec3 _e25 = sh_565_((w_8.z & 65535u), vec3(0.569, 0.741, 0.349));
        m_5.top = (_e17 * _e25);
    } else {
        uint _e28 = m_5.tint;
        if ((_e28 == 2u)) {
            vec3 _e33 = m_5.top;
            vec3 _e41 = sh_565_((w_8.z >> 16u), vec3(0.467, 0.671, 0.184));
            m_5.top = (_e33 * _e41);
            vec3 _e45 = m_5.top;
            m_5.side = _e45;
        }
    }
    bool topf = (fnrm.y > 0.5);
    vec3 _e50 = m_5.side;
    vec3 _e52 = m_5.top;
    if (!(topf)) {
        local_31 = (fnrm.y < -0.5);
    } else {
        local_31 = true;
    }
    bool _e60 = local_31;
    col = (_e60 ? _e52 : _e50);
    uv_3 = f.xz;
    if ((abs(fnrm.x) > 0.5)) {
        uv_3 = f.zy;
    } else {
        if ((abs(fnrm.z) > 0.5)) {
            uv_3 = f.xy;
        }
    }
    vec2 _e75 = uv_3;
    vec2 tx = floor((_e75 * 16.0));
    float _e87 = fh31_((vec3(tx, 7.0) + (c_13 * vec3(1.31, 2.17, 0.73))));
    float tex = (_e87 - 0.5);
    float texk = (1.0 - smoothstep(0.03, 0.09, pw));
    uint _e96 = m_5.kind;
    if ((_e96 == 4u)) {
        local_32 = (cell.y == 0u);
    } else {
        local_32 = false;
    }
    bool _e105 = local_32;
    if (_e105) {
        local_33 = !(topf);
    } else {
        local_33 = false;
    }
    bool _e110 = local_33;
    if (_e110) {
        local_34 = (fnrm.y > -0.5);
    } else {
        local_34 = false;
    }
    bool _e117 = local_34;
    if (_e117) {
        float _e125 = fh21_(vec2(tx.x, (c_13.x + (c_13.z * 3.0))));
        float fringe = (0.82 - (0.12 * step(0.5, _e125)));
        float _e133 = uv_3.y;
        if ((_e133 > fringe)) {
            vec3 _e136 = m_5.top;
            col = _e136;
        }
    }
    uint _e138 = m_5.kind;
    if ((_e138 == 2u)) {
        if (!(topf)) {
            local_36 = (fnrm.y < -0.5);
        } else {
            local_36 = true;
        }
        bool _e150 = local_36;
        local_35 = !(_e150);
    } else {
        local_35 = false;
    }
    bool _e153 = local_35;
    if (_e153) {
        vec3 _e154 = col;
        float _e162 = fh21_(vec2(tx.x, ((c_13.x * 7.0) + c_13.z)));
        col = (_e154 * ((0.85 + ((0.3 * _e162) * texk)) + (0.15 * (1.0 - texk))));
    }
    if ((cell.y == 0u)) {
        local_37 = (((w_8.x >> 30u) & 1u) == 1u);
    } else {
        local_37 = false;
    }
    bool _e187 = local_37;
    if (_e187) {
        if (!(topf)) {
            float _e192 = uv_3.y;
            local_38 = (_e192 > 0.86);
        } else {
            local_38 = true;
        }
        bool _e196 = local_38;
        if (_e196) {
            col = vec3(0.95, 0.98, 0.99);
        }
    }
    float _e201 = fh31_(c_13);
    float _e205 = m_5.var;
    float blockv = ((_e201 - 0.5) * _e205);
    uint _e208 = m_5.kind;
    float leafk = ((_e208 == 1u) ? 1.8 : 1.0);
    uint _e215 = m_5.kind;
    float leafd = ((_e215 == 1u) ? 0.82 : 1.0);
    vec3 _e221 = col;
    float _e226 = m_5.var;
    return ((_e221 * leafd) * ((1.0 + blockv) + ((((tex * _e226) * 0.9) * leafk) * texk)));
}

ShVox sh_vox(uint b_8, int k_5, vec3 o_3, vec3 d_4, vec3 off, float t_max, float px_a) {
    ShVox v_8 = ShVox(0.0, vec3(0.0), vec3(0.0));
    float t_2 = 0.0;
    vec3 cell_1 = vec3(0.0);
    vec3 tnext = vec3(0.0);
    int axis = 1;
    bool local_39 = false;
    ivec2 lastc = ivec2(-99999);
    uvec3 w_9 = uvec3(0u);
    int i_10 = 0;
    vec3 n_4 = vec3(0.0);
    bool local_40 = false;
    v_8.t = 1000000000.0;
    float _e12 = sh_w((b_8 + 18u));
    float _e15 = sh_w((b_8 + 22u));
    float _e18 = sh_w((b_8 + 19u));
    vec3 lo_3 = vec3(_e12, _e15, _e18);
    float _e22 = sh_w((b_8 + 20u));
    float _e27 = sh_w((b_8 + 23u));
    float _e30 = sh_w((b_8 + 21u));
    vec3 hi_2 = vec3((_e22 + 1.0), _e27, (_e30 + 1.0));
    vec3 P = (o_3 + off);
    vec3 inv_1 = (vec3(1.0) / mix(d_4, vec3(1e-7), lessThan(abs(d_4), vec3(1e-7))));
    vec3 ta_1 = ((lo_3 - P) * inv_1);
    vec3 tb_1 = ((hi_2 - P) * inv_1);
    vec3 tn3_ = min(ta_1, tb_1);
    vec3 tf3_ = max(ta_1, tb_1);
    float tn_1 = max(max(tn3_.x, tn3_.y), max(tn3_.z, 0.0));
    float tf_1 = min(min(tf3_.x, tf3_.y), min(tf3_.z, t_max));
    if ((tf_1 <= tn_1)) {
        ShVox _e65 = v_8;
        return _e65;
    }
    float _e68 = sh_w((b_8 + 22u));
    t_2 = (tn_1 + 0.0001);
    float _e72 = t_2;
    vec3 p0_ = (P + (d_4 * _e72));
    cell_1 = floor(p0_);
    vec3 stp = sign(d_4);
    vec3 tdel = abs(inv_1);
    vec3 _e79 = cell_1;
    tnext = (((_e79 + max(stp, vec3(0.0))) - P) * inv_1);
    if ((tn3_.x >= tn3_.y)) {
        local_39 = (tn3_.x >= tn3_.z);
    } else {
        local_39 = false;
    }
    bool _e98 = local_39;
    if (_e98) {
        axis = 0;
    } else {
        if ((tn3_.z >= tn3_.y)) {
            axis = 2;
        }
    }
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e238 = i_10;
            i_10 = (_e238 + 1);
        }
        loop_init_4 = false;
        int _e112 = i_10;
        if ((_e112 < 160)) {
        } else {
            break;
        }
        {
            float _e115 = t_2;
            if ((_e115 > tf_1)) {
                break;
            }
            float _e118 = cell_1.x;
            float _e121 = cell_1.z;
            ivec2 cc_1 = ivec2(int(_e118), int(_e121));
            ivec2 _e124 = lastc;
            if (any(notEqual(cc_1, _e124))) {
                uvec3 _e129 = sh_colw(cc_1.x, cc_1.y);
                w_9 = _e129;
                lastc = cc_1;
            }
            uint _e131 = w_9.x;
            if ((_e131 != 0u)) {
                uvec3 _e134 = w_9;
                vec3 _e135 = cell_1;
                uvec2 _e136 = sh_cell(_e134, k_5, _e135, _e68);
                if ((_e136.x != 0u)) {
                    n_4 = vec3(0.0);
                    int _e143 = axis;
                    if ((_e143 == 0)) {
                        n_4.x = -(stp.x);
                    } else {
                        int _e149 = axis;
                        if ((_e149 == 1)) {
                            n_4.y = -(stp.y);
                        } else {
                            n_4.z = -(stp.z);
                        }
                    }
                    float _e159 = t_2;
                    v_8.t = _e159;
                    vec3 _e161 = n_4;
                    v_8.n = _e161;
                    float _e162 = t_2;
                    vec3 _e165 = cell_1;
                    vec3 f_9 = ((P + (d_4 * _e162)) - _e165);
                    uvec3 _e168 = w_9;
                    vec3 _e169 = cell_1;
                    vec3 _e170 = n_4;
                    float _e176 = t_2;
                    vec3 _e178 = sh_block_col(_e136, _e168, _e169, _e170, clamp(f_9, vec3(0.0), vec3(0.9999)), (_e176 * px_a));
                    v_8.c = _e178;
                    ShVox _e179 = v_8;
                    return _e179;
                }
            }
            float _e181 = tnext.x;
            float _e183 = tnext.y;
            if ((_e181 < _e183)) {
                float _e188 = tnext.x;
                float _e190 = tnext.z;
                local_40 = (_e188 < _e190);
            } else {
                local_40 = false;
            }
            bool _e193 = local_40;
            if (_e193) {
                float _e195 = tnext.x;
                t_2 = _e195;
                float _e198 = tnext.x;
                tnext.x = (_e198 + tdel.x);
                float _e203 = cell_1.x;
                cell_1.x = (_e203 + stp.x);
                axis = 0;
            } else {
                float _e208 = tnext.y;
                float _e210 = tnext.z;
                if ((_e208 < _e210)) {
                    float _e213 = tnext.y;
                    t_2 = _e213;
                    float _e216 = tnext.y;
                    tnext.y = (_e216 + tdel.y);
                    float _e221 = cell_1.y;
                    cell_1.y = (_e221 + stp.y);
                    axis = 1;
                } else {
                    float _e226 = tnext.z;
                    t_2 = _e226;
                    float _e229 = tnext.z;
                    tnext.z = (_e229 + tdel.z);
                    float _e234 = cell_1.z;
                    cell_1.z = (_e234 + stp.z);
                    axis = 2;
                }
            }
        }
    }
    ShVox _e241 = v_8;
    return _e241;
}

float sh_block_tint(vec3 q_4, float k_6) {
    float _e9 = fh31_((floor(q_4) + vec3((k_6 * 17.0), 0.0, 0.0)));
    return (0.86 + (0.28 * _e9));
}

vec3 sh_earth(float dtop, float face_1, vec3 q_5, float k_7, float day) {
    bool local_41 = false;
    vec3 st = vec3(0.4, 0.395, 0.385);
    float _e5 = sh_block_tint(q_5, k_7);
    if ((face_1 < 0.5)) {
        float _e17 = fvnoise(((q_5.xz * 0.25) + vec2(k_7)));
        vec3 g_3 = (vec3(0.17, 0.31, 0.11) * (0.85 + (0.3 * _e17)));
        return (g_3 * _e5);
    }
    if ((face_1 > 0.5)) {
        local_41 = (face_1 < 1.5);
    } else {
        local_41 = false;
    }
    bool _e31 = local_41;
    if (_e31) {
        return (vec3(0.11, 0.1, 0.095) * _e5);
    }
    if ((dtop < 0.9)) {
        float _e49 = fh21_(floor(q_5.xz));
        return (((dtop < (0.3 + (0.25 * _e49))) ? vec3(0.19, 0.3, 0.1) : vec3(0.25, 0.18, 0.12)) * _e5);
    }
    float _e61 = fh21_((floor(q_5.xz) + vec2(k_7)));
    if ((dtop < (4.0 + (1.5 * _e61)))) {
        return (vec3(0.27, 0.19, 0.13) * _e5);
    }
    float _e75 = fvnoise((q_5.xz * 0.2));
    float band = floor(((dtop + (0.7 * _e75)) / 3.0));
    float _e85 = fh21_(vec2(band, (k_7 * 0.37)));
    if ((_e85 > 0.82)) {
        st = vec3(0.46, 0.33, 0.28);
    } else {
        if ((_e85 > 0.66)) {
            st = vec3(0.33, 0.34, 0.31);
        } else {
            if ((_e85 < 0.15)) {
                st = vec3(0.5, 0.5, 0.49);
            }
        }
    }
    float _e114 = fh31_((floor(q_5) + vec3(3.0, k_7, 1.0)));
    float ore = step(0.985, _e114);
    vec3 _e117 = st;
    st = mix(_e117, vec3(0.08, 0.08, 0.08), ore);
    vec3 _e123 = st;
    return (mix(_e123, vec3(0.2, 0.2, 0.22), smoothstep(10.0, 16.0, dtop)) * _e5);
}

vec2 sh_net(vec2 q_6, vec2 er) {
    float d1_ = 9.0;
    float d2_ = 9.0;
    int y = -1;
    int x_7 = 0;
    vec2 u_16 = (vec2(dot(q_6, er), dot(q_6, vec2(-(er.y), er.x))) * vec2(0.075, 0.14));
    float _e19 = fvnoise(((u_16 * 1.7) + vec2(3.1, 1.2)));
    float _e26 = fvnoise(((u_16 * 1.7) + vec2(7.4, 5.3)));
    vec2 w_15 = (u_16 + (0.35 * vec2(_e19, _e26)));
    vec2 i_26 = floor(w_15);
    vec2 f_10 = (w_15 - i_26);
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e72 = y;
            y = (_e72 + 1);
        }
        loop_init_5 = false;
        int _e39 = y;
        if ((_e39 <= 1)) {
        } else {
            break;
        }
        {
            x_7 = -1;
            bool loop_init_6 = true;
            while(true) {
                if (!loop_init_6) {
                    int _e69 = x_7;
                    x_7 = (_e69 + 1);
                }
                loop_init_6 = false;
                int _e44 = x_7;
                if ((_e44 <= 1)) {
                } else {
                    break;
                }
                {
                    int _e47 = x_7;
                    int _e49 = y;
                    vec2 g_4 = vec2(float(_e47), float(_e49));
                    float _e53 = fh21_((i_26 + g_4));
                    float _e59 = fh21_(((i_26 + g_4) + vec2(19.7, 4.1)));
                    vec2 h_4 = vec2(_e53, _e59);
                    float d_13 = length(((g_4 + h_4) - f_10));
                    float _e64 = d1_;
                    if ((d_13 < _e64)) {
                        float _e66 = d1_;
                        d2_ = _e66;
                        d1_ = d_13;
                    } else {
                        float _e67 = d2_;
                        if ((d_13 < _e67)) {
                            d2_ = d_13;
                        }
                    }
                }
            }
        }
    }
    float _e75 = d2_;
    float _e76 = d1_;
    float _e80 = fh21_(i_26);
    return vec2(((_e75 - _e76) * 6.0), _e80);
}

float sh_spurt_t(int i_11, uint seed_17) {
    float _e7 = mh(uint(i_11), seed_17, 1984u);
    return (1.0 + ((6.4 * ((float(i_11) + 0.15) + (0.7 * _e7))) / 10.0));
}

float sh_spurt_r(int i_12) {
    return (145.59999 * pow((float((i_12 + 1)) / 10.0), 0.85));
}

float sh_crack_at(float rr, uint seed_18) {
    float u_17 = (pow(clamp((rr / 145.59999), 0.0, 1.0), 1.1764706) * 10.0);
    int i_27 = min(max((int(ceil(u_17)) - 1), 0), 9);
    float _e20 = sh_spurt_r((i_27 - 1));
    float r0_3 = ((i_27 > 0) ? _e20 : 0.0);
    float _e26 = sh_spurt_r(i_27);
    float f_11 = clamp(((rr - r0_3) / max((_e26 - r0_3), 0.001)), 0.0, 1.0);
    float _e32 = sh_spurt_t(i_27, seed_18);
    return (_e32 + (SH_SPURT * (1.0 - sqrt((1.0 - f_11)))));
}

ShEdge sh_edge(float r_7, float a_10, float rim_2, uint seed_19) {
    ShEdge e = ShEdge(0.0, 0.0, 0.0, 0.0, vec2(0.0), 0.0);
    int j_3 = 0;
    bool local_42 = false;
    int m_6 = 0;
    float e0_1 = 0.0;
    float e1_2 = 0.0;
    e.k = -1.0;
    if ((r_7 >= rim_2)) {
        ShEdge _e8 = e;
        return _e8;
    }
    float _e10 = sh_w(1u);
    int nr_2 = int(_e10);
    while(true) {
        int _e14 = j_3;
        if (!(((_e14 + 1) >= nr_2))) {
            int _e21 = j_3;
            float _e24 = sh_ring_r((_e21 + 1), a_10, rim_2);
            local_42 = (r_7 < _e24);
        } else {
            local_42 = true;
        }
        bool _e27 = local_42;
        if (_e27) {
            break;
        }
        int _e28 = j_3;
        j_3 = (_e28 + 1);
    }
    int _e31 = j_3;
    float _e32 = sh_ring_r(_e31, a_10, rim_2);
    int _e33 = j_3;
    float _e36 = sh_ring_r((_e33 + 1), a_10, rim_2);
    int _e38 = j_3;
    uint b_15 = (SH_RG + (uint(_e38) * SH_RW));
    float _e45 = sh_w((b_15 + 2u));
    int n_7 = int(_e45);
    float _e49 = sh_w((b_15 + 3u));
    float _e52 = sh_w((b_15 + 4u));
    int off_3 = int(_e52);
    float u_18 = (fract(((a_10 - _e49) / TAU)) * float(n_7));
    int m0_1 = min(int(floor(u_18)), (n_7 - 1));
    int _e68 = j_3;
    float _e71 = mh(uint((m0_1 % n_7)), seed_19, (1808u + uint(_e68)));
    float jit0_1 = (0.35 * (_e71 - 0.5));
    int _e81 = j_3;
    float _e84 = mh(uint(((m0_1 + 1) % n_7)), seed_19, (1808u + uint(_e81)));
    float jit1_1 = (0.35 * (_e84 - 0.5));
    m_6 = m0_1;
    e0_1 = (float(m0_1) + jit0_1);
    e1_2 = (float((m0_1 + 1)) + jit1_1);
    float _e98 = e0_1;
    if ((u_18 < _e98)) {
        m_6 = (((m0_1 + n_7) - 1) % n_7);
        float _e104 = e0_1;
        e1_2 = _e104;
        int _e114 = j_3;
        float _e117 = mh(uint((((m0_1 + n_7) - 1) % n_7)), seed_19, (1808u + uint(_e114)));
        e0_1 = (float((m0_1 - 1)) + (0.35 * (_e117 - 0.5)));
    } else {
        float _e123 = e1_2;
        if ((u_18 >= _e123)) {
            m_6 = ((m0_1 + 1) % n_7);
            float _e128 = e1_2;
            e0_1 = _e128;
            int _e137 = j_3;
            float _e140 = mh(uint(((m0_1 + 2) % n_7)), seed_19, (1808u + uint(_e137)));
            e1_2 = (float((m0_1 + 2)) + (0.35 * (_e140 - 0.5)));
        }
    }
    float _e146 = e0_1;
    float ds0_ = ((((u_18 - _e146) / float(n_7)) * TAU) * r_7);
    float _e153 = e1_2;
    float ds1_ = ((((_e153 - u_18) / float(n_7)) * TAU) * r_7);
    int _e161 = j_3;
    float din = ((_e161 > 0) ? (r_7 - _e32) : 10000.0);
    float dout = (_e36 - r_7);
    int _e167 = m_6;
    int k_9 = (off_3 + _e167);
    e.k = float(k_9);
    float _e179 = sh_w(((SH_SB + (uint(k_9) * SH_SW)) + 6u));
    e.t = _e179;
    vec2 er_1 = vec2(cos(a_10), sin(a_10));
    vec2 et = vec2(-(er_1.y), er_1.x);
    e.d = min(min(ds0_, ds1_), min(din, dout));
    float _e192 = e.d;
    if ((_e192 == dout)) {
        e.n = er_1;
        e.first = 1.0;
        e.along = (a_10 * _e36);
    } else {
        float _e200 = e.d;
        if ((_e200 == din)) {
            e.n = er_1;
            e.first = 0.0;
            e.along = (a_10 * _e32);
        } else {
            int _e207 = m_6;
            int _e210 = m_6;
            int edge_1 = ((ds0_ < ds1_) ? _e210 : (_e207 + 1));
            int _e216 = j_3;
            float _e219 = mh(uint((edge_1 % n_7)), seed_19, (1989u + uint(_e216)));
            float lead = step(0.5, _e219);
            e.n = et;
            e.first = ((ds0_ < ds1_) ? lead : (1.0 - lead));
            e.along = (r_7 + (37.0 * float(edge_1)));
        }
    }
    ShEdge _e233 = e;
    return _e233;
}

float sh_dust(vec3 p_24, float time_1, float rimm) {
    float d_5 = 0.0;
    bool local_43 = false;
    float r_12 = length(p_24.xz);
    float tg = (time_1 - SH_GIVE);
    if ((tg > 0.0)) {
        local_43 = (tg < 6.0);
    } else {
        local_43 = false;
    }
    bool _e16 = local_43;
    if (_e16) {
        float rr_1 = (14.0 + (10.0 * (1.0 - exp((-(tg) * 1.5)))));
        float _e27 = d_5;
        d_5 = (_e27 + (((exp((-(tg) * 0.7)) * smoothstep(rr_1, (rr_1 * 0.5), r_12)) * smoothstep((10.0 + (6.0 * tg)), 0.0, (p_24.y + 4.0))) * 0.9));
    }
    float tc_1 = (time_1 - SH_C0_);
    if ((tc_1 > 0.0)) {
        float env = (smoothstep(0.0, 1.5, tc_1) * (1.0 - smoothstep(12.0, 25.4, tc_1)));
        float _e62 = sh_reached(time_1);
        float reach = (min(_e62, 125.44) + 6.0);
        float H_3 = (18.0 + (75.0 * (1.0 - exp((-(tc_1) / 6.0)))));
        float plume = ((smoothstep(reach, (reach - 25.0), r_12) * smoothstep(H_3, (H_3 * 0.3), p_24.y)) * smoothstep(-70.0, -20.0, p_24.y));
        float out_ = (rimm + (90.0 * (1.0 - exp((-(max((time_1 - 11.6), 0.0)) / 6.0)))));
        float hk = (5.0 + (7.0 * smoothstep(rimm, out_, r_12)));
        float skirt = ((((smoothstep((rimm - 20.0), rimm, r_12) * smoothstep(out_, (out_ - 40.0), r_12)) * smoothstep(hk, 0.0, p_24.y)) * step(-2.0, p_24.y)) * (1.0 - (0.6 * smoothstep(rimm, out_, r_12))));
        float late = (1.0 - ((smoothstep(4.0, 14.0, tc_1) * smoothstep(-10.0, 30.0, p_24.y)) * 0.7));
        float _e141 = d_5;
        d_5 = (_e141 + ((env * late) * ((plume * 1.0) + (skirt * 0.6))));
    }
    float _e150 = d_5;
    if ((_e150 < 0.003)) {
        return 0.0;
    }
    vec3 q_13 = (((p_24 * 0.045) + vec3(0.0, (-(time_1) * 0.18), 0.0)) + vec3((time_1 * 0.05), 0.0, 0.0));
    float _e169 = fvnoise3_(q_13);
    float _e182 = fvnoise3_(((q_13 * 2.3) + vec3(5.1, (1.3 - (time_1 * 0.2)), 7.7)));
    float n_8 = ((0.62 * _e169) + (0.38 * _e182));
    float _e186 = d_5;
    return ((_e186 * smoothstep(0.32, 0.8, n_8)) * 2.0);
}

vec4 sinkhole(StageIn in_1) {
    float scene_len_1 = 0.0;
    vec3 col_1 = vec3(0.0);
    vec3 nQ = vec3(0.0);
    bool local_44 = false;
    bool local_45 = false;
    float gw = 0.0;
    bool local_46 = false;
    bool local_47 = false;
    bool local_48 = false;
    bool local_49 = false;
    float w_10 = 0.0;
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    float dark = 0.0;
    float hit_t = 1000000000.0;
    vec3 hit_c = vec3(0.0);
    uint hit_b = 0u;
    vec3 hit_base = vec3(0.0);
    float hit_below = 0.0;
    bool local_55 = false;
    bool local_56 = false;
    int i_13 = 0;
    bool local_57 = false;
    vec3 cc = vec3(0.0);
    float rad = 0.0;
    bool local_58 = false;
    bool local_59 = false;
    float t_hit = 0.0;
    vec3 nl_1 = vec3(0.0);
    vec3 base = vec3(0.0);
    bool local_60 = false;
    bool local_61 = false;
    bool local_62 = false;
    bool local_63 = false;
    vec2 n2_1 = vec2(0.0);
    vec3 c_14 = vec3(0.0);
    bool local_64 = false;
    vec3 tint = vec3(0.247, 0.463, 0.894);
    bool local_65 = false;
    int w_11 = 0;
    int side = 0;
    float t_3 = 0.0;
    int it = 0;
    bool local_66 = false;
    bool local_67 = false;
    bool local_68 = false;
    vec3 wc = vec3(0.0);
    float alpha = 0.0;
    bool local_69 = false;
    int i_14 = 0;
    bool local_70 = false;
    float t0_1 = 0.0;
    float t1_1 = 0.0;
    float tr = 1.0;
    vec3 acc_2 = vec3(0.0);
    int i_15 = 0;
    vec2 uv_4 = in_1.uv;
    float _e2 = now();
    vec4 _e5 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e5.xyz;
    float _e7 = intensity_v();
    float _e8 = seed_v();
    uint seed_20 = uint(_e8);
    float _e13 = _group_0_binding_4_fs.view_params.w;
    float _e17 = _group_0_binding_4_fs.resolution.y;
    float px_a_1 = (_e13 / _e17);
    vec2 _e19 = anchor_xz();
    float _e20 = target_y();
    vec3 C_2 = (vec3(_e19.x, _e20, _e19.y) - cam_1);
    int _e25 = sh_count();
    vec4 _e28 = _group_0_binding_4_fs.sun;
    vec3 sun = _e28.xyz;
    float day_1 = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float _e36 = depth_at(uv_4);
    bool _e37 = is_sky(_e36);
    vec3 _e40 = world_offset(uv_4, (_e37 ? 0.5 : _e36));
    scene_len_1 = (!(_e37) ? length(_e40) : 1000000000.0);
    vec3 _e47 = world_offset(uv_4, RAY_DEPTH);
    vec3 rd_3 = normalize(_e47);
    vec4 _e52 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv_4), 0.0);
    vec3 _e54 = srgb_to_linear(_e52.xyz);
    col_1 = _e54;
    vec3 Q = (_e40 - C_2);
    float rq = length(Q.xz);
    float aq = atan(Q.z, Q.x);
    float _e62 = sh_rim(aq);
    vec3 Ls = normalize(((sun.y > 0.05) ? sun : vec3(0.3, 1.0, 0.2)));
    vec3 amb = mix(vec3(0.03, 0.035, 0.05), vec3(0.32, 0.36, 0.44), day_1);
    vec3 sunc = (vec3(1.25, 1.18, 1.05) * day_1);
    vec3 dQx = dFdx(Q);
    vec3 dQy = dFdy(Q);
    nQ = normalize((cross(dQx, dQy) + vec3(0.0, 1e-9, 0.0)));
    vec3 _e96 = nQ;
    if ((dot(_e96, _e40) > 0.0)) {
        vec3 _e100 = nQ;
        nQ = -(_e100);
    }
    float _e102 = block_y();
    float dy0_1 = (_e20 - (_e102 + 1.0));
    float fade = (1.0 - smoothstep(31.0, SH_LEN, _e2));
    float fade_e = ((fade * fade) * (3.0 - (2.0 * fade)));
    if (!(_e37)) {
        local_44 = (_e25 > 0);
    } else {
        local_44 = false;
    }
    bool _e123 = local_44;
    if (_e123) {
        local_45 = (rq < 156.8);
    } else {
        local_45 = false;
    }
    bool _e129 = local_45;
    if (_e129) {
        float _e130 = scene_len_1;
        float pw_1 = (_e130 * px_a_1);
        vec3 _e132 = nQ;
        vec3 Qs = (Q - (_e132 * 0.08));
        uvec3 _e150 = sh_colw((int(floor((Qs.x + 0.5))) + SH_G), (int(floor((Qs.z + 0.5))) + SH_G));
        gw = (1.0 - smoothstep(2.5, 3.5, abs(Q.y)));
        if (((_e150.x >> 31u) == 1u)) {
            int _e164 = sh_col_h(_e150);
            float hy = (float(_e164) - dy0_1);
            float _e167 = scene_len_1;
            float tol = (0.15 + (_e167 * 0.004));
            gw = (((1.0 - smoothstep((hy + tol), ((hy + (2.0 * tol)) + 0.1), Qs.y)) * smoothstep(((hy - 1.1) - tol), (hy - 0.95), Qs.y)) * ((((_e150.y >> 30u) & 1u) == 1u) ? 0.0 : 1.0));
        }
        float _e201 = gw;
        float _e203 = nQ.y;
        gw = (_e201 * smoothstep(0.5, 0.8, _e203));
        float _e208 = gw;
        bool on_ground = (_e208 > 0.01);
        if ((_e2 > 0.9)) {
            local_46 = on_ground;
        } else {
            local_46 = false;
        }
        bool _e216 = local_46;
        if (_e216) {
            float _e219 = sh_front(rq);
            local_47 = (_e2 < (_e219 + 0.2));
        } else {
            local_47 = false;
        }
        bool _e224 = local_47;
        if (_e224) {
            ShEdge _e225 = sh_edge(rq, aq, _e62, seed_20);
            float _e238 = fvnoise(((vec2(cos(aq), sin(aq)) * 2.3) + vec2((float((seed_20 % 97u)) * 0.37))));
            float lag_3 = (0.8 + (0.45 * _e238));
            float _e244 = sh_crack_at((rq / lag_3), seed_20);
            float age = (_e2 - _e244);
            if ((_e225.k >= 0.0)) {
                local_48 = (age > 0.0);
            } else {
                local_48 = false;
            }
            bool _e254 = local_48;
            if (_e254) {
                local_49 = (_e2 < ((_e225.t - SH_DIG) + 0.02));
            } else {
                local_49 = false;
            }
            bool _e264 = local_49;
            if (_e264) {
                float o_5 = smoothstep((_e225.t - 1.9), (_e225.t - 0.1), _e2);
                w_10 = (((0.06 + (0.42 * pow(clamp((age / 2.2), 0.0, 1.0), 0.7))) + (0.2 * smoothstep(5.5, 7.5, _e2))) + ((0.8 * o_5) * o_5));
                vec3 n3_1 = vec3(_e225.n.x, 0.0, _e225.n.y);
                float fp = max(length(vec2(dot(dQx, n3_1), dot(dQy, n3_1))), (pw_1 * 0.35));
                vec2 wq = (Q.xz + vec2((float((seed_20 % 61u)) * 7.3), 0.0));
                float _e316 = fvnoise((wq * 0.42));
                float _e319 = w_10;
                float _e331 = fvnoise(((wq * 1.6) + vec2(4.1, 9.3)));
                float _e334 = w_10;
                float jag = (((_e316 - 0.5) * (0.5 + (0.9 * _e319))) + (((_e331 - 0.5) * (0.25 + (0.5 * _e334))) * clamp((1.5 - (fp * 1.5)), 0.0, 1.0)));
                float d_14 = (_e225.d + jag);
                float _e349 = w_10;
                float wd = max(_e349, (0.7 * fp));
                float _e358 = w_10;
                float _e368 = scene_len_1;
                float cov = (((clamp((((wd - d_14) / fp) + 0.5), 0.0, 1.0) * sqrt((_e358 / wd))) * (1.0 - smoothstep(1.5, 4.0, fp))) * (1.0 - smoothstep(380.0, 650.0, _e368)));
                float drop = ((0.25 + (0.7 * o_5)) * _e225.first);
                float _e381 = w_10;
                float band_1 = (((clamp(((((_e381 + drop) - d_14) / fp) + 0.5), 0.0, 1.0) * (1.0 - cov)) * step(0.01, drop)) * (1.0 - smoothstep(1.5, 4.0, fp)));
                float _e404 = w_10;
                float puff = (exp((-(age) * 1.6)) * clamp(((((_e404 * 2.5) + 1.5) - _e225.d) / 1.5), 0.0, 1.0));
                vec3 _e415 = col_1;
                float _e427 = gw;
                col_1 = mix(_e415, (vec3(0.22, 0.19, 0.16) * (amb + (sunc * 0.5))), (((0.35 * puff) * _e7) * _e427));
                vec3 _e430 = col_1;
                float _e434 = gw;
                col_1 = (_e430 * (1.0 - (((0.45 * band_1) * _e7) * _e434)));
                vec3 _e439 = col_1;
                float _e447 = gw;
                col_1 = mix(_e439, vec3(0.006, 0.005, 0.005), (((0.94 * cov) * _e7) * _e447));
            }
        }
        vec3 _e450 = sh_slab_at(rq, aq, _e62, seed_20);
        if ((_e450.x < 0.0)) {
            float _e456 = sh_front(_e62);
            local_50 = (_e2 > _e456);
        } else {
            local_50 = false;
        }
        bool _e459 = local_50;
        if (_e459) {
            local_51 = (_e450.y < 14.0);
        } else {
            local_51 = false;
        }
        bool _e466 = local_51;
        if (_e466) {
            local_52 = on_ground;
        } else {
            local_52 = false;
        }
        bool _e470 = local_52;
        if (_e470) {
            vec2 wq_1 = (Q.xz * 0.08);
            float _e477 = fvnoise((wq_1 + vec2(3.0)));
            float wob = ((_e477 - 0.5) * 5.0);
            float dd_1 = (abs((fract((((_e450.y + wob) / 4.6) + 0.3)) - 0.5)) * 4.6);
            float _e500 = fvnoise(((Q.xz * 0.15) + vec2(9.0)));
            float w_16 = ((0.12 * _e500) * smoothstep(14.0, 4.0, _e450.y));
            float fp_1 = max((length(vec2(length(dQx.xz), length(dQy.xz))) * 0.7), (pw_1 * 0.35));
            float wd_1 = max(w_16, (0.7 * fp_1));
            float crack = ((clamp((((wd_1 - dd_1) / fp_1) + 0.5), 0.0, 1.0) * (w_16 / max(wd_1, 0.0001))) * (1.0 - smoothstep(1.5, 4.0, fp_1)));
            vec3 _e537 = col_1;
            float _e542 = gw;
            col_1 = (_e537 * (1.0 - ((((0.88 * crack) * _e7) * fade_e) * _e542)));
        }
        float into = ((_e62 + 7.0) - rq);
        if ((into > 0.0)) {
            local_53 = (Q.y < -2.5);
        } else {
            local_53 = false;
        }
        bool _e558 = local_53;
        if (_e558) {
            float _e561 = sh_front(rq);
            local_54 = (_e2 > (_e561 - SH_DIG));
        } else {
            local_54 = false;
        }
        bool _e566 = local_54;
        if (_e566) {
            float dep = -(Q.y);
            dark = pow(smoothstep(2.0, 108.0, dep), 0.7);
            float _e575 = dark;
            dark = max(_e575, ((smoothstep(13.0, 24.0, dep) * 0.93) * (1.0 - smoothstep(18.0, 23.0, _e2))));
            vec3 haze_1 = mix(vec3(0.012, 0.012, 0.014), vec3(0.05, 0.05, 0.055), day_1);
            vec3 _e597 = col_1;
            float _e598 = dark;
            col_1 = mix(_e597, haze_1, (((_e598 * 0.97) * _e7) * fade_e));
        }
    }
    if ((_e25 > 0)) {
        local_55 = (_e2 > 8.4);
    } else {
        local_55 = false;
    }
    bool _e623 = local_55;
    if (_e623) {
        local_56 = (_e2 < 19.800001);
    } else {
        local_56 = false;
    }
    bool _e629 = local_56;
    if (_e629) {
        bool loop_init_7 = true;
        while(true) {
            if (!loop_init_7) {
                int _e1011 = i_13;
                i_13 = (_e1011 + 1);
            }
            loop_init_7 = false;
            int _e632 = i_13;
            if ((_e632 < _e25)) {
            } else {
                break;
            }
            {
                int _e635 = i_13;
                uint b_16 = (SH_SB + (uint(_e635) * SH_SW));
                float _e642 = sh_w((b_16 + 6u));
                float s_8 = (_e2 - _e642);
                if (!((s_8 < -0.1))) {
                    local_57 = (s_8 > SH_FALL);
                } else {
                    local_57 = true;
                }
                bool _e652 = local_57;
                if (_e652) {
                    continue;
                }
                int _e653 = i_13;
                ShPose _e654 = sh_pose(b_16, _e653, s_8, C_2);
                float _e657 = sh_w((b_16 + 15u));
                bool real = (_e657 > 0.5);
                cc = (_e654.o + _e654.drop);
                float _e666 = sh_w((b_16 + 5u));
                float _e669 = sh_w((b_16 + 2u));
                float _e673 = sh_w((b_16 + 1u));
                float _e674 = sh_w(b_16);
                float _e678 = sh_w((b_16 + 5u));
                float _e686 = sh_w((b_16 + 10u));
                rad = (((0.5 * length(vec2((_e666 - _e669), ((_e673 - _e674) * _e678)))) + _e686) + 4.0);
                float _e693 = sh_w((b_16 + 2u));
                float _e694 = sh_w(b_16);
                vec2 _e695 = sh_corner(_e693, _e694);
                float _e698 = sh_w((b_16 + 3u));
                float _e701 = sh_w((b_16 + 1u));
                vec2 _e702 = sh_corner(_e698, _e701);
                float _e706 = sh_w((b_16 + 5u));
                float _e709 = sh_w((b_16 + 1u));
                vec2 _e710 = sh_corner(_e706, _e709);
                float _e714 = sh_w((b_16 + 4u));
                float _e715 = sh_w(b_16);
                vec2 _e716 = sh_corner(_e714, _e715);
                vec2 mq = ((((_e695 + _e702) + _e710) + _e716) * 0.25);
                float _e727 = sh_w((b_16 + 7u));
                vec3 off_4 = vec3(((mq.x + 0.5) + 134.0), (_e727 + dy0_1), ((mq.y + 0.5) + 134.0));
                if (real) {
                    float _e737 = sh_w((b_16 + 18u));
                    float _e740 = sh_w((b_16 + 22u));
                    float _e743 = sh_w((b_16 + 19u));
                    vec3 lo_4 = vec3(_e737, _e740, _e743);
                    float _e747 = sh_w((b_16 + 20u));
                    float _e752 = sh_w((b_16 + 23u));
                    float _e755 = sh_w((b_16 + 21u));
                    vec3 hi_3 = vec3((_e747 + 1.0), _e752, (_e755 + 1.0));
                    vec3 _e763 = sh_from(_e654, ((0.5 * (lo_4 + hi_3)) - off_4));
                    cc = _e763;
                    rad = ((0.5 * length((hi_3 - lo_4))) + 1.0);
                }
                vec3 _e770 = cc;
                float tc_2 = dot(_e770, rd_3);
                vec3 _e772 = cc;
                vec3 _e773 = cc;
                float _e777 = rad;
                float _e778 = rad;
                if (!(((dot(_e772, _e773) - (tc_2 * tc_2)) > (_e777 * _e778)))) {
                    float _e784 = rad;
                    local_58 = ((tc_2 + _e784) < 0.0);
                } else {
                    local_58 = true;
                }
                bool _e789 = local_58;
                if (!(_e789)) {
                    float _e793 = rad;
                    float _e795 = hit_t;
                    float _e796 = scene_len_1;
                    local_59 = ((tc_2 - _e793) > min(_e795, (_e796 + 1.0)));
                } else {
                    local_59 = true;
                }
                bool _e802 = local_59;
                if (_e802) {
                    continue;
                }
                vec3 _e805 = sh_to(_e654, vec3(0.0));
                vec3 _e806 = sh_dir_to(_e654, rd_3);
                t_hit = 1000000000.0;
                nl_1 = vec3(0.0, 1.0, 0.0);
                base = vec3(0.0);
                if (real) {
                    int _e817 = i_13;
                    float _e818 = hit_t;
                    float _e819 = scene_len_1;
                    ShVox _e823 = sh_vox(b_16, _e817, _e805, _e806, off_4, min(_e818, (_e819 + 0.3)), px_a_1);
                    if ((_e823.t >= 100000000.0)) {
                        continue;
                    }
                    t_hit = _e823.t;
                    nl_1 = _e823.n;
                    base = _e823.c;
                } else {
                    vec3 _e830 = sh_hit(b_16, _e805, _e806);
                    if (!((_e830.y <= _e830.x))) {
                        local_60 = (_e830.x <= 0.0);
                    } else {
                        local_60 = true;
                    }
                    bool _e841 = local_60;
                    if (!(_e841)) {
                        float _e846 = hit_t;
                        local_61 = (_e830.x >= _e846);
                    } else {
                        local_61 = true;
                    }
                    bool _e849 = local_61;
                    if (!(_e849)) {
                        float _e854 = scene_len_1;
                        local_62 = (_e830.x > (_e854 + 0.7));
                    } else {
                        local_62 = true;
                    }
                    bool _e859 = local_62;
                    if (_e859) {
                        continue;
                    }
                    t_hit = _e830.x;
                    vec3 q_14 = (_e805 + (_e806 * _e830.x));
                    float _e866 = sh_w((b_16 + 8u));
                    float _e869 = sh_w((b_16 + 9u));
                    float dtop_1 = (((_e866 * q_14.x) + (_e869 * q_14.z)) - q_14.y);
                    nl_1 = normalize(vec3(-(_e866), 1.0, -(_e869)));
                    if ((_e830.z > 0.5)) {
                        local_63 = (_e830.z < 1.5);
                    } else {
                        local_63 = false;
                    }
                    bool _e891 = local_63;
                    if (_e891) {
                        nl_1 = vec3(0.0, -1.0, 0.0);
                    } else {
                        if ((_e830.z > 1.5)) {
                            float _e901 = sh_w((b_16 + 2u));
                            float _e902 = sh_w(b_16);
                            vec2 _e903 = sh_corner(_e901, _e902);
                            float _e906 = sh_w((b_16 + 3u));
                            float _e909 = sh_w((b_16 + 1u));
                            vec2 _e910 = sh_corner(_e906, _e909);
                            float _e913 = sh_w((b_16 + 5u));
                            float _e916 = sh_w((b_16 + 1u));
                            vec2 _e917 = sh_corner(_e913, _e916);
                            float _e920 = sh_w((b_16 + 4u));
                            float _e921 = sh_w(b_16);
                            vec2 _e922 = sh_corner(_e920, _e921);
                            vec2 c_24[4] = vec2[4](_e903, _e910, _e917, _e922);
                            int fi_10 = (int(_e830.z) - 2);
                            vec2 e_3 = (c_24[((fi_10 + 1) % 4)] - c_24[fi_10]);
                            n2_1 = normalize((vec2(e_3.y, -(e_3.x)) + vec2(1e-7)));
                            vec2 m_11 = ((((c_24[0] + c_24[1]) + c_24[2]) + c_24[3]) * 0.25);
                            vec2 _e953 = n2_1;
                            if ((dot(_e953, (c_24[fi_10] - m_11)) < 0.0)) {
                                vec2 _e959 = n2_1;
                                n2_1 = -(_e959);
                            }
                            float _e962 = n2_1.x;
                            float _e964 = n2_1.y;
                            nl_1 = vec3(_e962, 0.0, _e964);
                        }
                    }
                    int _e971 = i_13;
                    vec3 _e973 = sh_earth(dtop_1, _e830.z, ((q_14 + _e654.o) + cam_1), float(_e971), day_1);
                    vec3 _e974 = linear_to_srgb(_e973);
                    base = _e974;
                }
                float _e975 = t_hit;
                hit_t = _e975;
                vec3 _e976 = nl_1;
                vec3 _e977 = sh_dir_from(_e654, _e976);
                float shade = ((((0.6 * _e977.x) * _e977.x) + ((0.8 * _e977.z) * _e977.z)) + ((((_e977.y > 0.0) ? 1.0 : 0.5) * _e977.y) * _e977.y));
                hit_b = b_16;
                vec3 _e1000 = base;
                hit_base = (_e1000 * shade);
                float _e1004 = sh_w((b_16 + 7u));
                float _e1006 = t_hit;
                hit_below = ((_e20 + _e1004) - (cam_1 + (rd_3 * _e1006)).y);
            }
        }
    }
    float _e1014 = hit_t;
    if ((_e1014 < 100000000.0)) {
        uint _e1017 = hit_b;
        vec4 _e1018 = sh_calib(_e1017, C_2, dy0_1);
        float _e1022 = _group_0_binding_4_fs.time.y;
        float skyk = clamp(((cos(((_e1022 - 0.25) * TAU)) * 2.0) + 0.5), 0.0, 1.0);
        vec3 light = mix(vec3(mix(0.2, 1.0, skyk)), _e1018.xyz, smoothstep(1.0, 4.0, _e1018.w));
        vec3 _e1043 = hit_base;
        vec3 _e1046 = srgb_to_linear(clamp((_e1043 * light), vec3(0.0), vec3(1.0)));
        c_14 = _e1046;
        float _e1048 = hit_below;
        float shadow = smoothstep(3.0, 22.0, _e1048);
        vec3 _e1052 = c_14;
        vec3 _e1053 = c_14;
        c_14 = mix(_e1052, (_e1053 * 0.3), (((shadow * shadow) * (3.0 - (2.0 * shadow))) * 0.7));
        float _e1065 = hit_below;
        float pit = smoothstep(12.0, 75.0, _e1065);
        vec3 _e1069 = c_14;
        c_14 = mix(_e1069, vec3(0.012, 0.012, 0.014), (((pit * pit) * (3.0 - (2.0 * pit))) * 0.95));
        vec3 _e1083 = c_14;
        hit_c = _e1083;
        vec3 _e1084 = col_1;
        vec3 _e1085 = hit_c;
        col_1 = mix(_e1084, _e1085, _e7);
        float _e1087 = hit_t;
        scene_len_1 = _e1087;
    }
    float _e1089 = sh_w(SH_WF);
    int nwf = int(_e1089);
    if ((_e25 > 0)) {
        local_64 = (nwf > 0);
    } else {
        local_64 = false;
    }
    bool _e1098 = local_64;
    if (_e1098) {
        uint _e1100 = md_len();
        bool wt = (65u < _e1100);
        if (wt) {
            uint _e1110 = md_at(65u);
            local_65 = (_e1110 != 0u);
        } else {
            local_65 = false;
        }
        bool _e1114 = local_65;
        if (_e1114) {
            uint _e1116 = md_at(65u);
            tint = (vec3(float(((_e1116 >> 16u) & 255u)), float(((_e1116 >> 8u) & 255u)), float((_e1116 & 255u))) / vec3(255.0));
        }
        vec3 _e1134 = tint;
        vec3 _e1137 = srgb_to_linear((_e1134 * 0.62));
        bool loop_init_8 = true;
        while(true) {
            if (!loop_init_8) {
                int _e1505 = w_11;
                w_11 = (_e1505 + 1);
            }
            loop_init_8 = false;
            int _e1140 = w_11;
            if ((_e1140 < min(nwf, 6))) {
            } else {
                break;
            }
            {
                int _e1145 = w_11;
                uint b_17 = (68u + (uint(_e1145) * 4u));
                float _e1150 = sh_w(b_17);
                float _e1153 = sh_w((b_17 + 1u));
                float _e1156 = sh_w((b_17 + 2u));
                float ytop = (_e1156 - 0.12);
                float _e1161 = sh_w((b_17 + 3u));
                float s_9 = (_e2 - _e1161);
                if ((s_9 < 0.0)) {
                    continue;
                }
                float fall = min(((15.0 * s_9) * s_9), 160.0);
                float _e1170 = sh_rim(_e1150);
                float R0_ = (_e1170 - 0.8);
                float a2_ = max(dot(rd_3.xz, rd_3.xz), 1e-8);
                float bb = -(dot(rd_3.xz, C_2.xz));
                float cc2_ = (dot(C_2.xz, C_2.xz) - (R0_ * R0_));
                float disc = ((bb * bb) - (a2_ * cc2_));
                if ((disc <= 0.0)) {
                    continue;
                }
                side = 0;
                bool loop_init_9 = true;
                while(true) {
                    if (!loop_init_9) {
                        int _e1502 = side;
                        side = (_e1502 + 1);
                    }
                    loop_init_9 = false;
                    int _e1194 = side;
                    if ((_e1194 < 2)) {
                    } else {
                        break;
                    }
                    {
                        int _e1198 = side;
                        t_3 = ((-(bb) + (((_e1198 == 1) ? 1.0 : -1.0) * sqrt(disc))) / a2_);
                        float _e1209 = t_3;
                        if ((_e1209 <= 0.0)) {
                            continue;
                        }
                        it = 0;
                        bool loop_init_10 = true;
                        while(true) {
                            if (!loop_init_10) {
                                int _e1254 = it;
                                it = (_e1254 + 1);
                            }
                            loop_init_10 = false;
                            int _e1214 = it;
                            if ((_e1214 < 4)) {
                            } else {
                                break;
                            }
                            {
                                float _e1217 = t_3;
                                vec3 X = ((rd_3 * _e1217) - C_2);
                                float d_15 = max((ytop - X.y), 0.0);
                                float _e1227 = sh_rim(atan(X.z, X.x));
                                float rr_2 = (((_e1227 + 0.35) - (0.9 * sqrt(d_15))) - (0.04 * d_15));
                                float f_12 = (length(X.xz) - rr_2);
                                float dr_1 = dot(normalize(X.xz), rd_3.xz);
                                float _e1244 = t_3;
                                t_3 = (_e1244 - (f_12 / ((abs(dr_1) < 0.05) ? (sign(dr_1) * 0.05) : dr_1)));
                            }
                        }
                        float _e1257 = t_3;
                        if (!((_e1257 <= 0.0))) {
                            float _e1263 = t_3;
                            float _e1264 = scene_len_1;
                            local_66 = (_e1263 > (_e1264 + 0.2));
                        } else {
                            local_66 = true;
                        }
                        bool _e1269 = local_66;
                        if (_e1269) {
                            continue;
                        }
                        float _e1270 = t_3;
                        vec3 X_1 = ((rd_3 * _e1270) - C_2);
                        float a_18 = atan(X_1.z, X_1.x);
                        float da = abs(atan(sin((a_18 - _e1150)), cos((a_18 - _e1150))));
                        float d_16 = (ytop - X_1.y);
                        float _e1285 = sh_rim(_e1150);
                        float along_1 = ((a_18 - _e1150) * _e1285);
                        int _e1289 = w_11;
                        float _e1294 = fvnoise(vec2((d_16 * 0.08), (float(_e1289) * 3.0)));
                        int _e1304 = w_11;
                        float _e1312 = fvnoise(vec2(((d_16 * 0.5) - (_e2 * 3.0)), ((float(_e1304) * 7.0) + sign((a_18 - _e1150)))));
                        float edge_2 = (_e1153 * ((0.85 + (0.2 * _e1294)) + (0.25 * (_e1312 - 0.5))));
                        if (!((da > edge_2))) {
                            local_67 = (d_16 < -0.05);
                        } else {
                            local_67 = true;
                        }
                        bool _e1326 = local_67;
                        if (!(_e1326)) {
                            local_68 = (d_16 > fall);
                        } else {
                            local_68 = true;
                        }
                        bool _e1332 = local_68;
                        if (_e1332) {
                            continue;
                        }
                        float q_15 = ((4.0 * sqrt(max(d_16, 0.0))) - (_e2 * 5.5));
                        float _e1341 = t_3;
                        float pwf = (_e1341 * px_a_1);
                        float _e1348 = fvnoise(vec2((along_1 * 0.9), (q_15 * 0.35)));
                        float _e1356 = fvnoise(vec2(((along_1 * 2.6) + 7.0), (q_15 * 0.9)));
                        float _e1364 = fvnoise(vec2(((along_1 * 6.0) + 3.0), (q_15 * 2.2)));
                        float st3_ = (_e1364 * clamp((1.5 - (pwf * 3.0)), 0.0, 1.0));
                        float strand = (((0.5 * _e1348) + (0.32 * _e1356)) + (0.18 * (st3_ + (0.5 * (1.0 - clamp((1.5 - (pwf * 3.0)), 0.0, 1.0))))));
                        float body = smoothstep(0.28, 0.62, strand);
                        float foam = ((smoothstep(6.0, 40.0, d_16) * smoothstep(0.55, 0.8, strand)) + ((0.35 * smoothstep(0.7, 0.9, st3_)) * smoothstep(1.0, 8.0, d_16)));
                        float lip = (1.0 - smoothstep(0.0, 1.2, d_16));
                        float shade_1 = mix(0.75, 1.0, lip);
                        wc = (mix((_e1137 * shade_1), vec3(0.765, 0.792, 0.80999994), clamp(foam, 0.0, 1.0)) * ((amb * 1.4) + (sunc * 0.75)));
                        float deep = pow(smoothstep(4.0, 110.0, d_16), 0.7);
                        vec3 _e1436 = wc;
                        wc = mix(_e1436, vec3(0.03, 0.035, 0.04), ((deep * 0.85) * fade_e));
                        alpha = (mix(0.35, 0.85, body) * smoothstep(edge_2, (edge_2 * 0.6), da));
                        float _e1453 = alpha;
                        alpha = ((_e1453 * smoothstep(fall, ((fall - 6.0) - (4.0 * _e1348)), d_16)) * (1.0 - (0.5 * smoothstep(60.0, 140.0, d_16))));
                        vec3 _e1469 = col_1;
                        vec3 _e1470 = wc;
                        float _e1471 = alpha;
                        col_1 = mix(_e1469, _e1470, ((clamp(_e1471, 0.0, 1.0) * _e7) * fade_e));
                        float mist = ((smoothstep(30.0, 120.0, d_16) * 0.25) * (0.5 + _e1356));
                        vec3 _e1484 = col_1;
                        col_1 = mix(_e1484, (vec3(0.5, 0.52, 0.55) * (amb + (sunc * 0.3))), (((mist * _e7) * fade_e) * smoothstep((edge_2 * 1.3), (edge_2 * 0.5), da)));
                    }
                }
            }
        }
    }
    if ((_e2 > 0.8)) {
        local_69 = (_e2 < 10.0);
    } else {
        local_69 = false;
    }
    bool _e1515 = local_69;
    if (_e1515) {
        bool loop_init_11 = true;
        while(true) {
            if (!loop_init_11) {
                int _e1671 = i_14;
                i_14 = (_e1671 + 1);
            }
            loop_init_11 = false;
            int _e1518 = i_14;
            if ((_e1518 < SH_BIRDS)) {
            } else {
                break;
            }
            {
                int _e1521 = i_14;
                float _e1524 = mh(uint(_e1521), seed_20, 1968u);
                int _e1525 = i_14;
                float _e1528 = mh(uint(_e1525), seed_20, 1969u);
                int _e1529 = i_14;
                float _e1532 = mh(uint(_e1529), seed_20, 1970u);
                vec3 h_5 = vec3(_e1524, _e1528, _e1532);
                float t0_3 = ((1.0 + (1.6 * h_5.x)) + (0.6 * h_5.z));
                float s_10 = (_e2 - t0_3);
                if ((s_10 < 0.0)) {
                    continue;
                }
                float a_19 = (h_5.y * TAU);
                vec3 dir_2 = vec3(cos(a_19), 0.0, sin(a_19));
                vec3 start = ((C_2 + (dir_2 * (25.0 + (110.0 * h_5.z)))) + vec3(0.0, (4.0 + (6.0 * h_5.x)), 0.0));
                vec3 pos_1 = ((start + (dir_2 * (9.0 * s_10))) + vec3(0.0, (((6.0 * s_10) - ((0.25 * s_10) * s_10)) + (1.5 * sin(((s_10 * 2.0) + (h_5.x * 6.0))))), 0.0));
                float dist = length(pos_1);
                float _e1594 = scene_len_1;
                if ((dist > _e1594)) {
                    continue;
                }
                vec3 _e1596 = project_rel(pos_1);
                if ((_e1596.z < 0.0)) {
                    continue;
                }
                float span_1 = max((0.45 / (dist * px_a_1)), 1.2);
                vec4 _e1609 = _group_0_binding_4_fs.resolution;
                vec2 pxl = ((uv_4 - _e1596.xy) * _e1609.xy);
                float flap = sin(((_e2 * (13.0 + (4.0 * h_5.x))) + (h_5.z * 20.0)));
                float wx = (abs(pxl.x) / span_1);
                float yv = (((pxl.y / span_1) + ((0.35 + (0.35 * flap)) * (1.0 - wx))) - 0.2);
                float m_12 = (step(wx, 1.0) * clamp((1.0 - ((abs(yv) * 1.8) / max(0.25, (1.0 / span_1)))), 0.0, 1.0));
                vec3 _e1652 = col_1;
                col_1 = mix(_e1652, vec3(0.03, 0.03, 0.035), ((((m_12 * 0.9) * _e7) * (1.0 - smoothstep(7.0, 10.0, _e2))) * smoothstep(12.0, 30.0, dist)));
            }
        }
    }
    if ((_e2 > SH_GIVE)) {
        local_70 = (_e2 < SH_END);
    } else {
        local_70 = false;
    }
    bool _e1681 = local_70;
    if (_e1681) {
        float a2_1 = max(dot(rd_3.xz, rd_3.xz), 1e-8);
        float bb_1 = -(dot(rd_3.xz, C_2.xz));
        float cc2_1 = (dot(C_2.xz, C_2.xz) - (223.8 * 223.8));
        float disc_1 = ((bb_1 * bb_1) - (a2_1 * cc2_1));
        if ((disc_1 > 0.0)) {
            t0_1 = ((-(bb_1) - sqrt(disc_1)) / a2_1);
            t1_1 = ((-(bb_1) + sqrt(disc_1)) / a2_1);
            if ((abs(rd_3.y) > 1e-5)) {
                float ya = ((C_2.y + -70.0) / rd_3.y);
                float yb = ((C_2.y + 100.0) / rd_3.y);
                float _e1726 = t0_1;
                t0_1 = max(_e1726, min(ya, yb));
                float _e1729 = t1_1;
                t1_1 = min(_e1729, max(ya, yb));
            }
            float _e1732 = t0_1;
            t0_1 = max(_e1732, 0.0);
            float _e1735 = t1_1;
            float _e1736 = scene_len_1;
            t1_1 = min(_e1735, _e1736);
            float _e1738 = t1_1;
            float _e1739 = t0_1;
            if ((_e1738 > _e1739)) {
                float _e1742 = t1_1;
                float _e1743 = t0_1;
                float dt_2 = ((_e1742 - _e1743) / float(22));
                float _e1762 = ign((in_1.position.xy + vec2((fract((_e2 * 7.0)) * 61.0), 0.0)));
                bool loop_init_12 = true;
                while(true) {
                    if (!loop_init_12) {
                        int _e1818 = i_15;
                        i_15 = (_e1818 + 1);
                    }
                    loop_init_12 = false;
                    int _e1766 = i_15;
                    if ((_e1766 < 22)) {
                    } else {
                        break;
                    }
                    {
                        float _e1768 = t0_1;
                        int _e1769 = i_15;
                        float t_5 = (_e1768 + (dt_2 * (float(_e1769) + _e1762)));
                        vec3 p_26 = ((rd_3 * t_5) - C_2);
                        float _e1776 = sh_dust(p_26, _e2, SH_R);
                        if ((_e1776 <= 0.0)) {
                            continue;
                        }
                        float a_20 = (1.0 - exp(((-(_e1776) * dt_2) * 0.025)));
                        float up_1 = smoothstep(-40.0, 40.0, p_26.y);
                        vec3 dc = (mix(vec3(0.05, 0.043, 0.036), vec3(0.5, 0.44, 0.36), up_1) * ((amb * 1.3) + ((sunc * 0.55) * up_1)));
                        vec3 _e1806 = acc_2;
                        float _e1807 = tr;
                        acc_2 = (_e1806 + ((_e1807 * a_20) * dc));
                        float _e1811 = tr;
                        tr = (_e1811 * (1.0 - a_20));
                        float _e1815 = tr;
                        if ((_e1815 < 0.02)) {
                            break;
                        }
                    }
                }
                vec3 _e1821 = col_1;
                vec3 _e1822 = col_1;
                float _e1823 = tr;
                vec3 _e1825 = acc_2;
                col_1 = mix(_e1821, ((_e1822 * _e1823) + _e1825), _e7);
            }
        }
    }
    float murk = ((smoothstep(SH_C0_, 11.6, _e2) * (1.0 - smoothstep(20.0, SH_END, _e2))) * fade_e);
    vec3 _e1838 = col_1;
    col_1 = (_e1838 * (1.0 - ((0.12 * murk) * _e7)));
    vec3 _e1845 = col_1;
    vec3 _e1849 = linear_to_srgb(max(_e1845, vec3(0.0)));
    float _e1850 = capture();
    if ((_e1850 > 2.5)) {
        vec2 sp = floor(in_1.position.xy);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e1849.y * 0.5) + ((_e1849.x + _e1849.z) * 0.25));
        float ycc_co = (_e1849.x - _e1849.z);
        float ycc_cg = (_e1849.y - ((_e1849.x + _e1849.z) * 0.5));
        return vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0);
    }
    return vec4(_e1849, 1.0);
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    vec4 _e1 = sinkhole(in_);
    _fs2p_location0 = _e1;
    return;
}

