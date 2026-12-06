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
struct CvView {
    float t;
    vec3 rd;
    vec3 C;
    vec3 rel;
    float len;
    bool sky;
    float fade;
    float day;
    float veil;
};
struct CvsFight {
    float on;
    float dn;
    float up;
    float tb;
    float drive;
    float ph;
    float vd;
};
struct CvsTearAt {
    float e;
    float es;
    float pf;
    float z;
    vec2 q;
    float v;
};
struct CvsHit {
    float t;
    vec3 c;
    vec3 b;
    int part;
    int isl;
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
const float CV_OMEN = 0.0;
const float CV_BREAK = 5.0;
const float CV_RED0_ = 6.0;
const float CV_GOLD0_ = 7.5;
const float CV_CROUCH = 12.33;
const float CV_FIRE = 12.45;
const float CV_MEET = 13.0;
const float CV_DRAW = 23.0;
const float CV_HIT = 26.0;
const float CV_CLOSE = 31.0;
const float CV_END = 40.0;
const float CV_LEN = 60.0;
const float CV_FADE = 8.0;
const float CV_RING_V = 160.0;
const float CV_MEET_Y = 130.0;
const float CV_RIFT_Y = 260.0;
const float CV_RIFT_R = 80.0;
const float CV_BURST = 14.0;
const float CV_BEAM_R = 9.0;
const float CV_RED_STUB = 30.0;
const float CV_RED_LOW = 30.0;
const float CV_GOLD_STUB = 36.0;
const float CV_GOLD_LOW = 36.0;
const float CV_IMPACT_V = 240.0;
const float CV_V = 343.0;
const float CV_MAGIC = 7171.0;
const float CV_SNAP = 0.6;
const vec3 CVS_SKY_HI = vec3(0.16, 0.5, 1.15);
const vec3 CVS_SKY_LO = vec3(0.7, 0.92, 1.12);
const vec3 CVS_SUN = vec3(0.42, 0.82, 0.38);
const vec3 CVS_MINT = vec3(0.66, 0.97, 0.8);
const vec3 CVS_LEAF_MINT = vec3(0.5, 0.86, 0.62);
const vec3 CVS_LEAF_GOLD = vec3(1.0, 0.76, 0.22);
const vec3 CVS_BODY = vec3(1.0, 0.86, 0.6);
const vec3 CVS_DEEP = vec3(1.0, 0.8, 0.52);
const vec3 CVS_HOT = vec3(1.0, 0.98, 0.95);
const vec3 CVS_SHADE = vec3(0.42, 0.6, 1.0);
const vec3 CVS_GLOW = vec3(1.0, 0.84, 0.58);
const float CVS_WINDOW_EXPOSURE = 1.0;
const float CVS_SPILL = 1.0;
const float CVS_LAND_LIGHT = 0.75;
const float CVS_LIP = 10.0;
const uint CVS_TEX = 48u;
const int CVS_ISLANDS = 11;
const uint CVS_ISL = 64u;
const float CVS_RECOIL_V = 480.0;
const float CVS_HAIR = 68.0;
const float CVS_FA = 70.0;
const float CVS_FB = 49.0;
const float CVS_GIVE = 36.0;
const float CVS_SRC = 520.0;
const float CVS_DRIVE_K = 0.045;
const float CVS_FRONT_V = 700.0;
const float CVS_PULSE_V = 300.0;
const uint CVS_FALL_N = 8u;
const vec3 CVG_WHITE = vec3(1.0, 0.95, 0.86);
const vec3 CVG_CORE = vec3(1.0, 0.8, 0.5);
const vec3 CVG_FLAME = vec3(1.0, 0.38, 0.06);
const vec3 CVG_EMBER = vec3(1.0, 0.2, 0.03);
const vec3 CVG_BLOOD = vec3(0.5, 0.03, 0.015);
const vec3 CVG_ASH = vec3(0.3, 0.28, 0.27);
const vec3 CVG_GOLD = vec3(1.0, 0.88, 0.66);
const vec3 CVG_PEARL = vec3(0.97, 0.96, 0.93);
const vec3 CVG_SKYB = vec3(0.55, 0.72, 1.0);
const float CVG_CRATER_R = 84.0;
const vec3 CVG_SOOT = vec3(0.022, 0.013, 0.012);
const vec3 CVG_DEEP = vec3(0.32, 0.025, 0.008);
const vec3 CVG_ORANGE = vec3(1.05, 0.24, 0.03);
const vec3 CVG_MOLTEN = vec3(1.85, 0.6, 0.11);
const vec3 CVG_HOTCORE = vec3(2.6, 1.45, 0.55);
const float CVG_EJ_REACH = 80.0;
const float CVG_EJ_TAU = 0.8;
const float CVG_JET_REACH = 130.0;
const float CVG_JET_TAU = 0.9;
const float CVG_SPRAY_RB = 88.0;
const float CVG_COL_V = 150.0;
const float CVG_TONGUE = 20.0;
const float CVG_BLADE = 24.0;
const vec3 CVG_KGOLD = vec3(1.0, 0.9, 0.72);
const vec3 CVG_KFIRE = vec3(1.05, 0.19, 0.02);
const float CVG_SHEET_L = 250.0;
const int CVG_CRACKS = 7;
const uint CVG_CRACK_W = 16u;
const float CVG_CRACK_R = 50.0;
const float CVK_Y0_ = -8.0;
const float CVK_Y1_ = 44.0;
const float CVK_SLAB = 6.0;
const uint CVK_HW = 145u;
const int CVK_HN = 6;
const float CVK_HMAX = 34.0;
const vec3 CVK_F1_ = vec3(1.0, 0.2, 0.025);
const vec3 CVK_F0_ = vec3(0.32, 0.035, 0.012);
const vec3 CVK_F2_ = vec3(1.0, 0.5, 0.1);
const vec3 CVK_F3_ = vec3(1.0, 0.7, 0.3);
const float CVK_RUN0_ = 0.35;
const float CVK_RUN1_ = 4.2;
const int CVK_NS = 7;
const bool CVK_SNAP = false;
const float CVK_BR = 4.5;
const float CVK_HALF = 0.75;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

uniform sampler2D _group_0_binding_8_fs;
vec4 orbBlockLod(vec3 c, float lod) {
    int tile = clamp(int(c.z + 0.5), 0, 4095);
    vec2 inner = clamp(fract(c.xy), vec2(0.5 / 16.0), vec2(15.5 / 16.0));
    vec2 uv = (vec2(float(tile % 64), float(tile / 64)) + inner) / 64.0;
    return textureLod(_group_0_binding_8_fs, uv, 0.0);
}


CvsFight cvs_f = CvsFight(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

float cvs_vh = 0.0;

float cvs_upl = 0.0;

vec2 v_uv = vec2(0.0);

vec4 cv_tune = vec4(1.0);

float cvg_f_t = -1.0;

vec4 cvg_f_v = vec4(0.0);

float cvg_d_t = -1.0;

float cvg_d_v = 0.0;

vec4 cvg_back = vec4(0.0);

float cvg_punch = 0.0;

float cvg_col_t = 0.0;

vec4 cvg_spray_back = vec4(0.0);

float cv_tune_dusk = 1.0;

float cv_gveil = 1.0;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_27 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_27.x | (c_27.y << 8u)) | (c_27.z << 16u)) | (c_27.w << 24u));
}

uint md_len() {
    uvec2 d_8 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_8.x) - 1), (int(d_8.y) - 1)));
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
    float f_9 = _group_0_binding_4_fs.view_params.y;
    return ((n_5 * f_9) / ((depth_1 * (f_9 - n_5)) + n_5));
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
    vec3 lo_1 = (c_1 / vec3(12.92));
    vec3 hi_1 = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi_1, lo_1, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_2 = (c_2 * 12.92);
    vec3 hi_2 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_2, lo_2, lessThanEqual(c_2, vec3(0.0031308)));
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
    int i_54 = int((_e5 + 0.5));
    if ((i_54 <= 0)) {
        return c_3;
    }
    switch(i_54) {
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
    vec2 i_55 = floor(p_2);
    vec2 f_10 = fract(p_2);
    vec2 u_9 = ((f_10 * f_10) * (vec2(3.0) - (2.0 * f_10)));
    float _e10 = hash21_(i_55);
    float _e15 = hash21_((i_55 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_55 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_55 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e20, _e25, u_9.x), u_9.y);
}

float fbm(vec2 p_3) {
    vec2 o_2 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_2);
    vec2 q2_ = ((q1_ * 2.03) + o_2);
    vec2 q3_ = ((q2_ * 2.03) + o_2);
    vec2 q4_ = ((q3_ * 2.03) + o_2);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_56 = floor(p_4);
    vec3 f_11 = fract(p_4);
    vec3 u_10 = ((f_11 * f_11) * (vec3(3.0) - (2.0 * f_11)));
    float _e10 = hash31_(i_56);
    float _e16 = hash31_((i_56 + vec3(1.0, 0.0, 0.0)));
    float a_17 = mix(_e10, _e16, u_10.x);
    float _e24 = hash31_((i_56 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_56 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_10.x);
    float _e38 = hash31_((i_56 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_56 + vec3(1.0, 0.0, 1.0)));
    float c_28 = mix(_e38, _e44, u_10.x);
    float _e52 = hash31_((i_56 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_56 + vec3(1.0, 1.0, 1.0)));
    float d_9 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_17, b_7, u_10.y), mix(c_28, d_9, u_10.y), u_10.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_10 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_18 = ((q_10 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_10);
    float _e22 = vnoise3_(r_18);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_7 = ((x * 747796405u) + 2891336453u);
    uint w_9 = (((s_7 >> ((s_7 >> 28u) + 4u)) ^ s_7) * 277803737u);
    return ((w_9 >> 22u) ^ w_9);
}

float fh21_(vec2 p_6) {
    uvec2 q_11 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_11.y);
    uint _e8 = pcg((q_11.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_12 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_12.z);
    uint _e9 = pcg((q_12.y ^ _e7));
    uint _e11 = pcg((q_12.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_57 = floor(p_8);
    vec2 f_12 = fract(p_8);
    vec2 u_11 = ((f_12 * f_12) * (vec2(3.0) - (2.0 * f_12)));
    float _e10 = fh21_(i_57);
    float _e15 = fh21_((i_57 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_57 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_57 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_11.x), mix(_e22, _e27, u_11.x), u_11.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_58 = floor(p_10);
    vec3 f_13 = fract(p_10);
    vec3 u_12 = ((f_13 * f_13) * (vec3(3.0) - (2.0 * f_13)));
    float _e10 = fh31_(i_58);
    float _e16 = fh31_((i_58 + vec3(1.0, 0.0, 0.0)));
    float a_18 = mix(_e10, _e16, u_12.x);
    float _e24 = fh31_((i_58 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_58 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_12.x);
    float _e38 = fh31_((i_58 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_58 + vec3(1.0, 0.0, 1.0)));
    float c_29 = mix(_e38, _e44, u_12.x);
    float _e52 = fh31_((i_58 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_58 + vec3(1.0, 1.0, 1.0)));
    float d_10 = mix(_e52, _e58, u_12.x);
    return mix(mix(a_18, b_8, u_12.y), mix(c_29, d_10, u_12.y), u_12.z);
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
    float c_30 = cos(_e0);
    float s_8 = sin(_e0);
    return vec4(c_30, s_8, -(s_8), c_30);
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
    float u_13 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_13, seed_1, tq_1);
    float off_2 = (dot(ap, nrm) - _e23);
    float along_2 = (dot(ap, dir_1) - (u_13 * len_1));
    float d_11 = length(vec2(off_2, along_2));
    float w_10 = (wid * (1.0 - (0.75 * u_13)));
    float core = exp(-(pow((d_11 / w_10), 2.0)));
    float g_3 = (1.0 / (1.0 + pow((d_11 / (w_10 * 3.0)), 2.0)));
    return vec3(core, (g_3 * g_3), u_13);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_14 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_12 = length((p_14 - (a_2 + (ab_1 * u_14))));
    float ww = (w * (1.0 - (0.65 * u_14)));
    return vec2(exp(-(pow((d_12 / ww), 2.0))), (1.0 / (1.0 + pow((d_12 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_19 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_13 = ((r * cos(a_19)) - (R * 0.5));
    return (exp(-(pow((d_13 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 q_13 = (d_2 * 140.0);
    vec3 f_14 = (fract(q_13) - vec3(0.5));
    float _e11 = fh31_((floor(q_13) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_14, f_14)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint_2 = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint_2 * star) + haze);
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
    vec3 c_31 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_31, _e14, (sky_env * 0.94));
    }
    return c_31;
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
    float c_32 = cos(ang_1);
    float s_9 = sin(ang_1);
    return (((v_3 * c_32) + (cross(a_3, v_3) * s_9)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_32)));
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
    float tn_1 = max(max(tlo.x, tlo.y), tlo.z);
    float tf_1 = min(min(thi.x, thi.y), thi.z);
    if (!((tf_1 < tn_1))) {
        local_2 = (tn_1 < 0.0);
    } else {
        local_2 = true;
    }
    bool _e74 = local_2;
    if (!(_e74)) {
        local_3 = (length(((rd * tn_1) - H)) < rs_1);
    } else {
        local_3 = true;
    }
    bool _e83 = local_3;
    if (_e83) {
        return vec4(-1.0);
    }
    return vec4(tn_1, (ro_l + (rd_l * tn_1)));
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
    float s_10 = (min(ft, BH_END) - _e24);
    if ((s_10 <= 0.0)) {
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
    float ub = (s_10 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_15 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_15);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_15) * u_15));
    float lift_1 = smoothstep(0.0, 0.45, u_15);
    vec2 src_1 = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src_1.x, gy, src_1.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_15));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift_1) + vec3(0.0, (sin((lift_1 * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_10);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_15, lag_2);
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
    pc.tide = vec4(_e32, l0_2, u_15, lag_2);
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
    float tc_3 = dot(H_2, rd_1);
    float b_9 = length((H_2 - (rd_1 * tc_3)));
    float t0_4 = max((tc_3 - infl), 0.0);
    if ((b_9 < infl)) {
        local_9 = ((tc_3 + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_4);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_4) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_4;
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
                float r_19 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_19);
                if ((r_19 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_19 > 12.5)) {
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
                float dt_1 = clamp(((r_19 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_19 * r_19);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_19))) * dt_1)));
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
                        vec2 q_14 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_14 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens_1 = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_8));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_4 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_4) * 0.95) * hot);
                        float a_d = (clamp(((dens_1 * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_4 * g_4) * g_4), 4.0)) * 1.6));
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
        float w_11 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_11));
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
            vec2 uvb = mix(uv2_, _e311.xy, w_11);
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
                local_17 = (w_11 < 0.01);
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
        L.w = w_11;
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
    vec3 i_59 = floor(p_15);
    vec3 f_15 = (p_15 - i_59);
    vec3 u_16 = (((f_15 * f_15) * f_15) * ((f_15 * ((f_15 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_59);
    float n000_ = dot(_e15, f_15);
    vec3 _e22 = grad3_((i_59 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_15 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_59 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_15 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_59 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_15 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_59 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_15 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_59 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_15 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_59 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_15 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_59 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_15 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_16.x), mix(n010_, n110_, u_16.x), u_16.y);
    float x1_ = mix(mix(n001_, n101_, u_16.x), mix(n011_, n111_, u_16.x), u_16.y);
    return ((mix(x0_, x1_, u_16.z) * 0.75) + 0.5);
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
    vec2 i_60 = floor(p_17);
    vec2 f_16 = (p_17 - i_60);
    vec2 u_17 = (((f_16 * f_16) * f_16) * ((f_16 * ((f_16 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_60);
    float a_20 = dot(_e15, f_16);
    vec2 _e21 = grad2_((i_60 + vec2(1.0, 0.0)));
    float b_10 = dot(_e21, (f_16 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_60 + vec2(0.0, 1.0)));
    float c_33 = dot(_e31, (f_16 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_60 + vec2(1.0, 1.0)));
    float d_14 = dot(_e41, (f_16 - vec2(1.0, 1.0)));
    return ((mix(mix(a_20, b_10, u_17.x), mix(c_33, d_14, u_17.x), u_17.y) * 0.9) + 0.5);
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
    uint i_61 = uint(fi_4);
    uint s_11 = uint(seed_11);
    float _e5 = mh(i_61, s_11, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_61, s_11, 6u);
        uint c_34 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_34, s_11, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_34, s_11, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_61, s_11, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_61, s_11, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_34, s_11, 3u);
        float _e54 = mh(i_61, s_11, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_61, s_11, 1u);
    float a_21 = (_e60 * TAU);
    float _e65 = mh(i_61, s_11, 2u);
    float r_20 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_61, s_11, 3u);
    return vec3((cos(a_21) * r_20), (sin(a_21) * r_20), (2.5 + (9.5 * _e75)));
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
    float t_72 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_72) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_72) - (a_5 + (ab_2 * _e37)))), t_72, _e42);
}

float cv_surge(int i_8) {
    float s_2[6] = float[6](14.4, 16.2, 17.6, 19.4, 20.9, 22.2);
    float _e13 = s_2[min(max(i_8, 0), 5)];
    return _e13;
}

float cv_surge_sign(int i_9) {
    return (((i_9 & 1) == 0) ? 1.0 : -1.0);
}

float cv_surge_amp(int i_10) {
    float a_6[6] = float[6](22.0, 34.0, 18.0, 40.0, 28.0, 26.0);
    float _e13 = a_6[min(max(i_10, 0), 5)];
    return _e13;
}

float cv_surge_atk(int i_11) {
    float a_7[6] = float[6](0.16, 0.12, 0.28, 0.11, 0.22, 0.14);
    float _e13 = a_7[min(max(i_11, 0), 5)];
    return _e13;
}

float cv_shove(float u_6, float atk) {
    if ((u_6 <= 0.0)) {
        return 0.0;
    }
    float x_9 = (u_6 / atk);
    return (1.0 - ((1.0 + x_9) * exp(-(x_9))));
}

float cv_push(float u_7, float atk_1) {
    if ((u_7 <= 0.0)) {
        return 0.0;
    }
    float x_10 = (u_7 / atk_1);
    return ((2.7182817 * x_10) * exp(-(x_10)));
}

float cv_kick(float t_1) {
    float f = 0.0;
    int i_12 = 0;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e24 = i_12;
            i_12 = (_e24 + 1);
        }
        loop_init_2 = false;
        int _e5 = i_12;
        if ((_e5 < 6)) {
        } else {
            break;
        }
        {
            float _e8 = f;
            int _e9 = i_12;
            float _e10 = cv_surge_sign(_e9);
            int _e11 = i_12;
            float _e12 = cv_surge_amp(_e11);
            int _e16 = i_12;
            float _e17 = cv_surge(_e16);
            int _e19 = i_12;
            float _e20 = cv_surge_atk(_e19);
            float _e21 = cv_push((t_1 - _e17), _e20);
            f = (_e8 + (((_e10 * _e12) / 40.0) * _e21));
        }
    }
    float _e27 = f;
    return (_e27 * step(CV_MEET, t_1));
}

float cv_wander(float t_2) {
    float e_2 = smoothstep(13.2, 14.6, t_2);
    return (e_2 * (((2.0 * sin(((0.9 * t_2) + 1.3))) + (1.2 * sin(((2.3 * t_2) + 4.1)))) + (0.6 * sin(((5.1 * t_2) + 0.7)))));
}

float cv_recoil(float t_3) {
    float u_18 = (t_3 - CV_MEET);
    if ((u_18 <= 0.0)) {
        return 0.0;
    }
    float x_11 = (u_18 / 0.09);
    return ((-9.0 * (1.0 - ((1.0 + x_11) * exp(-(x_11))))) * exp((-(u_18) / 0.9)));
}

float cv_w(uint i_13) {
    uint _e1 = md_len();
    if ((i_13 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_13);
    return uintBitsToFloat(_e4);
}

bool cv_ready() {
    float _e1 = cv_w(0u);
    return (abs((_e1 - CV_MAGIC)) < 0.5);
}

float cv_seam() {
    float _e1 = cv_w(1u);
    return _e1;
}

float cv_clock() {
    float _e0 = now();
    return _e0;
}

float cv_beat(float t_4, float t0_, float t1_) {
    return smoothstep(t0_, t1_, t_4);
}

vec3 cv_ground() {
    vec2 _e0 = anchor_xz();
    float _e2 = block_y();
    vec4 _e9 = _group_0_binding_4_fs.camera_position;
    return (vec3(_e0.x, (_e2 + 1.0), _e0.y) - _e9.xyz);
}

vec3 cv_me() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].x;
    float _e9 = _group_0_binding_4_fs.mod_params[3].y;
    float _e14 = _group_0_binding_4_fs.mod_params[3].z;
    vec4 _e18 = _group_0_binding_4_fs.camera_position;
    return (vec3(_e4, _e9, _e14) - _e18.xyz);
}

float cv_clash_y(float t_5) {
    float y = 0.0;
    int i_14 = 0;
    float _e2 = cv_wander(t_5);
    float _e4 = cv_recoil(t_5);
    y = ((CV_MEET_Y + _e2) + _e4);
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e27 = i_14;
            i_14 = (_e27 + 2);
        }
        loop_init_3 = false;
        int _e9 = i_14;
        if ((_e9 < 6)) {
        } else {
            break;
        }
        {
            float _e12 = y;
            int _e13 = i_14;
            float _e14 = cv_surge_amp(_e13);
            int _e17 = i_14;
            float _e18 = cv_surge(_e17);
            int _e20 = i_14;
            float _e21 = cv_surge_atk(_e20);
            float _e24 = cv_shove((t_5 - _e18), (2.5 * _e21));
            y = (_e12 + ((0.75 * _e14) * _e24));
        }
    }
    float _e30 = y;
    return _e30;
}

float cv_meet_y(float t_6) {
    if ((t_6 < CV_DRAW)) {
        float _e3 = cv_clash_y(t_6);
        return _e3;
    }
    if ((t_6 < CV_HIT)) {
        float u_19 = ((t_6 - CV_DRAW) / 3.0);
        float _e11 = cv_clash_y(CV_DRAW);
        return (_e11 + ((((CV_BURST - _e11) * u_19) * u_19) * u_19));
    }
    return CV_BURST;
}

float cv_snap(float u_8) {
    return ((CV_SNAP * u_8) + (0.39999998 * pow(u_8, 2.4)));
}

float cv_reach(float t_7, float t0_1, float stub, float low, float full) {
    if ((t_7 >= CV_FIRE)) {
        float u_20 = clamp(((t_7 - CV_FIRE) / 0.5500002), 0.0, 1.0);
        float _e15 = cv_snap(u_20);
        return (low + ((full - low) * _e15));
    }
    if ((t_7 >= CV_CROUCH)) {
        float u_21 = ((t_7 - CV_CROUCH) / 0.119999886);
        return (stub + ((((low - stub) * u_21) * u_21) * (3.0 - (2.0 * u_21))));
    }
    float u_22 = clamp(((t_7 - t0_1) / (CV_CROUCH - t0_1)), 0.0, 1.0);
    return (stub * (1.0 - pow((1.0 - u_22), 3.0)));
}

float cv_launch(float t_8) {
    float _e8 = cv_snap(clamp(((t_8 - CV_FIRE) / 0.5500002), 0.0, 1.0));
    return _e8;
}

float cv_since_meet(float t_9) {
    return (t_9 - CV_MEET);
}

float cv_red_top(float t_10) {
    if ((t_10 >= CV_MEET)) {
        float _e3 = cv_meet_y(t_10);
        return _e3;
    }
    float _e8 = cv_reach(t_10, CV_RED0_, CV_RED_STUB, CV_RED_LOW, CV_MEET_Y);
    return _e8;
}

float cv_gold_foot(float t_11) {
    if ((t_11 >= CV_MEET)) {
        float _e3 = cv_meet_y(t_11);
        return _e3;
    }
    float _e9 = cv_reach(t_11, CV_GOLD0_, CV_GOLD_STUB, CV_GOLD_LOW, 130.0);
    return (CV_RIFT_Y - _e9);
}

vec2 cv_rift_size(float t_12) {
    float _e3 = cv_beat(t_12, CV_BREAK, CV_MEET);
    float _e6 = cv_beat(t_12, CV_CLOSE, CV_END);
    float close = (1.0 - _e6);
    float _e12 = cv_beat(t_12, 0.3, CV_BREAK);
    float len_2 = ((CV_RIFT_R * ((0.85 * _e12) + (0.15 * _e3))) * close);
    float _e22 = cv_beat(t_12, 0.3, CV_BREAK);
    float wid_1 = (((0.6 + (1.4 * _e22)) + ((58.0 * _e3) * _e3)) * close);
    return vec2(len_2, wid_1);
}

float cv_flare(float t_13) {
    float f_1 = 0.0;
    int i_15 = 0;
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e21 = i_15;
            i_15 = (_e21 + 1);
        }
        loop_init_4 = false;
        int _e5 = i_15;
        if ((_e5 < 6)) {
        } else {
            break;
        }
        {
            float _e8 = f_1;
            int _e9 = i_15;
            float _e10 = cv_surge_amp(_e9);
            int _e13 = i_15;
            float _e14 = cv_surge(_e13);
            int _e16 = i_15;
            float _e17 = cv_surge_atk(_e16);
            float _e18 = cv_push((t_13 - _e14), _e17);
            f_1 = (_e8 + ((_e10 / 28.0) * _e18));
        }
    }
    float _e24 = f_1;
    return (_e24 * step(CV_MEET, t_13));
}

float cv_since_hit(float t_14) {
    return (t_14 - CV_HIT);
}

vec2 cv_pt(vec3 rd_3, vec3 P) {
    float t_73 = max(dot(P, rd_3), 0.0);
    return vec2(length((P - (rd_3 * t_73))), t_73);
}

vec2 cv_vseg(vec3 rd_4, vec3 C, float ya, float yb) {
    vec2 h_7 = rd_4.xz;
    float hh = max(dot(h_7, h_7), 1e-6);
    float th_1 = max((dot(C.xz, h_7) / hh), 0.0);
    float y_10 = clamp((rd_4.y * th_1), min(ya, yb), max(ya, yb));
    vec2 _e21 = cv_pt(rd_4, vec3(C.x, y_10, C.z));
    return _e21;
}

float cv_vis(CvView v_6, float t_15) {
    return (v_6.sky ? 1.0 : (1.0 - smoothstep((v_6.len - 4.0), (v_6.len + 4.0), t_15)));
}

vec2 cvs_axis() {
    float _e0 = cv_seam();
    return vec2(cos(_e0), sin(_e0));
}

float cvs_pxa() {
    float _e4 = _group_0_binding_4_fs.projection[1][1];
    float _e8 = _group_0_binding_4_fs.resolution.y;
    return (2.0 / (_e4 * _e8));
}

vec3 cvs_rift_q_at(CvView v_7, float dy) {
    float h_8 = ((v_7.C.y + CV_RIFT_Y) + dy);
    float tr_2 = (h_8 / ((abs(v_7.rd.y) < 1e-6) ? 1e-6 : v_7.rd.y));
    if ((tr_2 <= 0.0)) {
        return vec3(1000000000.0, 1000000000.0, 1000000000.0);
    }
    vec3 p_24 = ((v_7.rd * tr_2) - v_7.C);
    vec2 _e27 = cvs_axis();
    return vec3(dot(p_24.xz, _e27), dot(p_24.xz, vec2(-(_e27.y), _e27.x)), tr_2);
}

vec3 cvs_rift_q(CvView v_8) {
    vec3 _e2 = cvs_rift_q_at(v_8, 0.0);
    return _e2;
}

float cvs_gather(float t_16) {
    return (smoothstep(CV_CROUCH, CV_FIRE, t_16) * (1.0 - smoothstep(CV_FIRE, 12.5, t_16)));
}

float cvs_kick(float t_17) {
    float u_23 = (t_17 - CV_FIRE);
    return ((u_23 > 0.0) ? (exp((-(u_23) / 0.3)) * smoothstep(0.0, 0.03, u_23)) : 0.0);
}

float cvs_recoil(float t_18) {
    float u_24 = ((t_18 - CV_MEET) - 0.27083334);
    return ((u_24 > 0.0) ? (exp((-(u_24) / 0.35)) * smoothstep(0.0, 0.04, u_24)) : 0.0);
}

float cvs_ease(float t_19, float e0_, float e1_1) {
    float x_12 = clamp(((t_19 - e0_) / (e1_1 - e0_)), 0.0, 1.0);
    return (((x_12 * x_12) * x_12) * ((x_12 * ((6.0 * x_12) - 15.0)) + 10.0));
}

float cvs_hair_len(float t_20) {
    float _e4 = cvs_ease(t_20, 0.3, 4.0);
    return (CVS_HAIR * _e4);
}

vec2 cvs_o() {
    float _e0 = seed_v();
    return vec2((fract((_e0 * 0.0731)) * 211.0), 5.1);
}

vec2 cvs_resist(vec2 q_3) {
    float wl = 0.0;
    int i_16 = 0;
    vec2 _e1 = cvs_o();
    float _e8 = fvnoise((((q_3 * 0.05) + _e1) + vec2(7.7)));
    float _e15 = fvnoise((((q_3 * 0.05) + _e1) + vec2(1.3)));
    vec2 wp = (vec2(_e8, _e15) - vec2(0.5));
    vec2 qw = (q_3 + (12.0 * wp));
    float _e27 = fvnoise(((q_3 / vec2(30.0)) + _e1));
    float big_1 = (14.0 * (_e27 - 0.5));
    float _e42 = fvnoise((((qw * vec2(0.11111111, 0.05882353)) + (_e1 * 1.7)) + vec2(3.3)));
    float r_21 = (1.0 - abs(((2.0 * _e42) - 1.0)));
    float r2_1 = (r_21 * r_21);
    float r4_ = (r2_1 * r2_1);
    float _e62 = fvnoise((((q_3 / vec2(26.0)) + _e1) + vec2(9.1)));
    float shred = (((16.0 * r4_) * r4_) * smoothstep(0.4, 0.7, _e62));
    float _e73 = fvnoise(((qw / vec2(11.0)) + (_e1 * 1.3)));
    float mid = (8.0 * (_e73 - 0.5));
    float _e83 = fvnoise(((q_3 * 0.25) + (_e1 * 2.3)));
    float fine = (4.0 * (_e83 - 0.5));
    float _e95 = fvnoise((vec2((q_3.x / 11.0), 0.5) + _e1.yx));
    float hair = ((-((8.0 + (6.0 * _e95))) * exp((-((q_3.y / 3.0)) * (q_3.y / 3.0)))) * smoothstep(72.0, 60.0, abs(q_3.x)));
    float cen = (-4.0 * exp((-(dot(q_3, q_3)) / 784.0)));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e163 = i_16;
            i_16 = (_e163 + 1);
        }
        loop_init_5 = false;
        int _e128 = i_16;
        if ((_e128 < 3)) {
        } else {
            break;
        }
        {
            int _e131 = i_16;
            int _e137 = i_16;
            float px_3 = ((_e137 == 0) ? -12.0 : ((_e131 == 1) ? 31.0 : -47.0));
            float ux = ((q_3.x - px_3) / 14.0);
            float uy = (q_3.y / 5.0);
            float _e149 = wl;
            int _e151 = i_16;
            wl = (_e149 + ((34.5 - (1.5 * float(_e151))) * exp(((-(ux) * ux) - (uy * uy)))));
        }
    }
    float _e166 = wl;
    float m_4 = clamp((_e166 / 30.0), 0.0, 1.0);
    float _e179 = wl;
    float sm = (((((((big_1 + shred) - 1.0) + hair) + cen) * (1.0 - m_4)) + mid) - _e179);
    return vec2((sm + (fine * (1.0 - (0.7 * m_4)))), sm);
}

vec3 cvs_tear(float t_21) {
    if ((t_21 >= CV_MEET)) {
        vec2 _e3 = cv_rift_size(t_21);
        float _e7 = cv_beat(t_21, 32.0, CV_END);
        float shut = (46.8 * _e7);
        return vec3(max(((_e3.x * CVS_FA) / CV_RIFT_R), 0.3), max(((_e3.y * CVS_FB) / 60.0), 0.3), shut);
    }
    float _e28 = cvs_ease(t_21, 5.5, CV_CROUCH);
    float L_4 = (CVS_HAIR + (2.0 * _e28));
    float _e34 = cvs_ease(t_21, CV_BREAK, 7.0);
    float _e39 = cvs_ease(t_21, 5.8, CV_CROUCH);
    float W_1 = (0.3 + (48.7 * ((0.12 * _e34) + (0.88 * _e39))));
    float x_13 = clamp(((t_21 - CV_BREAK) / 2.2), 0.0, 1.0);
    return vec3(L_4, W_1, ((CVS_GIVE * (1.0 - x_13)) * (1.0 - x_13)));
}

float cvs_dbase(vec2 q_4, float L_1, float W) {
    float dv = 0.0;
    float x_14 = abs(q_4.x);
    float y_11 = abs(q_4.y);
    dv = length(vec2(max((x_14 - L_1), 0.0), y_11));
    if ((x_14 < L_1)) {
        dv = (y_11 - (W * sqrt(max((1.0 - ((x_14 / L_1) * (x_14 / L_1))), 0.0))));
    }
    float g_5 = length(vec2((x_14 / L_1), (y_11 / W)));
    float gr = (length(vec2((x_14 / (L_1 * L_1)), (y_11 / (W * W)))) / max(g_5, 0.0001));
    float dg = ((g_5 - 1.0) / max(gr, 1e-6));
    float _e42 = dv;
    float _e44 = dv;
    float _e46 = dv;
    return ((_e46 < 0.0) ? max(_e44, dg) : min(_e42, dg));
}

vec2 cvs_e(vec2 q_5, vec3 T) {
    float _e4 = cvs_dbase(q_5, T.x, T.y);
    float d_15 = (_e4 + T.z);
    float w_12 = (1.0 - smoothstep(25.0, 40.0, (d_15 - T.z)));
    if ((w_12 <= 0.0)) {
        return vec2((d_15 + 6.0), (d_15 + 6.0));
    }
    vec2 _e21 = cvs_resist(q_5);
    return vec2(((d_15 + (_e21.x * w_12)) + (6.0 * (1.0 - w_12))), ((d_15 + (_e21.y * w_12)) + (6.0 * (1.0 - w_12))));
}

float cvs_part(float t_22) {
    if ((t_22 < CV_BREAK)) {
        return 0.0;
    }
    if ((t_22 >= CV_MEET)) {
        return 1.0;
    }
    vec3 _e7 = cvs_tear(t_22);
    return ((0.35 * (1.0 - (_e7.z / CVS_GIVE))) + ((0.65 * (_e7.y - 0.3)) / 48.7));
}

float cvs_strain(float t_23) {
    float _e3 = cvs_ease(t_23, 3.2, CV_BREAK);
    float _e6 = cvs_ease(t_23, 5.5, 9.0);
    return (_e3 * (1.0 - (0.7 * _e6)));
}

vec2 cvs_size(float t_24) {
    if ((t_24 < CV_BREAK)) {
        float _e3 = cvs_hair_len(t_24);
        return vec2(_e3, 0.3);
    }
    vec3 _e6 = cvs_tear(t_24);
    return _e6.xy;
}

vec3 cvs_shoulder(vec3 c_11) {
    vec3 k_35 = max((c_11 - vec3(0.6)), vec3(0.0));
    return (min(c_11, vec3(0.6)) + (0.4 * (vec3(1.0) - exp((-(k_35) / vec3(0.4))))));
}

float cvs_head_v(float t_25) {
    float u_25 = clamp(((t_25 - CV_FIRE) / 0.5500002), 0.0, 1.0);
    return ((94.0 * (CV_SNAP + (0.96 * pow(u_25, 1.4)))) / 0.5500002);
}

float cvs_foot(float t_26) {
    float alive_1 = (1.0 - smoothstep(CV_CROUCH, CV_FIRE, t_26));
    float _e6 = cv_gold_foot(t_26);
    float _e11 = fvnoise(vec2((t_26 * 1.7), 5.3));
    float _e19 = cv_beat(t_26, CV_GOLD0_, 9.0);
    return (_e6 - (((3.0 * (_e11 - 0.5)) * alive_1) * _e19));
}

float cvs_colfoot(float t_27) {
    if ((t_27 < CV_GOLD0_)) {
        float _e7 = cvs_ease(t_27, 5.8, CV_GOLD0_);
        return (CV_RIFT_Y + (CVS_SRC * (1.0 - _e7)));
    }
    float _e12 = cvs_foot(t_27);
    float _e16 = cvs_ease(t_27, 26.1, 28.4);
    return mix(_e12, 780.0, _e16);
}

float cvs_speed(float t_28) {
    if ((t_28 < CV_GOLD0_)) {
        float _e5 = cvs_colfoot((t_28 - 0.02));
        float _e8 = cvs_colfoot((t_28 + 0.02));
        return max(((_e5 - _e8) / 0.04), 0.0);
    }
    if ((t_28 < CV_MEET)) {
        float _e16 = cvs_head_v(t_28);
        return _e16;
    }
    float _e18 = cvs_head_v(CV_MEET);
    float _e28 = cvs_f.vd;
    return max((_e18 * exp((-((t_28 - CV_MEET)) / 0.12))), _e28);
}

float cvs_charge(float t_29) {
    if ((t_29 < CV_FIRE)) {
        return smoothstep(CV_CROUCH, CV_FIRE, t_29);
    }
    return exp((-((t_29 - CV_FIRE)) / 0.35));
}

float cvs_ramp_int(float t_30, float a_8, float b_4) {
    if ((t_30 <= a_8)) {
        return 0.0;
    }
    if ((t_30 >= b_4)) {
        return ((t_30 - b_4) + (0.5 * (b_4 - a_8)));
    }
    float x_15 = ((t_30 - a_8) / (b_4 - a_8));
    return ((b_4 - a_8) * (((x_15 * x_15) * x_15) - ((((0.5 * x_15) * x_15) * x_15) * x_15)));
}

float cvs_stream(float t_31, float drive) {
    float _e6 = cv_gold_foot(clamp(t_31, CV_FIRE, CV_MEET));
    float race = (224.0 - _e6);
    float _e12 = cvs_ramp_int(t_31, 12.349999, 12.849999);
    float _e23 = fvnoise(vec2((t_31 * 0.8), 8.1));
    return (((((0.8 * t_31) + (3.2 * _e12)) + (0.016 * race)) + (1.5 * _e23)) + drive);
}

CvsFight cvs_fight(float t_32) {
    CvsFight f_2 = CvsFight(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    if ((t_32 >= CV_MEET)) {
        float _e18 = cv_beat(t_32, 25.7, CV_HIT);
        f_2.on = (smoothstep(CV_MEET, 13.6, t_32) * (1.0 - _e18));
        float _e22 = cv_kick(t_32);
        float dn_2 = max(-(_e22), 0.0);
        float up_3 = max(_e22, 0.0);
        float _e28 = cv_flare(t_32);
        float _e37 = f_2.on;
        f_2.dn = ((((1.3 * dn_2) * dn_2) / (dn_2 + 0.3)) * _e37);
        float _e47 = f_2.on;
        f_2.up = ((((1.3 * up_3) * up_3) / (up_3 + 0.3)) * _e47);
        float _e51 = f_2.on;
        float _e61 = f_2.on;
        f_2.tb = clamp(((0.35 * _e51) + ((((0.6 * _e28) * _e28) / (_e28 + 0.3)) * _e61)), 0.0, 1.0);
        float _e65 = cv_meet_y(t_32);
        f_2.drive = (CVS_DRIVE_K * (CV_MEET_Y - _e65));
        if ((t_32 > CV_DRAW)) {
            float _e76 = cv_meet_y((t_32 + 0.04));
            f_2.vd = max(((_e65 - _e76) / 0.04), 0.0);
            float _e83 = f_2.vd;
            float _e89 = cv_beat(t_32, 25.7, CV_HIT);
            float w_13 = (clamp((_e83 / 90.0), 0.0, 1.0) * (1.0 - _e89));
            float _e95 = f_2.dn;
            f_2.dn = max(_e95, (1.15 * w_13));
            float _e101 = f_2.tb;
            f_2.tb = max(_e101, (0.5 + (0.5 * w_13)));
        }
    }
    float _e109 = f_2.drive;
    float _e110 = cvs_stream(t_32, _e109);
    f_2.ph = _e110;
    CvsFight _e111 = f_2;
    return _e111;
}

float cvs_front(float t_33, float y_1, float foot) {
    float l_1 = 0.0;
    bool local_18 = false;
    int j = 0;
    bool local_19 = false;
    float ui = (t_33 - CV_MEET);
    if ((ui > 0.0)) {
        local_18 = (ui < 1.0);
    } else {
        local_18 = false;
    }
    bool _e14 = local_18;
    if (_e14) {
        float yr = (CV_MEET_Y + (CVS_RECOIL_V * ui));
        float _e19 = l_1;
        l_1 = (_e19 + (((1.1 * exp(-(pow(((y_1 - yr) / 12.0), 2.0)))) * exp((-(ui) / 0.8))) * smoothstep(350.0, 280.0, yr)));
    }
    float _e42 = _group_0_binding_4_fs.resolution.x;
    int n_6 = (3 + int((_e42 < 0.0)));
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e108 = j;
            j = (_e108 + 1);
        }
        loop_init_6 = false;
        int _e50 = j;
        if ((_e50 < n_6)) {
        } else {
            break;
        }
        {
            int _e52 = j;
            int i_62 = ((2 * _e52) + 1);
            float _e57 = cv_surge(i_62);
            float u_26 = (t_33 - _e57);
            if (!((u_26 < 0.0))) {
                local_19 = (u_26 > 1.0);
            } else {
                local_19 = true;
            }
            bool _e67 = local_19;
            if (_e67) {
                continue;
            }
            float _e68 = cv_surge_amp(i_62);
            float a_22 = (_e68 / 40.0);
            float ys = (380.0 - (CVS_FRONT_V * u_26));
            float dy_2 = (y_1 - ys);
            float shape = ((dy_2 < 0.0) ? exp((-((dy_2 / 9.0)) * (dy_2 / 9.0))) : exp((-(dy_2) / (30.0 + (60.0 * u_26)))));
            float _e93 = l_1;
            l_1 = (_e93 + ((((1.2 * a_22) * shape) * smoothstep(0.0, 0.07, u_26)) * smoothstep((foot - 8.0), (foot + 25.0), ys)));
        }
    }
    float _e111 = l_1;
    return _e111;
}

float cvs_beam_r_at(float t_34, float s_3, vec2 sz, float y_2) {
    float _e6 = cvs_f.on;
    float _e19 = fvnoise(vec2(((s_3 * 0.015) - (t_34 * 0.3)), ((t_34 * 0.2) + 4.0)));
    float drift = (1.0 + ((0.05 * _e6) * (_e19 - 0.5)));
    float h_9 = max((y_2 - CV_RIFT_Y), 0.0);
    float lim_2 = (((0.55 * sz.y) + 0.3) + (40.0 * smoothstep(0.0, 60.0, h_9)));
    return min(((CV_BEAM_R * drift) * (1.0 - (0.6 * smoothstep(0.0, CVS_SRC, h_9)))), lim_2);
}

vec2 cvs_fight_at(float t_35, float s_4) {
    CvsFight F = cvs_f;
    if ((F.on <= 0.0)) {
        return vec2(F.dn, F.up);
    }
    float d_16 = (max(s_4, 0.0) / CVS_PULSE_V);
    float _e15 = cv_kick((t_35 + d_16));
    float kd = max(-(_e15), 0.0);
    float _e20 = cv_kick((t_35 - d_16));
    float ku = max(_e20, 0.0);
    float _e29 = cv_beat(t_35, 25.7, CV_HIT);
    float w_14 = (clamp((F.vd / 90.0), 0.0, 1.0) * (1.0 - _e29));
    return vec2(max(((((1.3 * kd) * kd) / (kd + 0.3)) * F.on), (1.15 * w_14)), ((((1.3 * ku) * ku) / (ku + 0.3)) * F.on));
}

float cvs_beam_i(float t_36, float s_5, float L_2, float lb, float R_1, float y_3) {
    CvsFight F_1 = cvs_f;
    vec2 _e8 = cvs_fight_at(t_36, s_5);
    float _e9 = cvs_speed(t_36);
    float lead = ((1.4 * clamp((_e9 / 600.0), 0.0, 1.0)) * exp((-(max(s_5, 0.0)) / ((1.4 * R_1) + (0.075 * _e9)))));
    float pile = exp((-(max(s_5, 0.0)) / 22.0));
    float fight = (((1.0 + (0.55 * _e8.x)) + (_e8.y * ((0.9 * pile) - 0.3))) + ((0.25 * _e8.x) * pile));
    float _e63 = fvnoise(vec2(((y_3 * 0.018) + (F_1.ph * 0.5)), ((t_36 * 0.3) + 2.0)));
    float heat_2 = (1.0 + ((F_1.on * 0.32) * (_e63 - 0.5)));
    float _e69 = cvs_charge(t_36);
    return (((1.0 + (0.5 * _e69)) * ((fight + lb) + lead)) * heat_2);
}

vec3 cvs_axis_d(CvView v_9, float ya_1, float yb_1) {
    float y_4 = 0.0;
    vec3 P_1 = vec3(0.0);
    float tr = 0.0;
    vec2 h_10 = v_9.rd.xz;
    float hh_1 = max(dot(h_10, h_10), 1e-6);
    float th_2 = max((dot(v_9.C.xz, h_10) / hh_1), 0.0);
    y_4 = clamp(((v_9.rd.y * th_2) - v_9.C.y), ya_1, yb_1);
    float _e26 = y_4;
    P_1 = vec3(v_9.C.x, (v_9.C.y + _e26), v_9.C.z);
    vec3 _e32 = P_1;
    tr = max(dot(_e32, v_9.rd), 0.0);
    float _e40 = tr;
    y_4 = clamp(((v_9.rd.y * _e40) - v_9.C.y), ya_1, yb_1);
    float _e50 = y_4;
    P_1 = vec3(v_9.C.x, (v_9.C.y + _e50), v_9.C.z);
    vec3 _e55 = P_1;
    tr = max(dot(_e55, v_9.rd), 0.0);
    float _e61 = tr;
    vec3 _e63 = P_1;
    float _e66 = tr;
    float _e67 = y_4;
    return vec3(length(((v_9.rd * _e61) - _e63)), _e66, _e67);
}

float cvs_veiled(CvView v_10) {
    return mix(1.0, v_10.veil, smoothstep(-0.05, 0.05, v_10.rd.y));
}

CvsTearAt cvs_tear_at(CvView v_11, float dy_1, float px_2) {
    vec3 _e3 = cvs_rift_q_at(v_11, dy_1);
    if ((_e3.z > 100000000.0)) {
        return CvsTearAt(1000000000.0, 1000000000.0, 1.0, 1000000000.0, vec2(0.0), 0.0);
    }
    vec3 _e16 = cvs_tear(v_11.t);
    vec3 _e20 = cvs_tear((v_11.t - 0.2));
    vec2 _e22 = cvs_e(_e3.xy, _e16);
    float _e26 = cvs_dbase(_e3.xy, _e20.x, _e20.y);
    float _e32 = cvs_dbase(_e3.xy, _e16.x, _e16.y);
    float sp = ((((_e26 + _e20.z) - _e32) - _e16.z) / 0.2);
    float _e39 = cvs_pxa();
    float pf = (((_e3.z * _e39) * px_2) / max(abs(v_11.rd.y), 0.05));
    return CvsTearAt(_e22.x, _e22.y, pf, _e3.z, _e3.xy, sp);
}

vec3 cvs_aether_sky(vec3 rd_5) {
    vec3 c_12 = vec3(0.0);
    float up_4 = clamp(rd_5.y, 0.0, 1.0);
    c_12 = mix(CVS_SKY_LO, CVS_SKY_HI, pow(up_4, 0.7));
    float s_12 = max(dot(rd_5, vec3(0.42143533, 0.8228023, 0.38129863)), 0.0);
    vec3 _e16 = c_12;
    c_12 = (_e16 + (vec3(1.0, 0.9, 0.6) * ((0.25 * pow(s_12, 6.0)) + (0.9 * pow(s_12, 200.0)))));
    vec3 _e32 = c_12;
    return (_e32 * CVS_WINDOW_EXPOSURE);
}

vec4 cvs_island(int i_17) {
    float h = 0.0;
    float R_2 = 0.0;
    float out_ = 0.0;
    float fi_10 = float(i_17);
    if ((i_17 < 3)) {
        h = (42.0 + (14.0 * fi_10));
        R_2 = (12.0 + (8.0 * fract(((fi_10 * 0.618) + 0.3))));
        out_ = (18.0 + (30.0 * fract((fi_10 * 0.618))));
    } else {
        if ((i_17 < 7)) {
            h = (120.0 + (25.0 * (fi_10 - 3.0)));
            R_2 = (22.0 + (10.0 * fract((fi_10 * 0.618))));
            float _e45 = h;
            out_ = (_e45 * (0.55 + (0.5 * fract((fi_10 * 0.381)))));
        } else {
            h = (280.0 + (45.0 * (fi_10 - 7.0)));
            R_2 = (40.0 + (18.0 * fract((fi_10 * 0.618))));
            float _e67 = h;
            out_ = (_e67 * (0.5 + (0.55 * fract(((fi_10 * 0.381) + 0.2)))));
        }
    }
    float _e78 = out_;
    float _e79 = R_2;
    out_ = max(_e78, (_e79 + 30.0));
    float _e85 = seed_v();
    float a_23 = ((fi_10 * 2.39996) + (_e85 * 0.61));
    float _e90 = out_;
    float _e92 = h;
    float _e94 = out_;
    float _e96 = R_2;
    return vec4((cos(a_23) * _e90), _e92, (sin(a_23) * _e94), _e96);
}

vec4 cvs_layer(int i_18, int k_3, float R_3, float D) {
    vec2 jit = vec2((fract((float(i_18) * 0.731)) - 0.5), (fract((float(i_18) * 0.413)) - 0.5));
    float fk = float(k_3);
    vec2 off_3 = floor((((jit * R_3) * 0.14) * fk));
    if ((k_3 == 0)) {
        return vec4(0.0, 0.0, 3.0, 0.0);
    }
    float a_24 = (3.0 + floor(((D * 0.34) * (fk - 1.0))));
    float b_11 = (3.0 + floor(((D * 0.34) * fk)));
    return vec4(off_3, (b_11 - a_24), a_24);
}

vec2 cvs_box(vec3 ird, vec3 c_13, vec3 b_5) {
    vec3 t1_3 = ((c_13 - b_5) * ird);
    vec3 t2_ = ((c_13 + b_5) * ird);
    vec3 lo_3 = min(t1_3, t2_);
    vec3 hi_3 = max(t1_3, t2_);
    return vec2(max(max(lo_3.x, lo_3.y), lo_3.z), min(min(hi_3.x, hi_3.y), hi_3.z));
}

CvsHit cvs_trace(CvView v_12, float tmin) {
    CvsHit best = CvsHit(1000000000.0, vec3(0.0), vec3(1.0), 0, -1);
    int i_19 = 0;
    bool local_20 = false;
    bool local_21 = false;
    int k_4 = 0;
    int m_1 = 0;
    bool local_22 = false;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    vec3 ird_1 = (vec3(1.0) / mix(v_12.rd, ((sign(v_12.rd) * 1e-6) + vec3(1e-7)), lessThan(abs(v_12.rd), vec3(1e-6))));
    vec3 base_7 = (v_12.C + vec3(0.0, 260.0, 0.0));
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            int _e244 = i_19;
            i_19 = (_e244 + 1);
        }
        loop_init_7 = false;
        int _e36 = i_19;
        if ((_e36 < CVS_ISLANDS)) {
        } else {
            break;
        }
        {
            int _e39 = i_19;
            vec4 _e40 = cvs_island(_e39);
            float R_7 = floor(_e40.w);
            float D_3 = floor((0.9 * R_7));
            int _e51 = i_19;
            float top_2 = (base_7.y + floor((_e40.y + (1.5 * sin(((v_12.t * 0.25) + (float(_e51) * 1.7)))))));
            vec3 mid_1 = vec3((v_12.C.x + floor(_e40.x)), 0.0, (v_12.C.z + floor(_e40.z)));
            vec2 _e89 = cvs_box(ird_1, vec3(mid_1.x, (top_2 - (0.5 * D_3)), mid_1.z), vec3((R_7 + 5.0), ((0.5 * D_3) + 9.0), (R_7 + 5.0)));
            if (!((_e89.x > _e89.y))) {
                local_20 = (_e89.y < tmin);
            } else {
                local_20 = true;
            }
            bool _e99 = local_20;
            if (!(_e99)) {
                float _e105 = best.t;
                local_21 = (_e89.x > _e105);
            } else {
                local_21 = true;
            }
            bool _e108 = local_21;
            if (_e108) {
                continue;
            }
            k_4 = 0;
            bool loop_init_8 = true;
            while(true) {
                if (!loop_init_8) {
                    int _e188 = k_4;
                    k_4 = (_e188 + 1);
                }
                loop_init_8 = false;
                int _e111 = k_4;
                if ((_e111 < 4)) {
                } else {
                    break;
                }
                {
                    int _e114 = i_19;
                    int _e115 = k_4;
                    vec4 _e116 = cvs_layer(_e114, _e115, R_7, D_3);
                    vec3 cc_1 = vec3((mid_1.x + _e116.x), ((top_2 - _e116.w) - (0.5 * _e116.z)), (mid_1.z + _e116.y));
                    float hy_1 = (0.5 * _e116.z);
                    int _e133 = k_4;
                    int _e139 = k_4;
                    float r_22 = floor((R_7 * ((_e139 == 0) ? 1.0 : (0.86 - (0.22 * float(_e133))))));
                    m_1 = 0;
                    bool loop_init_9 = true;
                    while(true) {
                        if (!loop_init_9) {
                            int _e185 = m_1;
                            m_1 = (_e185 + 1);
                        }
                        loop_init_9 = false;
                        int _e148 = m_1;
                        if ((_e148 < 2)) {
                        } else {
                            break;
                        }
                        {
                            int _e159 = m_1;
                            vec3 hb = ((_e159 == 0) ? vec3(r_22, hy_1, floor((0.62 * r_22))) : vec3(floor((0.62 * r_22)), hy_1, r_22));
                            vec2 _e163 = cvs_box(ird_1, cc_1, hb);
                            if ((_e163.x <= _e163.y)) {
                                local_22 = (_e163.x > tmin);
                            } else {
                                local_22 = false;
                            }
                            bool _e172 = local_22;
                            if (_e172) {
                                float _e177 = best.t;
                                local_23 = (_e163.x < _e177);
                            } else {
                                local_23 = false;
                            }
                            bool _e180 = local_23;
                            if (_e180) {
                                int _e182 = k_4;
                                int _e183 = i_19;
                                best = CvsHit(_e163.x, cc_1, hb, _e182, _e183);
                            }
                        }
                    }
                }
            }
            int _e191 = i_19;
            float ca_1 = ((float(_e191) * 1.3) + 0.4);
            vec3 cc_2 = vec3((mid_1.x + floor((cos(ca_1) * (R_7 - 2.0)))), (top_2 + 4.5), (mid_1.z + floor((sin(ca_1) * (R_7 - 2.0)))));
            vec2 _e218 = cvs_box(ird_1, cc_2, vec3(3.0, 2.5, 3.0));
            if ((_e218.x <= _e218.y)) {
                local_24 = (_e218.x > tmin);
            } else {
                local_24 = false;
            }
            bool _e227 = local_24;
            if (_e227) {
                float _e232 = best.t;
                local_25 = (_e218.x < _e232);
            } else {
                local_25 = false;
            }
            bool _e235 = local_25;
            if (_e235) {
                int _e241 = i_19;
                best = CvsHit(_e218.x, cc_2, vec3(3.0, 2.5, 3.0), 4, _e241);
            }
        }
    }
    CvsHit _e247 = best;
    return _e247;
}

vec4 cvs_tex(uint k_5, vec2 uv_3, vec3 cell, float lod) {
    vec3 avg = vec3(0.62, 0.62, 0.62);
    bool local_26 = false;
    float _e5 = cv_w(CVS_TEX);
    if ((abs((_e5 - 1.0)) < 0.001)) {
        float _e13 = cv_w((49u + k_5));
        int layer = int(floatBitsToUint(_e13));
        float lv = clamp(lod, 0.0, float((uint(1) - 1u)));
        vec4 s_13 = orbBlockLod(vec3(fract(uv_3), layer), lv);
        vec3 _e28 = srgb_to_linear(s_13.xyz);
        return vec4(_e28, s_13.w);
    }
    if ((k_5 == 1u)) {
        avg = vec3(0.86, 0.87, 0.84);
    } else {
        if ((k_5 == 2u)) {
            avg = vec3(0.86, 0.8, 0.6);
        } else {
            if ((k_5 == 3u)) {
                avg = vec3(0.55, 0.55, 0.55);
            } else {
                if ((k_5 == 4u)) {
                    avg = vec3(0.74, 0.74, 0.75);
                }
            }
        }
    }
    float _e74 = fh31_(vec3(floor((fract(uv_3) * 16.0)), (((cell.x * 7.0) + (cell.y * 13.0)) + cell.z)));
    if (!((k_5 == 4u))) {
        local_26 = (k_5 == 3u);
    } else {
        local_26 = true;
    }
    bool _e83 = local_26;
    float grain = (_e83 ? 0.22 : 0.1);
    vec3 _e87 = avg;
    vec3 _e95 = srgb_to_linear((_e87 * ((1.0 - grain) + ((2.0 * grain) * _e74))));
    return vec4(_e95, ((k_5 == 3u) ? step(0.25, _e74) : 1.0));
}

vec3 cvs_island_col(CvView v_13, CvsHit h_1, float tplane) {
    vec3 n_2 = vec3(0.0);
    bool local_27 = false;
    vec2 uv_4 = vec2(0.0);
    vec3 alb = vec3(0.0);
    float glow = 0.0;
    bool local_28 = false;
    bool local_29 = false;
    bool local_30 = false;
    bool local_31 = false;
    bool local_32 = false;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    bool local_36 = false;
    float ao = 1.0;
    bool local_37 = false;
    bool local_38 = false;
    vec3 c_14 = vec3(0.0);
    vec3 P_5 = (v_13.rd * h_1.t);
    vec3 lp_1 = ((P_5 - h_1.c) / h_1.b);
    vec3 a_25 = abs(lp_1);
    n_2 = vec3(0.0, sign(lp_1.y), 0.0);
    if ((a_25.x >= a_25.y)) {
        local_27 = (a_25.x >= a_25.z);
    } else {
        local_27 = false;
    }
    bool _e26 = local_27;
    if (_e26) {
        n_2 = vec3(sign(lp_1.x), 0.0, 0.0);
    } else {
        if ((a_25.z >= a_25.y)) {
            n_2 = vec3(0.0, 0.0, sign(lp_1.z));
        }
    }
    vec3 _e42 = n_2;
    vec3 L_5 = ((P_5 - v_13.C) - (_e42 * 0.01));
    vec3 cell_3 = floor(L_5);
    vec3 uvw = fract(L_5);
    uv_4 = vec2(uvw.x, uvw.z);
    float _e53 = n_2.x;
    if ((abs(_e53) > 0.5)) {
        uv_4 = vec2(uvw.z, (1.0 - uvw.y));
    } else {
        float _e63 = n_2.z;
        if ((abs(_e63) > 0.5)) {
            uv_4 = vec2(uvw.x, (1.0 - uvw.y));
        }
    }
    float _e73 = cvs_pxa();
    vec3 _e79 = n_2;
    float lod_1 = log2(max(((((h_1.t * _e73) * 2.0) * 16.0) / max(abs(dot(_e79, v_13.rd)), 0.25)), 1.0));
    float _e95 = fh31_((cell_3 + vec3((float(h_1.isl) * 31.0))));
    if ((h_1.part == 0)) {
        float _e107 = n_2.y;
        local_28 = (abs(_e107) < 0.5);
    } else {
        local_28 = false;
    }
    bool _e112 = local_28;
    if (_e112) {
        local_29 = (((h_1.c.y + h_1.b.y) - P_5.y) < 1.0);
    } else {
        local_29 = false;
    }
    bool _e125 = local_29;
    if (_e125) {
        float _e129 = uv_4.y;
        local_30 = (_e129 < 0.3);
    } else {
        local_30 = false;
    }
    bool top_band = local_30;
    if ((h_1.part == 4)) {
        vec2 _e138 = uv_4;
        vec4 _e139 = cvs_tex(3u, _e138, cell_3, lod_1);
        vec3 tint_3 = (((h_1.isl & 1) == 1) ? CVS_LEAF_GOLD : CVS_LEAF_MINT);
        alb = ((_e139.xyz * tint_3) * ((_e139.w > 0.5) ? 1.0 : 0.45));
    } else {
        if ((h_1.part == 0)) {
            float _e163 = n_2.y;
            local_31 = (_e163 > 0.5);
        } else {
            local_31 = false;
        }
        bool _e167 = local_31;
        if (!(_e167)) {
            local_32 = top_band;
        } else {
            local_32 = true;
        }
        bool _e172 = local_32;
        if (_e172) {
            vec2 _e174 = uv_4;
            float _e177 = n_2.y;
            vec4 _e181 = cvs_tex(0u, ((_e177 > 0.5) ? uvw.xz : _e174), cell_3, lod_1);
            alb = (_e181.xyz * CVS_MINT);
        } else {
            float deep = (float(h_1.part) / 3.0);
            if (!((_e95 > (1.0 - (0.18 + (0.5 * deep)))))) {
                float _e200 = n_2.y;
                if ((_e200 < -0.5)) {
                    local_34 = (h_1.part == 3);
                } else {
                    local_34 = false;
                }
                bool _e209 = local_34;
                if (_e209) {
                    local_35 = (_e95 > 0.25);
                } else {
                    local_35 = false;
                }
                bool _e215 = local_35;
                local_33 = _e215;
            } else {
                local_33 = true;
            }
            bool quick = local_33;
            uint k_36 = (quick ? 2u : ((_e95 < 0.3) ? 4u : 1u));
            vec2 _e225 = uv_4;
            vec4 _e226 = cvs_tex(k_36, _e225, cell_3, lod_1);
            alb = _e226.xyz;
            if ((k_36 != 2u)) {
                float _e237 = fh31_(((cell_3 * 1.7) + vec3(5.0)));
                local_36 = (_e237 < 0.03);
            } else {
                local_36 = false;
            }
            bool _e241 = local_36;
            if (_e241) {
                vec2 _e242 = uv_4;
                float _e250 = fh21_((floor((_e242 * 16.0)) + (cell_3.xz * 3.0)));
                glow = ((_e250 > 0.72) ? 1.0 : 0.0);
            }
        }
    }
    float _e257 = n_2.x;
    float _e265 = n_2.y;
    float _e272 = n_2.y;
    float face = ((abs(_e272) > 0.5) ? ((_e265 > 0.5) ? 1.0 : 0.5) : ((abs(_e257) > 0.5) ? 0.6 : 0.8));
    vec3 _e277 = n_2;
    float sun = max(dot(_e277, vec3(0.42143533, 0.8228023, 0.38129863)), 0.0);
    float _e295 = n_2.y;
    vec3 amb = ((vec3(0.55, 0.68, 0.85) * face) + (vec3(0.32, 0.33, 0.35) * ((_e295 < -0.5) ? 1.0 : 0.0)));
    vec4 _e306 = cvs_island(h_1.isl);
    float R_8 = floor(_e306.w);
    float D_4 = floor((0.9 * R_8));
    vec2 mid_2 = vec2((v_13.C.x + floor(_e306.x)), (v_13.C.z + floor(_e306.z)));
    float _e324 = n_2.y;
    if ((_e324 < -0.5)) {
        local_37 = (h_1.part < 3);
    } else {
        local_37 = false;
    }
    bool _e333 = local_37;
    if (_e333) {
        vec4 _e338 = cvs_layer(h_1.isl, (h_1.part + 1), R_8, D_4);
        float r_23 = floor((R_8 * (0.86 - (0.22 * float((h_1.part + 1))))));
        vec2 d2_ = abs((P_5.xz - (mid_2 + _e338.xy)));
        vec2 da_1 = max((d2_ - vec2(floor((0.62 * r_23)), r_23)), vec2(0.0));
        vec2 db = max((d2_ - vec2(r_23, floor((0.62 * r_23)))), vec2(0.0));
        float d_17 = min(length(da_1), length(db));
        ao = (1.0 - (0.5 * exp((-(d_17) / 3.0))));
    } else {
        float _e382 = n_2.y;
        if ((abs(_e382) < 0.5)) {
            local_38 = (h_1.part > 0);
        } else {
            local_38 = false;
        }
        bool _e392 = local_38;
        if (_e392) {
            ao = (1.0 - (0.35 * exp((-(((h_1.c.y + h_1.b.y) - P_5.y)) / 2.0))));
        }
    }
    vec3 _e408 = alb;
    float _e418 = ao;
    float _e424 = glow;
    c_14 = (((_e408 * (amb + ((vec3(1.0, 0.94, 0.82) * sun) * 0.75))) * _e418) + ((vec3(1.0, 0.85, 0.35) * _e424) * 1.4));
    vec2 tc_4 = (v_13.C.xz - P_5.xz);
    float dc = max(length(tc_4), 1.0);
    vec3 _e437 = n_2;
    float lc = max(dot(_e437, vec3((tc_4.x / dc), 0.0, (tc_4.y / dc))), 0.0);
    vec3 _e447 = c_14;
    vec3 _e448 = alb;
    float _e457 = cvs_upl;
    c_14 = (_e447 + ((((_e448 * CVS_GLOW) * ((lc * 1.8) + 0.15)) * _e457) / vec3((1.0 + ((dc / 55.0) * (dc / 55.0))))));
    vec3 _e469 = c_14;
    c_14 = (_e469 * CVS_WINDOW_EXPOSURE);
    float far_5 = (1.0 - exp((-(max((h_1.t - tplane), 0.0)) / 650.0)));
    vec3 _e482 = c_14;
    vec3 _e484 = cvs_aether_sky(v_13.rd);
    return mix(_e482, _e484, (far_5 * 0.85));
}

float cvs_cloud_h(int k_6) {
    return ((k_6 == 0) ? 55.0 : ((k_6 == 1) ? 175.0 : 330.0));
}

vec4 cvs_skycloud(CvView v_14, int k_7, float tk) {
    vec3 c_15 = vec3(0.0);
    bool local_39 = false;
    float fk_1 = float(k_7);
    float T_4 = ((k_7 == 0) ? 5.0 : 9.0);
    vec2 drift_1 = (vec2((v_14.t * (1.2 + (0.5 * fk_1))), (v_14.t * (0.4 - (0.3 * fk_1)))) + vec2((fk_1 * 300.0)));
    float tk2_ = (tk + (T_4 / max(v_14.rd.y, 0.001)));
    vec2 cb = floor(((((v_14.rd * tk) - v_14.C).xz + drift_1) / vec2(12.0)));
    vec2 ct = floor(((((v_14.rd * tk2_) - v_14.C).xz + drift_1) / vec2(12.0)));
    float th_3 = ((k_7 == 0) ? 0.74 : 0.6);
    float _e59 = seed_v();
    vec2 off_4 = vec2((fk_1 * 17.0), _e59);
    float _e64 = fvnoise(((cb * 0.33) + off_4));
    bool mb = (_e64 >= th_3);
    float _e69 = fvnoise(((ct * 0.33) + off_4));
    bool mt = (_e69 >= th_3);
    vec3 tint_4 = ((k_7 == 0) ? vec3(1.0, 1.0, 1.02) : ((k_7 == 1) ? vec3(0.78, 0.88, 1.05) : vec3(1.0, 0.93, 0.8)));
    if (mb) {
        float _e95 = fh21_(cb);
        c_15 = (mix(tint_4, CVS_SHADE, 0.25) * (0.58 + (0.08 * _e95)));
    } else {
        if (mt) {
            vec2 dc_1 = abs((ct - cb));
            vec3 n_7 = ((dc_1.x > 0.5) ? vec3(-(sign(v_14.rd.x)), 0.0, 0.0) : vec3(0.0, 0.0, -(sign(v_14.rd.z))));
            c_15 = (tint_4 * (0.74 + (0.36 * max(dot(n_7, vec3(0.42143533, 0.8228023, 0.38129863)), 0.0))));
        }
    }
    float rr = length(((v_14.rd * tk) - v_14.C).xz);
    float _e139 = cvs_cloud_h(k_7);
    float _e144 = cvs_cloud_h(k_7);
    float clear = smoothstep((22.0 + (0.04 * _e139)), (36.0 + (0.04 * _e144)), rr);
    vec3 _e150 = c_15;
    float _e161 = cvs_upl;
    c_15 = (_e150 + ((vec3(0.6, 0.504, 0.348) * exp((-(rr) / 45.0))) * _e161));
    if (!(mb)) {
        local_39 = mt;
    } else {
        local_39 = true;
    }
    bool _e168 = local_39;
    float m_5 = ((_e168 ? 1.0 : 0.0) * clear);
    vec3 _e173 = c_15;
    return vec4((_e173 * CVS_WINDOW_EXPOSURE), (m_5 * ((k_7 == 0) ? 0.7 : 0.88)));
}

vec3 cvs_aether(CvView v_15, float tplane_1) {
    vec3 c_16 = vec3(0.0);
    bool done = false;
    int k_8 = 2;
    bool local_40 = false;
    CvsHit _e2 = cvs_trace(v_15, tplane_1);
    vec3 _e4 = cvs_aether_sky(v_15.rd);
    c_16 = _e4;
    done = (_e2.isl < 0);
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            int _e51 = k_8;
            k_8 = (_e51 - 1);
        }
        loop_init_10 = false;
        int _e12 = k_8;
        if ((_e12 >= 0)) {
        } else {
            break;
        }
        {
            int _e19 = k_8;
            float _e20 = cvs_cloud_h(_e19);
            float tk_2 = (((v_15.C.y + CV_RIFT_Y) + _e20) / max(v_15.rd.y, 0.001));
            bool _e27 = done;
            if (!(_e27)) {
                local_40 = (_e2.t > tk_2);
            } else {
                local_40 = false;
            }
            bool _e34 = local_40;
            if (_e34) {
                vec3 _e35 = cvs_island_col(v_15, _e2, tplane_1);
                c_16 = _e35;
                done = true;
            }
            int _e37 = k_8;
            vec4 _e38 = cvs_skycloud(v_15, _e37, tk_2);
            float haze_1 = exp((-(max((tk_2 - tplane_1), 0.0)) / 900.0));
            vec3 _e46 = c_16;
            c_16 = mix(_e46, mix(_e4, _e38.xyz, haze_1), _e38.w);
        }
    }
    bool _e54 = done;
    if (!(_e54)) {
        vec3 _e56 = cvs_island_col(v_15, _e2, tplane_1);
        c_16 = _e56;
    }
    vec3 _e57 = c_16;
    return _e57;
}

float cvs_pour(float t_37) {
    float _e1 = cvs_part(t_37);
    float g_6 = (((t_37 >= CV_MEET) ? 1.0 : _e1) / 0.3);
    float rise_1 = (1.0 - exp((-(g_6) * g_6)));
    float _e13 = cvs_gather(t_37);
    float _e18 = cvs_kick(t_37);
    float _e25 = cv_beat(t_37, CV_HIT, 29.0);
    float _e33 = cv_beat(t_37, CV_CLOSE, CV_END);
    return (((rise_1 * ((1.0 - (0.3 * _e13)) + (0.5 * _e18))) * (1.0 - (0.55 * _e25))) * (1.0 - _e33));
}

float cvs_fall(float t_38) {
    float a_26 = max((t_38 - CV_BREAK), 0.0);
    float u_27 = (max((t_38 - CV_FIRE), 0.0) / 0.35);
    return ((40.0 + ((130.0 * (1.0 - exp((-(a_26) / 3.2)))) * (1.0 - exp((-(a_26) * 2.0))))) + (18.0 * (1.0 - exp(-(u_27)))));
}

float cvs_pour_ph(float t_39) {
    float _e5 = fvnoise(vec2((t_39 * 0.3), 1.7));
    return ((t_39 + (1.6 * _e5)) + (1.5 * max((t_39 - CV_FIRE), 0.0)));
}

vec4 cvs_curtain(CvView v_16, float spread_1) {
    bool local_41 = false;
    float t0_2 = 0.0;
    float t1_1 = 0.0;
    bool local_42 = false;
    vec3 add = vec3(0.0);
    float keep = 1.0;
    uint i_20 = 0u;
    vec2 _e3 = cvs_size(v_16.t);
    float A = max((_e3.x * 0.95), 1.0);
    float B = max((_e3.y * 0.95), 1.0);
    float _e15 = cvs_fall(v_16.t);
    vec2 _e16 = cvs_axis();
    vec2 ac = vec2(-(_e16.y), _e16.x);
    vec3 o_3 = -(v_16.C);
    float Aw = (A + spread_1);
    float Bw = (B + spread_1);
    float ox = (dot(o_3.xz, _e16) / Aw);
    float oz = (dot(o_3.xz, ac) / Bw);
    float dx_1 = (dot(v_16.rd.xz, _e16) / Aw);
    float dz = (dot(v_16.rd.xz, ac) / Bw);
    float qa = ((dx_1 * dx_1) + (dz * dz));
    float qb = (2.0 * ((ox * dx_1) + (oz * dz)));
    float qc = (((ox * ox) + (oz * oz)) - 1.0);
    float disc = ((qb * qb) - ((4.0 * qa) * qc));
    if (!((disc <= 0.0))) {
        local_41 = (qa < 1e-12);
    } else {
        local_41 = true;
    }
    bool _e65 = local_41;
    if (_e65) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float sq = sqrt(disc);
    t0_2 = max(((-(qb) - sq) / (2.0 * qa)), 0.0);
    t1_1 = ((-(qb) + sq) / (2.0 * qa));
    float ya_2 = ((CV_RIFT_Y - _e15) - o_3.y);
    float yb_2 = (CV_RIFT_Y - o_3.y);
    if ((abs(v_16.rd.y) > 1e-5)) {
        float s0_1 = (ya_2 / v_16.rd.y);
        float s1_1 = (yb_2 / v_16.rd.y);
        float _e104 = t0_2;
        t0_2 = max(_e104, min(s0_1, s1_1));
        float _e107 = t1_1;
        t1_1 = min(_e107, max(s0_1, s1_1));
    } else {
        if (!((ya_2 > 0.0))) {
            local_42 = (yb_2 < 0.0);
        } else {
            local_42 = true;
        }
        bool _e118 = local_42;
        if (_e118) {
            return vec4(0.0, 0.0, 0.0, 1.0);
        }
    }
    float _e124 = t1_1;
    t1_1 = min(_e124, (v_16.sky ? 10000000.0 : (v_16.len + 4.0)));
    float _e132 = t1_1;
    float _e133 = t0_2;
    if ((_e132 <= _e133)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e144 = _group_0_binding_4_fs.resolution.x;
    uint n_8 = (CVS_FALL_N + uint((_e144 < 0.0)));
    float _e149 = t1_1;
    float _e150 = t0_2;
    float dt_2 = ((_e149 - _e150) / float(n_8));
    vec2 _e155 = v_uv;
    vec4 _e158 = _group_0_binding_4_fs.resolution;
    vec2 px_4 = floor((_e155 * _e158.xy));
    float _e166 = fh21_((px_4 + vec2(17.0, 59.0)));
    float _e168 = cvs_pour_ph(v_16.t);
    float rot_1 = (v_16.t * 0.025);
    vec3 _e173 = cvs_tear(v_16.t);
    vec2 _e174 = cvs_o();
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            uint _e348 = i_20;
            i_20 = (_e348 + 1u);
        }
        loop_init_11 = false;
        uint _e182 = i_20;
        if ((_e182 < n_8)) {
        } else {
            break;
        }
        {
            float _e184 = t0_2;
            uint _e185 = i_20;
            float tt_2 = (_e184 + ((float(_e185) + _e166) * dt_2));
            vec3 P_6 = (o_3 + (v_16.rd * tt_2));
            float u_28 = ((CV_RIFT_Y - P_6.y) / _e15);
            float X = (dot(P_6.xz, _e16) / (A + (spread_1 * u_28)));
            float Z = (dot(P_6.xz, ac) / (B + (spread_1 * u_28)));
            float r_24 = length(vec2(X, Z));
            float shell = (exp((-(((r_24 - 0.88) / 0.26)) * ((r_24 - 0.88) / 0.26))) + (0.12 * (1.0 - smoothstep(0.4, 1.1, r_24))));
            if ((shell < 0.02)) {
                continue;
            }
            vec2 qp = vec2((X * A), (Z * B));
            float _e235 = cvs_dbase(qp, _e173.x, _e173.y);
            float _e242 = fvnoise(((qp / vec2(30.0)) + _e174));
            float opn = smoothstep(6.0, -6.0, ((_e235 + _e173.z) + (14.0 * (_e242 - 0.5))));
            float ang_4 = (atan(Z, X) + rot_1);
            float _e262 = fvnoise(vec2((ang_4 * 7.0), ((P_6.y * 0.03) + (_e168 * 0.9))));
            float _e278 = fvnoise(vec2(((ang_4 * 19.0) + (r_24 * 5.0)), (((P_6.y * 0.075) + (_e168 * 1.7)) + (r_24 * 1.3))));
            float dens_2 = ((((smoothstep(0.38, 0.85, ((0.6 * _e262) + (0.4 * _e278))) * shell) * pow(clamp((1.0 - u_28), 0.0, 1.0), 1.2)) * smoothstep(0.0, 0.08, u_28)) * (0.2 + (0.8 * opn)));
            float lit_2 = (exp((-1.7 * u_28)) * (0.45 + (0.55 * (1.0 - smoothstep(0.5, 1.2, r_24)))));
            vec3 col_18 = (mix(vec3(0.0924, 0.132, 0.22), (mix(CVS_GLOW, CVS_HOT, 0.45) * 1.15), lit_2) * (0.75 + (0.25 * v_16.day)));
            float a_27 = clamp((((dens_2 * dt_2) * 0.02) * CVS_SPILL), 0.0, 1.0);
            vec3 _e339 = add;
            float _e341 = keep;
            add = (_e339 + ((col_18 * a_27) * _e341));
            float _e344 = keep;
            keep = (_e344 * (1.0 - a_27));
        }
    }
    vec3 _e351 = add;
    float _e352 = keep;
    return vec4(_e351, _e352);
}

vec3 cvs_shafts(CvView v_17, float I) {
    vec3 add_1 = vec3(0.0);
    int i_21 = 0;
    vec2 _e3 = cvs_size(v_17.t);
    vec2 _e4 = cvs_axis();
    vec2 ac_1 = vec2(-(_e4.y), _e4.x);
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e199 = i_21;
            i_21 = (_e199 + 1);
        }
        loop_init_12 = false;
        int _e14 = i_21;
        if ((_e14 < 7)) {
        } else {
            break;
        }
        {
            int _e17 = i_21;
            float fi_11 = float(_e17);
            float _e23 = seed_v();
            float a_28 = (((fi_11 * 0.8976) + 0.3) + (_e23 * 0.2));
            vec2 ca_2 = vec2(cos(a_28), sin(a_28));
            vec2 top2_ = ((((_e4 * ca_2.x) * _e3.x) + ((ac_1 * ca_2.y) * _e3.y)) * 0.55);
            float reach_7 = (70.0 + (70.0 * fract(((fi_11 * 0.618) + 0.2))));
            vec2 foot2_ = (((_e4 * ca_2.x) + (ac_1 * ca_2.y)) * reach_7);
            vec3 S = (v_17.C + vec3(top2_.x, 256.0, top2_.y));
            vec3 E_1 = (v_17.C + vec3(foot2_.x, 0.0, foot2_.y));
            vec3 u_29 = normalize((E_1 - S));
            float L_6 = length((E_1 - S));
            float b_12 = dot(v_17.rd, u_29);
            float dd = dot(v_17.rd, S);
            float e_3 = dot(u_29, S);
            float den_1 = max((1.0 - (b_12 * b_12)), 0.0001);
            float tr_3 = ((dd - (b_12 * e_3)) / den_1);
            float sb_1 = clamp((((b_12 * dd) - e_3) / den_1), 0.0, L_6);
            float d_18 = length(((v_17.rd * tr_3) - (S + (u_29 * sb_1))));
            float w_15 = (7.0 + ((9.0 * sb_1) / L_6));
            float chord = (((2.0 * sqrt(max(((w_15 * w_15) - (d_18 * d_18)), 0.0))) / sqrt(den_1)) * (1.0 - (smoothstep((0.6 * w_15), w_15, d_18) * 0.5)));
            float _e131 = fvnoise(vec2((v_17.t * (0.3 + (0.1 * fract((fi_11 * 0.37))))), (fi_11 * 3.1)));
            float flick = (0.55 + (0.45 * _e131));
            float _e137 = cvs_part(v_17.t);
            float k0_ = ((0.12 + (0.07 * fract(((fi_11 * 0.618) + 0.4)))) + (0.06 * fi_11));
            float on_1 = smoothstep(k0_, (k0_ + 0.35), _e137);
            float _e168 = fvnoise(vec2(((sb_1 * 0.035) - (v_17.t * (0.9 + (0.2 * fract((fi_11 * 0.37)))))), (fi_11 * 5.3)));
            float pulse = (0.7 + (0.6 * _e168));
            float along_3 = ((smoothstep(0.0, 0.08, (sb_1 / L_6)) * (1.0 - ((0.7 * sb_1) / L_6))) * pulse);
            vec3 _e184 = add_1;
            float _e196 = cv_vis(v_17, max(tr_3, 0.0));
            add_1 = (_e184 + ((((((CVS_GLOW * min(chord, 60.0)) * 0.0055) * flick) * on_1) * along_3) * _e196));
        }
    }
    vec3 _e202 = add_1;
    return (_e202 * I);
}

float cvs_seen_at(float y_5) {
    float _e2 = cvs_vh;
    return mix(1.0, _e2, smoothstep(259.0, 262.0, y_5));
}

vec3 cvs_sheath(CvView v_18, float y0_, float R_4, float ph, float vs) {
    vec3 add_2 = vec3(0.0);
    int j_1 = 0;
    bool local_43 = false;
    vec2 h_11 = v_18.rd.xz;
    float hh_2 = max(dot(h_11, h_11), 1e-6);
    vec2 cxz = v_18.C.xz;
    float b_13 = (dot(cxz, h_11) / hh_2);
    float disc_1 = ((b_13 * b_13) - ((dot(cxz, cxz) - (R_4 * R_4)) / hh_2));
    if ((disc_1 <= 0.0)) {
        return vec3(0.0);
    }
    float sq_1 = sqrt(disc_1);
    float ya_3 = (v_18.C.y + y0_);
    float yb_3 = ((v_18.C.y + CV_RIFT_Y) + 160.0);
    bool loop_init_13 = true;
    while(true) {
        if (!loop_init_13) {
            int _e126 = j_1;
            j_1 = (_e126 + 1);
        }
        loop_init_13 = false;
        int _e39 = j_1;
        if ((_e39 < 2)) {
        } else {
            break;
        }
        {
            int _e43 = j_1;
            float tt_3 = (b_13 + ((_e43 == 0) ? -(sq_1) : sq_1));
            if ((tt_3 <= 0.0)) {
                continue;
            }
            float y_12 = (v_18.rd.y * tt_3);
            if (!((y_12 < ya_3))) {
                local_43 = (y_12 > yb_3);
            } else {
                local_43 = true;
            }
            bool _e59 = local_43;
            if (_e59) {
                continue;
            }
            vec2 p_25 = ((v_18.rd.xz * tt_3) - cxz);
            float ang_5 = atan(p_25.y, p_25.x);
            float yy = ((y_12 - v_18.C.y) / (1.0 + (vs / 900.0)));
            float _e85 = fvnoise(vec2(((ang_5 * 2.0) + (v_18.t * 0.35)), ((yy * 0.025) + ph)));
            float _e98 = fvnoise(vec2(((ang_5 * 5.0) - (v_18.t * 0.2)), ((yy * 0.06) + (ph * 1.9))));
            float streak = smoothstep(0.45, 0.95, ((0.6 * _e85) + (0.4 * _e98)));
            float _e117 = cvs_seen_at((y_12 - v_18.C.y));
            float ends = ((smoothstep(ya_3, (ya_3 + 10.0), y_12) * smoothstep(yb_3, (yb_3 - 80.0), y_12)) * _e117);
            vec3 _e119 = add_2;
            float _e123 = cv_vis(v_18, tt_3);
            add_2 = (_e119 + (((CVS_BODY * streak) * ends) * _e123));
        }
    }
    float chord_1 = (min((sq_1 * sqrt(hh_2)), R_4) / R_4);
    float ymid = (v_18.rd.y * b_13);
    float _e146 = cvs_seen_at((ymid - v_18.C.y));
    float inr = ((smoothstep(ya_3, (ya_3 + 8.0), ymid) * smoothstep(yb_3, (yb_3 - 80.0), ymid)) * _e146);
    vec3 _e148 = add_2;
    float _e157 = cv_vis(v_18, b_13);
    return ((_e148 * 0.6) + (((((CVS_DEEP * chord_1) * chord_1) * 0.26) * inr) * _e157));
}

vec3 cvs_threads(CvView v_19) {
    vec3 add_3 = vec3(0.0);
    uint k_9 = 0u;
    bool local_44 = false;
    float _e5 = cv_w(CVS_ISL);
    uint n_9 = min(uint(max(_e5, 0.0)), 16u);
    bool loop_init_14 = true;
    while(true) {
        if (!loop_init_14) {
            uint _e141 = k_9;
            k_9 = (_e141 + 1u);
        }
        loop_init_14 = false;
        uint _e13 = k_9;
        if ((_e13 < n_9)) {
        } else {
            break;
        }
        {
            uint _e17 = k_9;
            uint o_4 = (65u + (5u * _e17));
            float _e22 = cv_w((o_4 + 4u));
            float a_29 = (v_19.t - _e22);
            if (!((a_29 < -0.8))) {
                local_44 = (a_29 > 10.0);
            } else {
                local_44 = true;
            }
            bool _e33 = local_44;
            if (_e33) {
                continue;
            }
            float _e46 = cv_beat(v_19.t, 33.0, CV_END);
            float env = ((smoothstep(-0.8, 0.2, a_29) * (1.0 - smoothstep(5.5, 10.0, a_29))) * (1.0 - _e46));
            float _e51 = cv_w(o_4);
            float _e54 = cv_w((o_4 + 1u));
            vec3 P_7 = (v_19.C + vec3(_e51, 0.0, _e54));
            float _e60 = cv_w((o_4 + 2u));
            float _e63 = cv_w((o_4 + 3u));
            vec2 _e68 = cv_vseg(v_19.rd, P_7, (_e60 + 1.0), CV_RIFT_Y);
            float y_13 = ((v_19.rd.y * _e68.y) - P_7.y);
            float dn_3 = smoothstep(CV_RIFT_Y, _e60, y_13);
            float up_5 = ((0.25 + (0.75 * dn_3)) * smoothstep(260.5, 250.0, y_13));
            float _e91 = cvs_pxa();
            float w_16 = max((_e63 * (0.25 + (0.55 * dn_3))), ((_e68.y * _e91) * 6.0));
            float _e109 = cv_vis(v_19, _e68.y);
            vec3 th_4 = ((((CVS_GLOW * exp(((-(_e68.x) * _e68.x) / (w_16 * w_16)))) * 0.16) * up_5) * _e109);
            vec2 _e119 = cv_pt(v_19.rd, (P_7 + vec3(0.0, (_e60 - (0.3 * _e63)), 0.0)));
            vec3 _e120 = add_3;
            float _e136 = cv_vis(v_19, (_e119.y - _e63));
            add_3 = (_e120 + ((th_4 + (((CVS_GLOW * exp(((-(_e119.x) * _e119.x) / ((_e63 * _e63) * 1.6)))) * 0.22) * _e136)) * env));
        }
    }
    vec3 _e144 = add_3;
    return _e144;
}

float cvs_rift_lit(float t_40) {
    CvsFight F_2 = cvs_f;
    return max(((1.0 + (0.9 * min(F_2.dn, 0.6))) - (0.35 * F_2.up)), 0.3);
}

float cvs_col_i(float t_41) {
    float _e3 = cv_beat(t_41, 7.2, 8.1);
    float _e6 = cv_beat(t_41, CV_HIT, 26.3);
    return (_e3 * (1.0 - _e6));
}

float cvs_up_i(float t_42) {
    float _e3 = cv_beat(t_42, 5.6, 6.2);
    float _e6 = cv_beat(t_42, 27.4, 28.4);
    return (_e3 * (1.0 - _e6));
}

float cvs_ci_at(float t_43, float y_6) {
    float _e2 = cvs_col_i(t_43);
    float _e3 = cvs_up_i(t_43);
    return mix(_e2, _e3, smoothstep(257.0, 263.0, y_6));
}

float cvs_top_at(float y_7) {
    return smoothstep(780.0, 560.0, y_7);
}

float cv_k_glow() {
    float _e2 = cv_tune.x;
    return _e2;
}

float cv_k_haze() {
    float _e2 = cv_tune.w;
    return _e2;
}

vec4 cv_sky_soft(CvView v_20) {
    vec3 add_4 = vec3(0.0);
    float keep_1 = 1.0;
    bool local_45 = false;
    vec3 ae = vec3(0.0);
    bool local_46 = false;
    float lb_1 = 0.0;
    float t_74 = v_20.t;
    CvsFight _e8 = cvs_fight(t_74);
    cvs_f = _e8;
    float _e9 = cvs_rift_lit(t_74);
    float _e10 = cvs_pour(t_74);
    float _e11 = cvs_gather(t_74);
    float _e12 = cvs_kick(t_74);
    float _e13 = cvs_recoil(t_74);
    cvs_vh = 0.0;
    float _e17 = cvs_up_i(t_74);
    float _e18 = cv_k_glow();
    cvs_upl = (_e17 * _e18);
    CvsTearAt _e22 = cvs_tear_at(v_20, 0.0, 2.0);
    if ((_e22.z < 100000000.0)) {
        float _e27 = cv_vis(v_20, _e22.z);
        if ((v_20.rd.y > 0.0)) {
            local_45 = (_e22.e < _e22.pf);
        } else {
            local_45 = false;
        }
        bool _e38 = local_45;
        if (_e38) {
            float inside = (smoothstep(_e22.pf, -(_e22.pf), _e22.e) * _e27);
            if ((inside > 0.0)) {
                CvsTearAt _e49 = cvs_tear_at(v_20, CVS_LIP, 2.0);
                float thru = smoothstep(_e49.pf, -(_e49.pf), (_e49.e + 1.5));
                float wl_1 = exp((min(_e22.e, 0.0) / 4.0));
                float _e80 = fvnoise(vec2(((_e22.q.x * 0.35) + (_e22.q.y * 0.2)), ((_e22.q.y * 0.35) - (t_74 * 0.8))));
                vec3 wall = (mix(vec3(0.0672, 0.096, 0.16), (mix(CVS_GLOW, CVS_HOT, 0.5) * 0.75), wl_1) * (0.55 + (0.45 * _e80)));
                if ((thru > 0.0)) {
                    vec3 _e103 = cvs_aether(v_20, _e22.z);
                    ae = (_e103 * mix(0.62, 1.0, smoothstep(0.0, -6.0, _e49.e)));
                }
                vec3 _e112 = add_4;
                float _e113 = cvs_pour(t_74);
                float _e118 = cvs_strain(t_74);
                vec3 _e123 = ae;
                add_4 = (_e112 + (mix((wall * ((0.5 + (0.4 * _e113)) + (0.6 * _e118))), _e123, thru) * inside));
                float _e127 = keep_1;
                keep_1 = (_e127 * (1.0 - inside));
                cvs_vh = (inside * thru);
            }
        }
        float out_5 = (max(_e22.es, 0.0) * (1.0 + (1.5 * _e11)));
        float _e160 = cvs_part(t_74);
        float _e168 = cv_beat(t_74, 0.3, CV_BREAK);
        float g_7 = ((((((exp((-(out_5) / 22.0)) * 0.6) + (exp((-(out_5) / 80.0)) * 0.25)) * smoothstep(-2.0, 2.0, _e22.e)) * _e27) * (0.3 + (0.7 * _e160))) * _e168);
        vec3 _e170 = add_4;
        float _e177 = cvs_strain(t_74);
        float _e196 = cv_beat(t_74, CV_CLOSE, CV_END);
        add_4 = (_e170 + (((((CVS_GLOW * g_7) * ((0.1 + (0.25 * _e10)) + (0.12 * _e177))) * (((1.0 - (0.5 * _e11)) + (0.9 * _e12)) + (0.7 * _e13))) * _e9) * (1.0 - _e196)));
    }
    if ((_e10 > 0.01)) {
        float _e203 = cv_k_haze();
        float _e206 = cv_beat(t_74, CV_MEET, CV_HIT);
        vec4 _e211 = cvs_curtain(v_20, (55.0 + (35.0 * _e206)));
        float vl = mix(1.0, _e9, 0.5);
        vec4 a1_ = vec4((((_e211.xyz * _e10) * _e203) * vl), (1.0 - clamp((((1.0 - _e211.w) * _e10) * _e203), 0.0, 1.0)));
        vec3 _e228 = add_4;
        add_4 = ((_e228 * a1_.w) + a1_.xyz);
        float _e233 = keep_1;
        keep_1 = (_e233 * a1_.w);
        float _e239 = cv_beat(t_74, CV_MEET, CV_HIT);
        float _e247 = cv_beat(t_74, CV_HIT, 28.0);
        float si = (((_e203 * _e10) * (0.6 + (0.6 * _e239))) * (1.0 - (_e247 * 0.8)));
        vec3 _e253 = add_4;
        vec3 _e269 = cvs_shafts(v_20, ((si * (((1.0 - (0.6 * _e11)) + (0.7 * _e12)) + (0.5 * _e13))) * mix(1.0, _e9, 0.6)));
        add_4 = (_e253 + _e269);
    }
    if ((t_74 > 27.0)) {
        local_46 = (t_74 < CV_END);
    } else {
        local_46 = false;
    }
    bool _e278 = local_46;
    if (_e278) {
        vec3 _e279 = add_4;
        vec3 _e280 = cvs_threads(v_20);
        float _e281 = cv_k_glow();
        add_4 = (_e279 + (_e280 * _e281));
    }
    float _e284 = cvs_col_i(t_74);
    float _e285 = cvs_up_i(t_74);
    float _e287 = cv_k_glow();
    float ci0_ = (max(_e284, _e285) * _e287);
    if ((ci0_ > 0.0)) {
        CvsFight F_3 = cvs_f;
        float _e293 = cvs_colfoot(t_74);
        vec2 _e294 = cvs_size(t_74);
        float _e295 = cvs_speed(t_74);
        float L_7 = max((CV_RIFT_Y - _e293), 1.0);
        float Rs = min(16.199999, ((0.8 * _e294.y) + 0.5));
        float _e307 = cvs_charge(t_74);
        float gain = (((1.0 + (0.5 * _e307)) * ((1.0 + (0.45 * F_3.dn)) - (0.2 * F_3.up))) * (1.0 + (0.4 * _e13)));
        vec3 _e327 = add_4;
        vec3 _e329 = cvs_sheath(v_20, _e293, Rs, F_3.ph, _e295);
        float _e330 = cvs_col_i(t_74);
        float _e332 = cv_k_glow();
        add_4 = (_e327 + (((_e329 * _e330) * _e332) * gain));
        vec3 _e337 = cvs_axis_d(v_20, _e293, 780.0);
        float _e339 = cvs_ci_at(t_74, _e337.z);
        float _e340 = cv_k_glow();
        float _e343 = cvs_seen_at(_e337.z);
        float _e346 = cvs_top_at(_e337.z);
        float ci = (((_e339 * _e340) * _e343) * _e346);
        if ((ci > 0.0)) {
            float s_14 = (_e337.z - _e293);
            if ((_e337.x < 40.0)) {
                float _e358 = cvs_front(t_74, _e337.z, _e293);
                lb_1 = _e358;
            }
            float _e360 = cvs_beam_r_at(t_74, s_14, _e294, _e337.z);
            float _e361 = lb_1;
            float _e363 = cvs_beam_i(t_74, s_14, L_7, _e361, _e360, _e337.z);
            float w_17 = min((1.5 * _e360), (((0.8 * _e294.y) + 1.0) + (60.0 * smoothstep(CV_RIFT_Y, 320.0, _e337.z))));
            float tl = ((0.07 * w_17) / (_e337.x + w_17));
            float ff = mix(1.0, smoothstep(-4.0, 20.0, s_14), (0.7 * F_3.on));
            float body = ((tl + (0.18 * exp(((-(_e337.x) * _e337.x) / ((4.0 * w_17) * w_17))))) * ff);
            vec3 _e405 = add_4;
            float _e419 = cv_vis(v_20, _e337.y);
            add_4 = (_e405 + ((((mix(CVS_DEEP, CVS_SHADE, clamp(((0.4 * tl) / max(body, 0.0001)), 0.0, 1.0)) * body) * ci) * _e363) * _e419));
            float lg = (clamp((_e295 / 600.0), 0.0, 1.0) * exp((-(max(s_14, 0.0)) / ((2.0 * _e360) + (0.05 * _e295)))));
            vec3 _e436 = add_4;
            float _e453 = cv_vis(v_20, _e337.y);
            add_4 = (_e436 + (((((CVS_HOT * lg) * 0.3) * exp(((-(_e337.x) * _e337.x) / ((9.0 * _e360) * _e360)))) * ci) * _e453));
            float _e471 = cv_vis(v_20, _e337.y);
            float dens_3 = (((0.5 * exp(((-(_e337.x) * _e337.x) / ((0.8 * w_17) * w_17)))) * min(ci, 1.0)) * _e471);
            vec3 _e473 = add_4;
            add_4 = (_e473 * (1.0 - dens_3));
            float _e477 = keep_1;
            keep_1 = (_e477 * (1.0 - dens_3));
        }
        float _e481 = cvs_up_i(t_74);
        float _e482 = cv_k_glow();
        float _e485 = cvs_vh;
        float si_1 = ((_e481 * _e482) * _e485);
        if ((si_1 > 0.0)) {
            vec2 _e495 = cv_pt(v_20.rd, (v_20.C + vec3(0.0, 780.0, 0.0)));
            float r_25 = (_e495.x / 22.0);
            vec3 _e499 = add_4;
            float _e519 = cvs_charge(t_74);
            add_4 = (_e499 + (((((CVS_HOT * exp(((-(r_25) * r_25) * 0.6))) * 1.2) + (vec3(0.35, 0.294, 0.203) / vec3((1.0 + r_25)))) * si_1) * (1.0 + (0.5 * _e519))));
        }
    }
    vec3 _e526 = add_4;
    float _e529 = keep_1;
    return vec4((_e526 * v_20.fade), mix(1.0, _e529, v_20.fade));
}

vec3 cvs_motes(CvView v_21, float I_1) {
    vec3 add_5 = vec3(0.0);
    int k_10 = 0;
    int j_2 = 0;
    bool local_47 = false;
    vec2 h_12 = v_21.rd.xz;
    float hh_3 = max(dot(h_12, h_12), 1e-6);
    vec2 cxz_1 = v_21.C.xz;
    float b_14 = (dot(cxz_1, h_12) / hh_3);
    float cc_3 = dot(cxz_1, cxz_1);
    float _e15 = cvs_pxa();
    bool loop_init_15 = true;
    while(true) {
        if (!loop_init_15) {
            int _e172 = k_10;
            k_10 = (_e172 + 1);
        }
        loop_init_15 = false;
        int _e18 = k_10;
        if ((_e18 < 3)) {
        } else {
            break;
        }
        {
            int _e21 = k_10;
            int _e27 = k_10;
            float R_9 = ((_e27 == 0) ? 38.0 : ((_e21 == 1) ? 75.0 : 125.0));
            float disc_2 = ((b_14 * b_14) - ((cc_3 - (R_9 * R_9)) / hh_3));
            if ((disc_2 <= 0.0)) {
                continue;
            }
            float sq_2 = sqrt(disc_2);
            j_2 = 0;
            bool loop_init_16 = true;
            while(true) {
                if (!loop_init_16) {
                    int _e169 = j_2;
                    j_2 = (_e169 + 1);
                }
                loop_init_16 = false;
                int _e42 = j_2;
                if ((_e42 < 2)) {
                } else {
                    break;
                }
                {
                    int _e46 = j_2;
                    float tt_4 = (b_14 + ((_e46 == 0) ? -(sq_2) : sq_2));
                    if ((tt_4 <= 0.0)) {
                        continue;
                    }
                    float y_14 = ((v_21.rd.y * tt_4) - v_21.C.y);
                    if (!((y_14 < 5.0))) {
                        local_47 = (y_14 > CV_RIFT_Y);
                    } else {
                        local_47 = true;
                    }
                    bool _e67 = local_47;
                    if (_e67) {
                        continue;
                    }
                    vec2 p_26 = ((v_21.rd.xz * tt_4) - cxz_1);
                    int _e76 = k_10;
                    float arc = ((atan(p_26.y, p_26.x) + (v_21.t * (0.02 + (0.01 * float(_e76))))) * R_9);
                    int _e86 = k_10;
                    vec2 q_15 = vec2(arc, (y_14 + (v_21.t * (4.0 + (1.5 * float(_e86))))));
                    vec2 cell_4 = floor((q_15 / vec2(7.0)));
                    int _e99 = k_10;
                    float _e106 = fh21_((cell_4 + vec2((float(_e99) * 91.0), 3.0)));
                    if ((_e106 < 0.72)) {
                        continue;
                    }
                    vec2 at_2 = (((cell_4 + vec2(0.2)) + (0.6 * vec2(fract((_e106 * 13.7)), fract((_e106 * 71.3))))) * 7.0);
                    float d_19 = length((q_15 - at_2));
                    float rr_1 = max(0.22, ((tt_4 * _e15) * 1.3));
                    float tw = (0.6 + (0.4 * sin(((v_21.t * 3.0) + (_e106 * 40.0)))));
                    float ends_1 = (smoothstep(5.0, 15.0, y_14) * smoothstep(CV_RIFT_Y, 245.0, y_14));
                    vec3 _e149 = add_5;
                    float _e166 = cv_vis(v_21, tt_4);
                    add_5 = (_e149 + (((((mix(CVS_HOT, CVS_GLOW, _e106) * exp(((-(d_19) * d_19) / (rr_1 * rr_1)))) * tw) * ends_1) * ((0.14 / rr_1) + 0.32)) * _e166));
                }
            }
        }
    }
    vec3 _e175 = add_5;
    return (_e175 * I_1);
}

vec3 cvs_flakes(CvView v_22, float t_44) {
    vec3 add_6 = vec3(0.0);
    int k_11 = 0;
    bool local_48 = false;
    bool local_49 = false;
    vec3 _e5 = cvs_tear(t_44);
    vec3 _e8 = cvs_tear((t_44 - 0.2));
    float _e12 = _group_0_binding_4_fs.resolution.x;
    int n_10 = (4 + int((_e12 < 0.0)));
    bool loop_init_17 = true;
    while(true) {
        if (!loop_init_17) {
            int _e199 = k_11;
            k_11 = (_e199 + 1);
        }
        loop_init_17 = false;
        int _e20 = k_11;
        if ((_e20 < n_10)) {
        } else {
            break;
        }
        {
            int _e22 = k_11;
            int _e28 = k_11;
            int _e34 = k_11;
            float dy_3 = ((_e34 < 2) ? ((_e28 == 0) ? 4.0 : 11.0) : ((_e22 == 2) ? -5.0 : -13.0));
            vec3 _e38 = cvs_rift_q_at(v_22, dy_3);
            if ((_e38.z > 100000000.0)) {
                continue;
            }
            vec2 cell_5 = floor((_e38.xy / vec2(3.0)));
            int _e47 = k_11;
            float _e56 = fh21_((cell_5 + vec2(((float(_e47) * 57.0) + 3.0), 11.0)));
            if ((_e56 < 0.74)) {
                continue;
            }
            vec2 p0_ = (((cell_5 + vec2(0.2)) + (0.6 * vec2(fract((_e56 * 13.7)), fract((_e56 * 71.3))))) * 3.0);
            float _e76 = cvs_dbase(p0_, _e5.x, _e5.y);
            float d0_ = (_e76 + _e5.z);
            if (!((d0_ > 22.0))) {
                local_48 = (d0_ < -30.0);
            } else {
                local_48 = true;
            }
            bool _e87 = local_48;
            if (_e87) {
                continue;
            }
            vec2 _e88 = cvs_e(p0_, _e5);
            float age_1 = (-(_e88.x) / 7.0);
            int _e93 = k_11;
            if (!((_e93 == 1))) {
                int _e99 = k_11;
                local_49 = (_e99 == 3);
            } else {
                local_49 = true;
            }
            bool _e103 = local_49;
            float ph_1 = (_e103 ? 0.5 : 0.0);
            float on_2 = (smoothstep((ph_1 - 0.15), (ph_1 + 0.05), age_1) * (1.0 - smoothstep((ph_1 + 0.35), (ph_1 + 0.55), age_1)));
            if ((on_2 <= 0.0)) {
                continue;
            }
            float _e124 = cvs_dbase(p0_, _e8.x, _e8.y);
            float sp_1 = (abs(((_e124 + _e8.z) - d0_)) / 0.2);
            float hot_1 = clamp((sp_1 / 5.0), 0.0, 1.0);
            float an = (_e56 * 40.0);
            vec2 dq = (_e38.xy - p0_);
            vec2 r_26 = vec2(dot(dq, vec2(cos(an), sin(an))), dot(dq, vec2(-(sin(an)), cos(an))));
            float _e149 = cvs_pxa();
            float pf_1 = ((_e38.z * _e149) / max(abs(v_22.rd.y), 0.05));
            vec2 sz_1 = vec2(max(1.7, pf_1), max(0.7, pf_1));
            float f_17 = (exp((-(dot((r_26 / sz_1), (r_26 / sz_1))) * 2.0)) * min(1.0, (1.4 / pf_1)));
            float cool = clamp(age_1, 0.0, 1.0);
            vec3 _e175 = add_6;
            int _e182 = k_11;
            float _e196 = cv_vis(v_22, _e38.z);
            add_6 = (_e175 + (((((mix(CVS_HOT, ((_e182 < 2) ? CVS_GLOW : vec3(0.252, 0.36, 0.6)), cool) * f_17) * on_2) * hot_1) * (1.3 - (0.8 * cool))) * _e196));
        }
    }
    vec3 _e202 = add_6;
    return _e202;
}

vec3 cv_sky_sharp(CvView v_23, vec3 col) {
    vec3 c_17 = vec3(0.0);
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    bool local_55 = false;
    bool local_56 = false;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    bool local_60 = false;
    bool local_61 = false;
    c_17 = col;
    float t_75 = v_23.t;
    CvsFight _e5 = cvs_fight(t_75);
    cvs_f = _e5;
    float _e6 = cvs_veiled(v_23);
    float hid = (1.0 - _e6);
    float _e9 = cvs_gather(t_75);
    float _e10 = cvs_kick(t_75);
    float _e11 = cvs_recoil(t_75);
    if (!(v_23.sky)) {
        vec3 P_8 = (v_23.rel - v_23.C);
        vec2 _e17 = cvs_axis();
        float r_27 = length(P_8.xz);
        float aside = smoothstep(-12.0, 12.0, -(((_e17.x * P_8.z) - (_e17.y * P_8.x))));
        float _e33 = cv_beat(t_75, CV_BREAK, CV_MEET);
        float _e38 = cv_beat(t_75, CV_MEET, 25.7);
        float grow = ((0.35 * _e33) + (0.65 * _e38));
        float _e44 = cv_beat(t_75, CV_HIT, 28.0);
        float _e52 = cv_beat(t_75, CV_CLOSE, CV_END);
        float lit_3 = ((((grow * (1.0 - (0.8 * _e44))) * (1.0 - _e52)) * v_23.fade) * v_23.veil);
        if ((lit_3 > 0.0)) {
            float near = (1.0 / (1.0 + ((r_27 / 70.0) * (r_27 / 70.0))));
            float wide = (1.0 / (1.0 + ((r_27 / 220.0) * (r_27 / 220.0))));
            vec3 tint_5 = (((vec3(1.0, 0.86, 0.64) * near) * (0.3 + (0.7 * aside))) + (((vec3(0.45, 0.62, 1.0) * wide) * (0.25 + (0.5 * aside))) * 0.6));
            vec3 _e103 = c_17;
            c_17 = ((_e103 * (vec3(1.0) + (((tint_5 * lit_3) * CVS_LAND_LIGHT) * 2.0))) + ((((CVS_GLOW * near) * aside) * lit_3) * 0.03));
        }
    }
    float _e122 = cv_beat(t_75, 0.3, 1.5);
    float _e125 = cv_beat(t_75, 38.0, CV_END);
    float open = (_e122 * (1.0 - _e125));
    float _e129 = cvs_strain(t_75);
    float _e143 = cvs_rift_lit(t_75);
    float rimg = (((((1.0 - (0.45 * _e9)) + (1.6 * _e10)) + (1.2 * _e11)) + (1.4 * _e129)) * _e143);
    CvsTearAt _e147 = cvs_tear_at(v_23, 0.0, 1.0);
    if ((_e6 > 0.003)) {
        local_50 = (_e147.z < 100000000.0);
    } else {
        local_50 = false;
    }
    bool _e156 = local_50;
    if (_e156) {
        local_51 = (_e147.e < 30.0);
    } else {
        local_51 = false;
    }
    bool _e163 = local_51;
    if (_e163) {
        local_52 = (_e147.e > -20.0);
    } else {
        local_52 = false;
    }
    bool _e170 = local_52;
    if (_e170) {
        float e_4 = _e147.e;
        float _e179 = cvs_part((t_75 + 0.6));
        float heat_3 = (clamp((abs(_e147.v) / 5.0), 0.0, 1.0) * _e179);
        float _e191 = fvnoise(((_e147.q * 0.22) + vec2((t_75 * 0.35), (-(t_75) * 0.25))));
        float crawl = (0.7 + (0.6 * _e191));
        float w_18 = max((0.55 + (0.9 * heat_3)), (1.2 * _e147.pf));
        float ei = ((e_4 < 0.0) ? (e_4 * 2.5) : e_4);
        float core_1 = exp((-((ei / w_18)) * (ei / w_18)));
        float band = (exp((-(max(e_4, 0.0)) / (2.0 + (5.0 * heat_3)))) * smoothstep((-1.5 * w_18), 0.0, e_4));
        vec2 cell_6 = floor((_e147.q / vec2(1.6)));
        float _e237 = fh21_((cell_6 + vec2(17.0, 3.0)));
        float _e246 = fvnoise(vec2((_e237 * 53.0), (t_75 * (2.0 + (2.0 * _e237)))));
        float emb = ((((step(0.74, _e237) * smoothstep(0.35, 0.9, _e246)) * exp((-(max(e_4, 0.0)) / (2.5 + (3.0 * heat_3))))) * smoothstep(-0.4, 0.6, e_4)) * min(1.0, (1.6 / _e147.pf)));
        float _e285 = cvs_part(t_75);
        float ch = ((smoothstep(0.5, 3.0, e_4) * exp((-(max((e_4 - 3.0), 0.0)) / 9.0))) * clamp((_e285 * 4.0), 0.0, 1.0));
        float _e291 = cv_vis(v_23, _e147.z);
        float lit_4 = (((open * _e291) * _e6) * v_23.fade);
        float I_4 = ((lit_4 * rimg) * crawl);
        vec3 add_7 = (((((CVS_HOT * core_1) * (0.9 + (1.4 * heat_3))) + ((CVS_BODY * band) * (0.25 + (0.65 * heat_3)))) + ((mix(CVS_GLOW, CVS_HOT, _e246) * emb) * (0.6 + (1.2 * heat_3)))) * I_4);
        vec3 _e324 = c_17;
        c_17 = ((_e324 * (1.0 - ((0.55 * ch) * lit_4))) + ((vec3(0.0084, 0.012, 0.02) * ch) * lit_4));
        vec3 _e338 = c_17;
        vec3 _e340 = c_17;
        vec3 _e342 = cvs_shoulder((_e340 + add_7));
        c_17 = mix((_e338 + add_7), _e342, clamp((band * 2.0), 0.0, 1.0));
        if ((heat_3 > 0.02)) {
            local_53 = (e_4 > -12.0);
        } else {
            local_53 = false;
        }
        bool _e354 = local_53;
        if (_e354) {
            local_54 = (e_4 < 6.0);
        } else {
            local_54 = false;
        }
        bool _e360 = local_54;
        if (_e360) {
            vec3 _e361 = c_17;
            vec3 _e362 = cvs_flakes(v_23, t_75);
            c_17 = (_e361 + (_e362 * lit_4));
        }
    }
    float _e367 = cvs_ease(t_75, 8.0, CV_MEET);
    float hw = (((open * (1.0 - (0.9 * _e367))) * _e6) * v_23.fade);
    if ((hw > 0.003)) {
        local_55 = (_e147.z < 100000000.0);
    } else {
        local_55 = false;
    }
    bool _e384 = local_55;
    if (_e384) {
        float _e385 = cvs_hair_len(t_75);
        float dh = length(vec2(max((abs(_e147.q.x) - _e385), 0.0), _e147.q.y));
        if ((dh < 40.0)) {
            float tp = sqrt(clamp((1.0 - ((_e147.q.x / max(_e385, 1.0)) * (_e147.q.x / max(_e385, 1.0)))), 0.0, 1.0));
            float wh = max(((0.25 + (0.6 * _e129)) * (0.3 + (0.7 * tp))), (1.2 * _e147.pf));
            float _e433 = fvnoise(vec2((_e147.q.x * 0.45), (t_75 * 3.0)));
            float ck = (0.6 + ((0.6 * _e433) * (0.5 + _e129)));
            float _e448 = fvnoise(vec2((_e147.q.x * 0.06), (t_75 * 0.7)));
            float cs = (0.8 + (0.4 * _e448));
            float _e493 = cv_vis(v_23, _e147.z);
            vec3 add_8 = (((((((((CVS_HOT * exp((-((dh / wh)) * (dh / wh)))) * 1.4) * ck) + (((CVS_BODY * exp((-(dh) / (2.0 + (5.0 * _e129))))) * 0.35) * cs)) * (0.45 + (1.1 * _e129))) * (0.25 + (0.75 * tp))) * smoothstep(-(_e147.pf), _e147.pf, _e147.e)) * _e493) * hw);
            vec3 _e496 = c_17;
            vec3 _e498 = c_17;
            vec3 _e500 = cvs_shoulder((_e498 + add_8));
            c_17 = mix((_e496 + add_8), _e500, clamp(exp((-(dh) / 3.0)), 0.0, 1.0));
        }
    }
    if ((_e129 > 0.003)) {
        local_56 = (_e6 > 0.003);
    } else {
        local_56 = false;
    }
    bool _e514 = local_56;
    if (_e514) {
        vec3 _e515 = cvs_rift_q(v_23);
        if ((_e515.z < 100000000.0)) {
            vec2 _e519 = cvs_size(t_75);
            vec2 e_5 = vec2((_e515.x / (_e519.x + 30.0)), (_e515.y / (_e519.y + 9.0)));
            float r2_2 = dot(e_5, e_5);
            float gl = ((exp((-(r2_2) * 2.5)) * 0.45) + (exp((-(sqrt(r2_2)) * 2.4)) * 0.16));
            float _e560 = cv_vis(v_23, _e515.z);
            vec3 add_9 = (((((((CVS_GLOW * gl) + ((CVS_HOT * exp((-(r2_2) * 9.0))) * 0.35)) * _e129) * open) * _e560) * _e6) * v_23.fade);
            vec3 _e565 = c_17;
            vec3 _e567 = c_17;
            vec3 _e569 = cvs_shoulder((_e567 + add_9));
            c_17 = mix((_e565 + add_9), _e569, clamp((gl * 2.0), 0.0, 1.0));
        }
    }
    if ((hid > 0.003)) {
        vec3 _e576 = cvs_rift_q(v_23);
        if ((_e576.z < 100000000.0)) {
            vec2 _e580 = cvs_size(t_75);
            vec2 e_6 = vec2((_e576.x / (_e580.x + 50.0)), (_e576.y / (_e580.y + 50.0)));
            float _e602 = cvs_pour(t_75);
            float orbgl_1 = (((exp((-(dot(e_6, e_6)) * 2.0)) * clamp((_e580.x / 40.0), 0.0, 1.0)) * (0.35 + (0.4 * _e602))) * rimg);
            vec3 _e609 = c_17;
            c_17 = (_e609 + (((((CVS_GLOW * orbgl_1) * hid) * 0.45) * open) * v_23.fade));
        }
    }
    float _e619 = cvs_col_i(t_75);
    float _e620 = cvs_up_i(t_75);
    float _e622 = cv_k_glow();
    float ci0_1 = (max(_e619, _e620) * _e622);
    if ((ci0_1 > 0.0)) {
        float _e626 = cvs_colfoot(t_75);
        vec3 _e628 = cvs_axis_d(v_23, _e626, 780.0);
        cvs_vh = 0.0;
        if ((_e628.z > 259.0)) {
            local_57 = (_e147.z < 100000000.0);
        } else {
            local_57 = false;
        }
        bool _e640 = local_57;
        if (_e640) {
            local_58 = (v_23.rd.y > 0.0);
        } else {
            local_58 = false;
        }
        bool _e648 = local_58;
        if (_e648) {
            local_59 = (_e147.e < _e147.pf);
        } else {
            local_59 = false;
        }
        bool _e655 = local_59;
        if (_e655) {
            float _e660 = cvs_pxa();
            local_60 = (_e628.x < (50.0 + ((_e628.y * _e660) * 3.0)));
        } else {
            local_60 = false;
        }
        bool _e668 = local_60;
        if (_e668) {
            CvsTearAt _e671 = cvs_tear_at(v_23, CVS_LIP, 1.0);
            cvs_vh = (smoothstep(_e147.pf, -(_e147.pf), _e147.e) * smoothstep(_e671.pf, -(_e671.pf), (_e671.e + 1.5)));
        }
        float _e687 = cvs_ci_at(t_75, _e628.z);
        float _e688 = cv_k_glow();
        float ci_1 = (_e687 * _e688);
        float _e692 = cvs_pxa();
        if ((_e628.x < (50.0 + ((_e628.y * _e692) * 3.0)))) {
            CvsFight F_4 = cvs_f;
            vec2 _e701 = cvs_size(t_75);
            float L_8 = max((CV_RIFT_Y - _e626), 1.0);
            float _e707 = cvs_front(t_75, _e628.z, _e626);
            float s_15 = (_e628.z - _e626);
            float _e711 = cvs_beam_r_at(t_75, s_15, _e701, _e628.z);
            float _e713 = cvs_pxa();
            float Rp = max(_e711, ((_e628.y * _e713) * 1.5));
            float q_16 = (_e628.x / Rp);
            vec3 side = normalize((vec3(-(v_23.rd.z), 0.0, v_23.rd.x) + vec3(1e-5, 0.0, 0.0)));
            vec3 P_9 = vec3(v_23.C.x, (v_23.C.y + _e628.z), v_23.C.z);
            float lat = (dot(((v_23.rd * _e628.y) - P_9), side) / Rp);
            float _e748 = cvs_speed(t_75);
            float ph_2 = F_4.ph;
            float yy_1 = (_e628.z / (1.0 + (_e748 / 700.0)));
            float _e766 = fvnoise(vec2(((lat * 1.7) + 3.1), ((yy_1 * 0.04) + (ph_2 * 1.2))));
            float _e777 = fvnoise(vec2(((lat * 4.3) + 8.7), ((yy_1 * 0.11) + (ph_2 * 2.3))));
            float wf = (0.38 + (0.22 * F_4.tb));
            float tex = (0.62 + (0.62 * smoothstep((0.3 - (0.06 * F_4.tb)), 0.88, (((1.0 - wf) * _e766) + (wf * _e777)))));
            float _e809 = fvnoise(vec2(((lat * 2.2) + 5.0), ((s_15 * 0.07) + (ph_2 * 1.5))));
            float _e820 = fvnoise(vec2(((lat * 5.1) + 1.7), ((s_15 * 0.16) + (ph_2 * 2.6))));
            float _e826 = cv_kick((t_75 - (max(s_15, 0.0) / 150.0)));
            float kb_1 = (max(_e826, 0.0) * F_4.on);
            float fry = mix(1.0, (smoothstep(0.0, 24.0, (s_15 + (26.0 * (_e809 - 0.5)))) * (1.0 - (((min(kb_1, 1.0) * 0.85) * smoothstep(0.55, 0.3, _e820)) * exp((-(max(s_15, 0.0)) / 40.0))))), F_4.on);
            float _e861 = cvs_top_at(_e628.z);
            float _e863 = cvs_seen_at(_e628.z);
            float top_3 = ((_e861 * _e863) * fry);
            float _e867 = cvs_beam_i(t_75, s_15, L_8, _e707, _e711, _e628.z);
            float _e870 = cv_vis(v_23, _e628.y);
            float I_5 = ((((ci_1 * _e867) * _e870) * v_23.fade) * top_3);
            float body_1 = exp((((-(q_16) * q_16) * q_16) * q_16));
            float heart = exp(((-(q_16) * q_16) * 5.0));
            float sheath = exp(((-(q_16) * q_16) * 0.35));
            vec3 core_2 = ((((((CVS_BODY * body_1) * (0.75 + (0.55 * tex))) * 1.3) + (((CVS_HOT * heart) * (0.55 + (0.45 * tex))) * 1.5)) + ((CVS_DEEP * sheath) * 0.22)) + ((CVS_SHADE * max((sheath - body_1), 0.0)) * 0.1));
            float _e928 = cv_vis(v_23, _e628.y);
            float op = ((((((0.85 * body_1) * min(ci_1, 1.0)) * _e928) * v_23.fade) * top_3) * _e6);
            vec3 _e934 = c_17;
            c_17 = ((_e934 * (1.0 - op)) + ((core_2 * I_5) * _e6));
            vec3 _e941 = c_17;
            c_17 = (_e941 + (((vec3(0.3, 0.25800002, 0.18) * exp((-(_e628.x) / (2.3 * _e711)))) * I_5) * hid));
            vec3 _e956 = c_17;
            vec3 _e957 = c_17;
            vec3 _e958 = cvs_shoulder(_e957);
            c_17 = mix(_e956, _e958, clamp(((2.0 * sheath) * min(ci_1, 1.0)), 0.0, 1.0));
        }
    }
    float _e968 = cv_beat(t_75, CV_BREAK, CV_MEET);
    float _e973 = cv_beat(t_75, CV_HIT, 28.0);
    float _e978 = cv_beat(t_75, 37.0, 44.0);
    float mi = ((0.35 * _e968) + ((0.65 * _e973) * (1.0 - _e978)));
    if ((mi > 0.0)) {
        local_61 = (_e6 > 0.003);
    } else {
        local_61 = false;
    }
    bool _e990 = local_61;
    if (_e990) {
        vec3 _e991 = c_17;
        vec3 _e995 = cvs_motes(v_23, ((mi * v_23.fade) * _e6));
        c_17 = (_e991 + _e995);
    }
    vec3 _e997 = c_17;
    return _e997;
}

float cvg_k_glow() {
    float _e0 = cv_k_glow();
    return _e0;
}

float cv_k_burst() {
    float _e2 = cv_tune.y;
    return _e2;
}

float cvg_k_burst() {
    float _e0 = cv_k_burst();
    return _e0;
}

float cv_k_flash() {
    float _e2 = cv_tune.z;
    return _e2;
}

float cvg_k_flash() {
    float _e0 = cv_k_flash();
    return _e0;
}

float cvg_k_smoke() {
    float _e0 = cv_k_haze();
    return _e0;
}

float cvg_k_haze() {
    float _e0 = cv_k_haze();
    return _e0;
}

vec4 cvg_over(vec4 f_3, vec4 b_6) {
    return vec4((f_3.xyz + (f_3.w * b_6.xyz)), (f_3.w * b_6.w));
}

float cvg_side(vec2 d_3, float w_3) {
    float _e2 = cv_seam();
    return smoothstep(-(w_3), w_3, dot(d_3, vec2(-(sin(_e2)), cos(_e2))));
}

float cvg_px(float t_45) {
    float _e4 = _group_0_binding_4_fs.view_params.w;
    float _e9 = _group_0_binding_4_fs.resolution.w;
    return ((t_45 * _e4) * _e9);
}

vec2 cvg_cyl(vec3 rd_6, vec3 C_1, float R_5, float y0_1, float y1_, float lim) {
    float tn = 0.0;
    float tf = 0.0;
    bool local_62 = false;
    vec2 h_13 = rd_6.xz;
    float a_30 = max(dot(h_13, h_13), 1e-6);
    float b_15 = dot(C_1.xz, h_13);
    float c_35 = (dot(C_1.xz, C_1.xz) - (R_5 * R_5));
    float disc_3 = ((b_15 * b_15) - (a_30 * c_35));
    if ((disc_3 <= 0.0)) {
        return vec2(1.0, 0.0);
    }
    float sq_3 = sqrt(disc_3);
    tn = ((b_15 - sq_3) / a_30);
    tf = ((b_15 + sq_3) / a_30);
    if ((abs(rd_6.y) > 1e-5)) {
        float ta_1 = ((C_1.y + y0_1) / rd_6.y);
        float tb_1 = ((C_1.y + y1_) / rd_6.y);
        float _e44 = tn;
        tn = max(_e44, min(ta_1, tb_1));
        float _e47 = tf;
        tf = min(_e47, max(ta_1, tb_1));
    } else {
        if (!(((C_1.y + y0_1) > 0.0))) {
            local_62 = ((C_1.y + y1_) < 0.0);
        } else {
            local_62 = true;
        }
        bool _e62 = local_62;
        if (_e62) {
            return vec2(1.0, 0.0);
        }
    }
    float _e66 = tn;
    float _e69 = tf;
    return vec2(max(_e66, 0.0), min(_e69, lim));
}

float cvg_collapse(float t_46) {
    if ((t_46 >= CV_HIT)) {
        return 0.0;
    }
    float u_30 = clamp(((t_46 - 25.66) / 0.33), 0.0, 1.0);
    return ((u_30 * u_30) * (3.0 - (2.0 * u_30)));
}

float cvg_col_on(float t_47) {
    float _e3 = cv_beat(t_47, 5.97, 6.12);
    float _e6 = cv_beat(t_47, CV_HIT, 26.25);
    float _e10 = cvg_collapse(t_47);
    return ((_e3 * (1.0 - _e6)) * (1.0 - (0.75 * _e10)));
}

float cvg_strain(float t_48) {
    float u_31 = clamp(((t_48 - 4.5) / 1.5), 0.0, 1.0);
    return (pow(u_31, 2.2) * (1.0 - smoothstep(CV_RED0_, 6.6, t_48)));
}

float cvg_burst(float a_9) {
    if ((a_9 <= 0.0)) {
        return 0.0;
    }
    return (smoothstep(0.0, 0.1, a_9) * exp((-(a_9) / 0.9)));
}

vec4 cvg_gout(float a_10) {
    float aa = max(a_10, 0.0);
    float hj = (96.0 * (1.0 - exp((-(aa) / 0.34))));
    float _e13 = cv_red_top((CV_RED0_ + aa));
    float hf = mix(hj, _e13, smoothstep(0.45, 2.4, aa));
    float rh = ((12.0 + (12.0 * (1.0 - exp((-(aa) / 0.7))))) + (4.0 * aa));
    float hs_1 = ((hj + (5.0 * aa)) + (0.45 * rh));
    return vec4(hj, hf, hs_1, rh);
}

bool cvg_gout_on(float t_49) {
    bool local_63 = false;
    if ((t_49 > 4.4)) {
        local_63 = (t_49 < 13.0);
    } else {
        local_63 = false;
    }
    bool _e8 = local_63;
    return _e8;
}

float cvg_draw(float t_50) {
    float u_32 = clamp(((t_50 - CV_DRAW) / 3.0), 0.0, 1.0);
    return (u_32 * u_32);
}

float cvg_pull(float t_51) {
    float u_33 = clamp(((t_51 - CV_DRAW) / 3.0), 0.0, 1.0);
    return pow(u_33, 2.3);
}

float cvg_clash(float t_52) {
    return (smoothstep(CV_MEET, 13.5, t_52) * (1.0 - smoothstep(25.4, 25.9, t_52)));
}

vec4 cvg_force(float t_53) {
    float _e2 = cvg_f_t;
    if ((t_53 == _e2)) {
        vec4 _e5 = cvg_f_v;
        return _e5;
    }
    cvg_f_t = t_53;
    if ((t_53 <= CV_MEET)) {
        cvg_f_v = vec4(0.0);
        vec4 _e13 = cvg_f_v;
        return _e13;
    }
    float _e14 = cv_kick(t_53);
    float _e15 = cvg_clash(t_53);
    float _e16 = cvg_pull(t_53);
    float held_1 = (1.0 - clamp(_e16, 0.0, 1.0));
    float _e22 = cv_meet_y((t_53 + 0.02));
    float _e25 = cv_meet_y((t_53 - 0.02));
    float vel = ((((_e22 - _e25) / 0.04) * _e15) * held_1);
    float press = (abs(_e14) + (0.3 * tanh((abs(vel) / 25.0))));
    float _e43 = fvnoise(vec2((t_53 * 1.7), 6.3));
    float g_8 = (_e43 - 0.5);
    float win = (clamp(((_e14 + (0.35 * tanh((vel / 15.0)))) + ((0.3 * g_8) * _e15)), -1.0, 1.0) * held_1);
    cvg_f_v = vec4(_e14, press, vel, win);
    vec4 _e63 = cvg_f_v;
    return _e63;
}

float cvg_descent(float t_54) {
    bool local_64 = false;
    float _e2 = cvg_d_t;
    if ((t_54 == _e2)) {
        float _e5 = cvg_d_v;
        return _e5;
    }
    cvg_d_t = t_54;
    cvg_d_v = 0.0;
    if ((t_54 > CV_DRAW)) {
        local_64 = (t_54 < CV_HIT);
    } else {
        local_64 = false;
    }
    bool _e16 = local_64;
    if (_e16) {
        float _e20 = cv_meet_y((t_54 - 0.02));
        float _e23 = cv_meet_y((t_54 + 0.02));
        cvg_d_v = clamp((((_e20 - _e23) / 0.04) / 90.0), 0.0, 1.3);
    }
    float _e33 = cvg_d_v;
    return _e33;
}

float cvg_kick(float t_55) {
    vec4 _e1 = cvg_force(t_55);
    return _e1.x;
}

float cvg_pushed(float t_56, float up, float down) {
    float f_4 = 0.0;
    int i_22 = 0;
    bool loop_init_18 = true;
    while(true) {
        if (!loop_init_18) {
            int _e41 = i_22;
            i_22 = (_e41 + 1);
        }
        loop_init_18 = false;
        int _e7 = i_22;
        if ((_e7 < 6)) {
        } else {
            break;
        }
        {
            int _e10 = i_22;
            float _e11 = cv_surge(_e10);
            float u_34 = (t_56 - _e11);
            if ((u_34 > 0.0)) {
                int _e15 = i_22;
                float _e16 = cv_surge_atk(_e15);
                float x_16 = (u_34 / _e16);
                float _e18 = f_4;
                int _e19 = i_22;
                float _e20 = cv_surge_sign(_e19);
                int _e24 = i_22;
                float _e25 = cv_surge_amp(_e24);
                f_4 = (_e18 + (((((((_e20 > 0.0) ? up : down) * _e25) / 40.0) * 2.7182817) * _e16) * (1.0 - ((1.0 + x_16) * exp(-(x_16))))));
            }
        }
    }
    float _e44 = f_4;
    return _e44;
}

float cvg_red_spd(float t_57) {
    if ((t_57 <= CV_FIRE)) {
        return 0.0;
    }
    if ((t_57 < CV_MEET)) {
        return ((CV_SNAP + (0.96 * pow(((t_57 - CV_FIRE) / 0.5500002), 1.4))) / 1.56);
    }
    return exp((-((t_57 - CV_MEET)) / 0.14));
}

float cvg_flow(float t_58) {
    float f_5 = 0.0;
    float _e7 = fvnoise(vec2((t_58 * 0.9), 3.7));
    float _e11 = cv_launch(t_58);
    f_5 = (((34.0 * t_58) + (20.0 * _e7)) + (45.0 * _e11));
    if ((t_58 > CV_MEET)) {
        float _e18 = f_5;
        float _e32 = cvg_pushed(t_58, 100.0, -22.0);
        float _e34 = cv_wander(t_58);
        f_5 = (((_e18 + (49.0 * (1.0 - exp((-((t_58 - CV_MEET)) / 0.25))))) + _e32) + (0.3 * _e34));
    }
    if ((t_58 > CV_DRAW)) {
        float _e40 = f_5;
        float _e42 = cv_clash_y(CV_DRAW);
        float _e45 = cv_meet_y(min(t_58, CV_HIT));
        f_5 = (_e40 - (0.9 * (_e42 - _e45)));
    }
    float _e50 = f_5;
    return _e50;
}

float cvg_fire(float t_59) {
    float _e3 = cv_beat(t_59, 0.8, CV_BREAK);
    float _e8 = cv_beat(t_59, CV_BREAK, 7.5);
    float _e12 = cv_flare(t_59);
    float _e16 = cvg_draw(t_59);
    float _e22 = cv_beat(t_59, CV_HIT, 26.3);
    float _e26 = cvg_collapse(t_59);
    return ((((((0.25 * _e3) + (0.75 * _e8)) + (0.4 * _e12)) + (0.8 * _e16)) * (1.0 - _e22)) * (1.0 - (0.6 * _e26)));
}

vec2 cvg_feed(float tr_1) {
    float p_19 = 0.0;
    float k_12 = 0.0;
    int i_23 = 0;
    bool local_65 = false;
    float s_16 = (tr_1 - CV_MEET);
    if ((s_16 <= 0.0)) {
        return vec2(0.0);
    }
    bool loop_init_19 = true;
    while(true) {
        if (!loop_init_19) {
            int _e42 = i_23;
            i_23 = (_e42 + 1);
        }
        loop_init_19 = false;
        int _e13 = i_23;
        if ((_e13 < 6)) {
        } else {
            break;
        }
        {
            int _e16 = i_23;
            float _e17 = cv_surge(_e16);
            float u_35 = (tr_1 - _e17);
            if ((u_35 > 0.0)) {
                local_65 = (u_35 < 2.5);
            } else {
                local_65 = false;
            }
            bool _e26 = local_65;
            if (_e26) {
                int _e27 = i_23;
                float _e28 = cv_surge_amp(_e27);
                int _e31 = i_23;
                float _e32 = cv_surge_atk(_e31);
                float _e33 = cv_push(u_35, _e32);
                float q_17 = ((_e28 / 40.0) * _e33);
                float _e35 = p_19;
                p_19 = (_e35 + q_17);
                float _e37 = k_12;
                int _e38 = i_23;
                float _e39 = cv_surge_sign(_e38);
                k_12 = (_e37 + (_e39 * q_17));
            }
        }
    }
    float on_3 = (smoothstep(0.0, 0.3, s_16) * (1.0 - smoothstep(25.55, 25.95, tr_1)));
    float ud = clamp(((tr_1 - CV_DRAW) / 3.0), 0.0, 1.0);
    float dr_1 = (ud * ud);
    float wan = ((0.1 * sin(((1.37 * tr_1) + 0.4))) + (0.07 * sin(((2.83 * tr_1) + 2.1))));
    float _e77 = p_19;
    float f_18 = ((on_3 * (((0.62 + wan) + (0.6 * min(_e77, 1.2))) + (0.55 * dr_1))) + ((1.7 * exp((-(s_16) / 0.28))) * smoothstep(0.0, 0.015, s_16)));
    float _e98 = k_12;
    return vec2(f_18, (clamp((_e98 - (0.9 * dr_1)), -1.0, 1.0) * on_3));
}

vec4 cvg_smoke(CvView v_24, float tc) {
    vec4 front = vec4(0.0, 0.0, 0.0, 1.0);
    vec4 back = vec4(0.0, 0.0, 0.0, 1.0);
    int i_24 = 0;
    vec2 q_6 = vec2(0.0);
    cvg_back = vec4(0.0, 0.0, 0.0, 1.0);
    float t_76 = v_24.t;
    float _e11 = cv_beat(t_76, 5.3, CV_RED0_);
    float _e16 = cv_beat(t_76, 6.3, 8.2);
    float rise_2 = ((0.12 * _e11) + (0.88 * _e16));
    float _e22 = cv_beat(t_76, CV_HIT, 26.6);
    float _e26 = cvg_k_smoke();
    float on_4 = ((rise_2 * (1.0 - _e22)) * _e26);
    if ((on_4 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e35 = cvg_pull(t_76);
    float draw = clamp(_e35, 0.0, 1.0);
    float _e39 = cv_beat(t_76, CV_HIT, 26.6);
    float top_4 = min(((4.0 + (13.0 * (t_76 - CV_BREAK))) + (34.0 * smoothstep(CV_RED0_, 8.2, t_76))), 105.0);
    float _e56 = cvg_burst((t_76 - CV_RED0_));
    float Rb = (104.0 * (1.0 + (2.0 * _e39)));
    vec2 _e67 = cvg_cyl(v_24.rd, v_24.C, Rb, 0.0, top_4, v_24.len);
    if ((_e67.x >= _e67.y)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float dt_3 = ((_e67.y - _e67.x) / float(8));
    vec2 _e83 = v_uv;
    vec4 _e86 = _group_0_binding_4_fs.resolution;
    float _e100 = ign((floor(((_e83 * _e86.xy) * 0.5)) + vec2((fract((t_76 * 7.0)) * 41.0), 0.0)));
    float _e116 = _group_0_binding_4_fs.sun.y;
    float sun_1 = max(_e116, 0.0);
    float _e119 = cvg_fire(t_76);
    vec4 _e120 = cvg_force(t_76);
    float _e121 = cv_meet_y(t_76);
    vec3 km = vec3(0.0, _e121, 0.0);
    vec2 _e133 = cvg_feed(t_76);
    float _e148 = cvg_clash(t_76);
    float _e150 = cvg_k_glow();
    vec3 kl = ((((mix(CVG_GOLD, CVG_FLAME, (0.5 + (0.5 * _e120.w))) * (0.25 + (0.75 * min((1.2 * max((_e133.x - 0.6), 0.0)), 1.5)))) * _e148) * _e150) * 0.25);
    float _e154 = cvg_col_on(t_76);
    float _e155 = cv_red_top(t_76);
    vec2 _e160 = cv_vseg(v_24.rd, v_24.C, 0.0, _e155);
    float dax = _e160.x;
    float thin = (1.0 - ((0.6 * _e154) * (1.0 - smoothstep((0.9 * 18.0), (2.6 * 18.0), dax))));
    float _e181 = cvg_k_glow();
    vec3 cl_c = (((mix(CVG_EMBER, CVG_FLAME, 0.55) * 1.5) * _e154) * _e181);
    bool loop_init_20 = true;
    while(true) {
        if (!loop_init_20) {
            int _e458 = i_24;
            i_24 = (_e458 + 1);
        }
        loop_init_20 = false;
        int _e185 = i_24;
        if ((_e185 < 8)) {
        } else {
            break;
        }
        {
            int _e188 = i_24;
            float tt_5 = (_e67.x + ((float(_e188) + _e100) * dt_3));
            vec3 P_10 = ((v_24.rd * tt_5) - v_24.C);
            float y_15 = P_10.y;
            q_6 = (P_10.xz - ((vec2(0.22, 0.1) * y_15) * (1.0 - draw)));
            float _e209 = cvg_punch;
            float pk_1 = (_e209 * exp((-(max(y_15, 0.0)) / 30.0)));
            vec2 _e217 = q_6;
            q_6 = (_e217 / vec2((((1.0 - (0.45 * draw)) + (2.0 * _e39)) * (1.0 + (0.3 * pk_1)))));
            vec2 _e232 = q_6;
            float r_28 = length(_e232);
            float Rp_1 = (16.0 + (0.5 * y_15));
            float _e239 = q_6.x;
            float _e244 = q_6.y;
            float _e248 = fvnoise3_((vec3(_e239, (y_15 - (t_76 * 4.0)), _e244) * 0.022));
            float _e250 = q_6.x;
            float _e262 = q_6.y;
            float _e269 = ffbm3_(vec3(((_e250 * 0.05) + (_e248 * 1.6)), ((y_15 * 0.045) - (t_76 * 0.28)), ((_e262 * 0.05) - (_e248 * 1.2))));
            float bound = (1.0 - smoothstep((0.62 * Rb), (0.94 * Rb), length(P_10.xz)));
            float rc = length(P_10.xz);
            float sleeve = (1.0 - (_e154 * (1.0 - smoothstep((0.7 * 18.0), (1.5 * 18.0), rc))));
            float dens_4 = (((((((clamp((((1.0 - (r_28 / Rp_1)) * 1.1) + ((_e269 - 0.52) * 2.4)), 0.0, 1.0) * smoothstep(1.0, 10.0, y_15)) * (1.0 - smoothstep((top_4 - 30.0), (top_4 - 2.0), y_15))) * on_4) * bound) * (1.0 - ((0.55 * pk_1) * exp((-(r_28) / 26.0))))) * sleeve) * ((tt_5 < tc) ? thin : 1.0));
            if ((dens_4 <= 0.002)) {
                continue;
            }
            float a_31 = (1.0 - exp(((-(dens_4) * 0.055) * dt_3)));
            float lit_5 = (((0.06 + ((0.5 * sun_1) * clamp(((0.3 + (y_15 / 90.0)) + (_e269 - 0.5)), 0.0, 1.0))) * v_24.day) + 0.015);
            vec3 under_1 = (((CVG_EMBER * ((exp((-(y_15) / 16.0)) * 2.2) + (exp((-(r_28) / 12.0)) * 0.8))) * (0.4 + _e119)) + ((vec3(2.5, 0.95, 0.14999999) * _e56) * exp((-(r_28) / 30.0))));
            vec3 dk = (P_10 - km);
            float inner = ((exp((-(max((rc - 18.0), 0.0)) / 11.0)) * (1.0 - smoothstep((_e155 - 4.0), (_e155 + 12.0), y_15))) * (0.55 + (0.9 * (_e269 - 0.3))));
            vec3 ce_2 = (((((vec3(0.05, 0.022, 0.017) * lit_5) * 3.0) + (under_1 * 0.35)) + (kl / vec3((1.0 + (dot(dk, dk) / 1600.0))))) + (cl_c * max(inner, 0.0)));
            if ((tt_5 < tc)) {
                vec4 _e432 = front;
                float _e435 = front.w;
                float _e440 = front.w;
                front = vec4((_e432.xyz + ((_e435 * ce_2) * a_31)), (_e440 * (1.0 - a_31)));
            } else {
                vec4 _e445 = back;
                float _e448 = back.w;
                float _e453 = back.w;
                back = vec4((_e445.xyz + ((_e448 * ce_2) * a_31)), (_e453 * (1.0 - a_31)));
            }
        }
    }
    vec4 _e462 = back;
    cvg_back = _e462;
    vec4 _e463 = front;
    return _e463;
}

float cvg_q4_(vec4 q_7, float x_6) {
    float u_36 = clamp(x_6, 0.0, 3.0);
    return dot(q_7, max(vec4(0.0), (vec4(1.0) - abs((vec4(u_36) - vec4(0.0, 1.0, 2.0, 3.0))))));
}

vec4 cvg_column(CvView v_25) {
    vec4 go = vec4(0.0);
    float glife = 0.0;
    float hlife = 0.0;
    bool local_66 = false;
    bool local_67 = false;
    vec4 acc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    vec4 kup = vec4(0.0);
    vec4 kdn = vec4(0.0);
    int i_25 = 0;
    float dens = 0.0;
    float heat = 0.0;
    float under = 0.0;
    float gh = 0.0;
    float gd = 0.0;
    bool local_68 = false;
    bool local_69 = false;
    vec3 ce = vec3(0.0);
    float t_77 = v_25.t;
    float _e2 = cvg_col_on(t_77);
    float _e3 = cv_red_top(t_77);
    float top_5 = max(_e3, 1.0);
    vec2 _e9 = cv_vseg(v_25.rd, v_25.C, 0.0, top_5);
    cvg_col_t = _e9.y;
    cvg_punch = 0.0;
    float ea = (t_77 - CV_RED0_);
    float _e16 = cvg_strain(t_77);
    bool _e24 = cvg_gout_on(t_77);
    if (_e24) {
        local_66 = (ea > 0.0);
    } else {
        local_66 = false;
    }
    bool _e30 = local_66;
    if (_e30) {
        vec4 _e31 = cvg_gout(ea);
        go = _e31;
        glife = (1.0 - smoothstep(1.4, 3.8, ea));
        hlife = (smoothstep(0.0, 0.25, ea) * (1.0 - smoothstep(2.2, 5.5, ea)));
    }
    if ((_e2 <= 0.0)) {
        local_67 = (_e16 <= 0.0);
    } else {
        local_67 = false;
    }
    bool _e53 = local_67;
    if (_e53) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e59 = cvg_pull(t_77);
    float _e60 = cvg_clash(t_77);
    vec4 _e61 = cvg_force(t_77);
    float driven = (max(-(_e61.x), 0.0) * _e60);
    float _e67 = cvg_descent(t_77);
    cvg_punch = max(driven, (_e67 * (1.0 - smoothstep(25.0, 100.0, top_5))));
    float _e78 = cv_beat(t_77, CV_CROUCH, CV_FIRE);
    float fount = (1.0 - _e78);
    float _e81 = cvg_red_spd(t_77);
    float _e84 = cv_beat(t_77, CV_CROUCH, CV_FIRE);
    float _e87 = cv_beat(t_77, CV_FIRE, 12.7);
    float gather = (_e84 * (1.0 - _e87));
    float _e97 = fvnoise(vec2((t_77 * 1.5), 8.1));
    float topv = (top_5 * (1.0 + ((fount * 0.3) * (_e97 - 0.42))));
    float _e108 = fvnoise(vec2((t_77 * 0.35), 5.1));
    float drift_2 = (1.0 + ((0.04 * (_e108 - 0.5)) * _e60));
    float R0_ = ((18.0 * drift_2) * (1.0 - (0.5 * _e59)));
    float _e128 = go.w;
    float _e135 = hlife;
    float Rb_1 = max(((R0_ * 3.2) + 6.0), ((((_e128 / 0.85) + 8.0) / 0.72) * step(0.0, (_e135 - 0.0001))));
    float _e151 = go.z;
    float _e153 = go.w;
    float _e157 = glife;
    float _e158 = hlife;
    vec2 _e167 = cvg_cyl(v_25.rd, v_25.C, Rb_1, -2.0, max((topv + (R0_ * mix(1.0, 2.4, fount))), ((_e151 + (1.15 * _e153)) * step(0.0, ((_e157 + _e158) - 0.0001)))), v_25.len);
    if ((_e167.x >= _e167.y)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e179 = _group_0_binding_4_fs.resolution.x;
    int N = (14 + int((_e179 < 0.0)));
    float dt_4 = ((_e167.y - _e167.x) / float(N));
    vec2 _e191 = v_uv;
    vec4 _e194 = _group_0_binding_4_fs.resolution;
    float _e208 = ign((floor(((_e191 * _e194.xy) * 0.5)) + vec2(0.0, (fract((t_77 * 5.0)) * 29.0))));
    float _e209 = cvg_flow(t_77);
    float spin = (t_77 * 1.6);
    float _e218 = cvg_burst(ea);
    float _e233 = cvg_k_glow();
    float bright0_ = ((((((0.85 + (0.45 * _e59)) + (0.25 * gather)) + (0.35 * _e67)) + (0.5 * _e218)) * _e2) * _e233);
    if ((_e60 > 0.0)) {
        float _e243 = cv_kick(t_77);
        float _e246 = cv_kick((t_77 + 0.2));
        float _e249 = cv_kick((t_77 + 0.4));
        float _e252 = cv_kick((t_77 + 0.6));
        kup = vec4(_e243, _e246, _e249, _e252);
        float _e255 = kup.x;
        float _e258 = cv_kick((t_77 - 0.12));
        float _e261 = cv_kick((t_77 - 0.24));
        float _e264 = cv_kick((t_77 - 0.36));
        kdn = vec4(_e255, _e258, _e261, _e264);
    }
    vec3 soot = (CVG_SOOT * (0.35 + (0.65 * v_25.day)));
    float lead_l = (10.0 + (30.0 * _e81));
    float cin = ((ea <= 0.0) ? 0.0 : 1.0);
    float th_r = (2.4 * (1.0 - exp((-(max(ea, 0.0)) / 1.1))));
    vec2 rcs = vec2(cos(th_r), sin(th_r));
    bool loop_init_21 = true;
    while(true) {
        if (!loop_init_21) {
            int _e959 = i_25;
            i_25 = (_e959 + 1);
        }
        loop_init_21 = false;
        int _e297 = i_25;
        if ((_e297 < N)) {
        } else {
            break;
        }
        {
            int _e300 = i_25;
            float tt_6 = (_e167.x + ((float(_e300) + _e208) * dt_4));
            vec3 P_11 = ((v_25.rd * tt_6) - v_25.C);
            float y_16 = P_11.y;
            float h_14 = clamp((y_16 / topv), 0.0, 1.0);
            float rp = length(P_11.xz);
            float bound_1 = (1.0 - smoothstep((0.72 * Rb_1), (0.95 * Rb_1), rp));
            if ((bound_1 <= 0.0)) {
                continue;
            }
            float dtop = max((topv - y_16), 0.0);
            vec4 _e326 = kup;
            float _e329 = cvg_q4_(_e326, (dtop / 52.0));
            float drv = (max(_e329, 0.0) * _e60);
            vec4 _e333 = kdn;
            float _e336 = cvg_q4_(_e333, (dtop / 20.4));
            float dvn = (max(-(_e336), 0.0) * _e60);
            float turb = ((0.9 + (0.6 * min((drv + dvn), 1.5))) + (0.5 * _e67));
            float _e357 = cvg_k_glow();
            float bright = (bright0_ + ((((0.35 * drv) - (0.1 * dvn)) * _e2) * _e357));
            float yy_2 = (y_16 - _e209);
            float tw_1 = ((y_16 * 0.05) - spin);
            vec2 cs_1 = vec2(cos(tw_1), sin(tw_1));
            vec2 q_18 = (vec2(((P_11.x * cs_1.x) - (P_11.z * cs_1.y)), ((P_11.x * cs_1.y) + (P_11.z * cs_1.x))) / vec2(R0_));
            float _e393 = ffbm3_(vec3((q_18.x * 1.7), (yy_2 * 0.05), (q_18.y * 1.7)));
            float _e406 = fvnoise3_(vec3(((q_18.x * 4.6) + (_e393 * 1.5)), (yy_2 * 0.17), (q_18.y * 4.6)));
            float lead_1 = (_e81 * exp((-(max((topv - y_16), 0.0)) / lead_l)));
            float foot_1 = (1.0 + (0.7 * exp((-(max(y_16, 0.0)) / 7.0))));
            float bill = mix(1.0, (0.75 + (0.5 * h_14)), fount);
            float R_10 = (((R0_ * foot_1) * bill) * (1.0 + (0.12 * lead_1)));
            float rr_2 = (rp / R_10);
            float ke = (_e60 * (1.0 - fount));
            float lick = (((_e393 - 0.5) * R0_) * mix(mix(0.6, 2.2, fount), 1.2, ke));
            float endf = (1.0 - smoothstep((topv - (R0_ * mix(0.5, 0.9, ke))), (topv + (R0_ * mix(mix(0.3, 1.0, fount), 0.1, ke))), (y_16 + lick)));
            float solid = smoothstep(0.62, 0.3, rr_2);
            dens = ((((clamp((((((1.0 - rr_2) * 1.8) + ((_e393 - 0.5) * mix(2.1, 0.8, solid))) + (((_e406 - 0.5) * turb) * mix(1.0, 0.35, solid))) + (1.2 * solid)), 0.0, 1.0) * endf) * smoothstep(-2.0, 1.5, y_16)) * bound_1) * cin);
            if ((ea < 1.0)) {
                float _e502 = dens;
                float _e504 = go.x;
                float _e508 = go.x;
                dens = (_e502 * smoothstep((_e504 + 2.0), (_e508 - 6.0), y_16));
            }
            float vein = (smoothstep(0.42, 0.26, _e406) * smoothstep(0.45, 0.8, rr_2));
            float pile_1 = ((dvn + (0.9 * _e67)) * exp((-(dtop) / 24.0)));
            heat = clamp((((((((((((1.55 - (rr_2 * 1.3)) + ((_e393 - 0.5) * 1.0)) + ((_e406 - 0.5) * 0.4)) - ((0.45 * h_14) * fount)) + (0.3 * gather)) + (0.18 * _e59)) + (0.15 * drv)) - (0.08 * dvn)) + (0.45 * lead_1)) + (0.4 * pile_1)) - (0.65 * vein)), 0.0, 1.0);
            if ((_e16 > 0.0)) {
                float sw = (((_e16 * exp((-(pow((rp / (6.0 + (8.0 * _e16))), 2.0)) - pow((max(y_16, 0.0) / (3.0 + (12.0 * _e16))), 2.0)))) * (0.6 + (0.8 * _e406))) * bound_1);
                vec4 _e597 = acc_1;
                float _e600 = acc_1.w;
                float _e613 = acc_1.w;
                acc_1 = vec4((_e597.xyz + ((((_e600 * mix(CVG_ORANGE, CVG_MOLTEN, _e16)) * sw) * 0.08) * min(dt_4, 8.0))), _e613);
            }
            under = 0.0;
            float _e617 = glife;
            float _e618 = hlife;
            if (((_e617 + _e618) > 0.0)) {
                float _e623 = go.x;
                float rs_3 = ((R0_ * (0.75 + (0.6 * clamp((y_16 / max(_e623, 1.0)), 0.0, 1.0)))) * (1.0 + (0.3 * ea)));
                float ls = (((_e393 - 0.5) * R0_) * 1.4);
                float _e660 = go.x;
                float _e664 = go.x;
                float _e670 = glife;
                float gs = (((clamp(((((1.0 - (rp / rs_3)) * 1.7) + ((_e393 - 0.5) * 1.6)) + ((_e406 - 0.5) * 0.8)), 0.0, 1.0) * smoothstep((_e660 + 3.0), (_e664 - 8.0), (y_16 + ls))) * _e670) * smoothstep(-2.0, 1.0, y_16));
                gh = 0.0;
                gd = gs;
                float _e680 = go.z;
                float _e682 = go.w;
                float yc = (_e680 - (0.55 * _e682));
                float cy = (y_16 - yc);
                float _e687 = hlife;
                if ((_e687 > 0.0)) {
                    float _e694 = go.w;
                    local_68 = (abs(cy) < (1.4 * _e694));
                } else {
                    local_68 = false;
                }
                bool _e699 = local_68;
                if (_e699) {
                    float _e703 = go.w;
                    local_69 = (rp < (1.35 * _e703));
                } else {
                    local_69 = false;
                }
                bool _e708 = local_69;
                if (_e708) {
                    float _e710 = go.w;
                    float cx = (rp - (0.5 * _e710));
                    float rx = ((cx * rcs.x) + (cy * rcs.y));
                    float ry = ((-(cx) * rcs.y) + (cy * rcs.x));
                    vec2 dir_2 = (P_11.xz / vec2(max(rp, 0.001)));
                    float _e732 = go.w;
                    float _e742 = go.w;
                    vec3 Q = vec3((dir_2.x * (rx + (0.5 * _e732))), (ry - (ea * 4.0)), (dir_2.y * (rx + (0.5 * _e742))));
                    float _e755 = ffbm3_(((Q * 0.075) + vec3(3.1, 0.0, 1.7)));
                    float _e763 = go.w;
                    float hd = (length(vec2((rp * 0.85), (cy * 1.05))) / _e763);
                    float _e775 = hlife;
                    float dh_1 = (((clamp((((1.0 - hd) * 2.2) + ((_e755 - 0.5) * 2.6)), 0.0, 1.0) * _e775) * mix(1.0, 0.3, smoothstep(1.2, 4.5, ea))) * bound_1);
                    float hh_4 = ((0.95 * exp((-(ea) / 0.45))) * clamp(((1.3 - hd) + (_e755 - 0.5)), 0.0, 1.0));
                    float _e798 = gh;
                    float _e799 = gd;
                    gh = ((dh_1 > _e799) ? hh_4 : _e798);
                    float _e802 = gd;
                    gd = max(_e802, dh_1);
                }
                float _e816 = go.y;
                float _e820 = go.y;
                float sh_4 = ((clamp(((1.45 - ((rp / rs_3) * 1.1)) + ((_e393 - 0.5) * 0.9)), 0.0, 1.0) * smoothstep((_e816 + 6.0), (_e820 - 10.0), y_16)) * (0.6 + (0.4 * exp((-(ea) / 1.2)))));
                float _e834 = gh;
                float _e835 = gd;
                gh = ((gs >= _e835) ? sh_4 : _e834);
                float _e838 = gd;
                float _e845 = go.y;
                float _e854 = gh;
                under = (((_e838 * (0.3 + (1.6 * _e218))) * exp((-(max((y_16 - _e845), 0.0)) / 24.0))) * (1.0 - smoothstep(0.3, 0.6, _e854)));
                float _e861 = heat;
                float _e862 = dens;
                float _e864 = gh;
                float _e865 = gd;
                float _e868 = dens;
                float _e869 = gd;
                heat = (((_e861 * _e862) + (_e864 * _e865)) / max((_e868 + _e869), 0.0001));
                float _e874 = dens;
                float _e875 = gd;
                dens = max(_e874, _e875);
            }
            float _e877 = dens;
            if ((_e877 <= 0.002)) {
                continue;
            }
            float _e881 = heat;
            ce = mix(soot, CVG_DEEP, smoothstep(0.08, 0.3, _e881));
            vec3 _e887 = ce;
            float _e889 = heat;
            ce = mix(_e887, CVG_ORANGE, smoothstep(0.3, 0.58, _e889));
            vec3 _e894 = ce;
            float _e896 = heat;
            ce = mix(_e894, CVG_MOLTEN, smoothstep(0.62, 0.9, _e896));
            vec3 _e901 = ce;
            float _e903 = heat;
            ce = mix(_e901, CVG_HOTCORE, ((smoothstep(0.9, 1.0, _e903) * smoothstep(0.42, 0.15, rr_2)) * (1.0 - ((0.6 * fount) * h_14))));
            vec3 _e918 = ce;
            float _e919 = heat;
            float _e927 = under;
            float _e931 = cvg_k_glow();
            ce = ((_e918 * mix(1.0, bright, smoothstep(0.1, 0.4, _e919))) + (((CVG_EMBER * _e927) * 0.5) * _e931));
            float _e934 = dens;
            float _e936 = heat;
            float a_32 = (1.0 - exp(((-(_e934) * mix(0.55, 0.36, _e936)) * dt_4)));
            vec4 _e945 = acc_1;
            float _e948 = acc_1.w;
            vec3 _e949 = ce;
            float _e954 = acc_1.w;
            acc_1 = vec4((_e945.xyz + ((_e948 * _e949) * a_32)), (_e954 * (1.0 - a_32)));
        }
    }
    vec4 _e962 = acc_1;
    return _e962;
}

float cvg_ej_age(float r_4) {
    return (-0.8 * log((1.0 - min((r_4 / CVG_EJ_REACH), 0.985))));
}

float cvg_knot_r(float t_60) {
    float _e1 = cv_since_meet(t_60);
    if ((_e1 <= 0.0)) {
        return 0.5;
    }
    float _e5 = cvg_pull(t_60);
    float _e19 = cvg_collapse(t_60);
    return max((((17.0 * (1.0 - (0.3 * _e5))) * (1.0 - exp((-(_e1) / 0.05)))) * (1.0 - (0.94 * _e19))), 0.5);
}

float cvg_wk(float t_61) {
    vec4 _e1 = cvg_force(t_61);
    float _e3 = cvg_descent(t_61);
    return clamp((_e1.w - (0.9 * _e3)), -1.0, 1.0);
}

vec4 cvg_overlap(CvView v_26, vec3 M, float Ro, float fnow, float pull) {
    vec4 acc_2 = vec4(0.0, 0.0, 0.0, 1.0);
    int i_26 = 0;
    float fF = 0.0;
    float fL = 0.0;
    vec3 ce_1 = vec3(0.0);
    float t_78 = v_26.t;
    vec2 _e17 = cvg_cyl(v_26.rd, M, (1.6 * Ro), -((CVG_BLADE + 16.0)), (CVG_TONGUE + 16.0), v_26.len);
    if ((_e17.x >= _e17.y)) {
        vec4 _e27 = acc_2;
        return _e27;
    }
    float _e31 = _group_0_binding_4_fs.resolution.x;
    int N_1 = (7 + int((_e31 < 0.0)));
    float dt_5 = ((_e17.y - _e17.x) / float(N_1));
    vec2 _e43 = v_uv;
    vec4 _e46 = _group_0_binding_4_fs.resolution;
    float _e60 = ign((floor(((_e43 * _e46.xy) * 0.5)) + vec2((fract((t_78 * 3.0)) * 17.0), 5.0)));
    float _e61 = cvg_flow(t_78);
    float flf = (0.08 * _e61);
    float _e68 = cvg_pushed(t_78, -0.6, 2.0);
    float fll = (((2.4 * t_78) + _e68) + (3.0 * pull));
    bool loop_init_22 = true;
    while(true) {
        if (!loop_init_22) {
            int _e360 = i_26;
            i_26 = (_e360 + 1);
        }
        loop_init_22 = false;
        int _e75 = i_26;
        if ((_e75 < N_1)) {
        } else {
            break;
        }
        {
            int _e78 = i_26;
            float tt_7 = (_e17.x + ((float(_e78) + _e60) * dt_5));
            vec3 p_27 = ((v_26.rd * tt_7) - M);
            float r_29 = length(p_27.xz);
            float rr_3 = (r_29 / Ro);
            if ((rr_3 > 1.3)) {
                continue;
            }
            float _e102 = fvnoise3_(vec3((p_27.x * 0.1), ((p_27.y * 0.06) - flf), (p_27.z * 0.1)));
            float _e120 = fvnoise3_(vec3(((p_27.x * 0.21) + 5.3), ((p_27.y * 0.13) - (1.7 * flf)), ((p_27.z * 0.21) + 7.1)));
            float nf = ((0.62 * _e102) + (0.38 * _e120));
            float _e137 = fvnoise3_(vec3((p_27.x * 0.22), ((p_27.y * 0.035) + fll), (p_27.z * 0.22)));
            vec2 _e143 = cvg_feed((t_78 - (abs(p_27.y) / CVG_COL_V)));
            float lf = max(-(_e143.y), 0.0);
            float ll = max(_e143.y, 0.0);
            float topF = (CVG_TONGUE * ((1.9 * nf) - 0.45));
            fF = ((smoothstep((topF + 2.0), (topF - 5.0), p_27.y) * smoothstep(-((CVG_BLADE + 16.0)), -6.0, p_27.y)) * smoothstep(1.25, (0.45 + (0.25 * nf)), rr_3));
            float _e177 = fF;
            fF = (_e177 * clamp(((1.0 - ((lf * 1.6) * smoothstep(0.55, 0.3, nf))) - (0.3 * lf)), 0.0, 1.0));
            float botL = (-(CVG_BLADE) * ((1.9 * _e137) - 0.45));
            fL = ((smoothstep((botL - 2.0), (botL + 5.0), p_27.y) * smoothstep((CVG_TONGUE + 16.0), 5.0, p_27.y)) * smoothstep(1.1, (0.3 + (0.3 * _e137)), rr_3));
            float _e217 = fL;
            fL = (_e217 * clamp(((1.0 - ((ll * 1.6) * smoothstep(0.55, 0.3, _e137))) - (0.3 * ll)), 0.0, 1.0));
            float _e231 = fF;
            float _e234 = fL;
            float dens_5 = ((_e231 * 1.9) + (_e234 * 1.4));
            if ((dens_5 <= 0.003)) {
                continue;
            }
            vec3 fr = (mix(vec3(0.192, 0.015000001, 0.0048), mix(CVG_KFIRE, vec3(1.3875, 0.45000002, 0.082499996), smoothstep(0.55, 0.8, nf)), smoothstep(0.32, 0.55, nf)) * (1.0 + (0.5 * ll)));
            vec3 lt = ((mix(vec3(0.275, 0.36, 0.5), mix(vec3(0.85, 0.765, 0.61200005), vec3(0.9215, 0.91199994, 0.8835), smoothstep(0.6, 0.85, _e137)), smoothstep(0.2, 0.5, _e137)) * 0.8) * (1.0 + (0.5 * lf)));
            float _e289 = fF;
            float _e293 = fL;
            ce_1 = ((((fr * _e289) * 1.9) + ((lt * _e293) * 1.4)) / vec3(dens_5));
            float _e301 = fF;
            float _e302 = fL;
            float hot_2 = (clamp(((_e301 * _e302) * 2.2), 0.0, 1.0) * ((0.45 + (0.3 * _e143.x)) + (0.5 * pull)));
            vec3 _e316 = ce_1;
            ce_1 = ((_e316 + (mix(vec3(1.11, 0.36, 0.066), vec3(0.8, 0.71999997, 0.57600003), (0.5 + (0.4 * (_e137 - nf)))) * hot_2)) * (0.7 + (0.35 * _e143.x)));
            float a_33 = (1.0 - exp(((-(dens_5) * 0.13) * dt_5)));
            vec4 _e346 = acc_2;
            float _e349 = acc_2.w;
            vec3 _e350 = ce_1;
            float _e355 = acc_2.w;
            acc_2 = vec4((_e346.xyz + ((_e349 * _e350) * a_33)), (_e355 * (1.0 - a_33)));
        }
    }
    vec4 _e363 = acc_2;
    return _e363;
}

float cvg_layer(float y_8, float hy, float w_4) {
    float k_37 = (1.2 / w_4);
    return (((0.886 * w_4) * (tanh((k_37 * (y_8 + hy))) - tanh((k_37 * (y_8 - hy))))) / (2.0 * hy));
}

vec4 cvg_spray_soft(CvView v_27, vec3 M_1, float Ro_1, float tc_1) {
    vec4 acc_3 = vec4(0.0, 0.0, 0.0, 1.0);
    vec4 bk = vec4(0.0, 0.0, 0.0, 1.0);
    int i_27 = 0;
    float jet = 0.0;
    bool local_70 = false;
    float t_79 = v_27.t;
    vec2 _e10 = cvg_cyl(v_27.rd, M_1, CVG_SPRAY_RB, -(20.0), 20.0, v_27.len);
    vec4 _e24 = bk;
    cvg_spray_back = _e24;
    if ((_e10.x >= _e10.y)) {
        vec4 _e28 = acc_3;
        return _e28;
    }
    float _e32 = _group_0_binding_4_fs.resolution.x;
    int N_2 = (7 + int((_e32 < 0.0)));
    float dt_6 = ((_e10.y - _e10.x) / float(N_2));
    vec2 _e44 = v_uv;
    vec4 _e47 = _group_0_binding_4_fs.resolution;
    float _e61 = ign((floor(((_e44 * _e47.xy) * 0.5)) + vec2(5.0, (fract((t_79 * 3.0)) * 23.0))));
    float hy_2 = max(((0.5 * dt_6) * abs(v_27.rd.y)), 0.001);
    bool loop_init_23 = true;
    while(true) {
        if (!loop_init_23) {
            int _e450 = i_27;
            i_27 = (_e450 + 1);
        }
        loop_init_23 = false;
        int _e72 = i_27;
        if ((_e72 < N_2)) {
        } else {
            break;
        }
        {
            int _e75 = i_27;
            float tt_8 = (_e10.x + ((float(_e75) + _e61) * dt_6));
            vec3 p_28 = ((v_27.rd * tt_8) - M_1);
            float r_30 = length(p_28.xz);
            vec2 d_20 = (p_28.xz / vec2(max(r_30, 0.001)));
            float _e90 = cvg_ej_age(r_30);
            float tr_4 = (t_79 - _e90);
            vec2 _e92 = cvg_feed(tr_4);
            float aj = (-0.9 * log((1.0 - min((r_30 / CVG_JET_REACH), 0.985))));
            float trj = (t_79 - aj);
            float sl_3 = floor((trj / 1.2));
            jet = 0.0;
            float _e110 = fh21_(vec2(sl_3, 41.0));
            if ((_e110 < 0.65)) {
                float _e117 = fh21_(vec2(sl_3, 43.0));
                float t0_5 = (((sl_3 + 0.1) + (0.5 * _e117)) * 1.2);
                float _e125 = fh21_(vec2(sl_3, 47.0));
                float du = (0.22 + (0.3 * _e125));
                float _e133 = fh21_(vec2(sl_3, 53.0));
                float ang_6 = (TAU * _e133);
                float wj = (smoothstep(t0_5, (t0_5 + 0.05), trj) * (1.0 - smoothstep(((t0_5 + du) - 0.08), (t0_5 + du), trj)));
                vec2 _e163 = cvg_feed(trj);
                jet = (((wj * exp((-((1.0 - dot(d_20, vec2(cos(ang_6), sin(ang_6))))) / 0.0035))) * (1.0 - smoothstep(0.45, 0.85, aj))) * min(_e163.x, 1.0));
            }
            if ((_e92.x <= 0.002)) {
                float _e173 = jet;
                local_70 = (_e173 <= 0.002);
            } else {
                local_70 = false;
            }
            bool _e177 = local_70;
            if (_e177) {
                continue;
            }
            float _e189 = fvnoise(((d_20 * 2.3) + vec2(((tr_4 * 1.1) + 7.0), (-(tr_4) * 0.9))));
            float th_5 = (1.8 + (0.1 * r_30));
            float dy_4 = (p_28.y - (((_e189 - 0.5) * th_5) * 1.3));
            float wa = (0.9 * (_e189 - 0.5));
            vec2 dw = ((d_20 * cos(wa)) + (vec2(-(d_20.y), d_20.x) * sin(wa)));
            float _e224 = fvnoise(((d_20 * 0.75) + vec2(((tr_4 * 0.6) + 11.0), (tr_4 * 0.45))));
            float gust = (0.2 + (2.1 * smoothstep(0.3, 0.85, _e224)));
            float _e237 = fvnoise3_(vec3((dw * 22.0), (tr_4 * 1.6)));
            float _e247 = fvnoise3_(vec3(((dw * 4.5) + vec2(31.0, 7.0)), (tr_4 * 3.2)));
            float brk = (0.3 + (0.25 * smoothstep(0.2, 1.15, _e90)));
            float tr_k = clamp(((_e247 - brk) * 2.6), 0.0, 1.0);
            float stF = smoothstep(0.42, 0.75, _e237);
            float stL = smoothstep(0.58, 0.25, _e237);
            float lift_2 = ((4.0 * _e90) * _e90);
            float w_19 = (0.75 * th_5);
            float yF = ((dy_4 + (0.45 * th_5)) - lift_2);
            float yL = ((dy_4 - (0.45 * th_5)) + lift_2);
            float _e278 = cvg_layer(yF, hy_2, w_19);
            float _e279 = cvg_layer(yL, hy_2, w_19);
            float _e280 = cvg_layer(dy_4, hy_2, w_19);
            float amt = (((((2.4 * (0.55 + (0.45 * min(_e92.x, 1.8)))) * gust) * tr_k) * (1.0 - smoothstep(0.65, 1.2, _e90))) * smoothstep((0.3 * Ro_1), (1.1 * Ro_1), r_30));
            float dF = (((amt * _e278) * stF) * ((1.0 + (0.6 * max(_e92.y, 0.0))) - (0.3 * max(-(_e92.y), 0.0))));
            float dL = (((amt * _e279) * stL) * ((1.0 + (0.6 * max(-(_e92.y), 0.0))) - (0.3 * max(_e92.y, 0.0))));
            float _e338 = jet;
            float dJ = (((_e338 * _e280) * (0.4 + (0.8 * _e247))) * 1.6);
            float dens_6 = ((dF + dL) + dJ);
            if ((dens_6 <= 0.003)) {
                continue;
            }
            float hc = (1.0 + (0.3 * exp((-(r_30) / (0.7 * Ro_1)))));
            vec3 cF = ((mix(CVG_KFIRE, vec3(1.48, 0.48000002, 0.088), _e247) * hc) * 1.3);
            vec3 cL = ((mix(CVG_KGOLD, CVG_PEARL, _e247) * hc) * 1.15);
            float _e377 = fh21_(vec2(sl_3, 59.0));
            vec3 cJ = (((_e377 < 0.5) ? cF : cL) * 1.3);
            float _e395 = jet;
            vec3 ce_3 = ((((((cF * dF) + (cL * dL)) + (cJ * dJ)) / vec3(dens_6)) * ((0.35 + (0.65 * _e92.x)) + (0.5 * _e395))) * (0.5 + (0.5 * exp((-(_e90) / 0.8)))));
            float em = (1.0 - exp(((-(dens_6) * 0.3) * dt_6)));
            float al_1 = (1.0 - exp(((-(dens_6) * 0.1) * dt_6)));
            if ((tt_8 < tc_1)) {
                vec4 _e424 = acc_3;
                float _e427 = acc_3.w;
                float _e432 = acc_3.w;
                acc_3 = vec4((_e424.xyz + ((_e427 * ce_3) * em)), (_e432 * (1.0 - al_1)));
            } else {
                vec4 _e437 = bk;
                float _e440 = bk.w;
                float _e445 = bk.w;
                bk = vec4((_e437.xyz + ((_e440 * ce_3) * em)), (_e445 * (1.0 - al_1)));
            }
        }
    }
    vec4 _e454 = bk;
    cvg_spray_back = _e454;
    vec4 _e455 = acc_3;
    return _e455;
}

vec4 cvg_knot(CvView v_28) {
    float t_80 = v_28.t;
    float _e2 = cv_since_meet(t_80);
    float _e8 = cv_beat(t_80, CV_HIT, 26.12);
    float on_5 = (smoothstep(0.0, 0.04, _e2) * (1.0 - _e8));
    if ((on_5 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e19 = cvg_pull(t_80);
    float _e21 = cv_meet_y(t_80);
    vec3 M_4 = (v_28.C + vec3(0.0, _e21, 0.0));
    float Ro_2 = (13.05 * (1.0 - (0.25 * _e19)));
    vec2 _e32 = cvg_feed(t_80);
    float fnow_1 = _e32.x;
    float _e39 = cvg_k_glow();
    float bright_1 = (((0.9 + (0.7 * _e19)) * on_5) * _e39);
    vec4 _e41 = cvg_overlap(v_28, M_4, Ro_2, fnow_1, _e19);
    vec2 _e43 = cv_pt(v_28.rd, M_4);
    vec4 _e45 = cvg_spray_soft(v_28, M_4, Ro_2, _e43.y);
    vec4 b_16 = cvg_spray_back;
    vec4 _e48 = cvg_over(_e41, b_16);
    vec4 _e49 = cvg_over(_e45, _e48);
    return vec4((_e49.xyz * bright_1), _e49.w);
}

vec2 cvg_seam_dir() {
    float _e0 = cv_seam();
    return vec2(cos(_e0), sin(_e0));
}

vec2 cvg_seam_n() {
    float _e0 = cv_seam();
    return vec2(-(sin(_e0)), cos(_e0));
}

float cvg_front(float a_11) {
    float x_17 = (CV_V * max(a_11, 0.0));
    if ((x_17 < 230.0)) {
        return x_17;
    }
    return (230.0 + (70.0 * (1.0 - exp((-((x_17 - 230.0)) / 70.0)))));
}

float cvg_spring(float a_12, float tau_1, float w_5) {
    if ((a_12 <= 0.0)) {
        return 0.0;
    }
    return (1.0 - (exp((-(a_12) / tau_1)) * cos((w_5 * a_12))));
}

float cvg_tear(float a_13) {
    return smoothstep(1.4, 5.2, a_13);
}

vec4 cvg_sheet(float a_14) {
    if ((a_14 <= 0.0)) {
        return vec4(0.0);
    }
    float t_81 = (CV_HIT + a_14);
    float race_1 = (1.0 - exp((-(a_14) / 0.14)));
    float _e13 = cvg_tear(a_14);
    float _e16 = cv_beat(t_81, CV_CLOSE, CV_END);
    float close_1 = (1.0 - _e16);
    vec2 _e21 = cv_rift_size(t_81);
    float L_9 = mix((CVG_SHEET_L * race_1), ((_e21.x * 1.6) + (30.0 * close_1)), (_e13 * _e13));
    float top_6 = (CV_RIFT_Y * (1.0 - exp((-(a_14) / 0.06))));
    float I_6 = (((((smoothstep(0.0, 0.02, a_14) * (1.0 + (0.8 * exp((-(a_14) / 0.15))))) * (1.0 - (0.12 * smoothstep(0.2, 1.4, a_14)))) * mix(1.0, 0.16, _e13)) * (1.0 - (0.5 * smoothstep(5.0, 9.0, a_14)))) * close_1);
    float w_20 = (3.0 + ((7.0 * smoothstep(0.0, 0.3, a_14)) * (1.0 - _e13)));
    return vec4(L_9, top_6, I_6, w_20);
}

float cvg_sheet_light(vec3 P_2, vec4 sh) {
    if ((sh.z <= 0.0)) {
        return 0.0;
    }
    vec2 _e7 = cvg_seam_n();
    float sd_2 = abs(dot(P_2.xz, _e7));
    vec2 _e11 = cvg_seam_dir();
    float u_37 = (abs(dot(P_2.xz, _e11)) / max(sh.x, 1.0));
    return (((sh.z * (1.0 - smoothstep(0.75, 1.3, u_37))) * (1.0 - smoothstep((0.8 * sh.y), (sh.y + 30.0), P_2.y))) / (1.0 + pow((sd_2 / (30.0 + (0.15 * length(P_2.xz)))), 2.0)));
}

float cv_dusk(float t_62) {
    float _e3 = cv_beat(t_62, 0.4, CV_BREAK);
    float _e8 = cv_beat(t_62, CV_BREAK, CV_CROUCH);
    float gone = ((0.3 * _e3) + (0.7 * _e8));
    float _e14 = cv_beat(t_62, 29.0, CV_END);
    return (gone * (1.0 - _e14));
}

vec4 cvg_sunder(CvView v_29) {
    bool local_71 = false;
    float tcs = 1000000000.0;
    vec4 acc_4 = vec4(0.0, 0.0, 0.0, 1.0);
    float tt = 0.0;
    float cap = 0.0;
    float last = 0.0;
    int backs = 0;
    int i_28 = 0;
    bool local_72 = false;
    float dn = 0.0;
    float da = 0.0;
    bool local_73 = false;
    bool local_74 = false;
    bool local_75 = false;
    float _e2 = cv_since_hit(v_29.t);
    if (!((_e2 <= 0.0))) {
        local_71 = (_e2 > 26.0);
    } else {
        local_71 = true;
    }
    bool _e11 = local_71;
    if (_e11) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e17 = cvg_k_burst();
    float _e18 = cvg_front(_e2);
    float Rb_2 = min((_e18 + 50.0), 320.0);
    float up_6 = (smoothstep(0.8, 3.0, _e2) * (1.0 - smoothstep(15.0, 20.0, _e2)));
    float Hb = max(mix((135.0 * _e17), 272.0, up_6), ((((_e17 * min((25.0 + (15.0 * max((_e2 - 1.2), 0.0))), 165.0)) + 10.0) * step(1.2, _e2)) * step(_e2, 25.0)));
    vec2 _e60 = cvg_cyl(v_29.rd, v_29.C, Rb_2, -3.0, Hb, v_29.len);
    if ((_e60.x >= _e60.y)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float Ls = (_e60.y - _e60.x);
    float _e75 = _group_0_binding_4_fs.resolution.x;
    int N_3 = (62 + int((_e75 < 0.0)));
    float dB = clamp((Ls / 20.0), 5.0, 30.0);
    float dIn = clamp((Ls / 54.0), 3.5, 7.5);
    vec2 _e91 = cvg_seam_n();
    vec4 _e92 = cvg_sheet(_e2);
    float t_82 = v_29.t;
    float wall_n = (1.0 - smoothstep(3.0, 8.5, _e2));
    float wall_a = (1.0 - smoothstep(2.5, 7.5, _e2));
    float pall = (smoothstep(0.1, 1.0, _e2) * (1.0 - smoothstep(9.0, 24.0, _e2)));
    float mist = (smoothstep(0.15, 1.2, _e2) * (1.0 - smoothstep(10.0, 21.0, _e2)));
    float plume = (smoothstep(1.2, 4.0, _e2) * (1.0 - smoothstep(15.0, 25.0, _e2)));
    float _e135 = cvg_spring(_e2, 0.22, 3.6);
    float Hn = max((((88.0 * _e17) * _e135) * (1.0 - (0.3 * smoothstep(1.0, 7.0, _e2)))), 1.0);
    float _e151 = cvg_spring(_e2, 0.16, 5.5);
    float Ha = max((((78.0 * _e17) * _e151) + (9.0 * _e2)), 1.0);
    float Hp = (_e17 * mix(80.0, 34.0, smoothstep(1.0, 14.0, _e2)));
    float thin_1 = mix(1.0, 0.45, smoothstep(2.5, 14.0, _e2));
    float ys_1 = (CV_RIFT_Y * smoothstep(0.6, 4.5, _e2));
    float _e178 = cv_beat(t_82, CV_CLOSE, CV_END);
    float close_2 = (1.0 - _e178);
    float conv = smoothstep(2.0, 12.0, _e2);
    float hot_3 = exp((-(_e2) / 2.2));
    float warm = exp((-(_e2) / 5.0));
    float young = exp((-(_e2) / 1.4));
    vec4 _e198 = _group_0_binding_4_fs.sun;
    vec3 sun_2 = normalize(_e198.xyz);
    float sunh = max(sun_2.y, 0.0);
    float _e204 = cv_dusk(t_82);
    float dim_2 = mix(1.0, 0.4, _e204);
    vec2 wind = (vec2(3.2, 1.3) * _e2);
    float rp_1 = min((0.97 * _e18), 290.0);
    float Hc = (_e17 * min((25.0 + (15.0 * max((_e2 - 1.2), 0.0))), 165.0));
    vec2 Cc = ((_e91 * 0.74) * CVG_CRATER_R);
    float an_1 = dot(v_29.rd.xz, _e91);
    if ((abs(an_1) > 0.0001)) {
        float tc_5 = (dot(v_29.C.xz, _e91) / an_1);
        if ((tc_5 > 0.0)) {
            tcs = tc_5;
        }
    }
    float _e246 = tcs;
    vec3 Pc = ((v_29.rd * min(_e246, 100000.0)) - v_29.C);
    vec2 _e253 = cvg_seam_dir();
    float uc = (abs(dot(Pc.xz, _e253)) / max(_e92.x, 1.0));
    float _e265 = cvg_tear(_e2);
    float past = ((((min((_e92.z * 1.2), 0.92) * (1.0 - (0.6 * _e265))) * (1.0 - smoothstep(0.7, 1.0, uc))) * (1.0 - smoothstep((0.5 * _e92.y), (0.9 * _e92.y), Pc.y))) * step(0.0, Pc.y));
    tt = (_e60.x + (0.5 * dB));
    cap = dB;
    last = dB;
    bool loop_init_24 = true;
    while(true) {
        if (!loop_init_24) {
            int _e1376 = i_28;
            i_28 = (_e1376 + 1);
        }
        loop_init_24 = false;
        int _e309 = i_28;
        if ((_e309 < N_3)) {
        } else {
            break;
        }
        {
            float _e312 = acc_4.w;
            if (!((_e312 < 0.02))) {
                float _e318 = tt;
                local_72 = (_e318 >= _e60.y);
            } else {
                local_72 = true;
            }
            bool _e322 = local_72;
            if (_e322) {
                break;
            }
            float _e324 = tt;
            vec3 P_12 = ((v_29.rd * _e324) - v_29.C);
            float y_17 = P_12.y;
            float r_31 = length(P_12.xz);
            float sd_3 = dot(P_12.xz, _e91);
            float side_1 = smoothstep(-10.0, 10.0, sd_3);
            float bound_2 = (1.0 - smoothstep((Rb_2 - 50.0), (Rb_2 - 6.0), r_31));
            float xn = (r_31 - (0.96 * _e18));
            float en_s = (((wall_n * smoothstep(12.0, -10.0, xn)) * exp((min(xn, 0.0) / (25.0 + (15.0 * min(_e2, 2.0)))))) * (1.0 - smoothstep((Hn * 0.75), ((Hn * 1.35) + 6.0), y_17)));
            float clr = smoothstep(4.0, 34.0, (abs(sd_3) - (0.45 * max(y_17, 0.0))));
            float en_p = ((((pall * (1.0 - smoothstep((rp_1 - 30.0), (rp_1 + 6.0), r_31))) * (1.0 - smoothstep((Hp * 0.4), Hp, y_17))) * mix(1.0, 0.6, clamp((r_31 / max(rp_1, 1.0)), 0.0, 1.0))) * clr);
            vec2 pq = ((P_12.xz - Cc) - (((_e91 * 0.17) * max(y_17, 0.0)) * smoothstep(30.0, 140.0, y_17)));
            float rc0_ = (42.0 * ((1.0 + (0.25 * clamp((y_17 / max(Hc, 1.0)), 0.0, 1.0))) + (0.35 * exp((-(max(y_17, 0.0)) / 14.0)))));
            float pr = (length(pq) / rc0_);
            float en_c = (((plume * (1.0 - smoothstep(0.8, 1.15, pr))) * (1.0 - smoothstep((Hc * 0.45), (Hc + 12.0), y_17))) * smoothstep(-6.0, 4.0, y_17));
            float en_n = (side_1 * max(max(en_s, en_p), en_c));
            float xa = (r_31 - _e18);
            float en_as = (((wall_a * smoothstep(12.0, -10.0, xa)) * exp((min(xa, 0.0) / (25.0 + (15.0 * min(_e2, 2.0)))))) * (1.0 - smoothstep((Ha * 0.75), ((Ha * 1.35) + 8.0), y_17)));
            float hy_3 = clamp((y_17 / CV_RIFT_Y), 0.0, 1.0);
            float rc_1 = mix(min(_e18, 240.0), (((CV_RIFT_R * mix(0.95, 0.35, conv)) * close_2) + 14.0), pow(hy_3, 0.6));
            float low_1 = ((1.0 - smoothstep(22.0, 48.0, y_17)) * (1.0 - smoothstep(3.5, 12.0, _e2)));
            float strm = ((smoothstep(4.0, 24.0, y_17) * (1.0 - smoothstep((ys_1 - 60.0), ys_1, y_17))) * (1.0 - smoothstep(235.0, 264.0, y_17)));
            float en_am = (((mist * (1.0 - smoothstep((rc_1 - 40.0), rc_1, r_31))) * max(low_1, strm)) * clr);
            float en_a = ((1.0 - side_1) * max(en_as, en_am));
            if ((((en_n + en_a) * bound_2) <= 0.003)) {
                float _e542 = cap;
                float _e545 = tt;
                int _e547 = i_28;
                last = max(min(dB, _e542), ((_e60.y - _e545) / float((N_3 - _e547))));
                float _e552 = tt;
                float _e553 = last;
                tt = (_e552 + _e553);
                float _e555 = cap;
                cap = min((_e555 * 1.7), dB);
                continue;
            }
            vec2 dir_3 = (P_12.xz / vec2(max(r_31, 1.0)));
            float cx_1 = (xn + (0.35 * Hn));
            float cy_1 = (y_17 - (0.42 * Hn));
            float th_6 = ((1.6 * (1.0 - exp((-1.2 * _e2)))) * exp((-(((cx_1 * cx_1) + (cy_1 * cy_1))) / ((Hn * Hn) * 1.4))));
            vec2 cs_2 = vec2(cos(th_6), sin(th_6));
            float rx_1 = ((cx_1 * cs_2.x) + (cy_1 * cs_2.y));
            float ry_1 = ((-(cx_1) * cs_2.y) + (cy_1 * cs_2.x));
            vec3 Qf = vec3(((P_12.x - (dir_3.x * (((0.8 * _e18) + rx_1) - cx_1))) - (wind.x * pall)), ((y_17 + (ry_1 - cy_1)) + (0.9 * _e2)), ((P_12.z - (dir_3.y * (((0.8 * _e18) + rx_1) - cx_1))) - (wind.y * pall)));
            float wc = smoothstep(0.0, 0.25, en_c);
            vec3 Qn = mix(Qf, vec3((P_12.x - (1.5 * _e2)), (y_17 - (7.0 * _e2)), (P_12.z + 40.0)), wc);
            float pin = (1.0 + ((1.3 * conv) * smoothstep(30.0, CV_RIFT_Y, y_17)));
            vec3 Qa = vec3(((P_12.x * pin) - ((dir_3.x * 0.9) * _e18)), (y_17 - (18.0 * _e2)), ((P_12.z * pin) - ((dir_3.y * 0.9) * _e18)));
            vec3 Q_1 = mix(Qa, Qn, side_1);
            float fq = mix(0.034, mix(0.03, 0.038, wc), side_1);
            vec3 p1_ = ((Q_1 * fq) + vec3(0.0, (-(mix(0.1, 0.05, side_1)) * _e2), 0.0));
            float _e686 = fvnoise3_(p1_);
            float _e687 = last;
            float ds = min(_e687, dIn);
            float lod1_ = clamp((2.2 - (((ds * fq) * 2.07) * 2.2)), 0.0, 1.0);
            float _e706 = fvnoise3_(((p1_ * 2.07) + vec3(5.1, 1.3, 7.7)));
            float n1_1 = ((0.62 * _e686) + (0.38 * mix(0.5, _e706, lod1_)));
            float lod_2 = clamp((2.2 - (((ds * fq) * 3.1) * 2.2)), 0.0, 1.0);
            float _e734 = fvnoise3_(((Q_1 * (fq * 3.1)) + vec3((n1_1 * 1.7), (-(mix(0.45, 0.2, side_1)) * _e2), (0.6 * n1_1))));
            float n2_1 = mix(0.5, _e734, lod_2);
            float _e742 = fvnoise3_((p1_ + vec3(0.2, 0.42, -0.1)));
            float n_11 = ((0.7 * n1_1) + (0.3 * n2_1));
            float bite = (0.3 * (1.0 - n2_1));
            float _e761 = fvnoise3_(((Q_1 * 0.012) + vec3(0.0, (-0.03 * _e2), (0.02 * _e2))));
            float bank = smoothstep(0.45, 0.66, (_e761 + (0.25 * (n1_1 - 0.5))));
            dn = ((en_s * side_1) * clamp((((((n1_1 - 0.15) - (0.34 * clamp((y_17 / Hn), 0.0, 1.0))) - bite) * 3.0) + (0.3 * exp((-(max(y_17, 0.0)) / 14.0)))), 0.0, 1.0));
            float _e793 = dn;
            dn = max(_e793, (((((en_p * side_1) * (0.02 + (0.98 * bank))) * clamp((((n1_1 - 0.21) - bite) * 3.0), 0.0, 1.0)) * 0.55) * thin_1));
            float _e811 = dn;
            dn = max(_e811, (((en_c * side_1) * clamp((((((n1_1 + 0.62) - (0.85 * pr)) - (0.45 * clamp((y_17 / max(Hc, 1.0)), 0.0, 1.0))) - bite) * 3.0), 0.0, 1.0)) * 0.75));
            da = (en_as * clamp(((((n1_1 - 0.26) - (0.25 * clamp((y_17 / Ha), 0.0, 1.0))) - (0.6 * bite)) * 2.4), 0.0, 1.0));
            if (((en_am * (1.0 - side_1)) > 0.0)) {
                float tw_2 = (((0.0042 * y_17) * (0.4 + conv)) + (0.05 * _e2));
                vec2 cw = vec2(cos(tw_2), sin(tw_2));
                float qx = ((Qa.x * cw.x) - (Qa.z * cw.y));
                float qz = ((Qa.x * cw.y) + (Qa.z * cw.x));
                float _e896 = fvnoise3_((vec3((qx * 0.026), ((Qa.y * 0.011) - (0.1 * _e2)), (qz * 0.026)) + vec3((n1_1 * 1.4), 0.0, (n2_1 * 0.9))));
                float st = (((smoothstep(0.42, 0.85, _e896) * (0.55 + (0.45 * n2_1))) * strm) + ((low_1 * (0.1 + (0.9 * bank))) * clamp((((n1_1 - 0.36) - (0.6 * bite)) * 2.6), 0.0, 1.0)));
                float _e921 = da;
                da = max(_e921, ((en_am * st) * 0.6));
            }
            float _e926 = tt;
            float near_1 = smoothstep(0.5, 9.0, _e926);
            float _e930 = dn;
            float _e933 = da;
            float _e942 = tcs;
            float _e945 = tcs;
            float _e948 = tt;
            float sig = (((((_e930 * 0.32) + ((_e933 * 0.085) * (1.0 - side_1))) * bound_2) * near_1) * (1.0 - (past * smoothstep((_e942 - 6.0), (_e945 + 6.0), _e948))));
            float _e958 = tt;
            float _e963 = cap;
            float _e967 = tt;
            int _e969 = i_28;
            float dt_7 = max(clamp((0.55 / max(sig, 0.0001)), max(1.5, (0.006 * _e958)), min(dIn, _e963)), ((_e60.y - _e967) / float((N_3 - _e969))));
            int _e974 = backs;
            if ((_e974 < 3)) {
                int _e979 = i_28;
                local_73 = (_e979 > 0);
            } else {
                local_73 = false;
            }
            bool _e983 = local_73;
            if (_e983) {
                float _e986 = last;
                local_74 = (_e986 > (1.8 * dt_7));
            } else {
                local_74 = false;
            }
            bool _e991 = local_74;
            if (_e991) {
                float _e994 = last;
                local_75 = ((sig * _e994) > 0.6);
            } else {
                local_75 = false;
            }
            bool _e999 = local_75;
            if (_e999) {
                int _e1000 = backs;
                backs = (_e1000 + 1);
                float _e1003 = tt;
                float _e1004 = last;
                tt = ((_e1003 - _e1004) + dt_7);
                last = dt_7;
                cap = dt_7;
                continue;
            }
            last = dt_7;
            float _e1007 = tt;
            tt = (_e1007 + dt_7);
            float _e1009 = cap;
            cap = min((_e1009 * 1.7), dB);
            float _e1025 = dn;
            float _e1036 = tt;
            float gf = (((((((en_s * side_1) * hot_3) * exp((-(max(y_17, 0.0)) / ((0.35 * Hn) + 5.0)))) * (1.0 - clamp((_e1025 * 2.5), 0.0, 1.0))) * smoothstep(0.4, 0.75, n2_1)) * smoothstep(6.0, 40.0, _e1036)) * bound_2);
            vec4 _e1042 = acc_4;
            float _e1045 = acc_4.w;
            float _e1061 = acc_4.w;
            acc_4 = vec4((_e1042.xyz + ((((_e1045 * mix(CVG_ORANGE, CVG_MOLTEN, smoothstep(0.6, 0.9, n2_1))) * gf) * 0.03) * min(dt_7, 12.0))), _e1061);
            if ((sig <= 0.0004)) {
                continue;
            }
            float under_m = clamp((((_e742 - _e686) * 6.0) + 0.25), 0.0, 1.0);
            float lit_6 = (((((0.2 + ((0.85 * sunh) * clamp(((0.25 + (y_17 / mix(((Ha * 1.3) + 40.0), ((Hn * 1.3) + 20.0), side_1))) + ((n1_1 - 0.5) * 1.3)), 0.0, 1.0))) * v_29.day) * dim_2) * (1.0 - (mix(0.4, 0.75, side_1) * under_m))) + 0.02);
            float _e1106 = cvg_sheet_light(P_12, _e92);
            float sl_4 = ((_e1106 * (1.25 - (0.6 * n_11))) * (1.0 - ((0.65 * under_m) * side_1)));
            float _e1136 = tt;
            float heat_4 = ((((((hot_3 * smoothstep(0.42, 0.85, n2_1)) * exp((-(max(y_17, 0.0)) / ((0.45 * Hn) + 6.0)))) * smoothstep(-60.0, 0.0, xn)) * smoothstep(6.0, 40.0, _e1136)) * en_s) + ((((0.5 * warm) * smoothstep(0.55, 0.9, n2_1)) * exp((-(max(y_17, 0.0)) / 18.0))) * max(en_p, en_c)));
            vec3 ash = (vec3(0.04, 0.02, 0.015) * (0.6 + (0.7 * n1_1)));
            vec3 fire_4 = mix(CVG_DEEP, mix(CVG_ORANGE, CVG_MOLTEN, smoothstep(0.5, 1.0, heat_4)), smoothstep(0.05, 0.4, heat_4));
            float deep_1 = clamp((((1.0 - under_m) * 0.6) + (0.4 * n2_1)), 0.0, 1.0);
            float pocket = (0.06 + (0.94 * smoothstep(0.55, 0.8, n_11)));
            vec3 inner_1 = ((mix(CVG_BLOOD, CVG_ORANGE, ((deep_1 * deep_1) * pocket)) * pocket) * ((((0.3 * warm) * exp((-(max(y_17, 0.0)) / ((0.25 * max(Hn, Hp)) + 8.0)))) * max(en_s, en_p)) + ((((0.7 * exp((-(max(y_17, 0.0)) / 45.0))) * en_c) * exp((-(max((_e2 - 3.0), 0.0)) / 14.0))) * (0.35 + (0.65 * deep_1)))));
            float _e1252 = tt;
            vec3 under_2 = (CVG_EMBER * ((((0.2 * hot_3) * exp((-(max(y_17, 0.0)) / ((0.25 * Hn) + 6.0)))) * smoothstep(6.0, 40.0, _e1252)) + ((0.07 * warm) * exp((-(max(y_17, 0.0)) / 12.0)))));
            float _e1273 = tt;
            vec3 cn = (((((ash * lit_6) + ((fire_4 * heat_4) * 3.0)) + (inner_1 * smoothstep(4.0, 30.0, _e1273))) + under_2) + (((ash * 3.0) + vec3(0.07, 0.014, 0.0021)) * sl_4));
            vec3 gold = mix(vec3(1.0, 0.86, 0.62), CVG_PEARL, n2_1);
            vec3 cool_1 = vec3(0.42, 0.58, 0.95);
            vec3 gc = mix(gold, CVG_WHITE, (0.85 * exp((-(_e2) / 0.35))));
            float _e1313 = tt;
            float glow_2 = (((0.05 + (((0.8 * young) * smoothstep(0.4, 0.8, n_11)) * smoothstep(4.0, 30.0, _e1313))) + ((0.5 * mist) * (0.4 + (0.6 * n2_1)))) + (((0.6 * smoothstep(110.0, CV_RIFT_Y, y_17)) * close_2) * mist));
            vec3 ca_3 = ((((mix(gc, cool_1, (0.6 * under_m)) * lit_6) * 0.4) + ((gc * glow_2) * (1.0 - (0.45 * under_m)))) + ((mix(CVG_GOLD, CVG_WHITE, 0.3) * sl_4) * 0.5));
            vec3 ce_4 = mix(ca_3, cn, side_1);
            float al_2 = (1.0 - exp((-(sig) * dt_7)));
            vec4 _e1363 = acc_4;
            float _e1366 = acc_4.w;
            float _e1371 = acc_4.w;
            acc_4 = vec4((_e1363.xyz + ((_e1366 * al_2) * ce_4)), (_e1371 * (1.0 - al_2)));
        }
    }
    vec4 _e1379 = acc_4;
    return _e1379;
}

vec2 cvg_crack(int k_13) {
    float _e2 = cv_w(30u);
    if ((abs((_e2 - 7.0)) < 0.5)) {
        float _e11 = cv_w((CVG_CRACK_W + uint(k_13)));
        float _e15 = cv_w((23u + uint(k_13)));
        return vec2(_e11, _e15);
    }
    float _e18 = cv_w(2u);
    float _e27 = fh21_(vec2(((float(k_13) * 7.0) + 1.0), _e18));
    float _e41 = fh21_(vec2(((float(k_13) * 7.0) + 3.0), _e18));
    return vec2(((TAU * (float(k_13) + (0.6 * _e27))) / 7.0), (CVG_CRACK_R * (0.65 + (0.35 * _e41))));
}

float cvg_crack_phi(int k_14, float base, float r_5) {
    float fk_2 = float(k_14);
    return ((base + (0.16 * sin(((r_5 * 0.09) + (fk_2 * 1.7))))) + (0.06 * sin(((r_5 * 0.31) + fk_2))));
}

vec4 cvk_span(int k_15, float base_1, float reach, vec3 O, vec3 rd_7, float lim_1, vec2 lift) {
    float dn_1 = 0.0;
    float tc_2 = 0.0;
    int i_29 = 0;
    vec2 dir_4 = vec2(cos(base_1), sin(base_1));
    vec2 np = vec2(-(dir_4.y), dir_4.x);
    dn_1 = dot(rd_7.xz, np);
    float _e17 = dn_1;
    if ((abs(_e17) < 0.0001)) {
        float _e21 = dn_1;
        dn_1 = ((_e21 >= 0.0) ? 0.0001 : -0.0001);
    }
    float on_6 = dot(O.xz, np);
    float _e30 = dn_1;
    tc_2 = (-(on_6) / _e30);
    bool loop_init_25 = true;
    while(true) {
        if (!loop_init_25) {
            int _e52 = i_29;
            i_29 = (_e52 + 1);
        }
        loop_init_25 = false;
        int _e35 = i_29;
        if ((_e35 < 2)) {
        } else {
            break;
        }
        {
            float _e38 = tc_2;
            float rr_4 = clamp(dot((O + (rd_7 * _e38)).xz, dir_4), 0.0, reach);
            float _e45 = cvg_crack_phi(k_15, base_1, rr_4);
            float _e50 = dn_1;
            tc_2 = (((rr_4 * sin((_e45 - base_1))) - on_6) / _e50);
        }
    }
    float _e55 = tc_2;
    float rr_5 = dot((O + (rd_7 * _e55)).xz, dir_4);
    float rc_2 = clamp(rr_5, 0.0, reach);
    float fk_3 = float(k_15);
    float _e63 = cvg_crack_phi(k_15, base_1, rc_2);
    float dph = ((0.0144 * cos(((rc_2 * 0.09) + (fk_3 * 1.7)))) + (0.0186 * cos(((rc_2 * 0.31) + fk_3))));
    vec2 tg = normalize((vec2(cos(_e63), sin(_e63)) + ((rc_2 * dph) * vec2(-(sin(_e63)), cos(_e63)))));
    float s_17 = abs(((tg.x * rd_7.z) - (tg.y * rd_7.x)));
    vec2 _e107 = cvg_cyl(rd_7, -(O), (reach + 1.5), (CVK_Y0_ + lift.x), (CVK_Y1_ + lift.y), lim_1);
    if ((s_17 > 0.4)) {
        float hs_2 = (7.7999997 / s_17);
        float _e112 = tc_2;
        float _e116 = tc_2;
        float _e120 = tc_2;
        return vec4(max((_e112 - hs_2), _e107.x), min((_e116 + hs_2), _e107.y), _e120, s_17);
    }
    float _e124 = tc_2;
    return vec4(_e107.x, _e107.y, clamp(_e124, _e107.x, _e107.y), ((length(rd_7.xz) * 1.7) + 0.02));
}

bool cvk_lift_in() {
    float _e1 = cv_w(CVK_HW);
    return (abs((_e1 - 1.0)) < 0.5);
}

vec2 cvk_lift_range(int k_16) {
    float lo = 0.0;
    float hi = 0.0;
    int i_30 = 0;
    bool _e1 = cvk_lift_in();
    if (!(_e1)) {
        return vec2(0.0);
    }
    bool loop_init_26 = true;
    while(true) {
        if (!loop_init_26) {
            int _e26 = i_30;
            i_30 = (_e26 + 1);
        }
        loop_init_26 = false;
        int _e11 = i_30;
        if ((_e11 < CVK_HN)) {
        } else {
            break;
        }
        {
            int _e17 = i_30;
            float _e21 = cv_w((146u + uint(((k_16 * CVK_HN) + _e17))));
            float _e22 = lo;
            lo = min(_e22, _e21);
            float _e24 = hi;
            hi = max(_e24, _e21);
        }
    }
    float _e29 = lo;
    float _e30 = hi;
    return vec2(_e29, _e30);
}

float cvk_lift(int k_17, float r_6) {
    bool _e2 = cvk_lift_in();
    if (!(_e2)) {
        return 0.0;
    }
    float f_19 = (clamp((r_6 / CVG_CRACK_R), 0.0, 1.0) * 5.0);
    int i_63 = min(int(f_19), 4);
    uint b_17 = (146u + uint(((k_17 * CVK_HN) + i_63)));
    float _e21 = cv_w(b_17);
    float _e24 = cv_w((b_17 + 1u));
    return mix(_e21, _e24, (f_19 - float(i_63)));
}

float cvk_across(int k_18, float base_2, vec2 d_4, float r_7) {
    float a_34 = atan(d_4.y, d_4.x);
    float _e7 = cvg_crack_phi(k_18, base_2, r_7);
    return (((fract((((a_34 - _e7) / TAU) + 0.5)) - 0.5) * TAU) * r_7);
}

float cvk_t1_(float r_8) {
    return (5.3 + ((4.0 * r_8) / CVG_CRACK_R));
}

float cvk_erupt_wave(float r_9, float t_63) {
    float u_38 = ((t_63 - CV_RED0_) - (r_9 / 55.0));
    if ((u_38 <= 0.0)) {
        return 0.0;
    }
    return (smoothstep(0.0, 0.08, u_38) * exp((-(u_38) / 0.8)));
}

float cvk_crouch(float t_64) {
    float _e3 = cv_beat(t_64, CV_CROUCH, CV_FIRE);
    float _e6 = cv_beat(t_64, CV_FIRE, 12.57);
    float dip = (_e3 * (1.0 - _e6));
    float u_39 = max((t_64 - CV_FIRE), 0.0);
    return ((1.0 - (0.2 * dip)) + ((1.1 * smoothstep(0.0, 0.07, u_39)) * exp((-(u_39) / 0.5))));
}

float cvk_jet(int k_19, float r_10, float reach_1, float t_65, float fire) {
    bool local_76 = false;
    float H_3 = 0.0;
    float fk_4 = float(k_19);
    float _e6 = cvk_t1_(r_10);
    float _e13 = fvnoise(vec2((r_10 * 0.45), (fk_4 * 9.1)));
    float u_40 = ((t_65 - _e6) + (0.35 * (_e13 - 0.5)));
    if (!((u_40 <= 0.0))) {
        local_76 = (fire <= 0.01);
    } else {
        local_76 = true;
    }
    bool _e27 = local_76;
    if (_e27) {
        return 0.0;
    }
    float _e31 = fh21_(vec2(fk_4, 7.0));
    float _e43 = fvnoise(vec2(((r_10 * 0.13) + (fk_4 * 5.3)), (t_65 * (0.7 + (0.4 * _e31)))));
    float roar = (3.0 + (12.0 * pow(_e43, 1.6)));
    float _e64 = fvnoise(vec2(((r_10 * 0.075) - (t_65 * (1.3 + (1.1 * _e31)))), ((fk_4 * 3.7) + (t_65 * 0.21))));
    float gust_1 = (21.0 * pow(_e64, 2.2));
    float _e76 = fvnoise(vec2((r_10 * 0.2), ((fk_4 * 3.3) + 1.0)));
    float uv_6 = max((u_40 - (0.8 * _e76)), 0.0);
    float q_19 = (uv_6 / (0.3 + (0.15 * _e31)));
    float vent = ((((16.0 + (10.0 * _e31)) * q_19) * exp((1.0 - q_19))) + ((8.0 * exp((-(uv_6) / 2.4))) * (1.0 - exp((-(uv_6) / 0.1)))));
    H_3 = (((roar * smoothstep(0.0, 0.7, u_40)) + (gust_1 * smoothstep(0.3, 1.6, u_40))) + vent);
    float _e121 = H_3;
    float _e124 = cv_beat(t_65, CV_RED0_, 6.25);
    H_3 = (_e121 * mix(0.22, 1.0, _e124));
    float _e129 = H_3;
    float _e130 = cvk_erupt_wave(r_10, t_65);
    float _e136 = cvg_strain(t_65);
    float _e152 = fvnoise(vec2(((t_65 * 5.0) + (fk_4 * 3.1)), (r_10 * 0.3)));
    H_3 = ((_e129 * (1.0 + (1.6 * _e130))) + (((3.0 * _e136) * exp((-(r_10) / 18.0))) * (0.6 + (0.8 * _e152))));
    float _e159 = H_3;
    float _e171 = cvk_crouch(t_65);
    H_3 = (((_e159 * (0.5 + (0.5 * min(fire, 2.2)))) * clamp((fire * 2.0), 0.0, 1.0)) * _e171);
    float _e173 = H_3;
    H_3 = (((_e173 * (1.0 - (0.45 * clamp((r_10 / reach_1), 0.0, 1.0)))) * (1.0 - smoothstep((reach_1 - 6.0), (reach_1 + 0.5), r_10))) * smoothstep(0.5, 5.0, r_10));
    float _e194 = H_3;
    return (CVK_HMAX * (1.0 - exp((-(_e194) / CVK_HMAX))));
}

float cvk_h3_(vec3 i_31) {
    uvec3 q_20 = uvec3(ivec3(i_31));
    uint _e14 = pcg((((q_20.x * 73856093u) ^ (q_20.y * 19349663u)) ^ (q_20.z * 83492791u)));
    return (float(_e14) * 2.3283064e-10);
}

float cvk_n3_(vec3 p_20) {
    vec3 i_64 = floor(p_20);
    vec3 f_20 = fract(p_20);
    vec3 u_41 = ((f_20 * f_20) * (vec3(3.0) - (2.0 * f_20)));
    float _e10 = cvk_h3_(i_64);
    float _e16 = cvk_h3_((i_64 + vec3(1.0, 0.0, 0.0)));
    float a_35 = mix(_e10, _e16, u_41.x);
    float _e24 = cvk_h3_((i_64 + vec3(0.0, 1.0, 0.0)));
    float _e30 = cvk_h3_((i_64 + vec3(1.0, 1.0, 0.0)));
    float b_18 = mix(_e24, _e30, u_41.x);
    float _e38 = cvk_h3_((i_64 + vec3(0.0, 0.0, 1.0)));
    float _e44 = cvk_h3_((i_64 + vec3(1.0, 0.0, 1.0)));
    float c_36 = mix(_e38, _e44, u_41.x);
    float _e52 = cvk_h3_((i_64 + vec3(0.0, 1.0, 1.0)));
    float _e58 = cvk_h3_((i_64 + vec3(1.0, 1.0, 1.0)));
    float d_21 = mix(_e52, _e58, u_41.x);
    return mix(mix(a_35, b_18, u_41.y), mix(c_36, d_21, u_41.y), u_41.z);
}

float cvk_fbm3_(vec3 p_21) {
    float _e1 = cvk_n3_(p_21);
    float _e11 = cvk_n3_(((p_21 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 cvk_dens(int k_20, float base_3, float reach_2, vec3 p_22, float r_11, float x_7, float t_66, float fire_1) {
    float fd = 0.0;
    float T_1 = 0.0;
    bool local_77 = false;
    float ad = 0.0;
    bool local_78 = false;
    bool local_79 = false;
    if ((r_11 > (reach_2 + 1.0))) {
        return vec3(0.0);
    }
    float _e13 = cvk_jet(k_20, r_11, reach_2, t_66, fire_1);
    if ((_e13 <= 0.3)) {
        return vec3(0.0);
    }
    float y_18 = p_22.y;
    float fk_5 = (float(k_20) * 17.0);
    float yp = max(y_18, 0.0);
    float xs_1 = ((x_7 + ((0.35 + (0.05 * yp)) * sin(((((y_18 * 0.33) - (t_66 * 4.3)) + (r_11 * 0.45)) + fk_5)))) + (0.25 * sin((((y_18 * 0.9) - (t_66 * 7.1)) + (r_11 * 1.3)))));
    float w_21 = min((0.6 + (0.07 * yp)), 1.9);
    float ax_2 = (abs(xs_1) / w_21);
    float win_1 = (1.0 - smoothstep(4.0, 5.7, abs(x_7)));
    float hf_1 = (y_18 / _e13);
    if ((ax_2 < 2.6)) {
        local_77 = (hf_1 < 1.3);
    } else {
        local_77 = false;
    }
    bool _e78 = local_77;
    if (_e78) {
        float _e90 = cvk_fbm3_(vec3((xs_1 * 0.7), ((y_18 * 0.22) - (t_66 * 2.4)), ((r_11 * 0.45) + fk_5)));
        float body_2 = (exp(((-(ax_2) * ax_2) * 0.6)) * (1.15 - hf_1));
        fd = ((((clamp((((body_2 + ((_e90 - 0.5) * 2.4)) * 1.6) - 0.45), 0.0, 1.0) * (1.0 - smoothstep(1.9, 2.6, ax_2))) * mix(0.5, 1.0, smoothstep(0.0, 3.0, y_18))) * smoothstep(CVK_Y0_, -6.0, y_18)) * win_1);
        T_1 = clamp((((exp((-(ax_2) * ax_2)) * (1.15 - hf_1)) + ((_e90 - 0.5) * 0.7)) + (0.15 * clamp(-(y_18), 0.0, 1.0))), 0.0, 1.0);
    }
    float wa_1 = min((0.9 + (0.1 * yp)), 2.2);
    float aa_1 = (abs(x_7) / wa_1);
    if ((aa_1 < 2.2)) {
        local_78 = (y_18 > (_e13 * 0.25));
    } else {
        local_78 = false;
    }
    bool _e162 = local_78;
    if (_e162) {
        local_79 = (y_18 < 40.0);
    } else {
        local_79 = false;
    }
    bool _e168 = local_79;
    if (_e168) {
        float _e180 = cvk_n3_(vec3((x_7 * 0.28), ((y_18 * 0.1) - (t_66 * 0.95)), ((r_11 * 0.21) + fk_5)));
        float _e181 = cvk_t1_(r_11);
        float u_42 = (t_66 - _e181);
        float _e197 = cv_beat(t_66, 6.15, 7.0);
        float puff = (((0.55 + (1.2 * exp((-(u_42) / 1.6)))) * clamp((_e13 / 8.0), 0.0, 1.0)) * mix(0.12, 1.0, _e197));
        ad = (((((clamp(((_e180 - 0.32) * 2.2), 0.0, 1.0) * exp((-(aa_1) * aa_1))) * smoothstep((_e13 * 0.25), (_e13 * 0.85), y_18)) * (1.0 - smoothstep(24.0, 40.0, y_18))) * win_1) * puff);
    }
    float _e225 = fd;
    float _e226 = ad;
    float _e227 = T_1;
    return vec3(_e225, _e226, _e227);
}

vec3 cvk_ramp(float T_2) {
    vec3 c_37 = mix(mix(CVK_F0_, CVK_F1_, smoothstep(0.1, 0.4, T_2)), mix(CVK_F2_, CVK_F3_, smoothstep(0.75, 1.0, T_2)), smoothstep(0.4, 0.75, T_2));
    return (c_37 * (0.2 + ((1.15 * T_2) * T_2)));
}

vec4 cvk_fire(CvView v_30) {
    bool local_80 = false;
    float sa[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float sb[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float key[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float bases[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float reaches[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float rates[7] = float[7](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool hit_1 = false;
    int k_21 = 0;
    bool local_81 = false;
    vec4 out_1 = vec4(0.0, 0.0, 0.0, 1.0);
    int n_3 = 0;
    int kb = 0;
    float best_1 = 0.0;
    int k_22 = 0;
    bool local_82 = false;
    float tt_1 = 0.0;
    int i_32 = 0;
    float t_83 = v_30.t;
    float _e2 = cvg_fire(t_83);
    if (!((t_83 < 5.3))) {
        local_80 = (_e2 <= 0.01);
    } else {
        local_80 = true;
    }
    bool _e11 = local_80;
    if (_e11) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    vec3 O_2 = -(v_30.C);
    bool loop_init_27 = true;
    while(true) {
        if (!loop_init_27) {
            int _e74 = k_21;
            k_21 = (_e74 + 1);
        }
        loop_init_27 = false;
        int _e29 = k_21;
        if ((_e29 < CVG_CRACKS)) {
        } else {
            break;
        }
        {
            int _e32 = k_21;
            vec2 _e33 = cvg_crack(_e32);
            int _e34 = k_21;
            bases[_e34] = _e33.x;
            int _e37 = k_21;
            reaches[_e37] = _e33.y;
            int _e40 = k_21;
            int _e45 = k_21;
            vec2 _e46 = cvk_lift_range(_e45);
            vec4 _e47 = cvk_span(_e40, _e33.x, _e33.y, O_2, v_30.rd, v_30.len, _e46);
            int _e48 = k_21;
            sa[_e48] = _e47.x;
            int _e51 = k_21;
            sb[_e51] = _e47.y;
            int _e54 = k_21;
            rates[_e54] = _e47.w;
            int _e57 = k_21;
            key[_e57] = ((_e47.x < _e47.y) ? _e47.z : 1000000000.0);
            bool _e65 = hit_1;
            if (!(_e65)) {
                local_81 = (_e47.x < _e47.y);
            } else {
                local_81 = true;
            }
            bool _e73 = local_81;
            hit_1 = _e73;
        }
    }
    bool _e77 = hit_1;
    if (!(_e77)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e87 = _group_0_binding_4_fs.sun.y;
    float sun_3 = max(_e87, 0.0);
    float _e90 = cv_k_haze();
    vec3 ashc = ((vec3(0.034, 0.03, 0.028) * (0.35 + ((0.9 * sun_3) * v_30.day))) + vec3(0.004));
    vec2 _e106 = v_uv;
    vec4 _e109 = _group_0_binding_4_fs.resolution;
    float _e123 = ign((floor(((_e106 * _e109.xy) * 0.5)) + vec2((fract((t_83 * 7.0)) * 41.0), 13.0)));
    bool loop_init_28 = true;
    while(true) {
        if (!loop_init_28) {
            int _e317 = n_3;
            n_3 = (_e317 + 1);
        }
        loop_init_28 = false;
        int _e132 = n_3;
        if ((_e132 < CVG_CRACKS)) {
        } else {
            break;
        }
        {
            kb = -1;
            best_1 = 100000000.0;
            k_22 = 0;
            bool loop_init_29 = true;
            while(true) {
                if (!loop_init_29) {
                    int _e153 = k_22;
                    k_22 = (_e153 + 1);
                }
                loop_init_29 = false;
                int _e141 = k_22;
                if ((_e141 < CVG_CRACKS)) {
                } else {
                    break;
                }
                {
                    int _e144 = k_22;
                    float _e146 = key[_e144];
                    float _e147 = best_1;
                    if ((_e146 < _e147)) {
                        int _e149 = k_22;
                        float _e151 = key[_e149];
                        best_1 = _e151;
                        int _e152 = k_22;
                        kb = _e152;
                    }
                }
            }
            int _e156 = kb;
            if (!((_e156 < 0))) {
                float _e163 = out_1.w;
                local_82 = (_e163 < 0.02);
            } else {
                local_82 = true;
            }
            bool _e167 = local_82;
            if (_e167) {
                break;
            }
            int _e168 = kb;
            key[_e168] = 1000000000.0;
            int _e171 = kb;
            float b_19 = sb[_e171];
            int _e174 = kb;
            float base_8 = bases[_e174];
            int _e177 = kb;
            float reach_8 = reaches[_e177];
            int _e180 = kb;
            float rate = rates[_e180];
            int _e183 = kb;
            float _e185 = sa[_e183];
            float dmin = max(1.1, ((b_19 - _e185) / 16.0));
            int _e191 = kb;
            float _e193 = sa[_e191];
            int _e194 = kb;
            float _e196 = sa[_e194];
            tt_1 = (_e193 + (_e123 * max(dmin, (0.015 * _e196))));
            float _e206 = _group_0_binding_4_fs.resolution.x;
            int N_4 = (16 + int((_e206 < 0.0)));
            i_32 = 0;
            bool loop_init_30 = true;
            while(true) {
                if (!loop_init_30) {
                    int _e314 = i_32;
                    i_32 = (_e314 + 1);
                }
                loop_init_30 = false;
                int _e214 = i_32;
                if ((_e214 < N_4)) {
                } else {
                    break;
                }
                {
                    float _e216 = tt_1;
                    if ((_e216 >= b_19)) {
                        break;
                    }
                    float _e219 = tt_1;
                    vec3 p0_1 = (O_2 + (v_30.rd * _e219));
                    float r_32 = length(p0_1.xz);
                    int _e226 = kb;
                    float _e227 = cvk_lift(_e226, r_32);
                    vec3 p_29 = vec3(p0_1.x, (p0_1.y - _e227), p0_1.z);
                    int _e231 = kb;
                    float _e233 = cvk_across(_e231, base_8, p_29.xz, r_32);
                    float _e234 = tt_1;
                    float dt_8 = max(dmin, (0.015 * _e234));
                    if ((abs(_e233) > 5.0)) {
                        float _e241 = tt_1;
                        tt_1 = (_e241 + clamp(((abs(_e233) - 4.5) / rate), dt_8, 25.0));
                        continue;
                    }
                    float _e249 = tt_1;
                    tt_1 = (_e249 + dt_8);
                    int _e251 = kb;
                    vec3 _e252 = cvk_dens(_e251, base_8, reach_8, p_29, r_32, _e233, t_83, _e2);
                    float _e253 = tt_1;
                    vec3 d_22 = (_e252 * smoothstep(2.0, 9.0, (_e253 - dt_8)));
                    float sf = (d_22.x * 1.5);
                    float sa2_ = ((d_22.y * 0.45) * _e90);
                    float sg = (sf + sa2_);
                    if ((sg <= 0.001)) {
                        continue;
                    }
                    float al_3 = (1.0 - exp((-(sg) * dt_8)));
                    vec3 under_3 = ((vec3(0.35, 0.07, 0.00875) * exp((-(max(p_29.y, 0.0)) / 9.0))) * min(_e2, 1.5));
                    vec3 _e290 = cvk_ramp(d_22.z);
                    vec3 ce_5 = (((_e290 * sf) + ((ashc + under_3) * sa2_)) / vec3(sg));
                    vec4 _e297 = out_1;
                    float _e300 = out_1.w;
                    float _e305 = out_1.w;
                    out_1 = vec4((_e297.xyz + ((_e300 * ce_5) * al_3)), (_e305 * (1.0 - al_3)));
                    float _e311 = out_1.w;
                    if ((_e311 < 0.02)) {
                        break;
                    }
                }
            }
        }
    }
    vec4 _e320 = out_1;
    return _e320;
}

vec4 cv_cracks_soft(CvView v_31) {
    vec4 _e1 = cvk_fire(v_31);
    return _e1;
}

vec4 cv_ground_soft(CvView v_32) {
    vec4 out_2 = vec4(0.0, 0.0, 0.0, 1.0);
    vec3 halo = vec3(0.0);
    float t_84 = v_32.t;
    if ((t_84 < 26.7)) {
        vec4 _e10 = cvg_column(v_32);
        float _e12 = cvg_col_t;
        vec4 _e13 = cvg_smoke(v_32, _e12);
        vec4 _e14 = cv_cracks_soft(v_32);
        float _e15 = cvg_col_on(t_84);
        if ((_e15 > 0.0)) {
            float _e24 = cv_red_top(t_84);
            vec2 _e25 = cv_vseg(v_32.rd, v_32.C, 0.0, _e24);
            float w_22 = (18.0 + (0.02 * _e25.y));
            float _e43 = cvg_kick(t_84);
            float _e50 = cvg_pull(t_84);
            float _e56 = cv_vis(v_32, _e25.y);
            float _e58 = cvg_k_glow();
            halo = ((((((((mix(CVG_EMBER, CVG_FLAME, 0.45) * 0.6) * w_22) / vec3((_e25.x + w_22))) * _e15) * ((1.0 + (0.6 * max(_e43, 0.0))) + (1.5 * _e50))) * _e56) * _e58) * smoothstep(90.0, 330.0, _e25.y));
        }
        vec3 _e65 = halo;
        vec4 _e69 = cvg_back;
        vec4 _e70 = cvg_over(vec4(_e65, 1.0), _e69);
        vec4 _e71 = cvg_over(_e10, _e70);
        vec4 _e72 = cvg_over(_e13, _e71);
        out_2 = _e72;
        vec4 _e73 = out_2;
        vec4 _e74 = cvg_over(_e14, _e73);
        out_2 = _e74;
        vec4 _e75 = cvg_knot(v_32);
        vec4 _e76 = out_2;
        vec4 _e77 = cvg_over(_e75, _e76);
        out_2 = _e77;
    }
    if ((t_84 > CV_HIT)) {
        vec4 _e80 = cvg_sunder(v_32);
        vec4 _e81 = out_2;
        vec4 _e82 = cvg_over(_e80, _e81);
        out_2 = _e82;
    }
    vec4 _e83 = out_2;
    float _e88 = out_2.w;
    return vec4((_e83.xyz * v_32.fade), mix(1.0, _e88, v_32.fade));
}

vec4 cvg_sparks(CvView v_33, vec3 O_1, float off, vec3 shift, float scale, float rise, float cell_1, float fill, float rw, float seed_16) {
    bool local_83 = false;
    vec2 g = vec2(0.0);
    vec2 nh = normalize((O_1.xz + vec2(0.001, 0.0)));
    vec3 n_12 = vec3(nh.x, 0.0, nh.y);
    float dn_4 = dot(v_33.rd, n_12);
    if ((dn_4 < 0.08)) {
        return vec4(0.0);
    }
    vec3 Q_2 = (O_1 + (n_12 * off));
    float th_7 = (dot(Q_2, n_12) / dn_4);
    if (!((th_7 <= 0.5))) {
        local_83 = (th_7 > v_33.len);
    } else {
        local_83 = true;
    }
    bool _e38 = local_83;
    if (_e38) {
        return vec4(0.0);
    }
    vec3 P_13 = ((v_33.rd * th_7) - shift);
    vec3 right = vec3(-(nh.y), 0.0, nh.x);
    g = (vec2(dot(P_13, right), P_13.y) / vec2(scale));
    float _e56 = g.x;
    float colid = floor((_e56 / cell_1));
    float _e60 = fh21_(vec2(colid, seed_16));
    float sp_2 = (0.55 + (0.9 * _e60));
    float _e67 = g.y;
    g.y = ((_e67 - (((rise * sp_2) * v_33.t) / scale)) + ((sin((((v_33.t * 1.3) * sp_2) + colid)) * cell_1) * 0.07));
    vec2 _e83 = g;
    vec2 id = floor((_e83 / vec2(cell_1)));
    float _e91 = fh21_((id + vec2((seed_16 * 17.0), seed_16)));
    if ((_e91 > fill)) {
        return vec4(0.0);
    }
    float _e102 = fh21_((id + vec2(((seed_16 * 3.0) + 9.0), 31.0)));
    vec2 c_38 = (((id + vec2(0.2)) + (0.6 * vec2(_e102, fract((_e102 * 13.7))))) * cell_1);
    vec2 _e114 = g;
    float d_23 = (length((_e114 - c_38)) * scale);
    float _e118 = cvg_px(th_7);
    float r_33 = max(rw, (_e118 * 0.9));
    return vec4((exp(((-(d_23) * d_23) / (r_33 * r_33))) * (rw / r_33)), (_e91 / max(fill, 0.001)), 0.0, th_7);
}

vec3 cvg_embers(CvView v_34, vec3 col_1) {
    vec3 c_18 = vec3(0.0);
    bool local_84 = false;
    int i_33 = 0;
    bool local_85 = false;
    int i_34 = 0;
    bool local_86 = false;
    int i_35 = 0;
    int i_36 = 0;
    int i_37 = 0;
    float t_85 = v_34.t;
    c_18 = col_1;
    float _e4 = cv_since_hit(t_85);
    if ((_e4 > 0.0)) {
        local_84 = (_e4 < 7.0);
    } else {
        local_84 = false;
    }
    bool _e12 = local_84;
    if (_e12) {
        vec3 B_1 = (v_34.C + vec3(0.0, (CV_BURST - ((4.0 * _e4) * _e4)), 0.0));
        float sc = (1.0 + (26.0 * (1.0 - exp((-(_e4) / 0.8)))));
        bool loop_init_31 = true;
        while(true) {
            if (!loop_init_31) {
                int _e105 = i_33;
                i_33 = (_e105 + 1);
            }
            loop_init_31 = false;
            int _e35 = i_33;
            if ((_e35 < 3)) {
            } else {
                break;
            }
            {
                int _e38 = i_33;
                float fi_12 = float(_e38);
                vec4 _e51 = cvg_sparks(v_34, B_1, (((fi_12 - 1.0) * 9.0) * sc), B_1, sc, 0.0, 2.6, 0.22, 0.3, (11.0 + fi_12));
                if ((_e51.x > 0.004)) {
                    float rr_6 = (length(((v_34.rd * _e51.w) - B_1)) / sc);
                    float keep_3 = (1.0 - smoothstep(9.0, 12.0, rr_6));
                    float _e73 = cvg_side(((v_34.rd * _e51.w) - v_34.C).xz, 30.0);
                    vec3 tint_6 = mix(mix(CVG_GOLD, CVG_WHITE, 0.4), mix(CVG_EMBER, CVG_CORE, _e51.y), _e73);
                    vec3 _e83 = c_18;
                    c_18 = (_e83 + ((((((tint_6 * _e51.x) * keep_3) * 6.0) * exp((-(_e4) / 2.2))) * smoothstep(0.08, 0.3, _e4)) * (1.0 - smoothstep(4.5, 7.0, _e4))));
                }
            }
        }
    }
    float ea_1 = (t_85 - CV_RED0_);
    if ((ea_1 > 0.0)) {
        local_85 = (ea_1 < 4.5);
    } else {
        local_85 = false;
    }
    bool _e117 = local_85;
    if (_e117) {
        vec3 B_2 = (v_34.C + vec3(0.0, ((8.0 + (62.0 * (1.0 - exp((-(ea_1) / 0.45))))) - ((4.5 * ea_1) * ea_1)), 0.0));
        float sc_1 = (1.0 + (16.0 * (1.0 - exp((-(ea_1) / 0.6)))));
        bool loop_init_32 = true;
        while(true) {
            if (!loop_init_32) {
                int _e223 = i_34;
                i_34 = (_e223 + 1);
            }
            loop_init_32 = false;
            int _e149 = i_34;
            if ((_e149 < 3)) {
            } else {
                break;
            }
            {
                int _e152 = i_34;
                float fi_13 = float(_e152);
                vec4 _e165 = cvg_sparks(v_34, B_2, (((fi_13 - 1.0) * 5.0) * sc_1), B_2, sc_1, 0.0, 2.2, 0.3, 0.28, (61.0 + fi_13));
                if ((_e165.x > 0.004)) {
                    float rr_7 = (length(((v_34.rd * _e165.w) - B_2)) / sc_1);
                    float keep_4 = (1.0 - smoothstep(3.5, 5.5, rr_7));
                    float cool_2 = smoothstep(0.3, 2.5, (ea_1 + (0.8 * _e165.y)));
                    vec3 tint_7 = mix(mix(CVG_CORE, CVG_FLAME, cool_2), vec3(0.35, 0.07, 0.0105), (step(0.7, _e165.y) * cool_2));
                    vec3 _e199 = c_18;
                    c_18 = (_e199 + (((((((tint_7 * _e165.x) * keep_4) * 7.0) * exp((-(ea_1) / 1.6))) * smoothstep(0.0, 0.08, ea_1)) * (1.0 - smoothstep(3.2, 4.5, ea_1))) * v_34.veil));
                }
            }
        }
    }
    float _e226 = cv_since_meet(t_85);
    if ((_e226 > 0.0)) {
        local_86 = (_e226 < 4.0);
    } else {
        local_86 = false;
    }
    bool _e234 = local_86;
    if (_e234) {
        vec3 B_3 = (v_34.C + vec3(0.0, (CV_MEET_Y - ((5.0 * _e226) * _e226)), 0.0));
        float sc_2 = (1.0 + (30.0 * (1.0 - exp((-(_e226) / 0.45)))));
        bool loop_init_33 = true;
        while(true) {
            if (!loop_init_33) {
                int _e327 = i_35;
                i_35 = (_e327 + 1);
            }
            loop_init_33 = false;
            int _e257 = i_35;
            if ((_e257 < 3)) {
            } else {
                break;
            }
            {
                int _e260 = i_35;
                float fi_14 = float(_e260);
                vec4 _e273 = cvg_sparks(v_34, B_3, (((fi_14 - 1.0) * 7.0) * sc_2), B_3, sc_2, 0.0, 2.2, 0.26, 0.25, (41.0 + fi_14));
                if ((_e273.x > 0.004)) {
                    float rr_8 = (length(((v_34.rd * _e273.w) - B_3)) / sc_2);
                    float keep_5 = (1.0 - smoothstep(6.0, 9.0, rr_8));
                    vec3 tint_8 = ((_e273.y < 0.5) ? mix(CVG_EMBER, CVG_CORE, fract((_e273.y * 7.0))) : mix(CVG_GOLD, CVG_WHITE, 0.35));
                    vec3 _e303 = c_18;
                    c_18 = (_e303 + (((((((tint_8 * _e273.x) * keep_5) * 7.0) * exp((-(_e226) / 1.1))) * smoothstep(0.0, 0.06, _e226)) * (1.0 - smoothstep(2.6, 4.0, _e226))) * v_34.veil));
                }
            }
        }
    }
    if ((_e4 > 1.5)) {
        float _e334 = cv_beat(_e4, 1.5, 5.0);
        float _e337 = cv_beat(_e4, 12.0, 22.0);
        float on_7 = (_e334 * (1.0 - _e337));
        if ((on_7 > 0.0)) {
            bool loop_init_34 = true;
            while(true) {
                if (!loop_init_34) {
                    int _e434 = i_36;
                    i_36 = (_e434 + 1);
                }
                loop_init_34 = false;
                int _e345 = i_36;
                if ((_e345 < 2)) {
                } else {
                    break;
                }
                {
                    int _e348 = i_36;
                    float fi_15 = float(_e348);
                    vec4 _e366 = cvg_sparks(v_34, v_34.C, ((fi_15 - 0.5) * 70.0), v_34.C, 1.0, (-3.5 - (2.0 * fi_15)), 4.5, 0.4, 0.28, (21.0 + fi_15));
                    if ((_e366.x > 0.004)) {
                        vec3 P_14 = ((v_34.rd * _e366.w) - v_34.C);
                        float r_34 = length(P_14.xz);
                        float _e396 = cvg_side(P_14.xz, 25.0);
                        float keep_6 = ((((1.0 - smoothstep(110.0, 170.0, r_34)) * smoothstep(0.0, 4.0, P_14.y)) * (1.0 - smoothstep(120.0, 170.0, P_14.y))) * _e396);
                        float glowing = step(0.85, _e366.y);
                        vec3 ash_1 = ((CVG_ASH * (0.25 + (0.75 * v_34.day))) * (0.5 + (0.5 * _e366.y)));
                        vec3 _e414 = c_18;
                        c_18 = (mix(_e414, ash_1, (clamp((((_e366.x * keep_6) * on_7) * (1.0 - glowing)), 0.0, 1.0) * 0.9)) + (((((CVG_EMBER * _e366.x) * keep_6) * on_7) * glowing) * 2.5));
                    }
                }
            }
        }
    }
    if ((_e4 > 0.8)) {
        float _e441 = cv_beat(_e4, 0.8, 3.0);
        float _e444 = cv_beat(_e4, 9.0, 15.0);
        float on_8 = (_e441 * (1.0 - _e444));
        if ((on_8 > 0.0)) {
            bool loop_init_35 = true;
            while(true) {
                if (!loop_init_35) {
                    int _e521 = i_37;
                    i_37 = (_e521 + 1);
                }
                loop_init_35 = false;
                int _e452 = i_37;
                if ((_e452 < 2)) {
                } else {
                    break;
                }
                {
                    int _e455 = i_37;
                    float fi_16 = float(_e455);
                    vec4 _e473 = cvg_sparks(v_34, v_34.C, ((fi_16 - 0.5) * 60.0), v_34.C, 1.0, (7.0 + (4.0 * fi_16)), 8.0, 0.035, 0.3, (51.0 + fi_16));
                    if ((_e473.x > 0.004)) {
                        vec3 P_15 = ((v_34.rd * _e473.w) - v_34.C);
                        float r_35 = length(P_15.xz);
                        float _e503 = cvg_side(P_15.xz, 25.0);
                        float keep_7 = ((((1.0 - smoothstep(120.0, 180.0, r_35)) * smoothstep(2.0, 10.0, P_15.y)) * (1.0 - smoothstep(190.0, 250.0, P_15.y))) * (1.0 - _e503));
                        vec3 _e507 = c_18;
                        c_18 = (_e507 + ((((mix(CVG_GOLD, CVG_WHITE, (0.5 * _e473.y)) * _e473.x) * keep_7) * on_8) * 1.4));
                    }
                }
            }
        }
    }
    vec3 _e524 = c_18;
    return _e524;
}

vec4 cvg_shell(int i_38, float t_67) {
    bool local_87 = false;
    bool local_88 = false;
    bool local_89 = false;
    if ((i_38 == 0)) {
        float _e4 = cv_since_meet(t_67);
        if (!((_e4 <= 0.0))) {
            local_87 = (_e4 > 1.6);
        } else {
            local_87 = true;
        }
        bool _e13 = local_87;
        if (_e13) {
            return vec4(0.0);
        }
        float I_7 = ((smoothstep(0.0, 0.025, _e4) * exp((-(_e4) / 0.55))) * (1.0 - smoothstep(0.85, 1.55, _e4)));
        return vec4(_e4, CV_MEET_Y, (CV_IMPACT_V * _e4), I_7);
    }
    int k_38 = (i_38 - 1);
    float _e36 = cv_surge(k_38);
    float _e37 = cv_surge_atk(k_38);
    float t0_6 = (_e36 + _e37);
    float u_43 = (t_67 - t0_6);
    if (!((u_43 <= 0.0))) {
        local_88 = (u_43 > 1.3);
    } else {
        local_88 = true;
    }
    bool _e48 = local_88;
    if (!(_e48)) {
        local_89 = (t_67 > CV_HIT);
    } else {
        local_89 = true;
    }
    bool _e55 = local_89;
    if (_e55) {
        return vec4(0.0);
    }
    float _e58 = cv_surge_amp(k_38);
    float I_8 = (((((0.42 * _e58) / 32.0) * smoothstep(0.0, 0.05, u_43)) * exp((-(u_43) / 0.45))) * (1.0 - smoothstep(0.7, 1.25, u_43)));
    float _e91 = cv_surge_amp(k_38);
    float R_11 = ((((88.0 * (1.0 - exp((-(u_43) / 0.55)))) * 1.6) + (30.0 * u_43)) * (1.0 + (0.4 * smoothstep(24.0, 38.0, _e91))));
    float _e100 = cv_meet_y(t0_6);
    return vec4(u_43, _e100, R_11, I_8);
}

vec3 cvg_shell_tint(int i_39) {
    if ((i_39 == 0)) {
        return mix(CVG_WHITE, CVG_CORE, 0.3);
    }
    float _e17 = cv_surge_sign((i_39 - 1));
    return ((_e17 > 0.0) ? mix(CVG_FLAME, CVG_CORE, 0.4) : mix(CVG_GOLD, CVG_WHITE, 0.3));
}

vec3 cvg_shock(CvView v_35, vec3 col_2, vec3 M_2, float R_6, float w_6, float I_2, vec3 tint, float ring, float seed_17) {
    vec3 c_19 = vec3(0.0);
    bool local_90 = false;
    c_19 = col_2;
    vec2 _e11 = cv_pt(v_35.rd, M_2);
    if ((_e11.x < (R_6 + (2.5 * w_6)))) {
        float x_18 = _e11.x;
        float lim_3 = ((R_6 / sqrt((max(((R_6 * R_6) - (x_18 * x_18)), 0.0) + ((0.9 * w_6) * R_6)))) * exp(-(pow((max((x_18 - R_6), 0.0) / w_6), 2.0))));
        float hh_5 = sqrt(max(((R_6 * R_6) - (x_18 * x_18)), 0.0));
        float tn_2 = (_e11.y - hh_5);
        float tf_2 = (_e11.y + hh_5);
        float _e48 = cv_vis(v_35, tn_2);
        float vn = (_e48 * smoothstep(2.0, 18.0, tn_2));
        float _e53 = cv_vis(v_35, tf_2);
        float vf = (_e53 * smoothstep(2.0, 18.0, tf_2));
        vec3 dn_5 = normalize((((v_35.rd * max(tn_2, 0.0)) - M_2) + vec3(0.0, 0.001, 0.0)));
        float _e80 = fvnoise(((dn_5.xz * 6.0) + vec2(((dn_5.y * 4.0) + seed_17), (seed_17 * 1.7))));
        float pz = (0.45 + (0.9 * _e80));
        float _e93 = cvg_side(((v_35.rd * max(tn_2, 0.0)) - v_35.C).xz, 25.0);
        vec3 tc_6 = mix(tint, (tint * mix(vec3(1.0, 0.9, 0.7), vec3(1.0, 0.55, 0.3), _e93)), 0.5);
        float k_39 = (((((I_2 * min(lim_3, 6.0)) * pz) * 0.5) * (vn + vf)) * v_35.veil);
        vec3 _e116 = c_19;
        vec3 _e121 = c_19;
        c_19 = ((_e116 + ((tc_6 * k_39) * 0.24)) + ((_e121 * k_39) * 0.14));
        float bend = (((I_2 * smoothstep(0.55, 1.0, (x_18 / R_6))) * exp(-(pow((max((x_18 - R_6), 0.0) / w_6), 2.0)))) * vn);
        if ((bend > 0.01)) {
            vec3 _e143 = project_rel(M_2);
            float _e147 = _group_0_binding_4_fs.resolution.x;
            float _e151 = _group_0_binding_4_fs.resolution.y;
            float asp = (_e147 / _e151);
            vec2 _e154 = v_uv;
            vec2 dir_5 = normalize((((_e154 - _e143.xy) * vec2(asp, 1.0)) + vec2(1e-5, 0.0)));
            vec2 o_5 = (((dir_5 * bend) * 0.02) / vec2(asp, 1.0));
            vec2 _e174 = v_uv;
            vec4 _e176 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e174), 0.0);
            vec3 _e178 = srgb_to_linear(_e176.xyz);
            vec2 _e182 = v_uv;
            vec4 _e185 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e182 - o_5)), 0.0);
            vec3 _e187 = srgb_to_linear(_e185.xyz);
            vec3 _e188 = c_19;
            c_19 = (_e188 + (_e187 - _e178));
        }
    }
    if ((ring > 0.0)) {
        local_90 = (abs(v_35.rd.y) > 0.0001);
    } else {
        local_90 = false;
    }
    bool _e201 = local_90;
    if (_e201) {
        float tp_1 = (M_2.y / v_35.rd.y);
        if ((tp_1 > 0.0)) {
            vec3 Q_3 = ((v_35.rd * tp_1) - M_2);
            float rq = length(Q_3.xz);
            float wr = ((1.5 * w_6) + 2.0);
            float x_19 = (rq - (R_6 * 1.03));
            if ((abs(x_19) < (3.0 * wr))) {
                float _e233 = fvnoise(vec2(((atan(Q_3.z, Q_3.x) * 9.0) + seed_17), (R_6 * 0.02)));
                float torn = (0.35 + (0.9 * _e233));
                float _e246 = cv_vis(v_35, tp_1);
                float k_40 = ((((((exp(((-(x_19) * x_19) / (wr * wr))) * torn) * ring) * I_2) * _e246) * smoothstep(2.0, 18.0, tp_1)) * v_35.veil);
                vec3 _e254 = c_19;
                vec3 _e259 = c_19;
                c_19 = ((_e254 + ((tint * k_40) * 0.5)) + ((_e259 * k_40) * 0.2));
            }
        }
    }
    vec3 _e264 = c_19;
    return _e264;
}

vec3 cvg_disc(CvView v_36, vec3 col_3, vec3 M_3, vec4 sh_1, float big, vec3 tint_1, float up_1, float seed_18) {
    bool local_91 = false;
    float e = 0.0;
    float lit = 0.0;
    int i_40 = 0;
    if (!((big <= 0.0))) {
        local_91 = (abs(v_36.rd.y) < 0.0001);
    } else {
        local_91 = true;
    }
    bool _e19 = local_91;
    if (_e19) {
        return col_3;
    }
    float tp_2 = (M_3.y / v_36.rd.y);
    if ((tp_2 <= 0.0)) {
        return col_3;
    }
    float R_12 = (12.0 + (0.5 * sh_1.z));
    float _e35 = cvg_px(tp_2);
    float rt_1 = max((2.2 + (0.035 * R_12)), (_e35 * 2.0));
    vec3 Q0_ = ((v_36.rd * tp_2) - M_3);
    if ((length(Q0_.xz) > ((R_12 * 1.12) + ((3.0 * rt_1) / max(abs(v_36.rd.y), 0.15))))) {
        return col_3;
    }
    float ds_1 = (min(((1.6 * rt_1) / abs(v_36.rd.y)), (3.0 * rt_1)) * 0.5);
    bool loop_init_36 = true;
    while(true) {
        if (!loop_init_36) {
            int _e196 = i_40;
            i_40 = (_e196 + 1);
        }
        loop_init_36 = false;
        int _e73 = i_40;
        if ((_e73 < 4)) {
        } else {
            break;
        }
        {
            int _e76 = i_40;
            float tk_3 = (tp_2 + ((float(_e76) - 1.5) * ds_1));
            vec3 Q_4 = ((v_36.rd * tk_3) - M_3);
            float rq_1 = length(Q_4.xz);
            float ang_7 = atan(Q_4.z, Q_4.x);
            float _e100 = fvnoise(vec2(((ang_7 * 7.0) + seed_18), ((rq_1 * 0.06) - (sh_1.x * 5.0))));
            float _e108 = fvnoise(vec2(((ang_7 * 5.0) + seed_18), (sh_1.x * 2.0)));
            float Re = (R_12 * (1.0 + (0.08 * (_e108 - 0.5))));
            float rti = (rt_1 * (0.7 + (0.6 * _e100)));
            vec2 d_24 = vec2((rq_1 - Re), Q_4.y);
            float dr_2 = length(d_24);
            float rim = exp(((-(dr_2) * dr_2) / (rti * rti)));
            float sth = ((rti * 0.45) * pow(clamp((rq_1 / Re), 0.0, 1.0), 2.0));
            float fill_1 = ((((exp(((-(Q_4.y) * Q_4.y) / max((sth * sth), 0.05))) * smoothstep(8.0, 14.0, rq_1)) * (1.0 - smoothstep(-(rti), (0.2 * rti), (rq_1 - Re)))) * (0.25 + (0.7 * _e100))) * 0.45);
            vec2 nrm_1 = (d_24 / vec2(max(dr_2, 0.001)));
            float l_2 = clamp(((0.5 - (0.45 * nrm_1.x)) + ((0.45 * up_1) * nrm_1.y)), 0.0, 1.0);
            float _e180 = e;
            e = ((_e180 + rim) + fill_1);
            float _e183 = lit;
            lit = (_e183 + ((rim * (0.35 + (0.9 * l_2))) + (fill_1 * (0.5 + (0.5 * _e100)))));
        }
    }
    float _e201 = cv_vis(v_36, tp_2);
    float k_41 = ((((((sh_1.w * big) * _e201) * smoothstep(2.0, 18.0, tp_2)) * v_36.veil) * min(((2.0 * ds_1) / max(rt_1, 0.001)), 2.5)) * 0.25);
    vec3 sh_c = (tint_1 * mix(vec3(0.75, 0.3, 0.2), vec3(0.55, 0.68, 1.0), step(0.0, up_1)));
    float _e236 = lit;
    float _e237 = e;
    vec3 cc_4 = mix((sh_c * 0.45), mix(tint_1, CVG_WHITE, 0.2), clamp((_e236 / max(_e237, 0.001)), 0.0, 1.0));
    float _e243 = e;
    float _e251 = e;
    return ((col_3 + (((cc_4 * min(_e243, 4.0)) * k_41) * 1.6)) - (col_3 * min(((_e251 * k_41) * 0.25), 0.35)));
}

vec3 cvg_meet(CvView v_37, vec3 col_4) {
    vec3 c_20 = vec3(0.0);
    bool local_92 = false;
    int i_41 = 0;
    bool local_93 = false;
    bool local_94 = false;
    float t_86 = v_37.t;
    c_20 = col_4;
    float _e4 = cvg_red_spd(t_86);
    if ((_e4 > 0.003)) {
        float _e7 = cv_red_top(t_86);
        vec3 H_4 = (v_37.C + vec3(0.0, (_e7 - 2.0), 0.0));
        vec2 _e16 = cv_pt(v_37.rd, H_4);
        float _e24 = cvg_px(_e16.y);
        float w_23 = max((CV_BEAM_R * (0.8 + (0.3 * _e4))), (_e24 * 1.5));
        float g_9 = (exp(((-(_e16.x) * _e16.x) / (w_23 * w_23))) + ((0.15 * w_23) / (_e16.x + w_23)));
        vec3 _e41 = c_20;
        float _e51 = cv_vis(v_37, _e16.y);
        float _e55 = cvg_k_glow();
        c_20 = (_e41 + ((((((mix(CVG_MOLTEN, CVG_WHITE, 0.3) * g_9) * 2.2) * _e4) * _e51) * v_37.veil) * _e55));
    }
    float _e58 = cv_since_meet(t_86);
    vec3 M0_ = (v_37.C + vec3(0.0, 130.0, 0.0));
    if ((_e58 > 0.0)) {
        local_92 = (_e58 < 2.0);
    } else {
        local_92 = false;
    }
    bool _e72 = local_92;
    if (_e72) {
        vec2 _e74 = cv_pt(v_37.rd, M0_);
        float _e88 = cvg_k_flash();
        float I_9 = (((14.0 * exp((-(_e58) / 0.05))) + (0.7 * exp((-(_e58) / 0.22)))) * _e88);
        float w_24 = (5.0 + (16.0 * (1.0 - exp((-(max(_e58, 0.0)) / 0.1)))));
        float g_10 = (exp(((-(_e74.x) * _e74.x) / (w_24 * w_24))) + ((0.12 * w_24) / (_e74.x + w_24)));
        vec3 _e115 = c_20;
        float _e120 = cv_vis(v_37, _e74.y);
        c_20 = (_e115 + (((CVG_WHITE * g_10) * I_9) * _e120));
        if ((_e58 > 0.0)) {
            vec3 _e125 = c_20;
            float _e136 = cvg_k_flash();
            c_20 = mix(_e125, vec3(1.4, 1.3299999, 1.204), clamp(((0.45 * exp((-(_e58) / 0.035))) * _e136), 0.0, 1.0));
        }
    }
    bool loop_init_37 = true;
    while(true) {
        if (!loop_init_37) {
            int _e240 = i_41;
            i_41 = (_e240 + 1);
        }
        loop_init_37 = false;
        int _e142 = i_41;
        if ((_e142 < 7)) {
        } else {
            break;
        }
        {
            int _e145 = i_41;
            vec4 _e146 = cvg_shell(_e145, t_86);
            if ((_e146.w <= 0.0)) {
                continue;
            }
            vec3 M_5 = (v_37.C + vec3(0.0, _e146.y, 0.0));
            int _e166 = i_41;
            float w_25 = ((_e166 == 0) ? (4.0 + (10.0 * _e146.x)) : (3.0 + (6.0 * _e146.x)));
            vec3 _e170 = c_20;
            int _e173 = i_41;
            vec3 _e174 = cvg_shell_tint(_e173);
            int _e175 = i_41;
            int _e181 = i_41;
            vec3 _e185 = cvg_shock(v_37, _e170, M_5, _e146.z, w_25, _e146.w, _e174, ((_e175 == 0) ? 1.0 : 0.45), (float(_e181) * 3.7));
            c_20 = _e185;
            int _e186 = i_41;
            if ((_e186 > 0)) {
                vec3 _e189 = c_20;
                int _e190 = i_41;
                float _e193 = cv_surge_amp((_e190 - 1));
                int _e197 = i_41;
                vec3 _e198 = cvg_shell_tint(_e197);
                int _e199 = i_41;
                float _e202 = cv_surge_sign((_e199 - 1));
                int _e204 = i_41;
                vec3 _e208 = cvg_disc(v_37, _e189, M_5, _e146, smoothstep(24.0, 38.0, _e193), _e198, -(_e202), (float(_e204) * 2.3));
                c_20 = _e208;
            }
            int _e209 = i_41;
            if ((_e209 == 0)) {
                local_93 = (_e146.x > 0.05);
            } else {
                local_93 = false;
            }
            bool _e218 = local_93;
            if (_e218) {
                vec3 _e219 = c_20;
                vec3 _e239 = cvg_shock(v_37, _e219, M_5, (_e146.z * 0.72), (w_25 * 1.4), ((_e146.w * 0.45) * smoothstep(0.05, 0.2, _e146.x)), mix(CVG_GOLD, CVG_FLAME, 0.5), 0.0, 9.1);
                c_20 = _e239;
            }
        }
    }
    if ((_e58 > 0.0)) {
        local_94 = (t_86 < 26.1);
    } else {
        local_94 = false;
    }
    bool _e250 = local_94;
    if (_e250) {
        float _e252 = cv_meet_y(t_86);
        vec3 M_6 = (v_37.C + vec3(0.0, _e252, 0.0));
        vec2 _e258 = cv_pt(v_37.rd, M_6);
        float _e259 = cvg_pull(t_86);
        float _e260 = cvg_knot_r(t_86);
        vec3 X_1 = ((v_37.rd * _e258.y) - M_6);
        float dh_2 = length(X_1.xz);
        vec2 dd_1 = (X_1.xz / vec2(max(dh_2, 0.001)));
        float _e273 = cvg_px(_e258.y);
        float px_5 = (_e273 * 1.5);
        float _e285 = fvnoise3_(vec3((dd_1 * 2.2), ((t_86 * 0.5) + 1.3)));
        float wr_1 = max(((0.75 * _e260) * (0.6 + (0.8 * _e285))), px_5);
        float wv = max((0.1 * _e260), px_5);
        float dv_1 = X_1.y;
        float g_11 = exp(((-((dh_2 / wr_1)) * (dh_2 / wr_1)) - ((dv_1 / wv) * (dv_1 / wv))));
        if ((g_11 > 0.001)) {
            float _e307 = cvg_ej_age(dh_2);
            vec2 _e309 = cvg_feed((t_86 - _e307));
            float fe = _e309.x;
            vec3 _e311 = c_20;
            float _e317 = cvg_wk(t_86);
            float _e333 = cv_vis(v_37, _e258.y);
            float _e337 = cvg_k_glow();
            c_20 = (_e311 + (((((mix(vec3(1.11, 0.36, 0.066), CVG_KGOLD, (0.5 - (0.35 * _e317))) * g_11) * ((0.18 + (0.2 * fe)) + (2.0 * _e259))) * _e333) * v_37.veil) * _e337));
        }
    }
    vec3 _e340 = c_20;
    return _e340;
}

vec3 cvg_land(CvView v_38, vec3 col_5) {
    vec3 L_3 = vec3(0.0);
    vec3 E = vec3(0.0);
    float shade = 0.0;
    float top_1 = 0.0;
    bool local_95 = false;
    int i_42 = 0;
    bool local_96 = false;
    if (v_38.sky) {
        return col_5;
    }
    float t_87 = v_38.t;
    float _e4 = cv_since_hit(t_87);
    vec3 P_16 = (v_38.rel - v_38.C);
    float r_36 = length(P_16.xz);
    float _e20 = cvg_side(P_16.xz, 6.0);
    float _e21 = cvg_col_on(t_87);
    float ea_2 = (t_87 - CV_RED0_);
    float _e24 = cvg_strain(t_87);
    if ((_e24 > 0.0)) {
        float _e31 = fvnoise(vec2((t_87 * 6.0), 2.3));
        float fl_1 = (0.75 + (0.5 * _e31));
        vec3 _e36 = L_3;
        float _e67 = cvg_k_glow();
        L_3 = (_e36 + ((((mix(CVG_EMBER, CVG_FLAME, _e24) * _e24) * fl_1) * ((1.6 / (1.0 + pow((length(vec2(r_36, (max(P_16.y, 0.0) * 1.5))) / 20.0), 2.0))) + (0.25 / (1.0 + pow((r_36 / 60.0), 2.0))))) * _e67));
    }
    if ((_e21 > 0.0)) {
        float _e72 = cv_red_top(t_87);
        top_1 = _e72;
        if ((ea_2 > 0.0)) {
            local_95 = (ea_2 < 7.0);
        } else {
            local_95 = false;
        }
        bool _e81 = local_95;
        if (_e81) {
            float _e82 = top_1;
            vec4 _e83 = cvg_gout(ea_2);
            top_1 = max(_e82, _e83.y);
        }
        float _e87 = top_1;
        float dy_5 = (max((P_16.y - _e87), 0.0) + max(-(P_16.y), 0.0));
        float dl = length(vec2(r_36, dy_5));
        float _e98 = cvg_burst(ea_2);
        float _e99 = cvg_kick(t_87);
        float _e106 = cvg_pull(t_87);
        float _e110 = cvg_descent(t_87);
        float _e118 = cvg_k_glow();
        float ir = ((((((1.0 + (0.6 * max(_e99, 0.0))) + (2.0 * _e106)) + (1.2 * _e110)) + (2.2 * _e98)) * _e21) * _e118);
        vec3 _e120 = L_3;
        L_3 = (_e120 + (((CVG_FLAME * ir) * ((1.8 / (1.0 + pow((dl / 46.0), 2.0))) + (0.3 / (1.0 + pow((dl / (130.0 + (90.0 * _e98))), 2.0))))) * mix(0.55, 1.0, _e20)));
    }
    float _e149 = cv_since_meet(t_87);
    float _e155 = cv_beat(t_87, CV_HIT, 26.2);
    float kon = (smoothstep(0.0, 0.03, _e149) * (1.0 - _e155));
    if ((kon > 0.0)) {
        float _e161 = cv_meet_y(t_87);
        float dm = length((P_16 - vec3(0.0, _e161, 0.0)));
        vec2 _e167 = cvg_feed(t_87);
        float _e179 = cvg_pull(t_87);
        float _e191 = cvg_k_glow();
        float _e193 = cvg_collapse(t_87);
        float ig = ((((((1.0 + min((1.2 * max((_e167.x - 0.6), 0.0)), 1.5)) + (4.0 * _e179)) + (5.0 * exp((-(_e149) / 0.12)))) * kon) * _e191) * (1.0 - (0.85 * _e193)));
        float _e199 = cvg_pull(t_87);
        float g_12 = (ig / (1.0 + pow((dm / (130.0 * (1.0 - (0.4 * _e199)))), 2.0)));
        vec3 _e212 = L_3;
        L_3 = (_e212 + (mix(vec3(0.9, 0.792, 0.594), vec3(1.3, 0.494, 0.077999994), _e20) * g_12));
        float _e225 = cv_seam();
        float _e228 = cv_seam();
        float sd_4 = abs(dot(P_16.xz, vec2(-(sin(_e225)), cos(_e228))));
        vec3 _e233 = E;
        E = (_e233 + ((((CVG_WHITE * exp((-(sd_4) / 1.8))) * g_12) * 0.12) * (1.0 - smoothstep(60.0, 140.0, r_36))));
    }
    bool loop_init_38 = true;
    while(true) {
        if (!loop_init_38) {
            int _e303 = i_42;
            i_42 = (_e303 + 1);
        }
        loop_init_38 = false;
        int _e252 = i_42;
        if ((_e252 < 7)) {
        } else {
            break;
        }
        {
            int _e255 = i_42;
            vec4 _e256 = cvg_shell(_e255, t_87);
            if (!((_e256.w <= 0.0))) {
                local_96 = (_e256.z <= _e256.y);
            } else {
                local_96 = true;
            }
            bool _e267 = local_96;
            if (_e267) {
                continue;
            }
            float x_20 = (r_36 - sqrt(((_e256.z * _e256.z) - (_e256.y * _e256.y))));
            float wd = (6.0 + (0.06 * _e256.z));
            vec3 _e282 = L_3;
            int _e283 = i_42;
            vec3 _e284 = cvg_shell_tint(_e283);
            L_3 = (_e282 + ((((_e284 * exp(((-(x_20) * x_20) / (wd * wd)))) * _e256.w) * 0.9) * smoothstep(_e256.y, (_e256.y + 25.0), _e256.z)));
        }
    }
    if ((_e4 > 0.0)) {
        float _e308 = cvg_front(_e4);
        float fd_1 = ((((1.0 - smoothstep(1.5, 4.5, _e4)) * (0.35 + (0.65 * exp((-(_e4) / 0.8))))) * 300.0) / (300.0 + _e308));
        float x1_1 = (r_36 - _e308);
        float x2_ = (r_36 - (0.96 * _e308));
        vec3 _e332 = L_3;
        L_3 = (_e332 + (((mix(CVG_GOLD, CVG_WHITE, 0.15) * ((exp(((-(x1_1) * x1_1) / 70.0)) * 4.0) + ((exp((min(x1_1, 0.0) / 40.0)) * step(x1_1, 0.0)) * 0.5))) * fd_1) * (1.0 - _e20)));
        vec3 _e361 = L_3;
        L_3 = (_e361 + (((CVG_FLAME * ((exp(((-(x2_) * x2_) / 110.0)) * 4.5) + ((exp((min(x2_, 0.0) / 60.0)) * step(x2_, 0.0)) * 0.8))) * fd_1) * _e20));
        vec3 _e385 = L_3;
        L_3 = (_e385 + ((((vec3(0.4, 0.080000006, 0.012) * smoothstep(0.5, 2.0, _e4)) * exp((-(_e4) / 6.0))) * (1.0 - smoothstep((_e308 - 40.0), _e308, r_36))) * _e20));
        float rp_2 = min((0.97 * _e308), 290.0);
        float under_4 = (1.0 - smoothstep((rp_2 - 30.0), (rp_2 + 6.0), r_36));
        vec2 wd_1 = ((vec2(3.2, 1.3) * _e4) * smoothstep(0.1, 1.0, _e4));
        float _e446 = fvnoise3_(((vec3((P_16.x - wd_1.x), (30.0 + (0.9 * _e4)), (P_16.z - wd_1.y)) * 0.012) + vec3(0.0, (-0.03 * _e4), (0.02 * _e4))));
        float bk_1 = smoothstep(0.38, 0.68, _e446);
        vec2 _e469 = cvg_seam_n();
        shade = ((((((0.62 * _e20) * under_4) * (0.3 + (0.7 * bk_1))) * smoothstep(0.1, 0.8, _e4)) * (1.0 - smoothstep(7.0, 20.0, _e4))) * smoothstep(4.0, 34.0, abs(dot(P_16.xz, _e469))));
        vec3 _e476 = L_3;
        L_3 = (_e476 + ((((((mix(CVG_GOLD, CVG_WHITE, 0.15) * 0.9) * (1.0 - _e20)) * under_4) * smoothstep(0.1, 0.6, _e4)) * (0.4 + (0.6 * exp((-(_e4) / 2.0))))) * (1.0 - smoothstep(5.0, 14.0, _e4))));
        vec4 _e507 = cvg_sheet(_e4);
        if ((_e507.z > 0.0)) {
            vec2 _e512 = cvg_seam_n();
            float sd_5 = abs(dot(P_16.xz, _e512));
            vec2 _e516 = cvg_seam_dir();
            float ua = (abs(dot(P_16.xz, _e516)) / max(_e507.x, 1.0));
            float _e530 = cvg_k_flash();
            float ea_3 = ((_e507.z * (1.0 - smoothstep(0.75, 1.05, ua))) * _e530);
            vec3 st_1 = mix(mix(CVG_WHITE, CVG_GOLD, 0.35), mix(vec3(0.9, 0.9, 0.92), vec3(1.0, 0.3, 0.06), _e20), smoothstep(0.1, 0.5, _e4));
            vec3 _e549 = L_3;
            L_3 = ((_e549 + (((CVG_WHITE * ea_3) * 2.2) * exp((-(sd_5) / 4.0)))) + ((st_1 * ea_3) * ((1.0 * exp((-(sd_5) / 10.0))) + (1.3 / (1.0 + pow((sd_5 / 45.0), 2.0))))));
            vec3 _e578 = E;
            E = (_e578 + (((CVG_WHITE * ea_3) * exp((-(sd_5) / 2.5))) * 0.6));
        }
        float cg = (((1.0 - smoothstep(37.8, 88.2, r_36)) * smoothstep(0.5, 2.0, _e4)) * exp((-(_e4) / mix(6.0, 14.0, _e20))));
        vec3 _e605 = L_3;
        L_3 = (_e605 + (((CVG_EMBER * cg) * mix(0.6, 2.0, _e20)) * smoothstep(-1.0, -8.0, P_16.y)));
        vec3 _e618 = E;
        E = (_e618 + (((CVG_EMBER * cg) * mix(0.02, 0.25, _e20)) * smoothstep(-2.0, -14.0, P_16.y)));
    }
    float _e631 = shade;
    vec3 cs_3 = (col_5 * (1.0 - _e631));
    vec3 _e635 = L_3;
    float _e638 = L_3.x;
    float _e640 = L_3.y;
    float _e642 = L_3.z;
    vec3 _e652 = E;
    return ((cs_3 + ((cs_3 * _e635) / vec3((1.0 + (0.3 * max(_e638, max(_e640, _e642))))))) + _e652);
}

vec3 cvg_arcs(CvView v_39, vec3 col_6) {
    vec3 c_21 = vec3(0.0);
    int i_43 = 0;
    float t_88 = v_39.t;
    float _e8 = cv_beat(t_88, 25.95, CV_HIT);
    float on_9 = (smoothstep(CV_MEET, 13.08, t_88) * (1.0 - _e8));
    if ((on_9 <= 0.0)) {
        return col_6;
    }
    float _e15 = cv_meet_y(t_88);
    vec3 M_7 = (v_39.C + vec3(0.0, _e15, 0.0));
    vec3 _e20 = project_rel(M_7);
    if ((_e20.z < 0.0)) {
        return col_6;
    }
    c_21 = col_6;
    float dM = length(M_7);
    float _e29 = _group_0_binding_4_fs.resolution.x;
    float _e33 = _group_0_binding_4_fs.resolution.y;
    float asp_1 = (_e29 / _e33);
    float _e40 = _group_0_binding_4_fs.view_params.w;
    float toscr = (1.0 / ((dM * 2.0) * tan((_e40 * 0.5))));
    vec2 _e48 = v_uv;
    vec2 q_21 = ((_e48 - _e20.xy) * vec2(asp_1, 1.0));
    vec2 _e54 = cvg_feed(t_88);
    float fl_2 = clamp(((_e54.x - 0.6) / 0.8), 0.0, 1.0);
    float _e61 = cvg_pull(t_88);
    float _e62 = cvg_knot_r(t_88);
    float rk = ((0.85 * _e62) * toscr);
    float reach_9 = ((46.0 * (1.0 - (0.4 * _e61))) * toscr);
    if ((length(q_21) > (rk + (1.6 * reach_9)))) {
        return col_6;
    }
    float _e78 = cv_vis(v_39, dM);
    vec3 _e84 = project_rel((M_7 + vec3(0.0, 12.0, 0.0)));
    vec2 du_1 = ((_e84.xy - _e20.xy) * vec2(asp_1, 1.0));
    vec2 upn = (du_1 / vec2(max(length(du_1), 1e-6)));
    vec2 across = vec2(-(upn.y), upn.x);
    float thr = ((0.3 + (0.5 * fl_2)) + (0.4 * _e61));
    float _e112 = _group_0_binding_4_fs.resolution.w;
    float wid_2 = max((1.5 * toscr), (1.6 * _e112));
    bool loop_init_39 = true;
    while(true) {
        if (!loop_init_39) {
            int _e318 = i_43;
            i_43 = (_e318 + 1);
        }
        loop_init_39 = false;
        int _e118 = i_43;
        if ((_e118 < 3)) {
        } else {
            break;
        }
        {
            int _e121 = i_43;
            float fi_17 = float(_e121);
            float _e125 = fh21_(vec2(fi_17, 0.7));
            float rate_1 = (1.7 + (1.3 * _e125));
            float _e139 = fvnoise(vec2((t_88 * 1.1), (fi_17 * 5.0)));
            float ph_3 = (((t_88 * rate_1) + (fi_17 * 0.37)) + (0.6 * _e139));
            float ep = floor(ph_3);
            float fr_1 = fract(ph_3);
            float _e148 = fh21_(vec2(ep, (fi_17 * 3.1)));
            float want = clamp(((thr - _e148) / 0.15), 0.0, 1.0);
            if ((want <= 0.0)) {
                continue;
            }
            float _e160 = fh21_(vec2(ep, ((fi_17 * 5.7) + 1.0)));
            float ang_8 = (_e160 * TAU);
            vec2 d0_1 = normalize(((across * cos(ang_8)) + (upn * (0.45 * sin(ang_8)))));
            float _e174 = fh21_(vec2(ep, (fi_17 + 9.0)));
            float len_3 = (reach_9 * (0.55 + (0.45 * _e174)));
            vec2 a0_ = (d0_1 * rk);
            float sd_6 = ((ep * 1.7) + fi_17);
            float tq_2 = (t_88 * 1.2);
            vec3 _e188 = bolt_line(q_21, a0_, (a0_ + (d0_1 * len_3)), sd_6, tq_2, wid_2);
            float _e192 = fh21_(vec2(ep, (fi_17 + 2.0)));
            float u0_ = (0.35 + (0.3 * _e192));
            vec2 nr = vec2(-(d0_1.y), d0_1.x);
            float _e204 = bolt_disp(len_3, u0_, sd_6, tq_2);
            vec2 bp = ((a0_ + ((d0_1 * len_3) * u0_)) + (nr * _e204));
            float _e210 = fh21_(vec2(ep, (fi_17 + 4.0)));
            float sg_1 = ((_e210 < 0.5) ? 1.0 : -1.0);
            vec2 d1_ = normalize((d0_1 + ((nr * sg_1) * 0.8)));
            vec3 _e232 = bolt_line(q_21, bp, (bp + (((d1_ * len_3) * (1.0 - u0_)) * 0.75)), (sd_6 + 3.3), tq_2, (wid_2 * 0.7));
            float core_3 = max(_e188.x, (_e232.x * 0.8));
            float glow_3 = max(_e188.y, (_e232.y * 0.7));
            float halo_2 = (1.0 / (1.0 + pow((length((q_21 - (a0_ + ((d0_1 * len_3) * 0.4)))) / ((len_3 * 0.45) + 1e-5)), 2.0)));
            float life = ((smoothstep(0.0, 0.05, fr_1) * pow((1.0 - fr_1), 1.3)) * want);
            float _e277 = fh21_(vec2(ep, ((fi_17 * 2.3) + 4.0)));
            vec3 tint_9 = ((((dot(d0_1, upn) + (0.3 * _e277)) - 0.15) > 0.0) ? CVG_GOLD : CVG_FLAME);
            vec3 _e286 = c_21;
            c_21 = (_e286 + ((((((((((mix(tint_9, CVG_WHITE, 0.4) * core_3) * 2.4) + ((tint_9 * glow_3) * 1.4)) + ((tint_9 * halo_2) * 0.1)) * life) * on_9) * _e78) * v_39.veil) * (1.0 - (_e188.z * 0.4))) * (0.8 + (0.3 * fl_2))));
        }
    }
    vec3 _e321 = c_21;
    return _e321;
}

vec3 cvg_haze(CvView v_40, vec3 col_7) {
    bool local_97 = false;
    float t_89 = v_40.t;
    float _e3 = cvg_fire(t_89);
    float _e4 = cvg_strain(t_89);
    float _e8 = cvg_k_haze();
    float k_42 = ((_e3 + (1.2 * _e4)) * _e8);
    if ((k_42 <= 0.02)) {
        return col_7;
    }
    vec2 nh_1 = normalize((v_40.C.xz + vec2(0.001, 0.0)));
    float dn_6 = dot(v_40.rd.xz, nh_1);
    if ((dn_6 < 0.1)) {
        return col_7;
    }
    float th_8 = (dot(v_40.C.xz, nh_1) / dn_6);
    if (!((th_8 <= 1.0))) {
        local_97 = (th_8 > (v_40.len - 1.0));
    } else {
        local_97 = true;
    }
    bool _e38 = local_97;
    if (_e38) {
        return col_7;
    }
    vec3 P_17 = ((v_40.rd * th_8) - v_40.C);
    float u_44 = dot(P_17.xz, vec2(-(nh_1.y), nh_1.x));
    float m_6 = ((((1.0 - smoothstep(25.0, 55.0, abs(u_44))) * smoothstep(-2.0, 4.0, P_17.y)) * (1.0 - smoothstep(20.0, 70.0, P_17.y))) * (1.0 - smoothstep((v_40.len - 16.0), (v_40.len - 1.0), th_8)));
    if ((m_6 <= 0.0)) {
        return col_7;
    }
    float _e88 = fvnoise(vec2((u_44 * 0.35), ((P_17.y * 0.3) - (t_89 * 7.0))));
    float _e100 = fvnoise(vec2(((u_44 * 0.35) + 9.0), ((P_17.y * 0.3) - (t_89 * 6.0))));
    vec2 n_13 = (vec2(_e88, _e100) - vec2(0.5));
    float _e110 = _group_0_binding_4_fs.view_params.w;
    vec2 o_6 = ((((n_13 * 0.45) / vec2(((th_8 * tan((_e110 * 0.5))) * 2.0))) * m_6) * k_42);
    vec2 _e124 = v_uv;
    vec4 _e126 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e124), 0.0);
    vec3 _e128 = srgb_to_linear(_e126.xyz);
    vec2 _e132 = v_uv;
    float _e136 = _group_0_binding_4_fs.resolution.y;
    float _e140 = _group_0_binding_4_fs.resolution.x;
    vec4 _e147 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e132 + (o_6 * vec2((_e136 / _e140), 1.0)))), 0.0);
    vec3 _e149 = srgb_to_linear(_e147.xyz);
    return (col_7 + (_e149 - _e128));
}

vec2 cvg_fold(float along, float y_9, float a_15, float k_23, float curt) {
    float _e13 = fvnoise(vec2((along * 0.007), ((y_9 * 0.0055) - (a_15 * 0.08))));
    float _e25 = fvnoise(vec2(((along * 0.022) + (k_23 * 1.3)), ((y_9 * 0.014) - (a_15 * 0.2))));
    float x_21 = (((along + (80.0 * (_e13 - 0.5))) + (20.0 * (_e25 - 0.5))) + (9.0 * k_23));
    float _e50 = fvnoise(vec2(((x_21 * 0.026) + (k_23 * 5.1)), ((y_9 * 0.006) - (a_15 * 0.06))));
    float _e62 = fvnoise(vec2(((x_21 * 0.085) + (k_23 * 2.3)), ((y_9 * 0.012) - (a_15 * 0.15))));
    float r1_ = (1.0 - abs(((2.0 * _e50) - 1.0)));
    float r2_3 = (1.0 - abs(((2.0 * _e62) - 1.0)));
    float r2s = (r2_3 * r2_3);
    float fold = ((smoothstep(0.25, 1.0, r1_) * (0.75 + (0.5 * _e62))) + (((r2s * r2s) * r2s) * 0.35));
    float _e105 = fvnoise(vec2((((along * 0.012) + (k_23 * 9.0)) + (a_15 * 0.06)), ((y_9 * 0.009) - (a_15 * 0.18))));
    float g_13 = (_e105 + (0.25 * (_e62 - 0.5)));
    float gap = smoothstep((0.3 + (0.25 * curt)), (0.6 + (0.2 * curt)), g_13);
    float _e131 = fvnoise(vec2(((x_21 * 0.045) + (k_23 * 4.0)), ((y_9 * 0.02) - (a_15 * 0.35))));
    float knot = smoothstep(0.7, 0.95, _e131);
    return vec2(((fold * (0.06 + (0.94 * gap))) * (1.0 + ((1.2 * knot) * gap))), _e13);
}

vec3 cvg_sheet_sharp(CvView v_41, vec3 col_8) {
    bool local_98 = false;
    bool local_99 = false;
    vec3 c_22 = vec3(0.0);
    float halo_1 = 0.0;
    vec3 far_1 = vec3(0.0);
    float t0_3 = 0.0;
    float t1_2 = 6000.0;
    vec3 fl = vec3(0.0);
    float fw = 0.5;
    vec3 lc0_ = vec3(1.0, 0.88, 0.66);
    vec3 lc2_ = vec3(1.0, 0.2, 0.03);
    int k_24 = 0;
    float tk_1 = 0.0;
    vec3 lay = vec3(0.0);
    vec3 ek = vec3(0.0);
    float _e3 = cv_since_hit(v_41.t);
    if (!((_e3 <= 0.0))) {
        local_98 = (v_41.t > 40.5);
    } else {
        local_98 = true;
    }
    bool _e13 = local_98;
    if (_e13) {
        return col_8;
    }
    vec4 _e14 = cvg_sheet(_e3);
    if (!((_e14.z <= 0.001))) {
        local_99 = (_e14.x < 1.0);
    } else {
        local_99 = true;
    }
    bool _e25 = local_99;
    if (_e25) {
        return col_8;
    }
    vec2 _e26 = cvg_seam_dir();
    vec2 _e27 = cvg_seam_n();
    float _e28 = cvg_k_flash();
    float _e29 = cvg_tear(_e3);
    c_22 = col_8;
    vec2 _e37 = cv_vseg(v_41.rd, v_41.C, 0.0, (_e14.y * 0.75));
    float gw = (26.0 + (0.04 * _e37.y));
    float _e61 = cv_vis(v_41, _e37.y);
    halo_1 = ((_e14.z * (((0.32 * gw) / (_e37.x + gw)) * (0.35 + (0.65 * smoothstep(0.0, 1.0, (1.0 - _e29)))))) * mix(0.35, 1.0, _e61));
    float an_2 = dot(v_41.rd.xz, _e27);
    float bn = dot(v_41.C.xz, _e27);
    if ((abs(an_2) > 0.02)) {
        float tc_7 = (bn / an_2);
        if ((tc_7 > 0.0)) {
            vec3 Pc_1 = ((v_41.rd * tc_7) - v_41.C);
            float dl_1 = max((abs(dot(Pc_1.xz, _e26)) - (_e14.x * 0.85)), 0.0);
            float dy_6 = (max((Pc_1.y - (_e14.y * 0.8)), 0.0) + (max(-(Pc_1.y), 0.0) * 3.0));
            float dout = length(vec2(dl_1, dy_6));
            float _e108 = halo_1;
            float _e134 = cv_vis(v_41, tc_7);
            halo_1 = (_e108 + ((((_e14.z * ((0.22 * exp((-(dout) / 22.0))) + (0.045 / (1.0 + pow((dout / 80.0), 2.0))))) * (0.25 + (0.75 * smoothstep(0.0, 12.0, dout)))) * mix(0.4, 1.0, _e134)) * mix(1.0, 0.4, _e29)));
        }
    }
    far_1 = (v_41.rel - v_41.C);
    if (v_41.sky) {
        far_1 = ((v_41.rd * 100000.0) - v_41.C);
    }
    vec3 _e154 = far_1;
    float ns = smoothstep(-0.15, 0.15, dot(normalize((_e154.xz + vec2(0.001, 0.0))), _e27));
    vec3 ht = mix(mix(CVG_WHITE, CVG_GOLD, 0.35), mix(vec3(0.86, 0.9, 0.98), vec3(1.0, 0.27, 0.05), ns), smoothstep(0.08, 0.5, _e3));
    vec3 _e182 = c_22;
    float _e183 = halo_1;
    c_22 = (_e182 + (((ht * _e183) * _e28) * (0.3 + (0.7 * v_41.veil))));
    float W_2 = (4.0 * _e14.w);
    if ((abs(an_2) > 1e-5)) {
        float ta_2 = ((bn - W_2) / an_2);
        float tb_2 = ((bn + W_2) / an_2);
        t0_3 = max(min(ta_2, tb_2), 0.0);
        float _e211 = t1_2;
        t1_2 = min(max(ta_2, tb_2), _e211);
    } else {
        if ((abs(bn) >= W_2)) {
            vec3 _e215 = c_22;
            return _e215;
        }
    }
    float as = dot(v_41.rd.xz, _e26);
    float bs = dot(v_41.C.xz, _e26);
    float Lx = (_e14.x * 1.1);
    if ((abs(as) > 1e-5)) {
        float ta_3 = ((bs - Lx) / as);
        float tb_3 = ((bs + Lx) / as);
        float _e232 = t0_3;
        t0_3 = max(_e232, min(ta_3, tb_3));
        float _e235 = t1_2;
        t1_2 = min(_e235, max(ta_3, tb_3));
    } else {
        if ((abs(bs) >= Lx)) {
            vec3 _e240 = c_22;
            return _e240;
        }
    }
    if ((abs(v_41.rd.y) > 1e-5)) {
        float ta_4 = ((v_41.C.y - 2.0) / v_41.rd.y);
        float tb_4 = ((v_41.C.y + (_e14.y * 1.05)) / v_41.rd.y);
        float _e262 = t0_3;
        t0_3 = max(_e262, min(ta_4, tb_4));
        float _e265 = t1_2;
        t1_2 = min(_e265, max(ta_4, tb_4));
    }
    float _e268 = t1_2;
    t1_2 = min(_e268, (v_41.len + 3.0));
    float _e273 = t0_3;
    float _e274 = t1_2;
    if ((_e273 >= _e274)) {
        vec3 _e276 = c_22;
        return _e276;
    }
    float _e277 = t0_3;
    float _e278 = t1_2;
    float tm = (0.5 * (_e277 + _e278));
    vec3 P_18 = ((v_41.rd * tm) - v_41.C);
    float along_4 = dot(P_18.xz, _e26);
    float across_1 = dot(P_18.xz, _e27);
    float y_19 = P_18.y;
    float u_45 = (abs(along_4) / _e14.x);
    bool loop_init_40 = true;
    while(true) {
        if (!loop_init_40) {
            int _e346 = k_24;
            k_24 = (_e346 + 1);
        }
        loop_init_40 = false;
        int _e311 = k_24;
        if ((_e311 < 3)) {
        } else {
            break;
        }
        {
            int _e314 = k_24;
            float fk_6 = float(_e314);
            tk_1 = tm;
            if ((abs(an_2) > 0.0001)) {
                float _e327 = t0_3;
                float _e328 = t1_2;
                tk_1 = clamp(((bn + (((fk_6 - 1.0) * 0.55) * W_2)) / an_2), _e327, _e328);
            }
            float _e331 = tk_1;
            vec3 Pk = ((v_41.rd * _e331) - v_41.C);
            vec2 _e338 = cvg_fold(dot(Pk.xz, _e26), Pk.y, _e3, fk_6, _e29);
            int _e339 = k_24;
            fl[_e339] = _e338.x;
            int _e342 = k_24;
            if ((_e342 == 1)) {
                fw = _e338.y;
            }
        }
    }
    float _e350 = fl.x;
    float _e352 = fl.y;
    float _e354 = fl.z;
    lay = vec3(_e350, _e352, _e354);
    if ((bn < 0.0)) {
        float _e360 = fl.z;
        float _e362 = fl.y;
        float _e364 = fl.x;
        lay = vec3(_e360, _e362, _e364);
        vec3 sw_1 = lc0_;
        vec3 _e367 = lc2_;
        lc0_ = _e367;
        lc2_ = sw_1;
    }
    float _e369 = lay.x;
    float _e379 = lay.y;
    float w1_ = (((1.0 - (0.35 * min(_e369, 1.0))) * 0.8) * _e379);
    float _e382 = lay.x;
    float _e390 = lay.y;
    float _e401 = lay.z;
    float w2_ = ((((1.0 - (0.35 * min(_e382, 1.0))) * (1.0 - (0.3 * min(_e390, 1.0)))) * 0.6) * _e401);
    float _e404 = lay.x;
    float F_5 = ((_e404 + w1_) + w2_);
    vec3 _e407 = lc0_;
    float _e409 = lay.x;
    vec3 _e417 = lc2_;
    vec3 ltint0_ = ((((_e407 * _e409) + (vec3(1.0, 0.8, 0.6) * w1_)) + (_e417 * w2_)) / vec3(max(F_5, 0.001)));
    vec3 shc = ((bn >= 0.0) ? vec3(0.6, 0.74, 1.05) : vec3(0.75, 0.32, 0.22));
    float _e438 = lay.x;
    vec3 ltint = (ltint0_ * mix(shc, vec3(1.0), smoothstep(0.15, 0.85, (_e438 + (0.5 * w1_)))));
    float n_14 = fw;
    float _e452 = fw;
    float _e466 = fvnoise(vec2((((along_4 * 0.08) + 7.0) + ((30.0 * (_e452 - 0.5)) * 0.08)), ((y_19 * 0.03) - (_e3 * 1.3))));
    float topx = ((_e14.y * (0.3 + (0.7 * sqrt(max((1.0 - (u_45 * u_45)), 0.0))))) * (0.9 + (0.2 * n_14)));
    float env_1 = (((1.0 - smoothstep(0.72, 1.0, (u_45 + (0.18 * (_e466 - 0.5))))) * (1.0 - smoothstep((0.6 * topx), topx, y_19))) * smoothstep(-2.0, 1.5, y_19));
    if ((env_1 <= 0.0)) {
        vec3 _e506 = c_22;
        return _e506;
    }
    float edge_1 = clamp((smoothstep(0.5, 0.95, u_45) + smoothstep(0.5, 0.95, (y_19 / max(topx, 1.0)))), 0.0, 1.0);
    float strands = (0.08 + (0.85 * F_5));
    float solid_1 = mix((0.16 + (0.75 * F_5)), strands, edge_1);
    float body_3 = mix(solid_1, (F_5 * 0.95), _e29);
    float foot_2 = exp((-(max(y_19, 0.0)) / 45.0));
    float coreu = exp(((-(u_45) * u_45) * 4.0));
    float hotb = (((0.28 + (1.9 * foot_2)) + ((1.4 * coreu) * (0.4 + (0.6 * foot_2)))) * (0.45 + (1.1 * n_14)));
    float ends_2 = (exp(-(pow(((u_45 - 0.93) / 0.07), 2.0))) * (1.0 - smoothstep(0.3, 0.9, _e3)));
    vec3 tint_10 = mix(vec3(1.2, 1.056, 0.79200006), vec3(1.3, 0.494, 0.077999994), smoothstep(0.4, 0.6, _e466));
    float wcore = clamp(((((1.5 * foot_2) * coreu) * (1.0 - (0.5 * _e29))) + exp((-(_e3) / 0.3))), 0.0, 1.0);
    vec3 wc_1 = mix(ltint, CVG_WHITE, wcore);
    vec3 e_7 = ((((((wc_1 * hotb) * body_3) + ((tint_10 * ((edge_1 * 0.8) + (ends_2 * 2.5))) * strands)) * env_1) * _e14.z) * _e28);
    float g_14 = (exp(((-(across_1) * across_1) / (_e14.w * _e14.w))) + (0.12 * exp((-(abs(across_1)) / (1.5 * _e14.w)))));
    float _e631 = t1_2;
    float _e632 = t0_3;
    float path = (min(((_e631 - _e632) / (2.0 * W_2)), 1.4) * g_14);
    float _e640 = t0_3;
    float _e641 = cv_vis(v_41, _e640);
    float k_43 = (((path * _e641) * v_41.veil) * smoothstep(8.0, 70.0, tm));
    float hide = clamp(((((min(k_43, 1.0) * (0.35 + (0.65 * min(body_3, 1.0)))) * env_1) * min(_e14.z, 1.0)) * 0.85), 0.0, 1.0);
    ek = (e_7 * k_43);
    float _e669 = ek.x;
    float _e671 = ek.y;
    float _e673 = ek.z;
    float em_1 = max(_e669, max(_e671, _e673));
    vec3 _e676 = ek;
    vec3 _e682 = ek;
    ek = mix((_e676 * (1.25 / max(em_1, 1.25))), _e682, wcore);
    vec3 _e684 = c_22;
    vec3 _e688 = ek;
    vec3 _e690 = c_22;
    return (((_e684 * (1.0 - hide)) + _e688) + (((_e690 * e_7) * k_43) * 0.15));
}

bool cvg_if_on() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].w;
    return (((uint((_e4 + 0.5)) >> 1u) & 1u) == 0u);
}

vec3 cvg_impact(CvView v_42, vec3 col_9, float a_16) {
    vec3 far_2 = vec3(0.0);
    float line = 0.0;
    bool local_100 = false;
    far_2 = (v_42.rel - v_42.C);
    if (v_42.sky) {
        far_2 = ((v_42.rd * 100000.0) - v_42.C);
    }
    vec3 _e13 = far_2;
    vec2 _e15 = cvg_seam_n();
    bool nether = (dot(_e13.xz, _e15) > 0.0);
    vec4 _e23 = cvg_sheet(max(a_16, 0.01));
    vec2 _e26 = cvg_seam_n();
    float an_3 = dot(v_42.rd.xz, _e26);
    if ((abs(an_3) > 0.0001)) {
        vec2 _e33 = cvg_seam_n();
        float tc_8 = (dot(v_42.C.xz, _e33) / an_3);
        if ((tc_8 > 0.0)) {
            local_100 = (tc_8 < v_42.len);
        } else {
            local_100 = false;
        }
        bool _e43 = local_100;
        if (_e43) {
            vec3 P_19 = ((v_42.rd * tc_8) - v_42.C);
            vec2 _e49 = cvg_seam_dir();
            float u_46 = (abs(dot(P_19.xz, _e49)) / max(_e23.x, 1.0));
            float topx_1 = (_e23.y * (0.3 + (0.7 * sqrt(max((1.0 - (u_46 * u_46)), 0.0)))));
            line = (((1.0 - smoothstep(0.9, 1.0, u_46)) * (1.0 - smoothstep((0.9 * topx_1), topx_1, P_19.y))) * step(0.0, P_19.y));
        }
    }
    float fig = (v_42.sky ? 0.0 : 1.0);
    float f_21 = floor((a_16 / 0.066));
    if ((f_21 < 1.0)) {
        float _e97 = line;
        return (mix(vec3(1.0), vec3(0.0), (fig * (1.0 - _e97))) * 3.0);
    }
    vec3 sc_3 = (nether ? vec3(2.4, 0.48000002, 0.072000004) : (mix(CVG_GOLD, CVG_WHITE, 0.45) * 2.6));
    if ((f_21 < 2.0)) {
        float _e121 = line;
        return (mix(sc_3, vec3(0.0), fig) + ((CVG_WHITE * _e121) * 3.0));
    }
    float _e130 = line;
    return (mix(vec3(0.0), sc_3, fig) + ((CVG_WHITE * _e130) * 3.0));
}

vec4 cvk_nearest(vec2 d_5) {
    float best_2 = 1000000000.0;
    vec4 out_3 = vec4(1000000000.0, 0.0, 0.0, 0.0);
    int k_25 = 0;
    float r_37 = length(d_5);
    float a_36 = atan(d_5.y, d_5.x);
    bool loop_init_41 = true;
    while(true) {
        if (!loop_init_41) {
            int _e49 = k_25;
            k_25 = (_e49 + 1);
        }
        loop_init_41 = false;
        int _e15 = k_25;
        if ((_e15 < CVG_CRACKS)) {
        } else {
            break;
        }
        {
            int _e18 = k_25;
            vec2 _e19 = cvg_crack(_e18);
            int _e20 = k_25;
            float _e22 = cvg_crack_phi(_e20, _e19.x, r_37);
            float x_22 = (((fract((((a_36 - _e22) / TAU) + 0.5)) - 0.5) * TAU) * r_37);
            float e_8 = (abs(x_22) + (max((r_37 - _e19.y), 0.0) * 3.0));
            float _e42 = best_2;
            if ((e_8 < _e42)) {
                best_2 = e_8;
                int _e44 = k_25;
                out_3 = vec4(x_22, float(_e44), _e19.x, _e19.y);
            }
        }
    }
    vec4 _e52 = out_3;
    return _e52;
}

float cvk_h(int k_26, int i_44, float salt) {
    float _e15 = cv_w(2u);
    float _e23 = fh21_(vec2((((float(k_26) * 13.0) + (float(i_44) * 1.618)) + 0.5), ((salt * 7.31) + (fract((_e15 * 0.0137)) * 977.0))));
    return _e23;
}

vec3 cvk_front(int k_27, float reach_3, float r_12, float t_68) {
    float sl = 0.0;
    int i_45 = 0;
    float sd = 0.0;
    float sh_2 = 0.0;
    int i_46 = 0;
    float at = 0.0;
    float ar = 0.0;
    float T_3 = -1.0;
    float tip = 0.0;
    float held = -1.0;
    int i_47 = 0;
    bool local_101 = false;
    bool local_102 = false;
    bool local_103 = false;
    float _e7 = cvk_h(k_27, 0, 1.0);
    float t0_7 = (CVK_RUN0_ + (0.9 * _e7));
    float _e14 = cvk_h(k_27, 0, 2.0);
    float span = ((CVK_RUN1_ + (0.45 * _e14)) - t0_7);
    bool loop_init_42 = true;
    while(true) {
        if (!loop_init_42) {
            int _e33 = i_45;
            i_45 = (_e33 + 1);
        }
        loop_init_42 = false;
        int _e23 = i_45;
        if ((_e23 < CVK_NS)) {
        } else {
            break;
        }
        {
            float _e26 = sl;
            int _e29 = i_45;
            float _e31 = cvk_h(k_27, _e29, 3.0);
            sl = ((_e26 + 0.35) + _e31);
        }
    }
    float _e36 = sl;
    float ls_1 = (reach_3 / _e36);
    bool loop_init_43 = true;
    while(true) {
        if (!loop_init_43) {
            int _e77 = i_46;
            i_46 = (_e77 + 1);
        }
        loop_init_43 = false;
        int _e44 = i_46;
        if ((_e44 < CVK_NS)) {
        } else {
            break;
        }
        {
            float _e47 = sd;
            int _e48 = i_46;
            float _e50 = cvk_h(k_27, _e48, 3.0);
            int _e54 = i_46;
            float _e56 = cvk_h(k_27, _e54, 4.0);
            sd = (_e47 + (((0.35 + _e50) * ls_1) / (30.0 + (50.0 * _e56))));
            float _e63 = sh_2;
            int _e66 = i_46;
            float _e68 = cvk_h(k_27, _e66, 5.0);
            int _e69 = i_46;
            sh_2 = ((_e63 + 0.2) + (_e68 * ((_e69 == 0) ? 0.3 : 1.0)));
        }
    }
    float _e80 = sd;
    float _e84 = sh_2;
    float hs_3 = (max((span - _e80), 0.0) / _e84);
    at = t0_7;
    bool loop_init_44 = true;
    while(true) {
        if (!loop_init_44) {
            int _e190 = i_47;
            i_47 = (_e190 + 1);
        }
        loop_init_44 = false;
        int _e97 = i_47;
        if ((_e97 < CVK_NS)) {
        } else {
            break;
        }
        {
            int _e100 = i_47;
            float _e102 = cvk_h(k_27, _e100, 5.0);
            int _e103 = i_47;
            float h_15 = ((0.2 + (_e102 * ((_e103 == 0) ? 0.3 : 1.0))) * hs_3);
            int _e113 = i_47;
            float _e115 = cvk_h(k_27, _e113, 3.0);
            float l_3 = ((0.35 + _e115) * ls_1);
            int _e119 = i_47;
            float _e121 = cvk_h(k_27, _e119, 4.0);
            float d_25 = (l_3 / (30.0 + (50.0 * _e121)));
            float _e127 = at;
            if ((t_68 >= _e127)) {
                float _e131 = at;
                local_101 = (t_68 < (_e131 + h_15));
            } else {
                local_101 = false;
            }
            bool _e135 = local_101;
            if (_e135) {
                float _e136 = ar;
                tip = _e136;
                float _e137 = at;
                held = (t_68 - _e137);
            }
            float _e139 = at;
            at = (_e139 + h_15);
            float _e141 = T_3;
            if ((_e141 < 0.0)) {
                float _e146 = ar;
                local_102 = (r_12 < (_e146 + l_3));
            } else {
                local_102 = false;
            }
            bool _e150 = local_102;
            if (_e150) {
                float _e151 = at;
                float _e152 = ar;
                T_3 = (_e151 + (d_25 * (1.0 - pow((1.0 - clamp(((r_12 - _e152) / l_3), 0.0, 1.0)), 0.625))));
            }
            float _e164 = at;
            if ((t_68 >= _e164)) {
                float _e168 = at;
                local_103 = (t_68 < (_e168 + d_25));
            } else {
                local_103 = false;
            }
            bool _e172 = local_103;
            if (_e172) {
                float _e173 = ar;
                float _e174 = at;
                tip = (_e173 + (l_3 * (1.0 - pow((1.0 - ((t_68 - _e174) / d_25)), 1.6))));
                held = 0.0;
            }
            float _e186 = at;
            at = (_e186 + d_25);
            float _e188 = ar;
            ar = (_e188 + l_3);
        }
    }
    float _e193 = T_3;
    if ((_e193 < 0.0)) {
        float _e196 = at;
        T_3 = _e196;
    }
    float _e197 = at;
    if ((t_68 >= _e197)) {
        tip = reach_3;
    }
    float _e199 = T_3;
    float _e200 = tip;
    float _e201 = held;
    return vec3(_e199, _e200, _e201);
}

float cvk_strain(float r_13, float t_69) {
    float _e2 = cvg_strain(t_69);
    return (_e2 * exp((-(r_13) / 22.0)));
}

float cvk_heat(int k_28, float r_14, float age, float sr, float t_70) {
    float _e17 = fvnoise(vec2(((r_14 * 0.06) - (t_70 * 0.45)), ((float(k_28) * 3.0) + (t_70 * 0.12))));
    float pl = (0.8 + (0.35 * (_e17 - 0.5)));
    return clamp(((((0.3 + (0.55 * exp((-(max(age, 0.0)) / 0.9)))) + (0.25 * exp((-(r_14) / 14.0)))) + (0.45 * sr)) * pl), 0.0, 1.0);
}

bool cvk_terrain() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].w;
    return (fract(_e4) > 0.125);
}

float cvk_jag(int k_29, float r_15) {
    float fk_7 = float(k_29);
    float _e8 = fvnoise(vec2((r_15 * 0.42), (fk_7 * 7.3)));
    float _e20 = fvnoise(vec2((r_15 * 1.6), ((fk_7 * 3.1) + 9.0)));
    return ((1.1 * (_e8 - 0.5)) + ((0.5 * (_e20 - 0.5)) * smoothstep(1.0, 5.0, r_15)));
}

float cvk_tex(vec2 f_6, float s_6) {
    float _e11 = fh21_((floor((f_6 * 16.0)) + vec2((s_6 * 131.0), (s_6 * 71.0))));
    return _e11;
}

float cvk_up(CvView v_43) {
    vec4 _e3 = _group_0_binding_4_fs.resolution;
    vec2 px_6 = _e3.zw;
    vec2 _e6 = v_uv;
    vec2 ua_1 = (_e6 + vec2(px_6.x, 0.0));
    vec2 _e12 = v_uv;
    vec2 ub_1 = (_e12 + vec2(0.0, px_6.y));
    float _e17 = depth_at(ua_1);
    vec3 _e18 = world_offset(ua_1, _e17);
    vec3 a_37 = (_e18 - v_43.rel);
    float _e21 = depth_at(ub_1);
    vec3 _e22 = world_offset(ub_1, _e21);
    vec3 b_20 = (_e22 - v_43.rel);
    vec3 n_15 = cross(a_37, b_20);
    return (abs(n_15.y) / max(length(n_15), 1e-6));
}

vec3 cvk_gap(CvView v_44, float xr, float w_7, float D_1, vec2 n_4, float heat_1, float fresh, bool up_2, vec2 f_7) {
    float h_2 = 0.0;
    float ra = dot(v_44.rd.xz, n_4);
    float dn_7 = max(-(v_44.rd.y), 0.02);
    float sg_2 = ((ra >= 0.0) ? 1.0 : -1.0);
    float s_18 = (((((sg_2 * 0.5) * w_7) - xr) / max(abs(ra), 0.001)) * sg_2);
    h_2 = (s_18 * dn_7);
    if (!(up_2)) {
        float _e35 = cvk_tex(f_7, 3.0);
        h_2 = (D_1 * (0.45 + (0.4 * _e35)));
    }
    vec3 _e45 = cvk_ramp((0.35 + (0.6 * heat_1)));
    float _e46 = h_2;
    if ((_e46 >= D_1)) {
        float _e49 = cvk_tex(f_7, 7.0);
        return ((_e45 * (1.3 + (0.8 * _e49))) * (0.7 + (0.5 * heat_1)));
    }
    vec2 _e60 = anchor_xz();
    float fa = length((f_7 - _e60));
    float _e63 = h_2;
    float _e66 = cvk_tex(vec2(fa, _e63), 2.0);
    float tx = (0.7 + (0.6 * _e66));
    float _e79 = h_2;
    vec3 rock = ((vec3(0.05, 0.04, 0.035) * tx) * (0.25 + ((0.6 * v_44.day) * exp((-(_e79) / 0.6)))));
    float _e88 = h_2;
    float below = exp((-((D_1 - _e88)) / ((0.18 * D_1) + 0.25)));
    float _e97 = h_2;
    float lip = (0.45 * exp((-(_e97) / 0.12)));
    float _e109 = h_2;
    return (rock + (_e45 * (((((1.5 * below) + lip) + ((0.5 * fresh) * exp((-((D_1 - _e109)) / 0.7)))) * tx) + 0.06)));
}

vec4 cvk_fracture(CvView v_45, vec3 land, vec3 scene, vec3 P_3, float r_16, int k_30, float base_4, float reach_4, float xs, float sr_1) {
    vec2 q_8 = vec2(0.0);
    float xq = 0.0;
    vec3 out_4 = vec3(0.0);
    float cover = 0.0;
    float gx = 0.0;
    bool local_104 = false;
    bool local_105 = false;
    bool local_106 = false;
    bool local_107 = false;
    int jj = 0;
    bool local_108 = false;
    bool local_109 = false;
    float t_90 = v_45.t;
    vec2 _e11 = anchor_xz();
    q_8 = P_3.xz;
    xq = xs;
    if (CVK_SNAP) {
        q_8 = ((floor((P_3.xz + _e11)) + vec2(0.5)) - _e11);
        vec2 _e23 = q_8;
        vec2 _e24 = q_8;
        float _e26 = cvk_across(k_30, base_4, _e23, length(_e24));
        xq = _e26;
    }
    vec2 _e27 = q_8;
    float rq_2 = length(_e27);
    float rc_3 = min(rq_2, reach_4);
    vec3 _e30 = cvk_front(k_30, reach_4, rc_3, t_90);
    float age_2 = (t_90 - _e30.x);
    float _e34 = cvg_px(v_45.len);
    float px_7 = max(_e34, 0.02);
    vec2 f_22 = (P_3.xz + _e11);
    out_4 = land;
    float _e42 = xq;
    float _e43 = cvk_jag(k_30, rc_3);
    float xj = (_e42 - _e43);
    float open_1 = (1.0 - exp((-(max(age_2, 0.0)) / 0.4)));
    float _e64 = fvnoise(vec2((rc_3 * 0.3), (float(k_30) * 5.0)));
    float wm = (mix(1.2, 0.35, clamp((rc_3 / reach_4), 0.0, 1.0)) * (0.75 + (0.5 * _e64)));
    float _e73 = cv_beat(t_90, 4.5, 5.5);
    float w_26 = (((wm * open_1) * (1.0 + (0.45 * _e73))) * (1.0 - smoothstep((reach_4 - 3.0), (reach_4 + 0.3), rq_2)));
    float _e88 = cvk_tex(f_22, 11.0);
    float rough = (0.14 * (_e88 - 0.5));
    float _e93 = cvk_heat(k_30, rc_3, age_2, sr_1, t_90);
    vec2 n_16 = (vec2(-(P_3.z), P_3.x) / vec2(max(r_16, 0.001)));
    float _e102 = cvk_up(v_45);
    bool up_7 = (_e102 > 0.7);
    gx = (((0.5 * w_26) + rough) - abs(xj));
    if (CVK_SNAP) {
        if ((abs(xj) < max((0.5 * w_26), 0.0))) {
            local_104 = (w_26 > 0.25);
        } else {
            local_104 = false;
        }
        bool _e123 = local_104;
        gx = (_e123 ? 1.0 : -1.0);
    }
    if ((age_2 > 0.0)) {
        local_105 = (w_26 > 0.0);
    } else {
        local_105 = false;
    }
    bool _e134 = local_105;
    if (_e134) {
        float _e135 = gx;
        float c_39 = (clamp(((_e135 / px_7) + 0.5), 0.0, 1.0) * clamp((((w_26 / px_7) * 1.5) + 0.2), 0.0, 1.0));
        if ((c_39 > 0.0)) {
            float D_5 = (1.0 + (2.5 * w_26));
            float fresh_1 = exp((-(age_2) / 0.6));
            vec3 _e164 = cvk_gap(v_45, (xj - (sign(xj) * max(rough, 0.0))), max(w_26, 0.05), D_5, n_16, _e93, fresh_1, up_7, f_22);
            vec3 _e165 = out_4;
            out_4 = mix(_e165, _e164, c_39);
            cover = c_39;
        }
        float e_9 = max((abs(xj) - (0.5 * w_26)), 0.0);
        vec3 _e173 = out_4;
        vec3 _e185 = cvk_ramp((0.3 + (0.6 * _e93)));
        float _e192 = cover;
        out_4 = (_e173 + ((((((scene * 2.2) + vec3(0.04, 0.01, 0.0)) * _e185) * exp((-(e_9) / 0.35))) * (1.0 - _e192)) * open_1));
    }
    if ((_e30.z > 0.0)) {
        local_106 = (rq_2 > _e30.y);
    } else {
        local_106 = false;
    }
    bool _e206 = local_106;
    if (_e206) {
        local_107 = (rq_2 < reach_4);
    } else {
        local_107 = false;
    }
    bool _e211 = local_107;
    if (_e211) {
        float a_38 = (rq_2 - _e30.y);
        float ln = (((smoothstep(0.0, 0.5, _e30.z) * exp((-(a_38) / (0.8 + (2.5 * _e30.z))))) * exp((-(abs(xj)) / max(0.06, (px_7 * 0.5))))) * min((0.12 / px_7), 1.0));
        vec3 _e241 = out_4;
        vec3 _e243 = cvk_ramp(0.55);
        out_4 = (_e241 + ((_e243 * ln) * 1.6));
    }
    float j0_ = floor((rq_2 / CVK_BR));
    bool loop_init_45 = true;
    while(true) {
        if (!loop_init_45) {
            int _e478 = jj;
            jj = (_e478 + 1);
        }
        loop_init_45 = false;
        int _e253 = jj;
        if ((_e253 < 3)) {
        } else {
            break;
        }
        {
            int _e257 = jj;
            int j_3 = (int(j0_) - _e257);
            float _e262 = cvk_h(k_30, (20 + j_3), 6.0);
            if (!((j_3 < 0))) {
                local_108 = (_e262 > 0.6);
            } else {
                local_108 = true;
            }
            bool _e271 = local_108;
            if (_e271) {
                continue;
            }
            float _e278 = cvk_h(k_30, (20 + j_3), 7.0);
            float rj = (((float(j_3) + 0.2) + (0.6 * _e278)) * CVK_BR);
            if (!((rj < 3.0))) {
                local_109 = (rj > (reach_4 - 2.0));
            } else {
                local_109 = true;
            }
            bool _e293 = local_109;
            if (_e293) {
                continue;
            }
            float u_47 = (rq_2 - rj);
            if ((u_47 < 0.0)) {
                continue;
            }
            float _e300 = cvk_h(k_30, (20 + j_3), 8.0);
            float side_2 = ((_e300 > 0.5) ? 1.0 : -1.0);
            float _e309 = cvk_h(k_30, (20 + j_3), 9.0);
            float ang_9 = (0.45 + (0.55 * _e309));
            float ca_4 = cos(ang_9);
            float _e318 = cvk_h(k_30, (20 + j_3), 10.0);
            float Lb = ((2.5 + (7.5 * _e318)) * (1.0 - ((0.45 * rj) / reach_4)));
            float s_19 = (u_47 / ca_4);
            if ((s_19 > Lb)) {
                continue;
            }
            vec3 _e331 = cvk_front(k_30, reach_4, rj, t_90);
            float _e339 = cvk_h(k_30, (20 + j_3), 11.0);
            float ab_3 = (((t_90 - _e331.x) - 0.04) - (0.2 * _e339));
            if ((ab_3 <= 0.0)) {
                continue;
            }
            float Ln = (Lb * (1.0 - exp((-(ab_3) / 0.22))));
            if ((s_19 > Ln)) {
                continue;
            }
            float _e353 = cvk_jag(k_30, rj);
            float _e370 = fvnoise(vec2((s_19 * 1.3), ((float(j_3) * 3.7) + float(k_30))));
            float xb = ((_e353 + (side_2 * ((u_47 * tan(ang_9)) + ((0.03 * u_47) * u_47)))) + (0.35 * (_e370 - 0.5)));
            float wb = (((0.12 + (0.4 * wm)) * (1.0 - (s_19 / Lb))) * (1.0 - exp((-(ab_3) / 0.35))));
            float _e391 = xq;
            float d_26 = (abs((_e391 - xb)) * ca_4);
            float cb_1 = (clamp((((((0.5 * wb) + (rough * 0.5)) - d_26) / px_7) + 0.5), 0.0, 1.0) * min((((wb / px_7) * 1.5) + 0.15), 1.0));
            float _e417 = cvk_heat(k_30, (rj + s_19), (ab_3 - (s_19 * 0.08)), sr_1, t_90);
            float hb2_ = (_e417 * (1.0 - ((0.6 * s_19) / Lb)));
            if ((cb_1 > 0.0)) {
                vec3 _e438 = cvk_gap(v_45, 0.0, max(wb, 0.05), (1.0 + (3.0 * wb)), n_16, hb2_, exp((-(ab_3) / 0.6)), false, f_22);
                vec3 _e439 = out_4;
                float _e440 = cover;
                out_4 = mix(_e439, _e438, (cb_1 * (1.0 - _e440)));
                float _e445 = cover;
                cover = max(_e445, cb_1);
            }
            vec3 _e447 = out_4;
            vec3 _e454 = cvk_ramp((0.3 + (0.5 * hb2_)));
            float _e466 = cover;
            out_4 = (_e447 + (((((scene * 1.6) * _e454) * exp((-(max((d_26 - (0.5 * wb)), 0.0)) / 0.3))) * (1.0 - _e466)) * (1.0 - exp((-(ab_3) / 0.3)))));
        }
    }
    vec3 _e481 = out_4;
    float _e482 = cover;
    return vec4(_e481, _e482);
}

bool cvk_in(int k_31, float base_5, float reach_5, vec2 cc) {
    bool local_110 = false;
    float r_38 = length(cc);
    if (!((r_38 > reach_5))) {
        local_110 = (r_38 >= CVG_CRACK_R);
    } else {
        local_110 = true;
    }
    bool _e12 = local_110;
    if (_e12) {
        return false;
    }
    float _e14 = cvk_across(k_31, base_5, cc, r_38);
    return (abs(_e14) < CVK_HALF);
}

float cvk_depth(float r_17) {
    return (3.0 + floor((4.0 * clamp((1.0 - (r_17 / CVG_CRACK_R)), 0.0, 1.0))));
}

vec3 cvk_magma(vec2 f_8, float g_1, float t_71) {
    vec2 q_22 = (floor((f_8 * 16.0)) / vec2(16.0));
    float _e16 = fvnoise(((q_22 * 3.1) + vec2((t_71 * 0.15), 0.0)));
    float _e26 = fvnoise(((q_22 * 7.3) - vec2(0.0, (t_71 * 0.2))));
    float n_17 = ((_e16 * 0.65) + (_e26 * 0.35));
    float vein_1 = smoothstep(0.5, 0.68, n_17);
    float _e34 = cvk_tex(f_8, 5.0);
    float tx_1 = (0.8 + (0.4 * _e34));
    return (((vec3(0.2, 0.035, 0.012) * tx_1) + ((vec3(1.25, 0.42, 0.06) * vein_1) * g_1)) * (0.5 + (0.5 * g_1)));
}

vec3 cvk_trench(CvView v_46, int k_32, float base_6, float reach_6, vec3 P_4, float od, float glow_1) {
    vec2 cell_2 = vec2(0.0);
    float tmx = 0.0;
    float tmz = 0.0;
    float D_2 = 0.0;
    float tau_2 = 0.0;
    int kind_1 = 0;
    int axis = 0;
    int i_48 = 0;
    bool local_111 = false;
    vec3 col_10 = vec3(0.0);
    vec3 rd_8 = v_46.rd;
    vec2 _e8 = anchor_xz();
    vec2 w0_ = (P_4.xz + _e8);
    cell_2 = floor(w0_);
    float sx = ((rd_8.x >= 0.0) ? 1.0 : -1.0);
    float sz_2 = ((rd_8.z >= 0.0) ? 1.0 : -1.0);
    float ix = (1.0 / max(abs(rd_8.x), 1e-5));
    float iz = (1.0 / max(abs(rd_8.z), 1e-5));
    float _e38 = cell_2.x;
    tmx = ((((_e38 + max(sx, 0.0)) - w0_.x) * sx) * ix);
    float _e48 = cell_2.y;
    tmz = ((((_e48 + max(sz_2, 0.0)) - w0_.y) * sz_2) * iz);
    float down_1 = max(-(rd_8.y), 0.0001);
    vec2 _e61 = cell_2;
    float _e67 = cvk_depth(length(((_e61 + vec2(0.5)) - _e8)));
    D_2 = (_e67 * od);
    bool loop_init_46 = true;
    while(true) {
        if (!loop_init_46) {
            int _e124 = i_48;
            i_48 = (_e124 + 1);
        }
        loop_init_46 = false;
        int _e78 = i_48;
        if ((_e78 < 14)) {
        } else {
            break;
        }
        {
            float _e81 = D_2;
            float tf_3 = (_e81 / down_1);
            float _e83 = tmx;
            float _e84 = tmz;
            float tn_3 = min(_e83, _e84);
            if ((tf_3 <= tn_3)) {
                tau_2 = tf_3;
                kind_1 = 1;
                break;
            }
            tau_2 = tn_3;
            float _e88 = tmx;
            float _e89 = tmz;
            if ((_e88 < _e89)) {
                float _e93 = cell_2.x;
                cell_2.x = (_e93 + sx);
                float _e95 = tmx;
                tmx = (_e95 + ix);
                axis = 0;
            } else {
                float _e100 = cell_2.y;
                cell_2.y = (_e100 + sz_2);
                float _e102 = tmz;
                tmz = (_e102 + iz);
                axis = 1;
            }
            vec2 _e105 = cell_2;
            vec2 cc_5 = ((_e105 + vec2(0.5)) - _e8);
            float _e111 = cvk_depth(length(cc_5));
            float Dn = (_e111 * od);
            bool _e113 = cvk_in(k_32, base_6, reach_6, cc_5);
            if (!(!(_e113))) {
                float _e118 = tau_2;
                local_111 = ((_e118 * down_1) > Dn);
            } else {
                local_111 = true;
            }
            bool _e122 = local_111;
            if (_e122) {
                kind_1 = 2;
                break;
            }
            D_2 = Dn;
        }
    }
    float _e127 = tau_2;
    float h_16 = (_e127 * down_1);
    float _e129 = tau_2;
    vec3 H_5 = (P_4 + (rd_8 * _e129));
    float _e139 = _group_0_binding_4_fs.camera_position.y;
    float wy = ((H_5.y + v_46.C.y) + _e139);
    int _e144 = kind_1;
    if ((_e144 == 1)) {
        vec3 _e150 = cvk_magma((H_5.xz + _e8), glow_1, v_46.t);
        col_10 = _e150;
    } else {
        int _e159 = axis;
        vec2 f_23 = ((_e159 == 0) ? vec2((H_5.z + _e8.y), wy) : vec2((H_5.x + _e8.x), wy));
        int _e163 = axis;
        float _e165 = cvk_tex(f_23, float(_e163));
        float tx_2 = (0.75 + (0.5 * _e165));
        vec3 alb_1 = (mix(vec3(0.2, 0.13, 0.08), vec3(0.2, 0.19, 0.19), smoothstep(1.0, 1.6, h_16)) * tx_2);
        float _e183 = D_2;
        float hot_4 = exp((-(max((_e183 - h_16), 0.0)) / 2.2));
        vec3 Ld = (((vec3(0.6, 0.120000005, 0.015000001) + (vec3(2.6, 1.3, 0.26) * hot_4)) * glow_1) + (((vec3(0.5, 0.56, 0.68) * v_46.day) * exp((-(h_16) / 0.7))) * 0.35));
        float _e218 = D_2;
        col_10 = ((alb_1 * Ld) + (((CVK_F1_ * exp((-(max((_e218 - h_16), 0.0)) / 1.2))) * (0.35 + (0.6 * step(0.92, (tx_2 - 0.25))))) * glow_1));
    }
    float _e238 = tau_2;
    float fill_2 = (((1.0 - exp((-(_e238) * 0.45))) * clamp(glow_1, 0.0, 1.0)) * 0.6);
    vec3 _e249 = col_10;
    float _e250 = D_2;
    vec3 _e259 = cvk_ramp((0.55 + (0.35 * clamp((h_16 / max(_e250, 1.0)), 0.0, 1.0))));
    return mix(_e249, _e259, fill_2);
}

vec3 cvk_land(CvView v_47, vec3 col_11, float fire_2) {
    bool local_112 = false;
    vec3 land_1 = vec3(0.0);
    bool local_113 = false;
    bool local_114 = false;
    bool local_115 = false;
    bool local_116 = false;
    bool local_117 = false;
    float keep_2 = 1.0;
    bool local_118 = false;
    bool local_119 = false;
    bool local_120 = false;
    bool local_121 = false;
    float t_91 = v_47.t;
    vec3 P_20 = (v_47.rel - v_47.C);
    float r_39 = length(P_20.xz);
    if ((r_39 > 70.0)) {
        return col_11;
    }
    vec4 _e12 = cvk_nearest(P_20.xz);
    float x_23 = abs(_e12.x);
    if ((x_23 > 30.0)) {
        return col_11;
    }
    int k_44 = int((_e12.y + 0.5));
    float base_9 = _e12.z;
    float reach_10 = _e12.w;
    float rc_4 = min(r_39, reach_10);
    vec3 _e24 = cvk_front(k_44, reach_10, rc_4, t_91);
    float age_3 = (t_91 - _e24.x);
    float g_15 = smoothstep(0.0, 0.5, age_3);
    if ((g_15 <= 0.0)) {
        local_112 = (_e24.z <= 0.0);
    } else {
        local_112 = false;
    }
    bool _e38 = local_112;
    if (_e38) {
        return col_11;
    }
    float _e39 = cvk_jet(k_44, rc_4, reach_10, t_91, fire_2);
    float _e40 = cvk_strain(r_39, t_91);
    float _e41 = cvk_heat(k_44, rc_4, age_3, _e40, t_91);
    float _e67 = cvk_erupt_wave(r_39, t_91);
    float I_10 = ((((g_15 * ((0.45 + (0.5 * _e41)) + (0.25 * min(fire_2, 2.0)))) * (1.0 + (0.03 * _e39))) * (1.0 - smoothstep(reach_10, (reach_10 + 8.0), r_39))) * ((1.0 + (1.8 * _e40)) + (1.2 * _e67)));
    vec2 _e75 = v_uv;
    vec4 _e77 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e75), 0.0);
    vec3 _e79 = srgb_to_linear(_e77.xyz);
    float _e81 = cvk_lift(k_44, rc_4);
    float lift_3 = (1.0 / (1.0 + (max((P_20.y - _e81), 0.0) / (5.0 + (0.5 * _e39)))));
    vec3 L_10 = ((((mix(CVK_F1_, CVK_F2_, max(_e40, (0.4 * _e41))) * exp((-(x_23) / (1.6 * (1.0 + (1.2 * _e40)))))) + ((mix(CVK_F1_, CVK_F2_, 0.3) * exp((-(x_23) / 9.0))) * 0.3)) * I_10) * lift_3);
    land_1 = (_e79 * (vec3(1.0) + L_10));
    bool _e129 = cvk_terrain();
    if (_e129) {
        float _e132 = cvk_t1_(rc_4);
        local_113 = (t_91 > _e132);
    } else {
        local_113 = false;
    }
    bool dug = local_113;
    float _e137 = cvk_lift(k_44, rc_4);
    float oy = (P_20.y - _e137);
    bool _e139 = cvk_lift_in();
    if (!(!(_e139))) {
        if ((oy > -4.0)) {
            local_115 = (oy < 3.5);
        } else {
            local_115 = false;
        }
        bool _e151 = local_115;
        local_114 = _e151;
    } else {
        local_114 = true;
    }
    bool onland = local_114;
    if ((x_23 < 12.0)) {
        local_116 = (r_39 < (reach_10 + 3.0));
    } else {
        local_116 = false;
    }
    bool _e162 = local_116;
    if (_e162) {
        local_117 = onland;
    } else {
        local_117 = false;
    }
    bool _e166 = local_117;
    if (_e166) {
        bool _e169 = cvk_terrain();
        if (_e169) {
            float _e170 = cvk_t1_(rc_4);
            float _e171 = cvk_t1_(rc_4);
            float _e174 = cv_beat(t_91, _e170, (_e171 + 1.2));
            keep_2 = (1.0 - (_e174 * (1.0 - smoothstep(1.0, 2.5, x_23))));
        }
        float _e183 = keep_2;
        if ((_e183 > 0.0)) {
            vec3 _e186 = land_1;
            vec4 _e188 = cvk_fracture(v_47, _e186, _e79, P_20, r_39, k_44, base_9, reach_10, _e12.x, _e40);
            vec3 _e189 = land_1;
            float _e191 = keep_2;
            land_1 = mix(_e189, _e188.xyz, _e191);
        }
    }
    bool _e193 = cvk_terrain();
    if (!(_e193)) {
        local_118 = (x_23 < 1.6);
    } else {
        local_118 = false;
    }
    bool _e200 = local_118;
    if (_e200) {
        local_119 = (r_39 < (reach_10 + 1.0));
    } else {
        local_119 = false;
    }
    bool _e207 = local_119;
    if (_e207) {
        vec2 _e208 = anchor_xz();
        vec2 cc_6 = ((floor((P_20.xz + _e208)) + vec2(0.5)) - _e208);
        bool _e216 = cvk_in(k_44, base_9, reach_10, cc_6);
        if (_e216) {
            float _e218 = cvk_t1_(length(cc_6));
            float u_48 = (t_91 - _e218);
            if ((u_48 > 0.0)) {
                float _e224 = cvk_up(v_47);
                local_120 = (_e224 > 0.9);
            } else {
                local_120 = false;
            }
            bool _e228 = local_120;
            if (_e228) {
                float q_23 = clamp((u_48 / 0.3), 0.0, 1.0);
                float od_1 = (1.0 - (((1.0 - q_23) * (1.0 - q_23)) * (1.0 - q_23)));
                vec3 _e244 = cvk_trench(v_47, k_44, base_9, reach_10, P_20, max(od_1, 0.05), I_10);
                vec3 _e245 = land_1;
                land_1 = mix(_e245, _e244, smoothstep(0.0, 0.12, u_48));
            }
        }
    }
    if (dug) {
        local_121 = (x_23 < 2.5);
    } else {
        local_121 = false;
    }
    bool _e255 = local_121;
    if (_e255) {
        float _e256 = cvk_lift(k_44, rc_4);
        float deep_2 = clamp(((_e256 - P_20.y) - 0.5), 0.0, 1.0);
        vec3 _e262 = land_1;
        land_1 = ((_e262 + (((((_e79 * CVK_F2_) * deep_2) * 2.0) * I_10) * exp((-(x_23) / 1.2)))) + (((CVK_F1_ * exp((-(x_23) / 1.0))) * (0.05 + (0.4 * deep_2))) * I_10));
    }
    vec3 _e288 = land_1;
    return (col_11 + ((_e288 - _e79) * v_47.veil));
}

vec3 cvk_dust(CvView v_48, vec3 col_12) {
    bool local_122 = false;
    float tau_3 = 0.0;
    vec3 lit_1 = vec3(0.0);
    int k_33 = 0;
    float sl_1 = 0.0;
    float sd_1 = 0.0;
    float sh_3 = 0.0;
    int i_49 = 0;
    float at_1 = 0.0;
    float ar_1 = 0.0;
    int i_50 = 0;
    float t_92 = v_48.t;
    if (!((t_92 < CVK_RUN0_))) {
        local_122 = (t_92 > 7.5);
    } else {
        local_122 = true;
    }
    bool _e11 = local_122;
    if (_e11) {
        return col_12;
    }
    vec2 _e20 = cvg_cyl(v_48.rd, v_48.C, 56.0, -4.0, 16.0, (v_48.len + 4.0));
    if ((_e20.x >= _e20.y)) {
        return col_12;
    }
    float _e27 = _group_0_binding_4_fs.sun.y;
    float sun_4 = max(_e27, 0.0);
    bool loop_init_47 = true;
    while(true) {
        if (!loop_init_47) {
            int _e338 = k_33;
            k_33 = (_e338 + 1);
        }
        loop_init_47 = false;
        int _e37 = k_33;
        if ((_e37 < CVG_CRACKS)) {
        } else {
            break;
        }
        {
            int _e40 = k_33;
            vec2 _e41 = cvg_crack(_e40);
            float reach_11 = _e41.y;
            int _e44 = k_33;
            float _e47 = cvk_h(_e44, 0, 1.0);
            float t0_8 = (CVK_RUN0_ + (0.9 * _e47));
            if ((t_92 < t0_8)) {
                continue;
            }
            int _e53 = k_33;
            float _e56 = cvk_h(_e53, 0, 2.0);
            float span_1 = ((CVK_RUN1_ + (0.45 * _e56)) - t0_8);
            sl_1 = 0.0;
            sd_1 = 0.0;
            sh_3 = 0.0;
            i_49 = 0;
            bool loop_init_48 = true;
            while(true) {
                if (!loop_init_48) {
                    int _e106 = i_49;
                    i_49 = (_e106 + 1);
                }
                loop_init_48 = false;
                int _e69 = i_49;
                if ((_e69 < CVK_NS)) {
                } else {
                    break;
                }
                {
                    int _e72 = k_33;
                    int _e73 = i_49;
                    float _e75 = cvk_h(_e72, _e73, 3.0);
                    float l_4 = (0.35 + _e75);
                    float _e78 = sl_1;
                    sl_1 = (_e78 + l_4);
                    float _e80 = sd_1;
                    int _e81 = k_33;
                    int _e82 = i_49;
                    float _e84 = cvk_h(_e81, _e82, 4.0);
                    sd_1 = (_e80 + (l_4 / (30.0 + (50.0 * _e84))));
                    float _e91 = sh_3;
                    int _e94 = k_33;
                    int _e95 = i_49;
                    float _e97 = cvk_h(_e94, _e95, 5.0);
                    int _e98 = i_49;
                    sh_3 = ((_e91 + 0.2) + (_e97 * ((_e98 == 0) ? 0.3 : 1.0)));
                }
            }
            float _e109 = sl_1;
            float ls_2 = (reach_11 / _e109);
            float _e111 = sd_1;
            float _e116 = sh_3;
            float hs_4 = (max((span_1 - (_e111 * ls_2)), 0.0) / _e116);
            at_1 = t0_8;
            ar_1 = 0.0;
            i_50 = 0;
            bool loop_init_49 = true;
            while(true) {
                if (!loop_init_49) {
                    int _e335 = i_50;
                    i_50 = (_e335 + 1);
                }
                loop_init_49 = false;
                int _e123 = i_50;
                if ((_e123 < CVK_NS)) {
                } else {
                    break;
                }
                {
                    int _e126 = k_33;
                    int _e127 = i_50;
                    float _e129 = cvk_h(_e126, _e127, 3.0);
                    float l_5 = ((0.35 + _e129) * ls_2);
                    float _e133 = at_1;
                    int _e134 = k_33;
                    int _e135 = i_50;
                    float _e137 = cvk_h(_e134, _e135, 5.0);
                    int _e138 = i_50;
                    int _e149 = k_33;
                    int _e150 = i_50;
                    float _e152 = cvk_h(_e149, _e150, 4.0);
                    at_1 = ((_e133 + ((0.2 + (_e137 * ((_e138 == 0) ? 0.3 : 1.0))) * hs_4)) + (l_5 / (30.0 + (50.0 * _e152))));
                    float _e159 = ar_1;
                    ar_1 = (_e159 + l_5);
                    float _e161 = at_1;
                    float a_39 = (t_92 - _e161);
                    if ((a_39 < 0.0)) {
                        break;
                    }
                    if ((a_39 > 2.4)) {
                        continue;
                    }
                    float _e167 = ar_1;
                    float rr_9 = min(_e167, reach_11);
                    int _e169 = k_33;
                    float _e171 = cvg_crack_phi(_e169, _e41.x, rr_9);
                    int _e172 = k_33;
                    int _e173 = i_50;
                    float _e175 = cvk_h(_e172, _e173, 12.0);
                    float up_8 = (((1.0 - exp((-(a_39) / 0.18))) * (1.2 + (1.4 * _e175))) - (0.35 * a_39));
                    float sgm = ((0.9 + (2.6 * (1.0 - exp((-(a_39) / 0.7))))) + (0.03 * l_5));
                    int _e206 = k_33;
                    float _e207 = cvk_lift(_e206, rr_9);
                    vec3 Q_5 = (v_48.C + vec3((cos(_e171) * rr_9), ((_e207 + 0.4) + max(up_8, 0.2)), (sin(_e171) * rr_9)));
                    vec3 sc_4 = vec3(1.0, 2.0, 1.0);
                    vec3 d_27 = (v_48.rd * sc_4);
                    vec3 qq = (Q_5 * sc_4);
                    float dd_2 = dot(d_27, d_27);
                    float s_20 = (dot(d_27, qq) / dd_2);
                    float m_7 = max((dot(qq, qq) - ((s_20 * s_20) * dd_2)), 0.0);
                    float e_10 = (m_7 / (sgm * sgm));
                    if ((e_10 > 9.0)) {
                        continue;
                    }
                    float A_1 = ((((1.0 - exp((-(a_39) / 0.05))) * exp((-(a_39) / 0.75))) * (0.18 + (0.02 * l_5))) * (1.0 + exp((-(rr_9) / 10.0))));
                    float clip_1 = (smoothstep(-(sgm), (sgm * 0.5), (v_48.len - s_20)) * smoothstep(0.0, 1.0, s_20));
                    vec3 pw = ((v_48.rd * s_20) - Q_5);
                    int _e286 = k_33;
                    int _e290 = i_50;
                    float _e299 = fvnoise(((vec2((pw.x + (pw.y * 0.7)), (pw.z - (pw.y * 0.6))) * 2.3) + vec2(((float(_e286) * 9.0) + (float(_e290) * 3.3)), (a_39 * 1.7))));
                    float gr_1 = (0.55 + (0.9 * _e299));
                    float dtau = ((((((A_1 * exp(-(e_10))) * sgm) * 1.7725) / sqrt(dd_2)) * clip_1) * gr_1);
                    float _e314 = tau_3;
                    tau_3 = (_e314 + dtau);
                    vec3 _e316 = lit_1;
                    vec3 _e318 = cvk_ramp(0.5);
                    lit_1 = (_e316 + ((((dtau * _e318) * 0.25) * exp((-(max(up_8, 0.0)) / 1.2))) * exp((-(a_39) / 0.8))));
                }
            }
        }
    }
    float _e341 = tau_3;
    if ((_e341 <= 0.0001)) {
        return col_12;
    }
    float _e344 = tau_3;
    float al_4 = ((1.0 - exp(-(_e344))) * v_48.veil);
    vec3 _e362 = lit_1;
    float _e363 = tau_3;
    vec3 dc_2 = ((vec3(0.3, 0.26, 0.2) * (0.3 + ((0.7 * sun_4) * v_48.day))) + (_e362 / vec3(_e363)));
    return mix(col_12, dc_2, al_4);
}

vec2 cvg_crack_d(vec2 d_6) {
    float best_3 = 1000000000.0;
    float along_1 = 1.0;
    int k_34 = 0;
    float r_40 = length(d_6);
    float a_40 = atan(d_6.y, d_6.x);
    bool loop_init_50 = true;
    while(true) {
        if (!loop_init_50) {
            int _e43 = k_34;
            k_34 = (_e43 + 1);
        }
        loop_init_50 = false;
        int _e11 = k_34;
        if ((_e11 < CVG_CRACKS)) {
        } else {
            break;
        }
        {
            int _e14 = k_34;
            vec2 _e15 = cvg_crack(_e14);
            int _e16 = k_34;
            float _e18 = cvg_crack_phi(_e16, _e15.x, r_40);
            float dd_3 = ((abs((fract((((a_40 - _e18) / TAU) + 0.5)) - 0.5)) * TAU) * r_40);
            float e_11 = ((r_40 <= _e15.y) ? dd_3 : (dd_3 + ((r_40 - _e15.y) * 3.0)));
            float _e39 = best_3;
            if ((e_11 < _e39)) {
                best_3 = e_11;
                along_1 = (r_40 / CVG_CRACK_R);
            }
        }
    }
    float _e46 = best_3;
    float _e47 = along_1;
    return vec2(_e46, _e47);
}

vec3 cvk_embers(CvView v_49, vec3 col_13, float fire_3) {
    bool local_123 = false;
    vec3 c_23 = vec3(0.0);
    int i_51 = 0;
    bool local_124 = false;
    vec2 g_2 = vec2(0.0);
    bool local_125 = false;
    bool local_126 = false;
    float t_93 = v_49.t;
    if (!((t_93 < 5.3))) {
        local_123 = (fire_3 <= 0.02);
    } else {
        local_123 = true;
    }
    bool _e12 = local_123;
    if (_e12) {
        return col_13;
    }
    c_23 = col_13;
    float _e14 = cvg_draw(t_93);
    float _e17 = cv_meet_y(t_93);
    vec3 O_3 = mix(v_49.C, (v_49.C + vec3(0.0, _e17, 0.0)), _e14);
    float sc_5 = (1.0 - (0.7 * _e14));
    vec2 nh_2 = normalize((O_3.xz + vec2(0.001, 0.0)));
    vec3 n_18 = vec3(nh_2.x, 0.0, nh_2.y);
    float dn_8 = dot(v_49.rd, n_18);
    if ((dn_8 < 0.08)) {
        vec3 _e41 = c_23;
        return _e41;
    }
    vec3 right_1 = vec3(-(nh_2.y), 0.0, nh_2.x);
    float see = mix(v_49.veil, 1.0, 0.5);
    bool loop_init_51 = true;
    while(true) {
        if (!loop_init_51) {
            int _e328 = i_51;
            i_51 = (_e328 + 1);
        }
        loop_init_51 = false;
        int _e53 = i_51;
        if ((_e53 < 3)) {
        } else {
            break;
        }
        {
            int _e56 = i_51;
            float fi_18 = float(_e56);
            vec3 Q_6 = (O_3 + (((n_18 * (fi_18 - 1.0)) * 20.0) * sc_5));
            float th_9 = (dot(Q_6, n_18) / dn_8);
            if (!((th_9 <= 0.5))) {
                local_124 = (th_9 > v_49.len);
            } else {
                local_124 = true;
            }
            bool _e75 = local_124;
            if (_e75) {
                continue;
            }
            vec3 Pw = ((v_49.rd * th_9) - O_3);
            float y_20 = ((Pw.y + (O_3.y - v_49.C.y)) / sc_5);
            g_2 = (vec2(dot(Pw, right_1), Pw.y) / vec2(sc_5));
            float _e93 = g_2.x;
            if (!((abs(_e93) > 70.0))) {
                local_125 = (y_20 < -2.0);
            } else {
                local_125 = true;
            }
            bool _e103 = local_125;
            if (!(_e103)) {
                local_126 = (y_20 > 75.0);
            } else {
                local_126 = true;
            }
            bool _e110 = local_126;
            if (_e110) {
                continue;
            }
            vec2 _e111 = g_2;
            vec2 _e112 = g_2;
            float _e121 = fvnoise(((_e112 * 0.06) + vec2((t_93 * 0.35), (fi_18 * 7.0))));
            vec2 _e122 = g_2;
            float _e133 = fvnoise(((_e122 * 0.06) + vec2((fi_18 * 3.0), ((t_93 * 0.3) + 5.0))));
            g_2 = (_e111 + ((vec2(_e121, _e133) - vec2(0.5)) * 9.0));
            float cell_7 = (2.4 + (0.5 * fi_18));
            float rise_3 = (9.0 + (4.5 * fi_18));
            float _e150 = g_2.y;
            float gy_1 = (_e150 - (rise_3 * t_93));
            float row = floor((gy_1 / cell_7));
            float _e156 = g_2.x;
            float _e160 = fh21_(vec2(row, (31.0 + fi_18)));
            float gx_1 = (_e156 + (_e160 * cell_7));
            vec2 id_1 = vec2(floor((gx_1 / cell_7)), row);
            float _e171 = fh21_((id_1 + vec2((fi_18 * 17.0), 3.0)));
            if ((_e171 > 0.4)) {
                continue;
            }
            float _e181 = fh21_((id_1 + vec2(((fi_18 * 5.0) + 9.0), 29.0)));
            float h3_ = fract((_e181 * 13.7));
            vec2 ce_6 = (((id_1 + vec2(0.15)) + (0.7 * vec2(_e181, h3_))) * cell_7);
            vec2 dd_4 = (vec2(gx_1, gy_1) - ce_6);
            float rw_1 = (0.09 + (0.12 * h3_));
            float _e199 = cvg_px(th_9);
            float px_8 = max(rw_1, (_e199 * 0.9));
            float st_2 = (1.0 + ((rise_3 * 0.025) / px_8));
            float d2_1 = ((((dd_4.x * dd_4.x) + ((dd_4.y * dd_4.y) / (st_2 * st_2))) * sc_5) * sc_5);
            float s_21 = (exp((-(d2_1) / (px_8 * px_8))) * (rw_1 / px_8));
            if ((s_21 < 0.004)) {
                continue;
            }
            vec2 src_2 = ((v_49.rd * th_9) - v_49.C).xz;
            vec2 _e232 = cvg_crack_d(src_2);
            float rs_4 = length(src_2);
            float _e234 = cvk_t1_(rs_4);
            float _e235 = cvk_t1_(rs_4);
            float _e238 = cv_beat(t_93, _e234, (_e235 + 0.8));
            float _e271 = g_2.x;
            float keep_8 = (((((exp((-(_e232.x) / (1.5 + (0.35 * max(y_20, 0.0))))) * _e238) * smoothstep(-2.0, 1.5, y_20)) * exp((-(max(y_20, 0.0)) / (20.0 + (25.0 * _e181))))) * (1.0 - smoothstep(55.0, 75.0, y_20))) * (1.0 - smoothstep(55.0, 70.0, abs(_e271))));
            float fl_3 = (0.6 + (0.4 * sin(((t_93 * (10.0 + (9.0 * _e181))) + (h3_ * 40.0)))));
            float hot_5 = exp((-(max(y_20, 0.0)) / 14.0));
            vec3 _e298 = c_23;
            float _e321 = cvg_burst((t_93 - CV_RED0_));
            c_23 = (_e298 + (((((mix(CVK_F1_, CVK_F3_, (hot_5 * (0.5 + (0.5 * h3_)))) * s_21) * keep_8) * fl_3) * (((2.5 + (1.5 * min(fire_3, 2.0))) + (4.0 * _e14)) + (5.0 * _e321))) * see));
        }
    }
    vec3 _e331 = c_23;
    return _e331;
}

vec3 cv_cracks_sharp(CvView v_50, vec3 col_14) {
    bool local_127 = false;
    vec3 c_24 = vec3(0.0);
    float _e3 = cvg_fire(v_50.t);
    if ((_e3 <= 0.0)) {
        local_127 = (v_50.t > CV_BREAK);
    } else {
        local_127 = false;
    }
    bool _e12 = local_127;
    if (_e12) {
        return col_14;
    }
    c_24 = col_14;
    if (!(v_50.sky)) {
        vec3 _e16 = c_24;
        vec3 _e17 = cvk_land(v_50, _e16, _e3);
        c_24 = _e17;
    }
    vec3 _e18 = c_24;
    vec3 _e19 = cvk_dust(v_50, _e18);
    c_24 = _e19;
    vec3 _e20 = c_24;
    vec3 _e21 = cvk_embers(v_50, _e20, _e3);
    return _e21;
}

vec3 cv_ground_sharp(CvView v_51, vec3 col_15) {
    vec3 c_25 = vec3(0.0);
    bool local_128 = false;
    vec3 far_3 = vec3(0.0);
    bool local_129 = false;
    bool local_130 = false;
    vec3 src = vec3(0.0);
    float I_3 = 0.0;
    float Is = 0.0;
    float sl_2 = 2.2;
    bool local_131 = false;
    float pk = 0.0;
    int i_52 = 0;
    bool local_132 = false;
    bool local_133 = false;
    bool local_134 = false;
    bool local_135 = false;
    c_25 = col_15;
    float t_94 = v_51.t;
    float _e4 = cv_since_hit(t_94);
    vec3 _e5 = c_25;
    vec3 _e6 = cvg_haze(v_51, _e5);
    c_25 = _e6;
    vec3 _e7 = c_25;
    vec3 _e8 = cvg_land(v_51, _e7);
    c_25 = _e8;
    vec3 _e9 = c_25;
    vec3 _e10 = cv_cracks_sharp(v_51, _e9);
    c_25 = _e10;
    vec3 _e11 = c_25;
    vec3 _e12 = cvg_embers(v_51, _e11);
    c_25 = _e12;
    vec3 _e13 = c_25;
    vec3 _e14 = cvg_arcs(v_51, _e13);
    c_25 = _e14;
    vec3 _e15 = c_25;
    vec3 _e16 = cvg_meet(v_51, _e15);
    c_25 = _e16;
    float _e18 = cv_meet_y(t_94);
    vec3 M_8 = (v_51.C + vec3(0.0, _e18, 0.0));
    float _e23 = cvg_collapse(t_94);
    if ((_e23 > 0.0)) {
        vec3 _e26 = project_rel(M_8);
        vec2 _e28 = v_uv;
        float _e34 = _group_0_binding_4_fs.resolution.x;
        float _e38 = _group_0_binding_4_fs.resolution.y;
        float dq_1 = length(((_e28 - _e26.xy) * vec2((_e34 / _e38), 1.0)));
        vec3 _e44 = c_25;
        c_25 = (_e44 * (1.0 - ((0.6 * _e23) * smoothstep(0.015, 0.35, dq_1))));
    }
    if ((_e4 > 0.0)) {
        local_128 = (_e4 < 4.0);
    } else {
        local_128 = false;
    }
    bool _e61 = local_128;
    if (_e61) {
        far_3 = (v_51.rel - v_51.C);
        if (v_51.sky) {
            far_3 = ((v_51.rd * 100000.0) - v_51.C);
        }
        vec3 _e72 = far_3;
        vec2 _e79 = cvg_seam_n();
        float ns_1 = smoothstep(-0.1, 0.1, dot(normalize((_e72.xz + vec2(0.001, 0.0))), _e79));
        vec3 _e84 = c_25;
        float _e101 = cvg_k_flash();
        c_25 = (_e84 * (1.0 - (((mix(0.22, 0.42, ns_1) * smoothstep(0.12, 0.3, _e4)) * exp((-(max((_e4 - 0.3), 0.0)) / 1.1))) * _e101)));
    }
    vec3 _e106 = c_25;
    vec3 _e107 = cvg_sheet_sharp(v_51, _e106);
    c_25 = _e107;
    if ((_e4 > 0.0)) {
        local_129 = (_e4 < 3.0);
    } else {
        local_129 = false;
    }
    bool _e115 = local_129;
    if (_e115) {
        if ((_e4 < 0.2)) {
            bool _e120 = cvg_if_on();
            local_130 = _e120;
        } else {
            local_130 = false;
        }
        bool _e122 = local_130;
        if (_e122) {
            vec3 _e123 = c_25;
            vec3 _e124 = cvg_impact(v_51, _e123, _e4);
            c_25 = _e124;
        } else {
            bool _e125 = cvg_if_on();
            float a0_1 = (_e125 ? 0.2 : 0.1);
            float _e129 = cvg_k_flash();
            float fl_4 = clamp((_e129 * ((0.92 * exp((-(max((_e4 - a0_1), 0.0)) / 0.035))) + (0.04 * exp((-(_e4) / 0.3))))), 0.0, 1.0);
            vec3 _e148 = c_25;
            c_25 = mix(_e148, (mix(CVG_WHITE, CVG_CORE, clamp((_e4 * 2.0), 0.0, 1.0)) * 3.0), fl_4);
        }
    }
    src = M_8;
    float _e165 = cv_since_meet(t_94);
    if ((_e165 > 0.0)) {
        local_131 = (t_94 <= CV_HIT);
    } else {
        local_131 = false;
    }
    bool _e173 = local_131;
    if (_e173) {
        float hit_2 = ((3.0 * exp((-(_e165) / 0.18))) * smoothstep(0.0, 0.02, _e165));
        vec2 _e184 = cvg_feed(t_94);
        float _e198 = cvg_pull(t_94);
        I_3 = (((((0.12 + (0.12 * min((1.2 * max((_e184.x - 0.6), 0.0)), 1.5))) + (1.2 * _e198)) * smoothstep(0.0, 0.5, _e165)) + hit_2) * (1.0 - (0.8 * _e23)));
        bool loop_init_52 = true;
        while(true) {
            if (!loop_init_52) {
                int _e243 = i_52;
                i_52 = (_e243 + 1);
            }
            loop_init_52 = false;
            int _e216 = i_52;
            if ((_e216 < 6)) {
            } else {
                break;
            }
            {
                int _e219 = i_52;
                float _e220 = cv_surge(_e219);
                int _e222 = i_52;
                float _e223 = cv_surge_atk(_e222);
                float u_49 = ((t_94 - _e220) - _e223);
                float _e225 = pk;
                int _e226 = i_52;
                float _e227 = cv_surge_amp(_e226);
                pk = (_e225 + ((smoothstep(24.0, 38.0, _e227) * smoothstep(-0.08, 0.0, u_49)) * exp((-(max(u_49, 0.0)) / 0.16))));
            }
        }
        float _e256 = pk;
        Is = ((((3.0 * exp((-(_e165) / 0.12))) * smoothstep(0.0, 0.02, _e165)) + (1.4 * _e256)) * (1.0 - (0.8 * _e23)));
        sl_2 = 5.0;
    } else {
        if ((_e4 > 0.0)) {
            local_132 = (_e4 < 8.0);
        } else {
            local_132 = false;
        }
        bool _e273 = local_132;
        if (_e273) {
            src = (v_51.C + vec3(0.0, 30.0, 0.0));
            vec4 _e286 = cvg_sheet(_e4);
            I_3 = (((((1.2 * exp((-(_e4) / 0.5))) + (0.8 * _e286.z)) + (0.3 * exp((-(_e4) / 4.0)))) * (1.0 - smoothstep(6.0, 8.0, _e4))) * v_51.veil);
            float _e306 = I_3;
            Is = _e306;
        }
    }
    float _e307 = I_3;
    float _e308 = Is;
    if (((_e307 + _e308) > 0.0)) {
        if ((_e4 > 0.0)) {
            local_134 = (_e4 < 0.2);
        } else {
            local_134 = false;
        }
        bool _e321 = local_134;
        if (_e321) {
            bool _e324 = cvg_if_on();
            local_135 = _e324;
        } else {
            local_135 = false;
        }
        bool _e326 = local_135;
        local_133 = !(_e326);
    } else {
        local_133 = false;
    }
    bool _e329 = local_133;
    if (_e329) {
        vec3 _e330 = src;
        vec3 _e331 = project_rel(_e330);
        if ((_e331.z > 0.0)) {
            float _e338 = _group_0_binding_4_fs.resolution.x;
            float _e342 = _group_0_binding_4_fs.resolution.y;
            float asp_2 = (_e338 / _e342);
            vec2 _e345 = v_uv;
            vec2 d_28 = ((_e345 - _e331.xy) * vec2(asp_2, 1.0));
            float bloom = exp((-(length(d_28)) * 9.0));
            float _e365 = sl_2;
            float streak_1 = (exp((-(abs(d_28.y)) * 180.0)) * exp((-(abs(d_28.x)) * _e365)));
            vec3 tint_11 = mix(CVG_GOLD, CVG_FLAME, smoothstep(-0.3, 0.3, d_28.x));
            vec3 _e376 = c_25;
            float _e383 = I_3;
            float _e392 = Is;
            c_25 = ((_e376 + (((mix(CVG_WHITE, tint_11, 0.5) * bloom) * 0.7) * _e383)) + (((mix(CVG_WHITE, tint_11, 0.3) * streak_1) * 0.6) * _e392));
        }
    }
    vec3 _e395 = c_25;
    return _e395;
}

CvView cv_view(StageIn in_, uint stage) {
    vec2 uv_5 = vec2(0.0);
    float d_7 = 0.0;
    CvView v_52 = CvView(0.0, vec3(0.0), vec3(0.0), vec3(0.0), 0.0, false, 0.0, 0.0, 0.0);
    uv_5 = in_.uv;
    if ((stage == 1u)) {
        vec4 _e10 = _group_0_binding_4_fs.resolution;
        ivec2 full_1 = ivec2(_e10.xy);
        ivec2 q_24 = (ivec2(floor(in_.position.xy)) * 2);
        ivec2 q1_2 = min((q_24 + ivec2(1)), (full_1 - ivec2(1)));
        vec4 _e32 = _group_0_binding_4_fs.resolution;
        float _e35 = depth_at(((vec2(q_24) + vec2(0.5)) * _e32.zw));
        vec4 _e46 = _group_0_binding_4_fs.resolution;
        float _e49 = depth_at(((vec2(float(q1_2.x), float(q_24.y)) + vec2(0.5)) * _e46.zw));
        vec4 _e60 = _group_0_binding_4_fs.resolution;
        float _e63 = depth_at(((vec2(float(q_24.x), float(q1_2.y)) + vec2(0.5)) * _e60.zw));
        vec4 _e70 = _group_0_binding_4_fs.resolution;
        float _e73 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e70.zw));
        ivec2 hq = ivec2(floor(in_.position.xy));
        d_7 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e35, _e49), max(_e63, _e73)) : min(min(_e35, _e49), min(_e63, _e73)));
        vec4 _e98 = _group_0_binding_4_fs.resolution;
        uv_5 = ((vec2(q_24) + vec2(1.0)) * _e98.zw);
    } else {
        vec2 _e101 = uv_5;
        float _e102 = depth_at(_e101);
        d_7 = _e102;
    }
    vec2 _e104 = uv_5;
    v_uv = _e104;
    float _e108 = tune_knob(0u, 1.0);
    float _e111 = tune_knob(1u, 1.0);
    float _e114 = tune_knob(2u, 1.0);
    float _e117 = tune_knob(3u, 1.0);
    cv_tune = vec4(_e108, _e111, _e114, _e117);
    float _e122 = tune_knob(4u, 1.0);
    cv_tune_dusk = _e122;
    float _e125 = cv_clock();
    v_52.t = _e125;
    float _e127 = d_7;
    bool _e128 = is_sky(_e127);
    v_52.sky = _e128;
    vec2 _e130 = uv_5;
    float _e131 = d_7;
    bool _e133 = v_52.sky;
    vec3 _e136 = world_offset(_e130, (_e133 ? 0.5 : _e131));
    v_52.rel = _e136;
    vec3 _e139 = v_52.rel;
    bool _e142 = v_52.sky;
    v_52.len = (!(_e142) ? length(_e139) : 1000000000.0);
    vec2 _e147 = uv_5;
    vec3 _e149 = world_offset(_e147, RAY_DEPTH);
    v_52.rd = normalize(_e149);
    vec3 _e152 = cv_ground();
    v_52.C = _e152;
    float _e157 = v_52.t;
    v_52.fade = (1.0 - smoothstep(52.0, CV_LEN, _e157));
    float _e165 = _group_0_binding_4_fs.sun.y;
    v_52.day = clamp(((_e165 * 2.5) + 0.35), 0.0, 1.0);
    v_52.veil = 1.0;
    CvView _e173 = v_52;
    return _e173;
}

vec4 cv_soft(CvView v_53) {
    vec4 _e1 = cv_sky_soft(v_53);
    vec4 _e2 = cv_ground_soft(v_53);
    cv_gveil = _e2.w;
    return vec4(((_e1.xyz * _e2.w) + _e2.xyz), (_e1.w * _e2.w));
}

bool cv_idle() {
    bool local_136 = false;
    bool _e0 = cv_ready();
    if (!(!(_e0))) {
        float _e5 = intensity_v();
        local_136 = (_e5 <= 0.0);
    } else {
        local_136 = true;
    }
    bool _e9 = local_136;
    return _e9;
}

vec3 cv_grade(CvView v_54, vec3 col_16) {
    float far_4 = 0.0;
    vec3 c_26 = vec3(0.0);
    float _e3 = cv_dusk(v_54.t);
    float _e9 = cv_tune_dusk;
    float k_45 = clamp((((_e3 * v_54.fade) * v_54.day) * _e9), 0.0, 1.0);
    if ((k_45 <= 0.0)) {
        return col_16;
    }
    far_4 = v_54.len;
    if (v_54.sky) {
        far_4 = min(((v_54.C.y + 420.0) / max(v_54.rd.y, 0.03)), 5000.0);
    }
    float _e29 = far_4;
    vec2 q_25 = ((v_54.rd * _e29) - v_54.C).xz;
    float _e34 = cv_seam();
    float across_2 = dot(q_25, vec2(-(sin(_e34)), cos(_e34)));
    float ql = length(q_25);
    float _e51 = far_4;
    float wob = (((0.5 * sin(((atan(q_25.y, q_25.x) * 7.0) + 1.7))) * smoothstep(0.0, ((0.2 * _e51) + 40.0), ql)) + (0.5 * sin(((ql * 0.011) + 0.6))));
    float _e69 = far_4;
    float _e72 = far_4;
    float side_3 = smoothstep(-1.0, 1.0, ((across_2 + ((wob * 0.04) * _e69)) / (10.0 + (0.05 * _e72))));
    vec3 tint_12 = mix(vec3(0.26, 0.38, 0.85), vec3(0.7, 0.17, 0.1), side_3);
    float lum = dot(col_16, vec3(0.2126, 0.7152, 0.0722));
    float w_27 = (v_54.sky ? 1.0 : (0.25 + (0.3 * smoothstep(60.0, 500.0, v_54.len))));
    c_26 = (mix(col_16, ((vec3(lum) * tint_12) * 1.6), (w_27 * k_45)) * mix(1.0, (v_54.sky ? 0.3 : 0.45), k_45));
    if (v_54.sky) {
        vec2 p_30 = (q_25 * 0.0035);
        float _e123 = far_4;
        float hz = smoothstep(4500.0, 2200.0, _e123);
        float _e133 = fvnoise((p_30 + (vec2(0.021, 0.013) * v_54.t)));
        float _e144 = fvnoise(((p_30 * 2.7) - (vec2(0.017, 0.031) * v_54.t)));
        float ash_2 = mix(0.5, ((0.65 * _e133) + (0.35 * _e144)), hz);
        float roll_1 = mix(0.5, smoothstep(0.38, 0.72, ash_2), hz);
        float low_2 = (1.0 - smoothstep(0.0, 0.45, v_54.rd.y));
        vec3 _e162 = c_26;
        vec3 nether_1 = ((_e162 * mix(1.0, mix(1.25, 0.45, roll_1), k_45)) + (((vec3(0.55, 0.12, 0.03) * (0.1 + (0.22 * low_2))) * (1.0 - roll_1)) * k_45));
        float _e197 = fvnoise((((p_30 * vec2(0.6, 1.9)) + (vec2(-0.012, 0.02) * v_54.t)) + vec2(31.7, 7.3)));
        float band_1 = (hz * smoothstep(0.45, 0.8, _e197));
        vec3 _e202 = c_26;
        vec3 aether = ((_e202 * mix(1.0, (0.9 + (0.25 * band_1)), k_45)) + ((vec3(0.055000003, 0.062000003, 0.075) * band_1) * k_45));
        float edge_2 = (1.0 - abs(((side_3 * 2.0) - 1.0)));
        c_26 = (mix(aether, nether_1, side_3) + ((((vec3(0.3, 0.24000001, 0.18) * edge_2) * edge_2) * k_45) * (0.6 + (0.4 * ash_2))));
    }
    vec3 _e238 = c_26;
    return _e238;
}

vec4 cv_finish(StageIn in_1, CvView v_55, vec4 soft) {
    vec3 col_17 = vec3(0.0);
    CvView w_8 = CvView(0.0, vec3(0.0), vec3(0.0), vec3(0.0), 0.0, false, 0.0, 0.0, 0.0);
    vec4 _e7 = orbitalSceneLod(_group_0_binding_0_fs, vec2(in_1.uv), 0.0);
    vec3 _e9 = srgb_to_linear(_e7.xyz);
    vec3 _e10 = cv_grade(v_55, _e9);
    col_17 = _e10;
    vec3 _e12 = col_17;
    col_17 = ((_e12 * soft.w) + soft.xyz);
    w_8 = v_55;
    float _e20 = cv_gveil;
    w_8.veil = _e20;
    CvView _e21 = w_8;
    vec3 _e22 = col_17;
    vec3 _e23 = cv_sky_sharp(_e21, _e22);
    col_17 = _e23;
    CvView _e24 = w_8;
    vec3 _e25 = col_17;
    vec3 _e26 = cv_ground_sharp(_e24, _e25);
    col_17 = _e26;
    vec3 _e27 = col_17;
    vec3 _e31 = linear_to_srgb(max(_e27, vec3(0.0)));
    float _e32 = capture();
    if ((_e32 > 2.5)) {
        vec2 sp_3 = floor(in_1.position.xy);
        float chk = fract(((sp_3.x + sp_3.y) * 0.5));
        float ycc_y = ((_e31.y * 0.5) + ((_e31.x + _e31.z) * 0.25));
        float ycc_co = (_e31.x - _e31.z);
        float ycc_cg = (_e31.y - ((_e31.x + _e31.z) * 0.5));
        return vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0);
    }
    return vec4(_e31, 1.0);
}

StageIn cv_jolt(StageIn in_2) {
    StageIn o_1 = StageIn(vec4(0.0), vec2(0.0));
    vec2 off_1 = vec2(0.0);
    float roll = 0.0;
    float hitz = 0.0;
    bool local_137 = false;
    bool local_138 = false;
    bool local_139 = false;
    bool local_140 = false;
    int i_53 = 0;
    bool local_141 = false;
    vec2 q_9 = vec2(0.0);
    vec4 _e3 = _group_0_binding_4_fs.resolution;
    vec2 res = _e3.xy;
    float asp_3 = (res.x / res.y);
    o_1 = in_2;
    float _e9 = cv_clock();
    vec3 _e10 = cv_me();
    vec3 _e11 = cv_ground();
    float dist = length((_e10 - (_e11 + vec3(0.0, 14.0, 0.0))));
    float s_22 = ((_e9 - CV_HIT) - (dist / CV_V));
    if ((s_22 > 0.0)) {
        local_137 = (s_22 < 7.0);
    } else {
        local_137 = false;
    }
    bool _e38 = local_137;
    if (_e38) {
        float _e41 = intensity_v();
        local_138 = (_e41 > 0.0);
    } else {
        local_138 = false;
    }
    bool _e45 = local_138;
    if (_e45) {
        float g_16 = clamp((1.5 / (1.0 + (dist / 350.0))), 0.2, 1.0);
        float hit_3 = (((0.034 * g_16) * exp((-(s_22) / 0.22))) * smoothstep(0.0, 0.015, s_22));
        vec2 ring_2 = vec2(((0.65 * sin(((s_22 * 53.0) + 0.6))) + (0.35 * sin(((s_22 * 89.0) + 2.1)))), ((0.65 * cos(((s_22 * 47.0) + 1.3))) + (0.35 * sin(((s_22 * 77.0) + 0.4)))));
        float shud = (((0.005 * g_16) * exp((-(s_22) / 1.8))) * smoothstep(0.08, 0.4, s_22));
        vec2 sh_5 = vec2(((0.55 * sin(((s_22 * 17.0) + 0.3))) + (0.3 * sin(((s_22 * 29.0) + 1.9)))), ((0.55 * cos(((s_22 * 15.0) + 2.2))) + (0.3 * sin(((s_22 * 31.0) + 0.7)))));
        off_1 = ((ring_2 * hit_3) + (sh_5 * shud));
        roll = ((((0.018 * g_16) * exp((-(s_22) / 0.3))) * sin(((s_22 * 41.0) + 0.9))) + (((0.0025 * g_16) * exp((-(s_22) / 1.8))) * sin((s_22 * 11.0))));
        hitz = (hit_3 + shud);
    }
    vec3 _e168 = cv_ground();
    float dm_1 = length((_e10 - (_e168 + vec3(0.0, 130.0, 0.0))));
    float ui_1 = ((_e9 - CV_MEET) - min((dm_1 / CV_IMPACT_V), 4.0));
    if ((ui_1 > 0.0)) {
        local_139 = (ui_1 < 1.5);
    } else {
        local_139 = false;
    }
    bool _e190 = local_139;
    if (_e190) {
        float _e193 = intensity_v();
        local_140 = (_e193 > 0.0);
    } else {
        local_140 = false;
    }
    bool _e197 = local_140;
    if (_e197) {
        float g_17 = clamp((1.8 / (1.0 + (dm_1 / 300.0))), 0.2, 0.9);
        float k_46 = (((0.022 * g_17) * exp((-(ui_1) / 0.2))) * smoothstep(0.0, 0.015, ui_1));
        vec2 _e218 = off_1;
        off_1 = (_e218 + (vec2(((0.6 * sin(((ui_1 * 51.0) + 0.7))) + (0.4 * sin((ui_1 * 83.0)))), ((0.6 * cos(((ui_1 * 43.0) + 1.9))) + (0.4 * sin(((ui_1 * 71.0) + 1.1))))) * k_46));
        float _e250 = roll;
        roll = (_e250 + (((0.009 * g_17) * exp((-(ui_1) / 0.25))) * sin(((ui_1 * 37.0) + 0.4))));
        float _e265 = hitz;
        hitz = (_e265 + k_46);
    }
    bool loop_init_53 = true;
    while(true) {
        if (!loop_init_53) {
            int _e338 = i_53;
            i_53 = (_e338 + 1);
        }
        loop_init_53 = false;
        int _e269 = i_53;
        if ((_e269 < 6)) {
        } else {
            break;
        }
        {
            vec3 _e272 = cv_ground();
            int _e273 = i_53;
            float _e274 = cv_surge(_e273);
            float _e275 = cv_meet_y(_e274);
            float ds_2 = length((_e10 - (_e272 + vec3(0.0, _e275, 0.0))));
            int _e282 = i_53;
            float _e283 = cv_surge(_e282);
            float u_50 = ((_e9 - _e283) - min((ds_2 / CV_RING_V), 4.0));
            if ((u_50 > 0.0)) {
                local_141 = (u_50 < 1.2);
            } else {
                local_141 = false;
            }
            bool _e297 = local_141;
            if (_e297) {
                float g_18 = clamp((1.6 / (1.0 + (ds_2 / 250.0))), 0.15, 0.7);
                float k_47 = (((0.012 * g_18) * exp((-(u_50) / 0.18))) * smoothstep(0.0, 0.02, u_50));
                vec2 _e318 = off_1;
                int _e321 = i_53;
                int _e327 = i_53;
                off_1 = (_e318 + (vec2(sin(((u_50 * 47.0) + float(_e321))), cos(((u_50 * 41.0) + (2.0 * float(_e327))))) * k_47));
                float _e336 = hitz;
                hitz = (_e336 + k_47);
            }
        }
    }
    float _e341 = hitz;
    if ((_e341 <= 0.0)) {
        StageIn _e344 = o_1;
        return _e344;
    }
    float _e345 = hitz;
    float _e350 = roll;
    float zoom = ((1.0 + (2.2 * _e345)) + ((1.1 * abs(_e350)) * asp_3));
    vec2 _e357 = o_1.uv;
    q_9 = (((_e357 - vec2(0.5)) * vec2(asp_3, 1.0)) / vec2(zoom));
    float _e368 = q_9.x;
    float _e369 = roll;
    float _e373 = q_9.y;
    float _e374 = roll;
    float _e379 = q_9.x;
    float _e380 = roll;
    float _e384 = q_9.y;
    float _e385 = roll;
    vec2 _e390 = off_1;
    q_9 = (vec2(((_e368 * cos(_e369)) - (_e373 * sin(_e374))), ((_e379 * sin(_e380)) + (_e384 * cos(_e385)))) + _e390);
    vec2 _e393 = q_9;
    o_1.uv = clamp(((_e393 / vec2(asp_3, 1.0)) + vec2(0.5)), vec2(0.0), vec2(1.0));
    vec2 _e407 = o_1.uv;
    o_1.position = vec4((_e407 * res), in_2.position.zw);
    StageIn _e412 = o_1;
    return _e412;
}

void main() {
    StageIn in0_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    StageIn _e1 = cv_jolt(in0_);
    CvView _e3 = cv_view(_e1, 0u);
    bool _e4 = cv_idle();
    if (_e4) {
        vec4 _e9 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e1.uv), 0.0);
        _fs2p_location0 = _e9;
        return;
    }
    vec4 _e10 = cv_soft(_e3);
    vec4 _e11 = cv_finish(_e1, _e3, _e10);
    _fs2p_location0 = _e11;
    return;
}

