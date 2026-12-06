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
struct HuHit {
    float t;
    vec3 n;
    uint bk;
    uint face;
    vec2 uv;
    float shade;
    vec2 id;
    float ct;
    uint cid;
    float gt;
    uint gid;
    float lo;
};
struct HuTree {
    vec3 p;
    mat3x3 m;
    float cm;
    bool up;
};
struct HuDen {
    float d;
    float raw;
    float wall;
    float arm;
    float top;
    float clear;
    float face;
    float soft;
};
struct HuCol {
    float B;
    float T;
    float cov;
    float arm;
    float warp;
    float bands;
    float cdo;
    float cn;
    float m;
    float h;
    float n;
};
struct HuFlash {
    vec4 p[3];
    vec4 b[3];
    vec3 a;
    uvec3 n;
};
struct HuVol {
    vec4 c;
    float t;
    vec3 lc;
};
struct PlOut {
    vec4 c;
    vec4 e;
};
struct HuJoin {
    vec4 up;
    float ct;
    vec4 upn;
    float ctn;
    float ml;
    vec2 ids[4];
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
const float HU_LEN = 64.0;
const float HU_FORM = 10.0;
const float HU_EYE_T = 14.0;
const float HU_F0_ = 15.0;
const float HU_F1_ = 35.0;
const float HU_FLING = 46.0;
const float HU_CLEAR = 54.0;
const float HU_R_EYE = 26.0;
const float HU_R_IN = 32.0;
const float HU_R_W = 62.0;
const float HU_R_LIFT = 150.0;
const float HU_R_PLANTS = 175.0;
const float HU_V = 40.0;
const float HU_SPIN = -1.0;
const int HU_NR = 13;
const float HU_RING0_ = 30.0;
const float HU_RING_W = 10.0;
const float HU_CELL = 3.0;
const uint HU_PAL = 64u;
const uint HU_PN = 32u;
const uint HU_BK = 512u;
const uint HU_BKW = 12u;
const uint HU_T = 6656u;
const uint HU_TW = 28u;
const uint HU_NT = 128u;
const uint HU_G = 10240u;
const uint HU_GR = 16u;
const uint HU_GA = 64u;
const float HU_G_STEP = 11.0;
const float HU_BASE = 78.0;
const float HU_TOP = 445.0;
const float HU_CDO = 720.0;
const float HU_DECK = 1750.0;
const float HU_YHI = 480.0;
const int HU_PCS = 12;
const float HU_SLOT = 0.2;
const float HU_LEAD = 0.075;
const float HU_BOLT_END = 0.42;
const float HU_BEAM_R = 2.6;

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


layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint orb_f2h(float f) {
    uint m = 0u;
    uint x_8 = floatBitsToUint(f);
    uint sgn = ((x_8 >> 16u) & 32768u);
    int e_1 = (int(((x_8 >> 23u) & 255u)) - 112);
    m = (x_8 & 8388607u);
    if ((e_1 <= 0)) {
        if ((e_1 < -10)) {
            return sgn;
        }
        uint _e20 = m;
        m = ((_e20 | 8388608u) >> uint((1 - e_1)));
        uint _e27 = m;
        return (sgn | ((_e27 + 4096u) >> 13u));
    }
    if ((e_1 >= 31)) {
        return (sgn | 31744u);
    }
    uint _e41 = m;
    uint h_6 = ((sgn | (uint(e_1) << 10u)) | (_e41 >> 13u));
    uint _e45 = m;
    return (h_6 + ((_e45 >> 12u) & 1u));
}

float orb_h2f(uint h) {
    uint sgn_1 = ((h & 32768u) << 16u);
    uint e_2 = ((h >> 10u) & 31u);
    uint m_6 = (h & 1023u);
    if ((e_2 == 0u)) {
        float v_9 = (float(m_6) * 5.9604645e-8);
        return ((sgn_1 != 0u) ? -(v_9) : v_9);
    }
    if ((e_2 == 31u)) {
        return uintBitsToFloat(((sgn_1 | 2139095040u) | (m_6 << 13u)));
    }
    return uintBitsToFloat(((sgn_1 | ((e_2 + 112u) << 23u)) | (m_6 << 13u)));
}

uint orb_pack_h(vec2 v_1) {
    uint _e2 = orb_f2h(v_1.x);
    uint _e4 = orb_f2h(v_1.y);
    return (_e2 | (_e4 << 16u));
}

vec2 orb_unpack_h(uint u) {
    float _e3 = orb_h2f((u & 65535u));
    float _e6 = orb_h2f((u >> 16u));
    return vec2(_e3, _e6);
}

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_17 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_17.x | (c_17.y << 8u)) | (c_17.z << 16u)) | (c_17.w << 24u));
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
    float n_10 = _group_0_binding_4_fs.view_params.x;
    float f_3 = _group_0_binding_4_fs.view_params.y;
    return ((n_10 * f_3) / ((depth_1 * (f_3 - n_10)) + n_10));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_21 = (_e16 * ndc);
    return (p_21.xyz / vec3(p_21.w));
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
    mat3x3 m_1 = mat3x3(vec3(0.25, 0.25, 0.25), vec3(0.62, 0.65, 0.68), vec3(0.1, 0.1, 0.1));
    float _e5 = _group_0_binding_4_fs.mod_params[3].w;
    int i_23 = int((_e5 + 0.5));
    if ((i_23 <= 0)) {
        return c_3;
    }
    switch(i_23) {
        case 1: {
            m_1 = mat3x3(vec3(0.2, 0.35, 0.0), vec3(1.0, 0.1, 0.03), vec3(0.0, 0.0, 0.2));
            break;
        }
        case 2: {
            m_1 = mat3x3(vec3(0.2, 0.3, 0.0), vec3(1.0, 0.55, 0.05), vec3(0.0, 0.0, 0.15));
            break;
        }
        case 3: {
            m_1 = mat3x3(vec3(0.1, 0.1, 0.2), vec3(0.12, 0.45, 1.0), vec3(0.0, 0.1, 0.3));
            break;
        }
        case 4: {
            m_1 = mat3x3(vec3(0.2, 0.2, 0.1), vec3(0.7, 0.12, 1.0), vec3(0.0, 0.0, 0.3));
            break;
        }
        default: {
            break;
        }
    }
    mat3x3 _e77 = m_1;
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
    vec2 f_4 = fract(p_2);
    vec2 u_9 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = hash21_(i_24);
    float _e15 = hash21_((i_24 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_24 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_24 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e20, _e25, u_9.x), u_9.y);
}

float fbm(vec2 p_3) {
    vec2 o_5 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_5);
    vec2 q2_ = ((q1_ * 2.03) + o_5);
    vec2 q3_ = ((q2_ * 2.03) + o_5);
    vec2 q4_ = ((q3_ * 2.03) + o_5);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_25 = floor(p_4);
    vec3 f_5 = fract(p_4);
    vec3 u_10 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = hash31_(i_25);
    float _e16 = hash31_((i_25 + vec3(1.0, 0.0, 0.0)));
    float a_17 = mix(_e10, _e16, u_10.x);
    float _e24 = hash31_((i_25 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_25 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_10.x);
    float _e38 = hash31_((i_25 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_25 + vec3(1.0, 0.0, 1.0)));
    float c_18 = mix(_e38, _e44, u_10.x);
    float _e52 = hash31_((i_25 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_25 + vec3(1.0, 1.0, 1.0)));
    float d_6 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_17, b_7, u_10.y), mix(c_18, d_6, u_10.y), u_10.z);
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
    uint s_8 = ((x * 747796405u) + 2891336453u);
    uint w_4 = (((s_8 >> ((s_8 >> 28u) + 4u)) ^ s_8) * 277803737u);
    return ((w_4 >> 22u) ^ w_4);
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
    vec2 i_26 = floor(p_8);
    vec2 f_6 = fract(p_8);
    vec2 u_11 = ((f_6 * f_6) * (vec2(3.0) - (2.0 * f_6)));
    float _e10 = fh21_(i_26);
    float _e15 = fh21_((i_26 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_26 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_26 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_11.x), mix(_e22, _e27, u_11.x), u_11.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_27 = floor(p_10);
    vec3 f_7 = fract(p_10);
    vec3 u_12 = ((f_7 * f_7) * (vec3(3.0) - (2.0 * f_7)));
    float _e10 = fh31_(i_27);
    float _e16 = fh31_((i_27 + vec3(1.0, 0.0, 0.0)));
    float a_18 = mix(_e10, _e16, u_12.x);
    float _e24 = fh31_((i_27 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_27 + vec3(1.0, 1.0, 0.0)));
    float b_8 = mix(_e24, _e30, u_12.x);
    float _e38 = fh31_((i_27 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_27 + vec3(1.0, 0.0, 1.0)));
    float c_19 = mix(_e38, _e44, u_12.x);
    float _e52 = fh31_((i_27 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_27 + vec3(1.0, 1.0, 1.0)));
    float d_7 = mix(_e52, _e58, u_12.x);
    return mix(mix(a_18, b_8, u_12.y), mix(c_19, d_7, u_12.y), u_12.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_7 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_7));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_7));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_7));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_7));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_8 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_8));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_8));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_8));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_9 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_9));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_9));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_9));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_9));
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
    vec3 v_2 = vec3(0.0);
    float _e4 = target_x();
    v_2.x = _e4;
    float _e6 = target_y();
    v_2.y = _e6;
    float _e8 = target_z();
    v_2.z = _e8;
    vec3 _e9 = v_2;
    return _e9;
}

vec2 anchor_xz() {
    vec2 v_3 = vec2(0.0);
    float _e4 = anchor_x();
    v_3.x = _e4;
    float _e6 = anchor_z();
    v_3.y = _e6;
    vec2 _e7 = v_3;
    return _e7;
}

vec4 wing_dirs() {
    float _e0 = wing_a();
    float c_20 = cos(_e0);
    float s_9 = sin(_e0);
    return vec4(c_20, s_9, -(s_9), c_20);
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

float bolt_disp(float len, float u_1, float seed, float tq) {
    float amp = (len * 0.2);
    float _e10 = vnoise(vec2(((u_1 * 4.0) + seed), tq));
    float n1_ = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u_1 * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_ = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u_1 * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp) + ((n2_ * amp) * 0.38)) + ((n3_ * amp) * 0.12)) * smoothstep(0.0, 0.1, u_1));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_2 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_2));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_13 = clamp((dot(ap, dir_1) / len_2), 0.0, 1.0);
    float _e23 = bolt_disp(len_2, u_13, seed_1, tq_1);
    float off = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_13 * len_2));
    float d_8 = length(vec2(off, along));
    float w_5 = (wid * (1.0 - (0.75 * u_13)));
    float core_1 = exp(-(pow((d_8 / w_5), 2.0)));
    float g_2 = (1.0 / (1.0 + pow((d_8 / (w_5 * 3.0)), 2.0)));
    return vec3(core_1, (g_2 * g_2), u_13);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_14 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_9 = length((p_14 - (a_2 + (ab_1 * u_14))));
    float ww = (w * (1.0 - (0.65 * u_14)));
    return vec2(exp(-(pow((d_9 / ww), 2.0))), (1.0 / (1.0 + pow((d_9 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_19 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_10 = ((r * cos(a_19)) - (R * 0.5));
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
    vec3 q_13 = (d_2 * 140.0);
    vec3 f_8 = (fract(q_13) - vec3(0.5));
    float _e11 = fh31_((floor(q_13) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_8, f_8)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_10 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_10));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_10));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_10));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_10));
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

vec3 rot_axis(vec3 v_4, vec3 a_3, float ang_1) {
    float c_22 = cos(ang_1);
    float s_10 = sin(ang_1);
    return (((v_4 * c_22) + (cross(a_3, v_4) * s_10)) + ((a_3 * dot(a_3, v_4)) * (1.0 - c_22)));
}

float bh_fall(float r0_, float u_2) {
    return (r0_ * pow(max((1.0 - (u_2 * u_2)), 0.0), 0.6667));
}

float bh_tide(float r0_1, float l0_, float r_1, float u_3, float lag) {
    float _e7 = bh_fall((r0_1 + l0_), (u_3 / lag));
    return clamp(((_e7 - r_1) / l0_), 1.0, 6.0);
}

float bh_tide_max(float r0_2, float l0_1, float r_2, float u_4, float lag_1) {
    float rt = ((((r0_2 + l0_1) / r0_2) * r_2) * (1.0 + ((((1.3333 * u_4) * u_4) * (1.0 - (1.0 / lag_1))) / max((1.0 - (u_4 * u_4)), 0.0001))));
    return ((u_4 > 0.97) ? 6.0 : clamp(((rt - r_2) / l0_1), 1.0, 6.0));
}

vec3 bh_redshift(float r_3, float rs) {
    float z = sqrt(clamp((1.0 - (rs / max(r_3, 0.001))), 0.0, 1.0));
    return vec3(pow(z, 0.7), pow(z, 1.6), pow(z, 2.6));
}

vec4 bh_chunk(vec3 c_9, vec3 rd, vec3 u_5, float k, float hs, vec3 ax, float ang_2, vec3 H, float rs_1) {
    bool local_2 = false;
    bool local_3 = false;
    float sk = sqrt(k);
    vec3 ro = -(c_9);
    vec3 ro_s = (((ro - (u_5 * dot(u_5, ro))) * sk) + ((u_5 * dot(u_5, ro)) / vec3(k)));
    vec3 rd_s = (((rd - (u_5 * dot(u_5, rd))) * sk) + ((u_5 * dot(u_5, rd)) / vec3(k)));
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

vec3 bh_chunk_n(vec3 lp, vec3 u_6, float k_1, vec3 ax_1, float ang_3) {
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
    return normalize((((_e36 - (u_6 * dot(u_6, _e36))) * sqrt(k_1)) + ((u_6 * dot(u_6, _e36)) / vec3(k_1))));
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
    float s_11 = (min(ft, BH_END) - _e24);
    if ((s_11 <= 0.0)) {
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
    float ub = (s_11 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_15 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_15);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_15) * u_15));
    float lift = smoothstep(0.0, 0.45, u_15);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground_1 = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground_1, ground_r, smoothstep(0.0, 0.15, u_15));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_11);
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
    vec3 v_5 = vec3(0.0);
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
    float t0_2 = max((tc - infl), 0.0);
    if ((b_9 < infl)) {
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
        v_5 = rd_1;
        travel = t0_2;
        vec3 _e69 = pp;
        vec3 _e70 = v_5;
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
                    vec3 _e101 = v_5;
                    local_11 = (dot(_e100, _e101) > 0.0);
                } else {
                    local_11 = false;
                }
                bool _e106 = local_11;
                if (_e106) {
                    break;
                }
                float dt_2 = clamp(((r_19 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_19 * r_19);
                vec3 _e116 = v_5;
                vec3 _e119 = pp;
                v_5 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_19))) * dt_2)));
                vec3 _e128 = pp;
                vec3 _e129 = v_5;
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
                    vec3 x_9 = mix(prev, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_9);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_9, e1_), dot(x_9, e2_));
                        float rot_1 = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_14 = vec2(((dx.x * cos(rot_1)) - (dx.y * sin(rot_1))), ((dx.x * sin(rot_1)) + (dx.y * cos(rot_1))));
                        float _e197 = fbm(((q_14 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_9));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_5;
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
            vec3 _e295 = v_5;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_6));
            vec3 _e298 = pp;
            vec3 _e301 = v_5;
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
        vec3 _e381 = v_5;
        L.v = _e381;
        L.w = w_6;
    }
    BhLens _e383 = L;
    return _e383;
}

uvec3 pcg3d(uvec3 v0_) {
    uvec3 v_6 = uvec3(0u);
    v_6 = ((v0_ * 1664525u) + uvec3(1013904223u));
    uint _e9 = v_6.x;
    uint _e11 = v_6.y;
    uint _e13 = v_6.z;
    v_6.x = (_e9 + (_e11 * _e13));
    uint _e18 = v_6.y;
    uint _e20 = v_6.z;
    uint _e22 = v_6.x;
    v_6.y = (_e18 + (_e20 * _e22));
    uint _e27 = v_6.z;
    uint _e29 = v_6.x;
    uint _e31 = v_6.y;
    v_6.z = (_e27 + (_e29 * _e31));
    uvec3 _e34 = v_6;
    uvec3 _e35 = v_6;
    v_6 = (_e34 ^ (_e35 >> uvec3(16u)));
    uint _e42 = v_6.x;
    uint _e44 = v_6.y;
    uint _e46 = v_6.z;
    v_6.x = (_e42 + (_e44 * _e46));
    uint _e51 = v_6.y;
    uint _e53 = v_6.z;
    uint _e55 = v_6.x;
    v_6.y = (_e51 + (_e53 * _e55));
    uint _e60 = v_6.z;
    uint _e62 = v_6.x;
    uint _e64 = v_6.y;
    v_6.z = (_e60 + (_e62 * _e64));
    uvec3 _e67 = v_6;
    return _e67;
}

vec3 grad3_(vec3 i_5) {
    uvec3 _e3 = pcg3d(uvec3(ivec3(i_5)));
    return ((vec3(_e3) * 4.656613e-10) - vec3(1.0));
}

float gnoise3_(vec3 p_15) {
    vec3 i_28 = floor(p_15);
    vec3 f_9 = (p_15 - i_28);
    vec3 u_16 = (((f_9 * f_9) * f_9) * ((f_9 * ((f_9 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_28);
    float n000_ = dot(_e15, f_9);
    vec3 _e22 = grad3_((i_28 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_9 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_28 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_9 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_28 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_9 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_28 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_9 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_28 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_9 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_28 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_9 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_28 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_9 - vec3(1.0, 1.0, 1.0)));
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
    vec2 i_29 = floor(p_17);
    vec2 f_10 = (p_17 - i_29);
    vec2 u_17 = (((f_10 * f_10) * f_10) * ((f_10 * ((f_10 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_29);
    float a_20 = dot(_e15, f_10);
    vec2 _e21 = grad2_((i_29 + vec2(1.0, 0.0)));
    float b_10 = dot(_e21, (f_10 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_29 + vec2(0.0, 1.0)));
    float c_23 = dot(_e31, (f_10 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_29 + vec2(1.0, 1.0)));
    float d_11 = dot(_e41, (f_10 - vec2(1.0, 1.0)));
    return ((mix(mix(a_20, b_10, u_17.x), mix(c_23, d_11, u_17.x), u_17.y) * 0.9) + 0.5);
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
    uint i_30 = uint(fi_4);
    uint s_12 = uint(seed_11);
    float _e5 = mh(i_30, s_12, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_30, s_12, 6u);
        uint c_24 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_24, s_12, 1u);
        float ca_3 = (_e18 * TAU);
        float _e23 = mh(c_24, s_12, 2u);
        float cr_1 = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_30, s_12, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_30, s_12, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca_3), sin(ca_3)) * cr_1) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_24, s_12, 3u);
        float _e54 = mh(i_30, s_12, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_30, s_12, 1u);
    float a_21 = (_e60 * TAU);
    float _e65 = mh(i_30, s_12, 2u);
    float r_20 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_30, s_12, 3u);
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
    float e_3 = (elev + (((_e20 - 0.5) * 0.3) * spread));
    return vec3((cos(e_3) * cos(phi)), sin(e_3), (cos(e_3) * sin(phi)));
}

vec3 ray_seg(vec3 rd_2, vec3 a_5, vec3 b_3) {
    float s_1 = 0.0;
    vec3 ab_2 = (b_3 - a_5);
    float l2_1 = max(dot(ab_2, ab_2), 1e-6);
    float rab = dot(rd_2, ab_2);
    float den_1 = (l2_1 - (rab * rab));
    s_1 = clamp(((den_1 > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den_1) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_42 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_42) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_42) - (a_5 + (ab_2 * _e37)))), t_42, _e42);
}

uint hu_u(uint i_8) {
    uint _e1 = md_len();
    uint _e6 = md_at(min(i_8, (_e1 - 1u)));
    return ((i_8 < _e1) ? _e6 : 0u);
}

float hu_w(uint i_9) {
    uint _e1 = hu_u(i_9);
    return uintBitsToFloat(_e1);
}

bool hu_have() {
    uint _e0 = md_len();
    return (_e0 > HU_G);
}

vec2 rot2_(vec2 v_7, float a_6) {
    float c_25 = cos(a_6);
    float s_13 = sin(a_6);
    return vec2(((c_25 * v_7.x) - (s_13 * v_7.y)), ((s_13 * v_7.x) + (c_25 * v_7.y)));
}

float hu_gn2_(vec2 p_19) {
    vec2 i_31 = floor(p_19);
    vec2 f_11 = (p_19 - i_31);
    vec2 u_18 = (((f_11 * f_11) * f_11) * ((f_11 * ((f_11 * 6.0) - vec2(15.0))) + vec2(10.0)));
    float _e15 = hash21_(i_31);
    float _e20 = hash21_((i_31 + vec2(1.0, 0.0)));
    float _e25 = hash21_((i_31 + vec2(0.0, 1.0)));
    float _e30 = hash21_((i_31 + vec2(1.0, 1.0)));
    vec4 h_11 = vec4(_e15, _e20, _e25, _e30);
    vec4 gx = ((h_11 * 2.0) - vec4(1.0));
    vec4 gy_1 = ((fract((h_11 * 37.13)) * 2.0) - vec4(1.0));
    float a_22 = ((gx.x * f_11.x) + (gy_1.x * f_11.y));
    float b_11 = ((gx.y * (f_11.x - 1.0)) + (gy_1.y * f_11.y));
    float c_26 = ((gx.z * f_11.x) + (gy_1.z * (f_11.y - 1.0)));
    float d_12 = ((gx.w * (f_11.x - 1.0)) + (gy_1.w * (f_11.y - 1.0)));
    return ((mix(mix(a_22, b_11, u_18.x), mix(c_26, d_12, u_18.x), u_18.y) * 0.8) + 0.5);
}

vec3 hu_565_(uint c_11) {
    vec3 _e21 = srgb_to_linear(vec3((float(((c_11 >> 11u) & 31u)) / 31.0), (float(((c_11 >> 5u) & 63u)) / 63.0), (float((c_11 & 31u)) / 31.0)));
    return _e21;
}

float hu_spin(float t_1) {
    vec2 k_3[7] = vec2[7](vec2(0.0, 0.04), vec2(8.0, 0.15), vec2(26.0, 1.0), vec2(44.0, 1.0), vec2(50.0, 0.35), vec2(58.0, 0.08), vec2(64.0, 0.0));
    int i_10 = 0;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e51 = i_10;
            i_10 = (_e51 + 1);
        }
        loop_init_2 = false;
        int _e26 = i_10;
        if ((_e26 < 6)) {
        } else {
            break;
        }
        {
            int _e29 = i_10;
            vec2 a_23 = k_3[_e29];
            int _e32 = i_10;
            vec2 b_12 = k_3[(_e32 + 1)];
            if ((t_1 <= b_12.x)) {
                return mix(a_23.y, b_12.y, clamp(((t_1 - a_23.x) / (b_12.x - a_23.x)), 0.0, 1.0));
            }
        }
    }
    return 0.0;
}

float hu_spin_int(float t_2) {
    vec2 k_4[7] = vec2[7](vec2(0.0, 0.04), vec2(8.0, 0.15), vec2(26.0, 1.0), vec2(44.0, 1.0), vec2(50.0, 0.35), vec2(58.0, 0.08), vec2(64.0, 0.0));
    float s_2 = 0.0;
    int i_11 = 0;
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e64 = i_11;
            i_11 = (_e64 + 1);
        }
        loop_init_3 = false;
        int _e28 = i_11;
        if ((_e28 < 6)) {
        } else {
            break;
        }
        {
            int _e31 = i_11;
            vec2 a_24 = k_4[_e31];
            int _e34 = i_11;
            vec2 b_13 = k_4[(_e34 + 1)];
            if ((t_2 <= a_24.x)) {
                break;
            }
            float e_4 = min(t_2, b_13.x);
            float se = (a_24.y + (((b_13.y - a_24.y) * (e_4 - a_24.x)) / (b_13.x - a_24.x)));
            float _e55 = s_2;
            s_2 = (_e55 + ((0.5 * (a_24.y + se)) * (e_4 - a_24.x)));
        }
    }
    float _e67 = s_2;
    return _e67;
}

float hu_shape(float r_4) {
    return ((r_4 < HU_R_W) ? (r_4 / HU_R_W) : pow((HU_R_W / max(r_4, 1.0)), 0.55));
}

float hu_omega(float r_5) {
    float _e2 = hu_shape(r_5);
    return ((HU_V * _e2) / max(r_5, 1.0));
}

float hu_front(float r_6) {
    bool local_18 = false;
    if (!((r_6 < HU_R_IN))) {
        local_18 = (r_6 > HU_R_PLANTS);
    } else {
        local_18 = true;
    }
    bool _e9 = local_18;
    if (_e9) {
        return 1000000000.0;
    }
    if ((r_6 < HU_R_W)) {
        return (HU_F0_ + ((3.0 * (HU_R_W - r_6)) / 30.0));
    }
    return (HU_F0_ + (20.0 * pow(((r_6 - HU_R_W) / 88.0), 1.25)));
}

float hu_form(float t_3) {
    return smoothstep(0.0, 6.0, t_3);
}

float hu_org(float t_4) {
    return smoothstep(2.0, 16.0, t_4);
}

float hu_fade(float t_5) {
    return (1.0 - smoothstep(HU_CLEAR, 63.0, t_5));
}

float hu_mature(vec2 pp_1, float r_7, float t_6) {
    if ((t_6 > 21.0)) {
        return 1.0;
    }
    float _e12 = hu_gn2_(((pp_1 * 0.0023255814) + vec2(41.0, 13.0)));
    float t0_3 = max(((1.2 + (5.0 * smoothstep(0.0, 1500.0, r_7))) + (8.0 * (_e12 - 0.5))), 0.6);
    float x_10 = clamp(((t_6 - t0_3) / 9.5), 0.0, 1.0);
    return ((x_10 * x_10) * (3.0 - (2.0 * x_10)));
}

float hu_gone(float n_2, float cov, float t_7) {
    if ((t_7 < 53.0)) {
        return 1.0;
    }
    float te = ((58.6 + (5.0 * n_2)) - (1.6 * (1.0 - cov)));
    float x_11 = clamp((((te + 2.2) - t_7) / 4.4), 0.0, 1.0);
    return (((x_11 * x_11) * (3.0 - (2.0 * x_11))) * (1.0 - smoothstep(60.4, 63.4, t_7)));
}

float hu_eye(float t_8) {
    return (smoothstep(10.0, 17.0, t_8) * (1.0 - (0.9 * smoothstep(47.0, 57.0, t_8))));
}

float hu_soft(float t_9, float m_2) {
    return max((1.0 - smoothstep(0.45, 1.0, m_2)), smoothstep(HU_FLING, 53.0, t_9));
}

float hu_inten(float t_10) {
    return (smoothstep(9.0, 30.0, t_10) * (1.0 - (0.45 * smoothstep(HU_FLING, 58.0, t_10))));
}

float hu_rain(float t_11) {
    return (smoothstep(4.0, 12.0, t_11) * (1.0 - smoothstep(51.0, 58.0, t_11)));
}

float hu_deck_r(float t_12) {
    return (700.0 + (1050.0 * smoothstep(0.0, 16.0, t_12)));
}

float hu_widen(float t_13) {
    float _e1 = hu_inten(t_13);
    return (mix(0.55, 1.0, _e1) * (1.0 + ((0.2 * smoothstep(36.0, 43.0, t_13)) * (1.0 - smoothstep(HU_FLING, 52.0, t_13)))));
}

float hu_flare(float y, float t_14) {
    float yy = max(y, 0.0);
    float _e10 = hu_widen(t_14);
    return (((0.08 * yy) + ((0.00045 * yy) * yy)) * _e10);
}

float hu_wall_in(float y_1, float t_15) {
    float _e3 = hu_flare(y_1, t_15);
    return (29.0 + _e3);
}

float hu_wall_out(float y_2, float t_16) {
    float _e2 = hu_wall_in(y_2, t_16);
    return ((_e2 + 46.0) + (0.1 * max(y_2, 0.0)));
}

float hu_wall_top(float t_17) {
    float _e2 = hu_inten(t_17);
    return mix(260.0, HU_TOP, _e2);
}

float hu_g_at(uint i_12, uint a_7) {
    float _e11 = hu_w(((HU_G + (min(i_12, 15u) * HU_GA)) + (a_7 % HU_GA)));
    return ((_e11 == _e11) ? _e11 : 0.0);
}

float hu_ground(vec2 q_3) {
    bool _e1 = hu_have();
    if (!(_e1)) {
        return 0.0;
    }
    float r_21 = ((length(q_3) / HU_G_STEP) - 0.5);
    float a_25 = ((fract((atan(q_3.y, q_3.x) / TAU)) * 64.0) - 0.5);
    float ri = clamp(floor(r_21), 0.0, 15.0);
    float fr = clamp((r_21 - ri), 0.0, 1.0);
    float ai = floor(a_25);
    float fa = (a_25 - ai);
    uint i0_1 = uint(ri);
    uint i1_1 = min((i0_1 + 1u), 15u);
    uint a0_ = (uint((ai + 64.0)) % HU_GA);
    uint a1_ = ((a0_ + 1u) % HU_GA);
    float _e43 = hu_g_at(i0_1, a0_);
    float _e44 = hu_g_at(i0_1, a1_);
    float _e46 = hu_g_at(i1_1, a0_);
    float _e47 = hu_g_at(i1_1, a1_);
    float _e51 = hu_w(1u);
    return (mix(mix(_e43, _e44, fa), mix(_e46, _e47, fa), fr) - _e51);
}

float hu_ring_r(int k_5) {
    return (HU_RING0_ + (HU_RING_W * (float(k_5) + 0.5)));
}

float hu_ring_h(float r_8) {
    return (30.0 + (218.0 * (1.0 - smoothstep(70.0, 150.0, r_8))));
}

float hu_ring_rise(float r_9) {
    return (2.0 + (13.0 * (1.0 - smoothstep(60.0, 140.0, r_9))));
}

float hu_ring_dens(float r_10) {
    return (0.045 + (0.115 * (1.0 - smoothstep(105.0, 160.0, r_10))));
}

float hu_ring_on(float r_11, float t_18) {
    float _e2 = hu_front(r_11);
    return (smoothstep(_e2, (_e2 + 1.0), t_18) * (1.0 - smoothstep(53.0, 54.0, t_18)));
}

vec2 hu_flung(float t_19) {
    float s_14 = max((t_19 - HU_FLING), 0.0);
    return vec2((9.0 * s_14), ((4.0 * s_14) - ((7.0 * s_14) * s_14)));
}

mat3x3 hu_rot(vec3 ax_2, float a_8) {
    float c_27 = cos(a_8);
    float s_15 = sin(a_8);
    float k_15 = (1.0 - c_27);
    float x_12 = ax_2.x;
    float y_4 = ax_2.y;
    float z_1 = ax_2.z;
    return mat3x3(vec3((((k_15 * x_12) * x_12) + c_27), (((k_15 * x_12) * y_4) + (s_15 * z_1)), (((k_15 * x_12) * z_1) - (s_15 * y_4))), vec3((((k_15 * x_12) * y_4) - (s_15 * z_1)), (((k_15 * y_4) * y_4) + c_27), (((k_15 * y_4) * z_1) + (s_15 * x_12))), vec3((((k_15 * x_12) * z_1) + (s_15 * y_4)), (((k_15 * y_4) * z_1) - (s_15 * x_12)), (((k_15 * z_1) * z_1) + c_27)));
}

vec3 hu_unit(uint h_1) {
    vec3 v_10 = ((vec3(float((h_1 & 1023u)), float(((h_1 >> 10u) & 1023u)), float(((h_1 >> 20u) & 1023u))) / vec3(511.5)) - vec3(1.0));
    return normalize((v_10 + vec3(0.001, 0.002, 0.0)));
}

HuHit hu_none() {
    HuHit h_2 = HuHit(0.0, vec3(0.0), 0u, 0u, vec2(0.0), 0.0, vec2(0.0), 0.0, 0u, 0.0, 0u, 0.0);
    h_2.t = 1000000000.0;
    h_2.n = vec3(0.0, 1.0, 0.0);
    h_2.bk = 0u;
    h_2.face = 2u;
    h_2.uv = vec2(0.5);
    h_2.shade = 1.0;
    h_2.id = vec2(-2048.0, 0.0);
    h_2.ct = 1000000000.0;
    uint _e27 = orb_pack_h(vec2(-2048.0, 0.0));
    h_2.cid = _e27;
    h_2.gt = 1000000000.0;
    h_2.gid = 0u;
    h_2.lo = 0.0;
    HuHit _e34 = h_2;
    return _e34;
}

float hu_lod(float t_20) {
    float _e4 = _group_0_binding_4_fs.view_params.w;
    float _e13 = _group_0_binding_4_fs.resolution.w;
    float px_6 = ((2.0 * tan((0.5 * _e4))) * _e13);
    return log2(max(((t_20 * px_6) * 16.0), 0.0001));
}

vec2 hu_face_st(uint m_3, vec2 uv_3) {
    vec3 q_15 = (vec3((uvec3(m_3, (m_3 >> 2u), (m_3 >> 4u)) & uvec3(3u))) - vec3(1.0));
    vec3 r_22 = (vec3((uvec3((m_3 >> 6u), (m_3 >> 8u), (m_3 >> 10u)) & uvec3(3u))) - vec3(1.0));
    return fract(((vec2(((q_15.x + (uv_3.x * q_15.z)) + (uv_3.y * r_22.y)), ((q_15.y + (uv_3.x * r_22.x)) + (uv_3.y * r_22.z))) * 0.99999) + vec2(5e-6)));
}

vec2 hu_see(uint bk, uint face, vec2 uv_4, float t_21) {
    bool local_19 = false;
    uint o_6 = ((HU_BK + (bk * HU_BKW)) + (3u * face));
    uint _e13 = hu_u((o_6 + 2u));
    float kind_1 = (((_e13 & 32768u) != 0u) ? 2.0 : (((_e13 & 2u) != 0u) ? 1.0 : 0.0));
    if (!(((_e13 & 1u) == 0u))) {
        local_19 = (kind_1 < 0.5);
    } else {
        local_19 = true;
    }
    bool _e37 = local_19;
    if (_e37) {
        return vec2(1.0, 0.0);
    }
    float _e41 = hu_lod(t_21);
    if ((_e41 > 3.5)) {
        return vec2(1.0, kind_1);
    }
    float lv = clamp(_e41, 0.0, float((uint(1) - 1u)));
    uint _e57 = hu_u((o_6 + 4u));
    vec2 _e58 = hu_face_st(_e57, uv_4);
    vec4 _e64 = orbBlockLod(vec3(_e58, int(((_e13 >> 2u) & 8191u))), lv);
    float a_26 = _e64.w;
    return vec2(((kind_1 < 1.5) ? step(0.5, a_26) : a_26), kind_1);
}

void hu_touch(inout HuHit best, float t_22, vec2 id) {
    float _e4 = best.ct;
    if ((t_22 < _e4)) {
        best.ct = t_22;
        uint _e8 = orb_pack_h(id);
        best.cid = _e8;
        return;
    } else {
        return;
    }
}

void hu_glass(inout HuHit best_1, float t_23, vec2 id_1) {
    bool local_20 = false;
    float _e4 = best_1.gt;
    if ((t_23 < _e4)) {
        float _e9 = best_1.t;
        local_20 = (t_23 < _e9);
    } else {
        local_20 = false;
    }
    bool _e12 = local_20;
    if (_e12) {
        best_1.gt = t_23;
        uint _e15 = orb_pack_h(id_1);
        best_1.gid = _e15;
    }
    hu_touch(best_1, t_23, id_1);
    return;
}

vec3 hu_tint(uint c_12) {
    if ((c_12 == 65535u)) {
        return vec3(1.0);
    }
    return vec3((float(((c_12 >> 11u) & 31u)) / 31.0), (float(((c_12 >> 5u) & 63u)) / 63.0), (float((c_12 & 31u)) / 31.0));
}

vec3 hu_face(uint bk_1, uint face_1, vec2 uv_5, float lod) {
    bool local_21 = false;
    vec3 rgb = vec3(0.0);
    bool local_22 = false;
    uint o_7 = (HU_BK + (bk_1 * HU_BKW));
    uint _e8 = hu_u(o_7);
    uint _e11 = hu_u((o_7 + 1u));
    vec3 _e24 = hu_565_(((face_1 == 0u) ? (_e8 & 65535u) : ((face_1 == 1u) ? (_e11 & 65535u) : (_e8 >> 16u))));
    uint _e30 = hu_u(((o_7 + 2u) + (3u * face_1)));
    if (!(((_e30 & 1u) == 0u))) {
        local_21 = (lod > 3.5);
    } else {
        local_21 = true;
    }
    bool _e41 = local_21;
    if (_e41) {
        return _e24;
    }
    uint _e47 = hu_u(((o_7 + 4u) + (3u * face_1)));
    vec2 _e48 = hu_face_st(_e47, uv_5);
    float lv_1 = clamp(lod, 0.0, float((uint(1) - 1u)));
    vec4 c0_ = orbBlockLod(vec3(_e48, int(((_e30 >> 2u) & 8191u))), lv_1);
    vec3 _e67 = hu_tint((_e30 >> 16u));
    vec3 _e69 = srgb_to_linear((c0_.xyz * _e67));
    rgb = _e69;
    if (((_e30 & 2u) != 0u)) {
        local_22 = (c0_.w < 0.5);
    } else {
        local_22 = false;
    }
    bool _e81 = local_22;
    if (_e81) {
        rgb = (_e24 * 0.3);
    }
    uint _e89 = hu_u(((o_7 + 3u) + (3u * face_1)));
    if (((_e89 & 1u) != 0u)) {
        vec4 c1_ = orbBlockLod(vec3(_e48, int(((_e89 >> 2u) & 8191u))), lv_1);
        vec3 _e102 = rgb;
        vec3 _e106 = hu_tint((_e89 >> 16u));
        vec3 _e108 = srgb_to_linear((c1_.xyz * _e106));
        rgb = mix(_e102, _e108, c1_.w);
    }
    vec3 _e111 = rgb;
    return _e111;
}

uint hu_face_of(vec3 nl_1) {
    return ((abs(nl_1.y) > 0.5) ? ((nl_1.y > 0.0) ? 0u : 1u) : 2u);
}

vec2 hu_pack(int k_6, int iu, int iv) {
    float m_9 = float(((min(max((iv + 512), 0), 1023) + 1) + (1024 * ((k_6 >> 2u) & 1))));
    return vec2(float((iu + (512 * (k_6 & 3)))), ((((k_6 >> 3u) & 1) == 1) ? -(m_9) : m_9));
}

ivec3 hu_unpack(vec2 id_2) {
    int a_27 = int((id_2.x + 0.5));
    int b_14 = (int((abs(id_2.y) + 0.5)) - 1);
    int k_16 = (((a_27 >> 9u) | ((b_14 >> 10u) << 2u)) | (((id_2.y < 0.0) ? 1 : 0) << 3u));
    return ivec3(k_16, (a_27 & 511), ((b_14 & 1023) - 512));
}

vec2 hu_column(int k_7, int iu_1, uint seed_16) {
    uint _e11 = pcg((((uint(k_7) * 668265263u) ^ (uint(iu_1) * 374761393u)) ^ seed_16));
    return vec2((0.65 + ((0.7 * float((_e11 & 65535u))) / 65535.0)), (float((_e11 >> 16u)) / 65535.0));
}

void hu_block_one(vec3 rd_3, vec3 C, int k_8, int iu_2, int iv_1, float t_24, float St, float Sf, uint seed_17, uint h_3, inout HuHit best_2) {
    float size = 0.0;
    bool local_23 = false;
    bool local_24 = false;
    bool local_25 = false;
    bool local_26 = false;
    vec3 nl_2 = vec3(0.0);
    bool local_27 = false;
    bool local_28 = false;
    bool local_29 = false;
    float _e11 = hu_ring_r(k_8);
    float _e12 = hu_front(_e11);
    uint _e13 = pcg(h_3);
    uint _e16 = pcg((_e13 ^ 81u));
    uint _e19 = pcg((_e16 ^ 119u));
    float nu = floor(((TAU * _e11) / HU_CELL));
    float wf = (1.0 + ((1.5 * float((_e19 & 255u))) / 255.0));
    float wp = (float(((_e19 >> 8u) & 255u)) * 0.0246);
    float ju = ((((float((_e13 & 255u)) / 255.0) - 0.5) * 0.56) + (0.12 * sin(((wf * t_24) + wp))));
    float jv = ((((float(((_e13 >> 8u) & 255u)) / 255.0) - 0.5) * 0.56) + (0.12 * sin((((1.3 * wf) * t_24) + (2.0 * wp)))));
    float jr = ((((float(((_e13 >> 16u) & 255u)) / 255.0) - 0.5) * 8.0) + (0.8 * sin((((0.7 * wf) * t_24) + (3.0 * wp)))));
    uint pick = (_e13 >> 24u);
    size = (((pick < 166u) ? 1.0 : ((pick < 230u) ? 0.55 : 1.5)) * (0.8 + ((0.4 * float(((_e19 >> 16u) & 255u))) / 255.0)));
    vec2 _e122 = hu_flung(t_24);
    vec2 _e123 = hu_column(k_8, iu_2, seed_17);
    float _e125 = hu_omega(_e11);
    float a_28 = (((HU_SPIN * _e125) * St) + ((((float(iu_2) + 0.5) + ju) * TAU) / nu));
    float y0_ = ((((float(iv_1) + 0.5) + jv) + _e123.y) * HU_CELL);
    float _e145 = hu_ring_rise(_e11);
    float y_5 = ((((_e123.x * _e145) * Sf) + y0_) + _e122.y);
    float _e156 = hu_flare((y_5 - _e122.y), t_24);
    float r_23 = (((_e11 + jr) + _e122.x) + _e156);
    vec2 pc_2 = (vec2(cos(a_28), sin(a_28)) * r_23);
    float _e162 = hu_ground(pc_2);
    float _e164 = hu_ring_rise(_e11);
    float _e166 = hu_spin_int(_e12);
    if (((((_e123.x * _e164) * _e166) + y0_) > (_e162 - 0.5))) {
        return;
    }
    float yr = (y_5 - _e162);
    float _e173 = hu_ring_h(_e11);
    float _e174 = size;
    size = ((_e174 * smoothstep(-1.0, 2.0, yr)) * (1.0 - smoothstep((0.72 * _e173), _e173, (yr - _e122.y))));
    float _e187 = size;
    if ((_e187 < 0.12)) {
        return;
    }
    vec3 P = (C + vec3(pc_2.x, y_5, pc_2.y));
    float b_15 = dot(P, rd_3);
    float _e195 = size;
    float hs_1 = (0.5 * _e195);
    float _e199 = size;
    float _e202 = size;
    float c_28 = (dot(P, P) - ((0.76 * _e199) * _e202));
    if (!(((b_15 * b_15) < c_28))) {
        float _e213 = best_2.t;
        local_23 = ((b_15 - 1.0) > _e213);
    } else {
        local_23 = true;
    }
    bool _e216 = local_23;
    if (_e216) {
        return;
    }
    vec3 _e217 = hu_unit(_e16);
    mat3x3 _e232 = hu_rot(_e217, (((1.5 + ((3.0 * float((_e16 >> 22u))) / 1023.0)) * t_24) + float((_e16 & 63u))));
    vec3 o_8 = (_e232 * -(P));
    vec3 d_13 = (_e232 * rd_3);
    vec3 inv_1 = (vec3(1.0) / mix(d_13, vec3(1e-6), lessThan(abs(d_13), vec3(1e-6))));
    vec3 t0_4 = ((vec3(-(hs_1)) - o_8) * inv_1);
    vec3 t1_2 = ((vec3(hs_1) - o_8) * inv_1);
    vec3 tn_1 = min(t0_4, t1_2);
    vec3 tf_1 = max(t0_4, t1_2);
    float near_4 = max(max(tn_1.x, tn_1.y), tn_1.z);
    float far_1 = min(min(tf_1.x, tf_1.y), tf_1.z);
    if (!((near_4 > far_1))) {
        local_24 = (far_1 < 0.0);
    } else {
        local_24 = true;
    }
    bool _e272 = local_24;
    if (!(_e272)) {
        float _e277 = best_2.t;
        local_25 = (near_4 >= _e277);
    } else {
        local_25 = true;
    }
    bool _e280 = local_25;
    if (!(_e280)) {
        local_26 = (near_4 < 1.5);
    } else {
        local_26 = true;
    }
    bool _e287 = local_26;
    if (_e287) {
        return;
    }
    if ((near_4 == tn_1.x)) {
        nl_2.x = -(sign(d_13.x));
    } else {
        if ((near_4 == tn_1.y)) {
            nl_2.y = -(sign(d_13.y));
        } else {
            nl_2.z = -(sign(d_13.z));
        }
    }
    uint _e317 = hu_u(((HU_PAL + (uint(k_8) * HU_PN)) + ((_e16 >> 8u) % HU_PN)));
    vec3 _e318 = nl_2;
    uint _e319 = hu_face_of(_e318);
    float _e322 = size;
    vec3 pl = (((o_8 + (d_13 * near_4)) / vec3(_e322)) + vec3(0.5));
    float _e331 = nl_2.y;
    float _e338 = nl_2.x;
    vec2 fuv = ((abs(_e338) > 0.5) ? pl.zy : ((abs(_e331) > 0.5) ? pl.xz : pl.xy));
    vec2 _e343 = hu_see(_e317, _e319, fuv, near_4);
    if ((_e343.x < 0.5)) {
        local_27 = (_e343.y > 0.5);
    } else {
        local_27 = false;
    }
    bool _e353 = local_27;
    if (_e353) {
        local_28 = (_e343.y < 1.5);
    } else {
        local_28 = false;
    }
    bool _e360 = local_28;
    if (_e360) {
        vec2 _e361 = hu_pack(k_8, iu_2, iv_1);
        hu_touch(best_2, near_4, _e361);
        return;
    }
    if ((_e343.y > 1.5)) {
        float _e368 = best_2.lo;
        local_29 = (_e368 >= 0.0);
    } else {
        local_29 = false;
    }
    bool _e372 = local_29;
    if (_e372) {
        vec2 _e373 = hu_pack(k_8, iu_2, iv_1);
        hu_glass(best_2, near_4, _e373);
        return;
    }
    best_2.t = near_4;
    vec3 _e377 = nl_2;
    best_2.n = (transpose(_e232) * _e377);
    best_2.bk = _e317;
    best_2.face = _e319;
    best_2.uv = fuv;
    best_2.shade = (0.85 + ((0.3 * float(((_e16 >> 4u) & 15u))) / 15.0));
    vec2 _e395 = hu_pack(k_8, iu_2, iv_1);
    best_2.id = _e395;
    return;
}

void hu_block(vec3 rd_4, vec3 C_1, int k_9, int iu_3, int iv_2, float t_25, float St_1, float Sf_1, uint seed_18, inout HuHit best_3) {
    bool local_30 = false;
    bool local_31 = false;
    float _e10 = hu_ring_r(k_9);
    uint _e19 = pcg(((uint(iv_2) * 2246822507u) ^ seed_18));
    uint _e21 = pcg((uint(iu_3) ^ _e19));
    uint _e23 = pcg(((uint(k_9) * 2654435761u) ^ _e21));
    float _e24 = hu_front(_e10);
    float u_19 = (float((_e23 & 65535u)) * 1.5259022e-5);
    float _e30 = hu_ring_dens(_e10);
    if (!((t_25 < _e24))) {
        local_30 = (t_25 > 54.0);
    } else {
        local_30 = true;
    }
    bool _e38 = local_30;
    if (!(_e38)) {
        local_31 = (u_19 >= (_e30 * 1.7));
    } else {
        local_31 = true;
    }
    bool _e46 = local_31;
    if (_e46) {
        return;
    }
    float _e62 = vnoise(vec2(((float(iu_3) * 0.11) + (float(k_9) * 3.7)), ((float(iv_2) * 0.15) + (float(k_9) * 1.3))));
    if ((u_19 >= (_e30 * (0.3 + (1.4 * _e62))))) {
        return;
    }
    hu_block_one(rd_4, C_1, k_9, iu_3, iv_2, t_25, St_1, Sf_1, seed_18, _e23, best_3);
    if ((((_e23 >> 16u) & 255u) < 45u)) {
        uint _e77 = pcg((_e23 ^ 2769414579u));
        hu_block_one(rd_4, C_1, k_9, iu_3, iv_2, t_25, St_1, Sf_1, seed_18, _e77, best_3);
        return;
    } else {
        return;
    }
}

void hu_debris(vec3 rd_5, vec3 C_2, float t_max, float t_26, float St_2, float Sf_2, uint seed_19, int steps, inout HuHit best_4) {
    bool local_32 = false;
    float t0_ = 0.0;
    float t1_ = 0.0;
    float ti0_ = 1000000000.0;
    float ti1_ = -1000000000.0;
    float tt = 0.0;
    ivec3 last = ivec3(-99);
    float stop = 1000000000.0;
    int i_13 = 0;
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    vec2 _e9 = hu_flung(t_26);
    float _e11 = hu_ring_on(HU_R_W, t_26);
    float _e13 = hu_ring_on(140.0, t_26);
    if (((_e11 + _e13) < 0.001)) {
        return;
    }
    vec3 o_9 = -(C_2);
    float ro_1 = ((160.0 + _e9.x) + 1.5);
    float ri_1 = ((HU_RING0_ + _e9.x) - 1.5);
    float qa = dot(rd_5.xz, rd_5.xz);
    float qb_1 = dot(o_9.xz, rd_5.xz);
    float qc = (dot(o_9.xz, o_9.xz) - (ro_1 * ro_1));
    float disc = ((qb_1 * qb_1) - (qa * qc));
    if (!((disc <= 0.0))) {
        local_32 = (qa < 1e-8);
    } else {
        local_32 = true;
    }
    bool _e50 = local_32;
    if (_e50) {
        return;
    }
    float sq = sqrt(disc);
    t0_ = max(((-(qb_1) - sq) / qa), 0.0);
    t1_ = min(((-(qb_1) + sq) / qa), t_max);
    float ylo = (-60.0 + min(_e9.y, 0.0));
    float yhi = (262.0 + max(_e9.y, 0.0));
    if ((abs(rd_5.y) > 1e-5)) {
        float ta_1 = ((ylo - o_9.y) / rd_5.y);
        float tb_1 = ((yhi - o_9.y) / rd_5.y);
        float _e85 = t0_;
        t0_ = max(_e85, min(ta_1, tb_1));
        float _e88 = t1_;
        t1_ = min(_e88, max(ta_1, tb_1));
    }
    float _e91 = t1_;
    float _e92 = t0_;
    if ((_e91 <= _e92)) {
        return;
    }
    float qci = (dot(o_9.xz, o_9.xz) - (ri_1 * ri_1));
    float disci = ((qb_1 * qb_1) - (qa * qci));
    if ((disci > 0.0)) {
        float s2_ = sqrt(disci);
        ti0_ = ((-(qb_1) - s2_) / qa);
        ti1_ = ((-(qb_1) + s2_) / qa);
    }
    float _e115 = t0_;
    tt = _e115;
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e250 = i_13;
            i_13 = (_e250 + 1);
        }
        loop_init_4 = false;
        int _e124 = i_13;
        if ((_e124 < steps)) {
        } else {
            break;
        }
        {
            float _e126 = tt;
            float _e127 = t1_;
            if (!((_e126 > _e127))) {
                float _e132 = tt;
                float _e133 = stop;
                local_33 = (_e132 > _e133);
            } else {
                local_33 = true;
            }
            bool _e136 = local_33;
            if (_e136) {
                break;
            }
            float _e137 = tt;
            float _e138 = ti0_;
            if ((_e137 > _e138)) {
                float _e142 = tt;
                float _e143 = ti1_;
                local_34 = (_e142 < _e143);
            } else {
                local_34 = false;
            }
            bool _e146 = local_34;
            if (_e146) {
                float _e147 = ti1_;
                tt = (_e147 + 0.01);
                continue;
            }
            float _e150 = tt;
            vec3 q_16 = (o_9 + (rd_5 * _e150));
            float r_24 = length(q_16.xz);
            float _e155 = tt;
            float dt_3 = clamp((0.7 + (0.0045 * _e155)), 0.75, 2.4);
            float _e166 = hu_flare((q_16.y - _e9.y), t_26);
            int k_17 = int(floor(((((r_24 - _e9.x) - _e166) - HU_RING0_) / HU_RING_W)));
            if (!((k_17 < 0))) {
                local_35 = (k_17 >= HU_NR);
            } else {
                local_35 = true;
            }
            bool _e184 = local_35;
            if (_e184) {
                float _e185 = tt;
                tt = (_e185 + dt_3);
                continue;
            }
            float _e187 = hu_ring_r(k_17);
            float _e189 = hu_ring_h(_e187);
            if ((q_16.y > ((_e189 + 30.0) + max(_e9.y, 0.0)))) {
                float _e197 = tt;
                tt = (_e197 + max(dt_3, 4.0));
                continue;
            }
            float nu_1 = floor(((TAU * _e187) / HU_CELL));
            float _e207 = hu_omega(_e187);
            float ph = ((HU_SPIN * _e207) * St_2);
            int iu_4 = int(floor((fract(((atan(q_16.z, q_16.x) - ph) / TAU)) * nu_1)));
            vec2 _e220 = hu_column(k_17, iu_4, seed_19);
            float _e223 = hu_ring_rise(_e187);
            int iv_3 = int(floor(((((q_16.y - ((_e220.x * _e223) * Sf_2)) - _e9.y) / HU_CELL) - _e220.y)));
            ivec3 cell_1 = ivec3(k_17, iu_4, iv_3);
            ivec3 _e236 = last;
            if (any(notEqual(cell_1, _e236))) {
                last = cell_1;
                float before = best_4.t;
                hu_block(rd_5, C_2, k_17, iu_4, iv_3, t_26, St_2, Sf_2, seed_19, best_4);
                float _e242 = best_4.t;
                if ((_e242 < before)) {
                    float _e245 = best_4.t;
                    stop = (_e245 + 2.5);
                }
            }
            float _e248 = tt;
            tt = (_e248 + dt_3);
        }
    }
    return;
}

vec3 hu_tree_lifted(uint base, uint i_14, float t_27, float St_3, uint seed_20) {
    float _e5 = hu_w(base);
    float _e8 = hu_w((base + 1u));
    float _e11 = hu_w((base + 2u));
    float _e14 = hu_w((base + 3u));
    float _e17 = hu_w((base + 7u));
    uint _e20 = hu_u((base + 4u));
    float trunk_2 = float((_e20 & 31u));
    float _e25 = mh(i_14, seed_20, 161u);
    float r_orb = (70.0 + (50.0 * _e25));
    float _e31 = mh(i_14, seed_20, 162u);
    float y_orb = (25.0 + (115.0 * pow(_e31, 1.4)));
    float tau_1 = max((t_27 - _e14), 0.0);
    float r0_4 = length(vec2(_e5, _e8));
    float a0_1 = atan(_e8, _e5);
    float r_25 = (r_orb + ((r0_4 - r_orb) * exp((-(tau_1) / 5.0))));
    float ly = (1.0 - exp((-(max((tau_1 - 0.5), 0.0)) / 3.5)));
    float cm = (0.6 * max(trunk_2, 3.0));
    float y_6 = ((_e11 + cm) + ((y_orb - _e11) * ly));
    float _e70 = hu_omega(r_25);
    float a_29 = (a0_1 + ((HU_SPIN * _e70) * (St_3 - _e17)));
    return vec3((r_25 * cos(a_29)), y_6, (r_25 * sin(a_29)));
}

vec4 hu_q_of(mat3x3 m_4) {
    bool local_36 = false;
    float tr_1 = ((m_4[0].x + m_4[1].y) + m_4[2].z);
    if ((tr_1 > 0.0)) {
        float s_16 = (sqrt((tr_1 + 1.0)) * 2.0);
        return vec4(((m_4[1].z - m_4[2].y) / s_16), ((m_4[2].x - m_4[0].z) / s_16), ((m_4[0].y - m_4[1].x) / s_16), (0.25 * s_16));
    }
    if ((m_4[0].x > m_4[1].y)) {
        local_36 = (m_4[0].x > m_4[2].z);
    } else {
        local_36 = false;
    }
    bool _e50 = local_36;
    if (_e50) {
        float s_17 = (sqrt((((1.0 + m_4[0].x) - m_4[1].y) - m_4[2].z)) * 2.0);
        return vec4((0.25 * s_17), ((m_4[1].x + m_4[0].y) / s_17), ((m_4[2].x + m_4[0].z) / s_17), ((m_4[1].z - m_4[2].y) / s_17));
    }
    if ((m_4[1].y > m_4[2].z)) {
        float s_18 = (sqrt((((1.0 + m_4[1].y) - m_4[0].x) - m_4[2].z)) * 2.0);
        return vec4(((m_4[1].x + m_4[0].y) / s_18), (0.25 * s_18), ((m_4[2].y + m_4[1].z) / s_18), ((m_4[2].x - m_4[0].z) / s_18));
    }
    float s_19 = (sqrt((((1.0 + m_4[2].z) - m_4[0].x) - m_4[1].y)) * 2.0);
    return vec4(((m_4[2].x + m_4[0].z) / s_19), ((m_4[2].y + m_4[1].z) / s_19), (0.25 * s_19), ((m_4[0].y - m_4[1].x) / s_19));
}

mat3x3 hu_m_of(vec4 q_4) {
    float x_13 = q_4.x;
    float y_7 = q_4.y;
    float z_2 = q_4.z;
    float w_7 = q_4.w;
    return mat3x3(vec3((1.0 - (2.0 * ((y_7 * y_7) + (z_2 * z_2)))), (2.0 * ((x_13 * y_7) + (z_2 * w_7))), (2.0 * ((x_13 * z_2) - (y_7 * w_7)))), vec3((2.0 * ((x_13 * y_7) - (z_2 * w_7))), (1.0 - (2.0 * ((x_13 * x_13) + (z_2 * z_2)))), (2.0 * ((y_7 * z_2) + (x_13 * w_7)))), vec3((2.0 * ((x_13 * z_2) + (y_7 * w_7))), (2.0 * ((y_7 * z_2) - (x_13 * w_7))), (1.0 - (2.0 * ((x_13 * x_13) + (y_7 * y_7))))));
}

mat3x3 hu_slerp(mat3x3 a_9, mat3x3 b_4, float u_7) {
    vec4 qb = vec4(0.0);
    vec4 _e3 = hu_q_of(a_9);
    vec4 _e4 = hu_q_of(b_4);
    qb = _e4;
    vec4 _e6 = qb;
    if ((dot(_e3, _e6) < 0.0)) {
        vec4 _e10 = qb;
        qb = -(_e10);
    }
    vec4 _e12 = qb;
    mat3x3 _e15 = hu_m_of(normalize(mix(_e3, _e12, u_7)));
    return _e15;
}

HuTree hu_tree_at(uint i_15, float t_28, float St_4, float Sf_3, uint seed_21, bool rot) {
    HuTree o_1 = HuTree(vec3(0.0), mat3x3(0.0), 0.0, false);
    bool local_37 = false;
    o_1.m = mat3x3(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0));
    uint base_3 = (HU_T + (i_15 * HU_TW));
    float _e27 = hu_w((base_3 + 3u));
    uint _e31 = hu_u((base_3 + 4u));
    o_1.cm = (0.6 * max(float((_e31 & 31u)), 3.0));
    o_1.up = (t_28 >= _e27);
    bool _e42 = o_1.up;
    if (!(_e42)) {
        HuTree _e44 = o_1;
        return _e44;
    }
    if (!((t_28 <= HU_FLING))) {
        local_37 = (_e27 >= HU_FLING);
    } else {
        local_37 = true;
    }
    bool _e53 = local_37;
    if (_e53) {
        vec3 _e55 = hu_tree_lifted(base_3, i_15, t_28, St_4, seed_21);
        o_1.p = _e55;
    } else {
        vec3 _e57 = hu_tree_lifted(base_3, i_15, HU_FLING, Sf_3, seed_21);
        float rf = max(length(_e57.xz), 1.0);
        vec2 ov = (_e57.xz / vec2(rf));
        vec2 tv = (vec2(-(ov.y), ov.x) * HU_SPIN);
        float _e71 = hu_omega(rf);
        float _e74 = hu_spin(HU_FLING);
        float vt = (((_e71 * rf) * _e74) * 0.6);
        float _e79 = mh(i_15, seed_21, 163u);
        float vo = (6.0 + (6.0 * _e79));
        float _e85 = mh(i_15, seed_21, 164u);
        float vu = (3.0 + (4.0 * _e85));
        float s_20 = (t_28 - HU_FLING);
        vec2 v_11 = ((tv * vt) + (ov * vo));
        o_1.p = vec3((_e57.x + (v_11.x * s_20)), ((_e57.y + (vu * s_20)) - ((7.0 * s_20) * s_20)), (_e57.z + (v_11.y * s_20)));
        float _e114 = hu_w((base_3 + 25u));
        if ((_e114 > HU_FLING)) {
            o_1.up = (t_28 < _e114);
            if (!(rot)) {
                HuTree _e120 = o_1;
                return _e120;
            }
            float _e123 = hu_w((base_3 + 27u));
            vec3 dd = vec3(cos(_e123), 0.0, sin(_e123));
            mat3x3 land = transpose(mat3x3(vec3(-(dd.z), 0.0, dd.x), dd, vec3(0.0, 1.0, 0.0)));
            float tau_2 = max((t_28 - _e27), 0.0);
            uint _e145 = pcg(((i_15 * 625341585u) ^ seed_21));
            float _e146 = hu_w(base_3);
            float _e149 = hu_w((base_3 + 1u));
            float a0_2 = atan(_e149, _e146);
            vec3 _e155 = hu_unit(_e145);
            vec3 ax_3 = normalize((vec3(cos(a0_2), 0.0, sin(a0_2)) + (0.7 * _e155)));
            float rate = (0.6 + ((1.4 * float((_e145 >> 22u))) / 1023.0));
            float ang_4 = ((1.1 * smoothstep(0.0, 1.0, tau_2)) + (rate * (tau_2 - (1.2 * (1.0 - exp((-(tau_2) / 1.2)))))));
            mat3x3 _e188 = hu_rot(ax_3, (ang_4 * HU_SPIN));
            mat3x3 _e199 = hu_slerp(_e188, land, smoothstep(0.0, 1.0, ((t_28 - HU_FLING) / max((_e114 - HU_FLING), 0.1))));
            o_1.m = _e199;
            HuTree _e200 = o_1;
            return _e200;
        }
        float _e204 = o_1.p.y;
        vec3 _e206 = o_1.p;
        float _e208 = hu_ground(_e206.xz);
        float _e211 = hu_w((base_3 + 6u));
        o_1.up = (_e204 > (_e208 + ((_e211 < 100000000.0) ? -60.0 : 1.0)));
    }
    if (!(rot)) {
        HuTree _e220 = o_1;
        return _e220;
    }
    float tau_3 = max((t_28 - _e27), 0.0);
    float _e224 = hu_w(base_3);
    float _e227 = hu_w((base_3 + 1u));
    float a0_3 = atan(_e227, _e224);
    uint _e232 = pcg(((i_15 * 625341585u) ^ seed_21));
    vec3 _e237 = hu_unit(_e232);
    vec3 ax_4 = normalize((vec3(cos(a0_3), 0.0, sin(a0_3)) + (0.7 * _e237)));
    float rate_1 = (0.6 + ((1.4 * float((_e232 >> 22u))) / 1023.0));
    float ang_5 = ((1.1 * smoothstep(0.0, 1.0, tau_3)) + (rate_1 * (tau_3 - (1.2 * (1.0 - exp((-(tau_3) / 1.2)))))));
    mat3x3 _e270 = hu_rot(ax_4, (ang_5 * HU_SPIN));
    o_1.m = _e270;
    HuTree _e271 = o_1;
    return _e271;
}

uint hu_tree_cell(uint base_1, int i_16, int y_3, int j, int trunk) {
    bool local_38 = false;
    bool local_39 = false;
    bool local_40 = false;
    bool local_41 = false;
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    bool local_45 = false;
    if (!((i_16 < 0))) {
        local_38 = (i_16 > 6);
    } else {
        local_38 = true;
    }
    bool _e13 = local_38;
    if (!(_e13)) {
        local_39 = (j < 0);
    } else {
        local_39 = true;
    }
    bool _e20 = local_39;
    if (!(_e20)) {
        local_40 = (j > 6);
    } else {
        local_40 = true;
    }
    bool _e27 = local_40;
    if (!(_e27)) {
        local_41 = (y_3 < 0);
    } else {
        local_41 = true;
    }
    bool _e34 = local_41;
    if (_e34) {
        return 0u;
    }
    if ((i_16 == 3)) {
        local_42 = (j == 3);
    } else {
        local_42 = false;
    }
    bool _e43 = local_42;
    if (_e43) {
        local_43 = (y_3 < trunk);
    } else {
        local_43 = false;
    }
    bool _e48 = local_43;
    if (_e48) {
        return 1u;
    }
    uint c_29 = uint(((j * 7) + i_16));
    uint _e59 = hu_u(((base_1 + 8u) + (c_29 / 3u)));
    uint v_12 = ((_e59 >> (10u * (c_29 % 3u))) & 1023u);
    int lo_2 = int((v_12 & 31u));
    int hi_2 = int((v_12 >> 5u));
    if ((hi_2 >= lo_2)) {
        local_44 = ((y_3 + 1) >= lo_2);
    } else {
        local_44 = false;
    }
    bool _e80 = local_44;
    if (_e80) {
        local_45 = ((y_3 + 1) <= hi_2);
    } else {
        local_45 = false;
    }
    bool _e87 = local_45;
    if (_e87) {
        return 2u;
    }
    return 0u;
}

void hu_vox(uint base_2, uint i_17, int trunk_1, vec3 o_2, vec3 d_3, ivec3 blo, ivec3 bhi, mat3x3 mt, vec3 rd_6, vec3 C_3, bool ground, inout HuHit best_5) {
    bool local_46 = false;
    bool local_47 = false;
    ivec3 cell = ivec3(0);
    vec3 tmx = vec3(0.0);
    int axis = 0;
    int layers = 0;
    int s_3 = 0;
    bool local_48 = false;
    bool local_49 = false;
    vec3 nl_3 = vec3(0.0);
    vec2 see = vec2(0.0);
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    vec3 inv_2 = (vec3(1.0) / mix(d_3, vec3(1e-6), lessThan(abs(d_3), vec3(1e-6))));
    vec3 off_1 = vec3(3.5, 0.0, 3.5);
    vec3 ta_2 = (((vec3(blo) - off_1) - o_2) * inv_2);
    vec3 tb_2 = (((vec3(bhi) - off_1) - o_2) * inv_2);
    float near_5 = max(max(min(ta_2.x, tb_2.x), min(ta_2.y, tb_2.y)), min(ta_2.z, tb_2.z));
    float far_2 = min(min(max(ta_2.x, tb_2.x), max(ta_2.y, tb_2.y)), max(ta_2.z, tb_2.z));
    if (!((near_5 > far_2))) {
        local_46 = (far_2 < 0.0);
    } else {
        local_46 = true;
    }
    bool _e63 = local_46;
    if (!(_e63)) {
        float _e68 = best_5.t;
        local_47 = (near_5 > _e68);
    } else {
        local_47 = true;
    }
    bool _e71 = local_47;
    if (_e71) {
        return;
    }
    float ts_2 = (max(near_5, 0.0) + 0.001);
    vec3 p0_ = ((o_2 + (d_3 * ts_2)) + off_1);
    cell = min(max(ivec3(floor(p0_)), blo), (bhi - ivec3(1)));
    ivec3 stp = ivec3(sign(d_3));
    vec3 tdel = abs(inv_2);
    ivec3 _e89 = cell;
    tmx = ((((vec3(_e89) + max(sign(d_3), vec3(0.0))) - p0_) * inv_2) + vec3(ts_2));
    axis = ((near_5 == min(ta_2.x, tb_2.x)) ? 0 : ((near_5 == min(ta_2.y, tb_2.y)) ? 1 : 2));
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e370 = s_3;
            s_3 = (_e370 + 1);
        }
        loop_init_5 = false;
        int _e119 = s_3;
        if ((_e119 < 40)) {
        } else {
            break;
        }
        {
            int _e123 = cell.x;
            int _e125 = cell.y;
            int _e127 = cell.z;
            uint _e128 = hu_tree_cell(base_2, _e123, _e125, _e127, trunk_1);
            if ((_e128 > 0u)) {
                float _e132 = tmx.z;
                float _e136 = tmx.y;
                int _e139 = axis;
                float _e144 = tmx.x;
                int _e147 = axis;
                int _e151 = s_3;
                float th_1 = ((_e151 > 0) ? ((_e147 == 0) ? (_e144 - tdel.x) : ((_e139 == 1) ? (_e136 - tdel.y) : (_e132 - tdel.z))) : ts_2);
                vec3 wq = ((rd_6 * th_1) - C_3);
                float _e158 = best_5.t;
                if (!((th_1 >= _e158))) {
                    if (ground) {
                        float _e167 = hu_ground(wq.xz);
                        local_49 = (wq.y <= (_e167 - 0.5));
                    } else {
                        local_49 = false;
                    }
                    bool _e172 = local_49;
                    local_48 = _e172;
                } else {
                    local_48 = true;
                }
                bool _e174 = local_48;
                if (_e174) {
                    return;
                }
                nl_3 = vec3(0.0);
                int _e178 = axis;
                if ((_e178 == 0)) {
                    nl_3.x = -(sign(d_3.x));
                } else {
                    int _e185 = axis;
                    if ((_e185 == 1)) {
                        nl_3.y = -(sign(d_3.y));
                    } else {
                        nl_3.z = -(sign(d_3.z));
                    }
                }
                uint _e198 = hu_u((base_2 + 5u));
                uint bk_2 = ((_e128 == 1u) ? (_e198 & 65535u) : (_e198 >> 16u));
                vec3 _e206 = nl_3;
                uint _e207 = hu_face_of(_e206);
                vec3 pl_1 = fract(((o_2 + (d_3 * th_1)) + off_1));
                int _e214 = axis;
                int _e219 = axis;
                vec2 fuv_1 = ((_e219 == 0) ? pl_1.zy : ((_e214 == 1) ? pl_1.xz : pl_1.xy));
                see = vec2(1.0, 0.0);
                if ((_e128 == 2u)) {
                    int _e231 = layers;
                    local_50 = (_e231 < 6);
                } else {
                    local_50 = false;
                }
                bool _e235 = local_50;
                if (_e235) {
                    vec2 _e236 = hu_see(bk_2, _e207, fuv_1, th_1);
                    see = _e236;
                }
                float _e238 = see.y;
                if ((_e238 > 0.5)) {
                    float _e244 = see.y;
                    local_51 = (_e244 < 1.5);
                } else {
                    local_51 = false;
                }
                bool _e248 = local_51;
                if (_e248) {
                    float _e252 = see.x;
                    local_52 = (_e252 < 0.5);
                } else {
                    local_52 = false;
                }
                bool _e256 = local_52;
                if (_e256) {
                    int _e257 = layers;
                    layers = (_e257 + 1);
                    hu_touch(best_5, th_1, vec2((-1.0 - float(i_17)), 0.0));
                } else {
                    best_5.t = th_1;
                    vec3 _e267 = nl_3;
                    best_5.n = (mt * _e267);
                    best_5.face = _e207;
                    best_5.uv = fuv_1;
                    best_5.bk = bk_2;
                    if ((_e128 == 1u)) {
                        best_5.shade = 1.0;
                    } else {
                        int _e277 = cell.x;
                        int _e279 = cell.z;
                        int _e285 = cell.y;
                        uint _e288 = pcg((uint(_e285) ^ i_17));
                        uint _e290 = pcg((uint((_e277 + (7 * _e279))) ^ _e288));
                        best_5.shade = (0.7 + ((0.5 * float((_e290 & 255u))) / 255.0));
                    }
                    best_5.id = vec2((-1.0 - float(i_17)), 0.0);
                    return;
                }
            }
            float _e308 = tmx.x;
            float _e310 = tmx.y;
            if ((_e308 < _e310)) {
                float _e315 = tmx.x;
                float _e317 = tmx.z;
                local_53 = (_e315 < _e317);
            } else {
                local_53 = false;
            }
            bool _e320 = local_53;
            if (_e320) {
                int _e323 = cell.x;
                cell.x = (_e323 + stp.x);
                float _e328 = tmx.x;
                tmx.x = (_e328 + tdel.x);
                axis = 0;
            } else {
                float _e333 = tmx.y;
                float _e335 = tmx.z;
                if ((_e333 < _e335)) {
                    int _e339 = cell.y;
                    cell.y = (_e339 + stp.y);
                    float _e344 = tmx.y;
                    tmx.y = (_e344 + tdel.y);
                    axis = 1;
                } else {
                    int _e350 = cell.z;
                    cell.z = (_e350 + stp.z);
                    float _e355 = tmx.z;
                    tmx.z = (_e355 + tdel.z);
                    axis = 2;
                }
            }
            ivec3 _e359 = cell;
            if (!(any(lessThan(_e359, blo)))) {
                ivec3 _e365 = cell;
                local_54 = any(greaterThanEqual(_e365, bhi));
            } else {
                local_54 = true;
            }
            bool _e369 = local_54;
            if (_e369) {
                return;
            }
        }
    }
    return;
}

ivec3[2] hu_piece_box(int c_13, int hm) {
    int px_7 = (c_13 & 1);
    int pz = ((c_13 >> 1u) & 1);
    int py = (c_13 >> 2u);
    int h3_ = max(((hm + 2) / 3), 1);
    ivec3 lo_3 = ivec3(((px_7 == 1) ? 4 : 0), (py * h3_), ((pz == 1) ? 3 : 0));
    ivec3 hi_3 = ivec3(((px_7 == 1) ? 7 : 4), ((py == 2) ? (hm + 1) : ((py + 1) * h3_)), ((pz == 1) ? 7 : 3));
    return ivec3[2](lo_3, hi_3);
}

void hu_trees(vec3 rd_7, vec3 C_4, float t_29, float St_5, float Sf_4, uint seed_22, int only, inout HuHit best_6) {
    uint i0_ = 0u;
    uint i1_ = 0u;
    uint i_18 = 0u;
    bool local_55 = false;
    bool local_56 = false;
    mat3x3 mb = mat3x3(0.0);
    bool have_mb = false;
    int pc_1 = 0;
    bool local_57 = false;
    bool local_58 = false;
    bool _e8 = hu_have();
    if (!(_e8)) {
        return;
    }
    float _e11 = hu_w(0u);
    uint n_11 = min(uint((_e11 + 0.5)), HU_NT);
    i1_ = n_11;
    if ((only >= 0)) {
        i0_ = uint(only);
        uint _e23 = i0_;
        i1_ = min((_e23 + 1u), n_11);
    }
    uint _e27 = i0_;
    i_18 = _e27;
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            uint _e310 = i_18;
            i_18 = (_e310 + 1u);
        }
        loop_init_6 = false;
        uint _e29 = i_18;
        uint _e30 = i1_;
        if ((_e29 < _e30)) {
        } else {
            break;
        }
        {
            uint _e33 = i_18;
            uint base_4 = (HU_T + (_e33 * HU_TW));
            float _e39 = hu_w((base_4 + 3u));
            if ((t_29 < _e39)) {
                continue;
            }
            uint _e41 = i_18;
            HuTree _e43 = hu_tree_at(_e41, t_29, St_5, Sf_4, seed_22, false);
            if (!(_e43.up)) {
                continue;
            }
            uint _e48 = hu_u((base_4 + 4u));
            int trunk_3 = int((_e48 & 31u));
            float hm_1 = (float(((_e48 >> 5u) & 31u)) + 1.0);
            float _e62 = hu_w(1u);
            vec3 P_1 = ((C_4 + _e43.p) - vec3(0.0, _e62, 0.0));
            float _e69 = hu_w((base_4 + 6u));
            bool broken = (t_29 > _e69);
            float dsp = min((t_29 - _e69), 8.0);
            float rad = ((((0.5 * sqrt((98.0 + (hm_1 * hm_1)))) + 0.8) + abs((_e43.cm - (0.5 * hm_1)))) + (broken ? ((7.0 * dsp) + 2.0) : 0.0));
            float b_16 = dot(P_1, rd_7);
            float c_30 = (dot(P_1, P_1) - (rad * rad));
            if (!(((b_16 * b_16) < c_30))) {
                float _e106 = best_6.t;
                local_55 = ((b_16 - rad) > _e106);
            } else {
                local_55 = true;
            }
            bool _e109 = local_55;
            if (!(_e109)) {
                local_56 = (length(P_1) < 6.0);
            } else {
                local_56 = true;
            }
            bool _e117 = local_56;
            if (_e117) {
                continue;
            }
            vec3 cmv = vec3(0.0, _e43.cm, 0.0);
            if (!(broken)) {
                uint _e123 = i_18;
                HuTree _e125 = hu_tree_at(_e123, t_29, St_5, Sf_4, seed_22, true);
                uint _e126 = i_18;
                hu_vox(base_4, _e126, trunk_3, ((_e125.m * -(P_1)) + cmv), (_e125.m * rd_7), ivec3(0), ivec3(7, (int(hm_1) + 1), 7), transpose(_e125.m), rd_7, C_4, false, best_6);
                continue;
            }
            float dt_4 = (t_29 - _e69);
            mb = mat3x3(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0));
            have_mb = false;
            pc_1 = 0;
            bool loop_init_7 = true;
            while(true) {
                if (!loop_init_7) {
                    int _e307 = pc_1;
                    pc_1 = (_e307 + 1);
                }
                loop_init_7 = false;
                int _e163 = pc_1;
                if ((_e163 < HU_PCS)) {
                } else {
                    break;
                }
                {
                    int _e166 = pc_1;
                    ivec3 _e168[2] = hu_piece_box(_e166, int(hm_1));
                    if ((_e168[1].y <= _e168[0].y)) {
                        continue;
                    }
                    vec3 lc_1 = ((0.5 * vec3((_e168[0] + _e168[1]))) - vec3(3.5, 0.0, 3.5));
                    uint _e185 = i_18;
                    int _e188 = pc_1;
                    uint _e193 = pcg(((uint(_e188) * 2654435761u) ^ seed_22));
                    uint _e195 = pcg(((_e185 * 625341585u) ^ _e193));
                    int _e196 = pc_1;
                    bool leaves = (_e196 >= 8);
                    vec3 _e199 = hu_unit(_e195);
                    vec3 kick = ((_e199 * ((leaves ? 4.0 : 2.0) + ((3.0 * float((_e195 & 255u))) / 255.0))) + vec3(0.0, ((-0.5 * dsp) * (leaves ? 0.15 : 0.4)), 0.0));
                    float rr = ((0.5 * length(vec3((_e168[1] - _e168[0])))) + 0.6);
                    vec3 Pk = (P_1 + (kick * dsp));
                    float r0_5 = (rr + length((lc_1 - cmv)));
                    float b0_ = dot(Pk, rd_7);
                    if (!(((b0_ * b0_) < (dot(Pk, Pk) - (r0_5 * r0_5))))) {
                        float _e247 = best_6.t;
                        local_57 = ((b0_ - r0_5) > _e247);
                    } else {
                        local_57 = true;
                    }
                    bool _e250 = local_57;
                    if (_e250) {
                        continue;
                    }
                    bool _e251 = have_mb;
                    if (!(_e251)) {
                        uint _e253 = i_18;
                        float _e254 = hu_spin_int(_e69);
                        HuTree _e256 = hu_tree_at(_e253, _e69, _e254, Sf_4, seed_22, true);
                        mb = _e256.m;
                        have_mb = true;
                    }
                    mat3x3 _e259 = mb;
                    vec3 Pc = (Pk + (transpose(_e259) * (lc_1 - cmv)));
                    float bb = dot(Pc, rd_7);
                    float cc = (dot(Pc, Pc) - (rr * rr));
                    if (!(((bb * bb) < cc))) {
                        float _e275 = best_6.t;
                        local_58 = ((bb - rr) > _e275);
                    } else {
                        local_58 = true;
                    }
                    bool _e278 = local_58;
                    if (_e278) {
                        continue;
                    }
                    uint _e279 = pcg(_e195);
                    vec3 _e280 = hu_unit(_e279);
                    mat3x3 _e295 = hu_rot(_e280, (((leaves ? 3.0 : 1.2) + ((2.0 * float(((_e195 >> 8u) & 255u))) / 255.0)) * dt_4));
                    mat3x3 _e296 = mb;
                    mat3x3 mc = (_e295 * _e296);
                    uint _e298 = i_18;
                    hu_vox(base_4, _e298, trunk_3, ((mc * -(Pc)) + lc_1), (mc * rd_7), _e168[0], _e168[1], transpose(mc), rd_7, C_4, true, best_6);
                }
            }
        }
    }
    return;
}

void hu_over(inout vec4 h_4, vec3 c_14, float x_6) {
    vec4 _e3 = h_4;
    float _e11 = h_4.w;
    h_4 = vec4(((_e3.xyz * (1.0 - x_6)) + (c_14 * x_6)), (_e11 * (1.0 - x_6)));
    return;
}

float hu_cloud_turn(float r_12, float St_6) {
    float _e5 = hu_omega(max(r_12, 25.0));
    return ((HU_SPIN * (0.09 + ((0.45 * _e5) * (1.0 - smoothstep(110.0, 260.0, r_12))))) * St_6);
}

float hu_top_turn(float r_13, float St_7) {
    float _e5 = hu_omega(max(r_13, 25.0));
    return ((HU_SPIN * (0.09 + ((0.12 * _e5) * (1.0 - smoothstep(110.0, 360.0, r_13))))) * St_7);
}

float hu_arm_turn(float St_8) {
    return (-0.09 * St_8);
}

float hu_top(vec2 p2_, float r_14, float t_30, float m_5) {
    float T = 0.0;
    float _e4 = hu_wall_top(t_30);
    T = ((_e4 - ((_e4 - 300.0) * smoothstep(90.0, 640.0, r_14))) - (75.0 * smoothstep(640.0, 1600.0, r_14)));
    float _e25 = hu_gn2_(((p2_ * 0.01923077) + vec2(11.0, 3.0)));
    float near_6 = (1.0 - smoothstep(150.0, 700.0, r_14));
    float _e31 = T;
    T = ((_e31 + (((40.0 * near_6) + 14.0) * (_e25 - 0.45))) + ((4.0 * sin((r_14 * 0.21))) * (1.0 - smoothstep(120.0, 380.0, r_14))));
    float _e53 = T;
    return mix(108.0, _e53, smoothstep(0.0, 0.75, m_5));
}

float hu_base(float r_15, float t_31) {
    float _e9 = hu_inten(t_31);
    return ((HU_BASE + (30.0 * smoothstep(400.0, 1600.0, r_15))) + (((150.0 * _e9) * (1.0 - smoothstep(HU_FLING, HU_CLEAR, t_31))) * (1.0 - smoothstep(150.0, 300.0, r_15))));
}

vec2 hu_arm(vec2 pp_2, float r_16, float t_32) {
    float _e9 = hu_gn2_(((pp_2 * 0.004166667) + vec2(5.0, 9.0)));
    float _e10 = hu_org(t_32);
    float kk = mix(1.4, 7.5, _e10);
    float phi_1 = (((3.0 * atan(pp_2.y, pp_2.x)) + ((HU_SPIN * kk) * log((max(r_16, 50.0) / 200.0)))) + (3.2 * (_e9 - 0.5)));
    return vec2((0.5 + (0.5 * cos(phi_1))), _e9);
}

float hu_eyeface(vec3 q_5, vec2 p2_1, float t_33) {
    float f_1 = 0.0;
    float _e9 = hu_gn2_(((p2_1 * 0.014285714) + vec2(31.0, 5.0)));
    float _e11 = hu_wall_in(q_5.y, t_33);
    f_1 = (_e11 + (8.0 * (_e9 - 0.5)));
    float _e20 = f_1;
    if ((abs((length(q_5.xz) - _e20)) < 30.0)) {
        float _e25 = f_1;
        float _e36 = gnoise3_(vec3((p2_1.x * 0.06666667), (q_5.y * 0.083333336), (p2_1.y * 0.06666667)));
        f_1 = (_e25 + (13.0 * (_e36 - 0.5)));
    }
    float _e42 = f_1;
    return _e42;
}

HuCol hu_col(vec2 xz, float t_34, float St_9) {
    HuCol o_3 = HuCol(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float cells = 0.0;
    float cov_1 = 0.0;
    float T_1 = 0.0;
    float r_26 = length(xz);
    float _e5 = hu_arm_turn(St_9);
    vec2 _e7 = rot2_(xz, -(_e5));
    float lr = log((max(r_26, 50.0) / 200.0));
    float _e13 = hu_mature(_e7, r_26, t_34);
    o_3.m = _e13;
    vec2 _e15 = hu_arm(_e7, r_26, t_34);
    o_3.arm = _e15.x;
    o_3.warp = _e15.y;
    float _e20 = hu_deck_r(t_34);
    vec2 _e23 = rot2_(_e7, (-2.5 * lr));
    float _e30 = hu_gn2_(((_e23 * 0.014285714) + vec2(2.0, 7.0)));
    float _e33 = o_3.warp;
    o_3.n = clamp(((1.4 * (_e33 - 0.5)) + (0.8 * (_e30 - 0.5))), -0.5, 0.5);
    float merge = (0.5 * (1.0 - smoothstep(320.0, 1300.0, r_26)));
    float _e55 = o_3.arm;
    float _e70 = o_3.warp;
    o_3.bands = (smoothstep(0.4, 0.95, ((_e55 + (0.62 * (_e30 - 0.5))) + merge)) * (1.0 - smoothstep((_e20 * 0.45), (_e20 * 0.95), (r_26 + (200.0 * (_e70 - 0.5))))));
    float rc = (HU_CDO * mix(0.35, 1.0, _e13));
    float _e91 = o_3.warp;
    float _e103 = o_3.arm;
    o_3.cdo = (1.0 - smoothstep((0.5 * rc), (1.12 * rc), (((r_26 + (260.0 * (_e91 - 0.5))) + (110.0 * (_e30 - 0.5))) - (160.0 * (_e103 - 0.5)))));
    o_3.cn = 0.5;
    if ((_e13 < 0.999)) {
        float _e125 = hu_gn2_(((_e7 * 0.0076923077) + vec2(17.0, 1.0)));
        vec2 _e129 = rot2_(_e7, 0.7);
        float _e136 = hu_gn2_(((_e129 * 0.01923077) + vec2(3.0, 8.0)));
        o_3.cn = ((0.65 * _e125) + (0.35 * _e136));
        float _e141 = o_3.n;
        float thr = mix(0.8, 0.47, smoothstep(0.3, 7.5, (t_34 + (2.0 * _e141))));
        float _e154 = o_3.cn;
        float _e163 = o_3.arm;
        cells = (((smoothstep(thr, (thr + 0.22), _e154) * (1.0 - smoothstep(350.0, 850.0, r_26))) * mix(1.0, (_e163 + 0.2), _e13)) * (1.0 - _e13));
    }
    float _e172 = cells;
    float grow = smoothstep(0.0, 0.75, (_e13 + (0.5 * _e172)));
    float _e179 = cells;
    float _e181 = o_3.cdo;
    float _e183 = o_3.bands;
    cov_1 = max(_e179, (max(_e181, _e183) * grow));
    float _e189 = cov_1;
    o_3.cov = _e189;
    float _e191 = hu_base(r_26, t_34);
    o_3.B = _e191;
    float _e192 = hu_top_turn(r_26, St_9);
    vec2 _e194 = rot2_(xz, -(_e192));
    float _e195 = cells;
    float _e197 = hu_top(_e194, r_26, t_34, max(_e13, _e195));
    T_1 = _e197;
    float _e199 = T_1;
    float _e201 = o_3.B;
    float _e202 = T_1;
    float _e204 = o_3.B;
    float _e207 = o_3.cn;
    float _e217 = o_3.cdo;
    T_1 = mix(_e199, (_e201 + ((_e202 - _e204) * (0.2 + (0.55 * _e207)))), ((1.0 - _e13) * (1.0 - _e217)));
    float _e223 = cov_1;
    o_3.h = pow(smoothstep(0.12, 0.92, _e223), 0.85);
    float _e231 = o_3.B;
    float _e232 = T_1;
    float _e234 = o_3.B;
    float _e237 = o_3.h;
    o_3.T = (_e231 + ((_e232 - _e234) * (0.1 + (0.9 * _e237))));
    HuCol _e244 = o_3;
    return _e244;
}

HuDen hu_den(vec3 q_6, float t_35, float St_10, int mode) {
    HuDen o_4 = HuDen(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float nz = 0.5;
    float body = 0.0;
    float win = 0.0;
    float wtop = 0.0;
    float wall = 0.0;
    bool local_59 = false;
    bool fine_1 = (mode == 2);
    float r_27 = length(q_6.xz);
    float _e9 = hu_form(t_35);
    float _e10 = hu_fade(t_35);
    float _e11 = hu_eye(t_35);
    float _e13 = hu_cloud_turn(r_27, St_10);
    vec2 _e15 = rot2_(q_6.xz, -(_e13));
    float _e17 = hu_arm_turn(St_10);
    vec2 _e19 = rot2_(q_6.xz, -(_e17));
    float lr_1 = log((max(r_27, 50.0) / 200.0));
    HuCol _e26 = hu_col(q_6.xz, t_35, St_10);
    float arm = _e26.arm;
    float warp = _e26.warp;
    float bands_1 = _e26.bands;
    float cdo = _e26.cdo;
    float B = _e26.B;
    float T_2 = _e26.T;
    float s_21 = (fine_1 ? 0.03125 : 0.02173913);
    vec2 pn = mix(_e15, _e19, max(smoothstep(90.0, 220.0, q_6.y), smoothstep(HU_FLING, HU_CLEAR, t_35)));
    if ((mode > 0)) {
        float _e61 = gnoise3_(vec3((pn.x * s_21), (((q_6.y * s_21) * 1.3) + (t_35 * 0.03)), (pn.y * s_21)));
        nz = _e61;
    }
    if (fine_1) {
        float _e62 = nz;
        float _e78 = gnoise3_(((vec3(pn.x, (q_6.y * 1.2), pn.y) * 0.07692308) + vec3(3.1, 0.0, 7.7)));
        nz = ((0.68 * _e62) + (0.32 * _e78));
    }
    float ero = (1.0 - _e10);
    float Te = (T_2 - (((T_2 - B) * 0.7) * ero));
    float _e96 = nz;
    float Tb = (Te + ((18.0 + (26.0 * (1.0 - _e26.h))) * (_e96 - 0.5)));
    float _e101 = nz;
    float Bb = (B + (9.0 * (_e101 - 0.5)));
    float hf = clamp(((q_6.y - B) / max((T_2 - B), 1.0)), 0.0, 1.0);
    float _e115 = hu_soft(t_35, _e26.m);
    float wide = (1.0 + (3.0 * _e115));
    float _e142 = nz;
    body = min(min(((q_6.y - Bb) / (6.0 * wide)), ((Tb - q_6.y) / (5.0 * wide))), ((((((_e26.cov + (((0.3 + (0.3 * (1.0 - _e26.h))) + (1.6 * ero)) * (_e142 - 0.5))) - 0.3) - (((0.12 * hf) * hf) * (1.0 - _e26.m))) - (0.95 * ero)) * 6.0) / wide));
    float _e166 = hu_wall_out(q_6.y, t_35);
    bool nearw = (r_27 < (_e166 + 40.0));
    float _e171 = hu_wall_in(q_6.y, t_35);
    win = _e171;
    if (nearw) {
        float _e173 = hu_eyeface(q_6, _e15, t_35);
        win = _e173;
    }
    float cap = (B + ((T_2 - B) * 0.7));
    float _e207 = nz;
    float mo = ((smoothstep((_e166 + 4.0), (_e166 + 26.0), r_27) * (1.0 - smoothstep((205.0 + (0.16 * q_6.y)), (245.0 + (0.16 * q_6.y)), (r_27 + (60.0 * (warp - 0.5)))))) * (1.0 - smoothstep((cap - 40.0), (cap + 6.0), (q_6.y + (14.0 * (_e207 - 0.5))))));
    float _e217 = body;
    float _e220 = hu_inten(t_35);
    body = (_e217 - (((7.0 * mo) * _e220) * (1.0 - smoothstep(HU_FLING, HU_CLEAR, t_35))));
    float _e229 = hu_wall_top(t_35);
    wtop = _e229;
    wall = min(((_e166 - r_27) / 14.0), -1.5);
    if (nearw) {
        float _e237 = wtop;
        float _e244 = hu_gn2_(((_e15 * 0.014285714) + vec2(31.0, 5.0)));
        wtop = (_e237 + (18.0 * (_e244 - 0.4)));
        float a2_ = atan(_e15.y, _e15.x);
        float _e259 = hu_gn2_(((_e15 * 0.033333335) + vec2(7.0, 2.0)));
        float wbase = (26.0 + (10.0 * (_e259 - 0.5)));
        float _e266 = win;
        float _e278 = wtop;
        wall = min(min(((r_27 - _e266) / 4.0), ((_e166 - r_27) / 14.0)), min(((q_6.y - wbase) / 7.0), ((_e278 - q_6.y) / 14.0)));
        float stri = (0.5 + (0.5 * sin((((a2_ * 14.0) + ((q_6.y * 0.05) * HU_SPIN)) + (2.0 * warp)))));
        float _e312 = hu_gn2_(vec2(((_e15.x * 0.03846154) + (q_6.y * 0.022222223)), (_e15.y * 0.03846154)));
        float wk = (smoothstep(6.0, 15.0, ((t_35 + (6.0 * (_e312 - 0.5))) + (3.0 * _e26.n))) * (0.3 + (0.7 * _e26.m)));
        float _e331 = wall;
        wall = mix(-6.0, ((_e331 + (0.5 * (stri - 0.5))) + (1.3 * (_e312 - 0.5))), wk);
    }
    float _e344 = win;
    float er = (_e344 * smoothstep(0.0, 0.5, _e11));
    float _e353 = nz;
    float clear = (_e11 * (1.0 - smoothstep((er - 2.0), (er + 1.5), (r_27 + (5.0 * (_e353 - 0.5))))));
    float wero = smoothstep(HU_FLING, HU_CLEAR, t_35);
    float _e366 = wall;
    float _e371 = nz;
    float _e379 = body;
    float rawn = (max(((_e366 + ((1.2 + (2.5 * wero)) * (_e371 - 0.5))) - (wero * 9.0)), _e379) - (6.0 * (1.0 - smoothstep(0.0, 1.5, t_35))));
    float _e391 = nz;
    float raw = ((rawn + ((_e115 * 1.6) * (_e391 - 0.5))) - (9.0 * clear));
    if ((r_27 < (er - 2.0))) {
        local_59 = (_e11 > 0.5);
    } else {
        local_59 = false;
    }
    bool _e418 = local_59;
    o_4.raw = (_e418 ? min((rawn * 0.4), ((-0.06 * (er - r_27)) - 0.05)) : (rawn * 0.4));
    float _e422 = hu_gone(_e26.n, _e26.cov, t_35);
    o_4.d = (clamp(raw, 0.0, 1.0) * _e422);
    float _e428 = o_4.raw;
    o_4.raw = mix(-3.0, _e428, clamp((_e422 * 4.0), 0.0, 1.0));
    o_4.soft = max(_e115, (1.0 - _e422));
    float _e439 = wall;
    float _e445 = body;
    float _e446 = wall;
    o_4.wall = (clamp(((_e439 * 0.6) + 0.3), 0.0, 1.0) * step(_e445, _e446));
    o_4.arm = ((bands_1 * (1.0 - cdo)) * smoothstep(0.55, 0.95, arm));
    float _e458 = wtop;
    float _e459 = body;
    float _e460 = wall;
    o_4.top = max(Te, (_e458 * step(_e459, _e460)));
    o_4.clear = clear;
    float _e466 = win;
    o_4.face = _e466;
    HuDen _e467 = o_4;
    return _e467;
}

float hu_eyelit(vec3 q_7, float r_17, float win_1, float wtop_1, vec3 L_1, float t_36) {
    float lh = length(L_1.xz);
    if ((L_1.y <= 0.0)) {
        return 0.0;
    }
    if ((lh < 0.001)) {
        return exp((-0.07 * max((r_17 - win_1), 0.0)));
    }
    vec2 Lh = (L_1.xz / vec2(lh));
    float tn_2 = (L_1.y / lh);
    float b_17 = dot(q_7.xz, Lh);
    float c_31 = ((r_17 * r_17) - (win_1 * win_1));
    float disc_1 = ((b_17 * b_17) - c_31);
    if ((disc_1 <= 0.0)) {
        return 0.0;
    }
    float sq_1 = sqrt(disc_1);
    float s_in = max((-(b_17) - sq_1), 0.0);
    float y1_ = (q_7.y + ((-(b_17) + sq_1) * tn_2));
    float _e45 = hu_flare(y1_, t_36);
    float _e47 = hu_flare(q_7.y, t_36);
    float w1_ = (win_1 + (0.5 * (_e45 - _e47)));
    float disc1_ = ((b_17 * b_17) - ((r_17 * r_17) - (w1_ * w1_)));
    float s_out = (-(b_17) + sqrt(max(disc1_, 0.0)));
    if ((s_out <= 0.0)) {
        return 0.0;
    }
    return (smoothstep((wtop_1 - 110.0), (wtop_1 - 20.0), (q_7.y + (s_out * tn_2))) * exp((-0.07 * s_in)));
}

vec2 hu_dust(vec3 q_8, float t_37, float St_11, float g) {
    float dust = 0.0;
    float r_28 = length(q_8.xz);
    float _e9 = hu_ring_on(clamp(r_28, HU_R_IN, 160.0), t_37);
    float sf = (t_37 - HU_FLING);
    float land_1 = (((smoothstep(0.8, 2.2, sf) * (1.0 - smoothstep(7.0, 12.0, sf))) * smoothstep(HU_RING0_, 45.0, r_28)) * (1.0 - smoothstep((60.0 + (22.0 * sf)), (100.0 + (24.0 * sf)), r_28)));
    if (((_e9 + land_1) < 0.01)) {
        return vec2(0.0);
    }
    float yr_1 = (q_8.y - g);
    float _e48 = hu_omega(max(r_28, 30.0));
    vec2 _e53 = rot2_(q_8.xz, (((1.0 * _e48) * St_11) * 0.9));
    float _e66 = gnoise3_(vec3((_e53.x * 0.0625), ((yr_1 * 0.09090909) - (t_37 * 0.5)), (_e53.y * 0.0625)));
    float hgt = (8.0 + (34.0 * (1.0 - smoothstep(70.0, 190.0, r_28))));
    float foot = (((smoothstep(30.0, 44.0, r_28) * (1.0 - smoothstep(110.0, 200.0, r_28))) * (1.0 - smoothstep((0.25 * hgt), hgt, yr_1))) * smoothstep(-3.0, 1.0, yr_1));
    float _e95 = hu_spin(t_37);
    float _e102 = hu_shape(r_28);
    dust = ((((_e9 * _e95) * foot) * smoothstep(0.45, 0.8, _e66)) * (0.4 + (1.4 * _e102)));
    float _e109 = dust;
    dust = (_e109 + ((((land_1 * (1.0 - smoothstep(2.0, (6.0 + (2.0 * sf)), yr_1))) * smoothstep(-3.0, 0.5, yr_1)) * smoothstep(0.4, 0.75, _e66)) * 0.9));
    float _e130 = hu_flare(yr_1, t_37);
    float rf_1 = (r_28 - _e130);
    float _e132 = hu_ring_rise(rf_1);
    float _e135 = hu_spin_int(min(t_37, HU_FLING));
    float _e139 = hu_front(clamp(rf_1, HU_R_IN, 160.0));
    float _e140 = hu_spin_int(_e139);
    float fill = (_e132 * (_e135 - _e140));
    float _e143 = hu_ring_h(rf_1);
    float rh = min(_e143, (max(fill, 0.0) + 6.0));
    float _e169 = hu_ring_dens(rf_1);
    float haze_1 = ((((((_e9 * smoothstep(HU_RING0_, 38.0, rf_1)) * (1.0 - smoothstep(150.0, 165.0, rf_1))) * smoothstep(-2.0, 2.0, yr_1)) * (1.0 - smoothstep((0.6 * rh), rh, yr_1))) * _e169) * (0.6 + (0.8 * _e66)));
    float _e176 = dust;
    return vec2(_e176, haze_1);
}

float hu_flash_rate(float t_38) {
    vec2 k_10[10] = vec2[10](vec2(11.0, 0.0), vec2(15.0, 1.0), vec2(18.0, 4.0), vec2(27.0, 3.2), vec2(32.0, 1.3), vec2(41.0, 1.5), vec2(44.5, 3.6), vec2(47.0, 1.2), vec2(52.0, 0.4), vec2(55.0, 0.0));
    int i_19 = 0;
    float _e35 = k_10[0].x;
    if ((t_38 <= _e35)) {
        return 0.0;
    }
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e62 = i_19;
            i_19 = (_e62 + 1);
        }
        loop_init_8 = false;
        int _e40 = i_19;
        if ((_e40 < 9)) {
        } else {
            break;
        }
        {
            int _e43 = i_19;
            vec2 a_30 = k_10[_e43];
            int _e46 = i_19;
            vec2 b_18 = k_10[(_e46 + 1)];
            if ((t_38 <= b_18.x)) {
                return mix(a_30.y, b_18.y, ((t_38 - a_30.x) / (b_18.x - a_30.x)));
            }
        }
    }
    return 0.0;
}

float hu_stroke(float a_10, uint n_3) {
    bool local_60 = false;
    float s_4 = 0.0;
    float ts = 0.0;
    uint k_11 = 0u;
    if (!((a_10 < 0.0))) {
        local_60 = (a_10 > 0.6);
    } else {
        local_60 = true;
    }
    bool _e10 = local_60;
    if (_e10) {
        return 0.0;
    }
    uint count = (1u + (n_3 % 4u));
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            uint _e68 = k_11;
            k_11 = (_e68 + 1u);
        }
        loop_init_9 = false;
        uint _e22 = k_11;
        if ((_e22 <= count)) {
        } else {
            break;
        }
        {
            uint _e26 = k_11;
            uint _e28 = pcg(((n_3 * 13u) + _e26));
            float h_12 = (float((_e28 & 1023u)) / 1023.0);
            float _e34 = ts;
            uint _e39 = k_11;
            ts = (_e34 + ((_e39 == 0u) ? 0.0 : (0.04 + (0.09 * h_12))));
            float _e45 = s_4;
            uint _e50 = k_11;
            float _e55 = ts;
            float _e64 = ts;
            s_4 = (_e45 + ((((_e50 == 0u) ? 1.0 : (0.5 + (0.4 * h_12))) * exp((-(max((a_10 - _e55), 0.0)) / 0.04))) * step(_e64, a_10)));
        }
    }
    float _e71 = s_4;
    return ((_e71 + (0.08 * exp((-(a_10) / 0.25)))) * (1.0 - smoothstep(0.45, 0.6, a_10)));
}

float hu_flick(float a_11, uint n_4, uint k_12) {
    uint _e14 = pcg((((n_4 * 31u) + (k_12 * 7u)) + uint((max(a_11, 0.0) * 30.0))));
    return (float((_e14 & 1023u)) / 1023.0);
}

float hu_beam_k(float a_12, uint n_5) {
    float _e12 = hu_flick(a_12, n_5, 1u);
    return ((smoothstep(0.05, HU_LEAD, a_12) * (1.0 - smoothstep(0.19, 0.27, a_12))) * (0.88 + (0.12 * _e12)));
}

float hu_lead_k(float a_13, uint n_6) {
    if ((a_13 < HU_LEAD)) {
        float _e5 = hu_flick(a_13, n_6, 2u);
        return (0.55 + (0.45 * _e5));
    }
    float r0_6 = (0.28 + ((0.05 * float((n_6 & 7u))) / 7.0));
    float r1_1 = (0.35 + ((0.05 * float(((n_6 >> 3u) & 7u))) / 7.0));
    return (0.8 * ((step(r0_6, a_13) * step(a_13, (r0_6 + 0.034))) + ((0.7 * step(r1_1, a_13)) * step(a_13, (r1_1 + 0.018)))));
}

float hu_bolt_stroke(float a_14, uint n_7) {
    bool local_61 = false;
    if (!((a_14 < 0.0))) {
        local_61 = (a_14 > HU_BOLT_END);
    } else {
        local_61 = true;
    }
    bool _e10 = local_61;
    if (_e10) {
        return 0.0;
    }
    float _e12 = hu_beam_k(a_14, n_7);
    float _e13 = hu_lead_k(a_14, n_7);
    return ((max(_e12, (0.6 * _e13)) + (0.12 * exp((-(a_14) / 0.15)))) * (1.0 - smoothstep(0.36, HU_BOLT_END, a_14)));
}

HuFlash hu_flashes(float t_39, uint seed_23) {
    HuFlash f_2 = HuFlash(vec4[3](vec4(0.0), vec4(0.0), vec4(0.0)), vec4[3](vec4(0.0), vec4(0.0), vec4(0.0)), vec3(0.0), uvec3(0u));
    int j_1 = 0;
    bool local_62 = false;
    bool local_63 = false;
    f_2.a = vec3(0.0);
    f_2.n = uvec3(0u);
    int s0_1 = int(floor((t_39 / HU_SLOT)));
    uint _e15 = pcg((seed_23 ^ 31249u));
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            int _e225 = j_1;
            j_1 = (_e225 + 1);
        }
        loop_init_10 = false;
        int _e18 = j_1;
        if ((_e18 < 3)) {
        } else {
            break;
        }
        {
            int _e22 = j_1;
            f_2.p[_e22] = vec4(0.0);
            int _e27 = j_1;
            f_2.b[_e27] = vec4(0.0);
            int _e31 = j_1;
            int s_22 = (s0_1 - _e31);
            float ts_3 = (float(s_22) * HU_SLOT);
            float _e36 = hu_flash_rate(ts_3);
            if (!((s_22 < 0))) {
                local_62 = (_e36 <= 0.0);
            } else {
                local_62 = true;
            }
            bool _e45 = local_62;
            if (_e45) {
                continue;
            }
            uint _e50 = pcg(((uint(s_22) * 2654435761u) ^ _e15));
            if (((float((_e50 & 65535u)) / 65535.0) >= (_e36 * HU_SLOT))) {
                continue;
            }
            uint _e59 = pcg(_e50);
            uint _e60 = pcg(_e59);
            uint _e61 = pcg(_e60);
            vec4 u_20 = (vec4(float((_e59 & 65535u)), float((_e59 >> 16u)), float((_e60 & 65535u)), float((_e60 >> 16u))) / vec4(65535.0));
            vec2 w_8 = (vec2(float((_e61 & 65535u)), float((_e61 >> 16u))) / vec2(65535.0));
            float age = (t_39 - (ts_3 + ((HU_SLOT * float((_e50 >> 16u))) / 65535.0)));
            if ((u_20.y >= 0.2)) {
                local_63 = (w_8.x < 0.36);
            } else {
                local_63 = false;
            }
            bool bolt = local_63;
            float _e109 = hu_stroke(age, (_e50 >> 3u));
            float _e112 = hu_bolt_stroke(age, (_e50 >> 3u));
            float br = (bolt ? _e112 : _e109);
            if ((br <= 0.0)) {
                continue;
            }
            int _e117 = j_1;
            f_2.a[_e117] = age;
            int _e120 = j_1;
            f_2.n[_e120] = (_e50 >> 3u);
            float ang_6 = (TAU * u_20.x);
            vec2 dir_2 = vec2(cos(ang_6), sin(ang_6));
            if ((u_20.y < 0.2)) {
                float r_29 = (280.0 + (900.0 * u_20.z));
                int _e139 = j_1;
                f_2.p[_e139] = vec4((dir_2.x * r_29), (110.0 + (80.0 * u_20.w)), (dir_2.y * r_29), (0.6 * br));
                continue;
            }
            if ((w_8.x < 0.36)) {
                float y_8 = (70.0 + (90.0 * u_20.z));
                float _e161 = hu_wall_out(y_8, t_39);
                float r_30 = (_e161 - 6.0);
                int _e165 = j_1;
                f_2.p[_e165] = vec4((dir_2.x * r_30), y_8, (dir_2.y * r_30), (br * 0.6));
                float fa_1 = (ang_6 + (-0.15 * (w_8.y - 0.3)));
                float _e181 = hu_wall_out(0.0, t_39);
                float fr_1 = ((_e181 + 6.0) + (55.0 * fract(((w_8.x * 2.77) + w_8.y))));
                vec2 fp = (vec2(cos(fa_1), sin(fa_1)) * fr_1);
                int _e198 = j_1;
                float _e201 = hu_ground(fp);
                f_2.b[_e198] = vec4(fp.x, _e201, fp.y, 1.0);
                continue;
            }
            float y_9 = (90.0 + (250.0 * u_20.z));
            float _e210 = hu_wall_in(y_9, t_39);
            float r_31 = ((_e210 + 12.0) + (26.0 * u_20.w));
            int _e218 = j_1;
            f_2.p[_e218] = vec4((dir_2.x * r_31), y_9, (dir_2.y * r_31), br);
        }
    }
    HuFlash _e228 = f_2;
    return _e228;
}

float hu_flash_at(HuFlash fl, vec3 q_9) {
    float e = 0.0;
    int j_2 = 0;
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e61 = j_2;
            j_2 = (_e61 + 1);
        }
        loop_init_11 = false;
        int _e6 = j_2;
        if ((_e6 < 3)) {
        } else {
            break;
        }
        {
            int _e10 = j_2;
            vec4 f_12 = fl.p[_e10];
            if ((f_12.w > 0.001)) {
                vec3 d_14 = (q_9 - f_12.xyz);
                float _e17 = e;
                e = (_e17 + (f_12.w / (1.0 + (dot(d_14, d_14) * 0.00022222222))));
            }
            int _e27 = j_2;
            vec4 b_19 = fl.b[_e27];
            if ((b_19.w > 0.5)) {
                int _e33 = j_2;
                int _e36 = j_2;
                float _e38 = hu_beam_k(fl.a[_e33], fl.n[_e36]);
                int _e40 = j_2;
                int _e43 = j_2;
                float _e45 = hu_lead_k(fl.a[_e40], fl.n[_e43]);
                float k_18 = (_e38 + (0.4 * _e45));
                vec3 d_15 = (q_9 - b_19.xyz);
                float _e51 = e;
                e = (_e51 + ((2.4 * k_18) / (1.0 + (dot(d_15, d_15) * 0.0014285714))));
            }
        }
    }
    float _e64 = e;
    return _e64;
}

float hu_lin(float x_7, float s_5) {
    float i_32 = floor(x_7);
    float _e4 = fh21_(vec2(i_32, s_5));
    float _e8 = fh21_(vec2((i_32 + 1.0), s_5));
    return ((mix(_e4, _e8, (x_7 - i_32)) * 2.0) - 1.0);
}

float hu_kink(float u_8, float s_6, float fq) {
    float v_13 = (u_8 * fq);
    float _e6 = hu_lin((v_13 * 4.0), s_6);
    float _e13 = hu_lin((v_13 * 11.0), (s_6 + 1.7));
    float _e21 = hu_lin((v_13 * 29.0), (s_6 + 3.1));
    float _e29 = hu_lin((v_13 * 70.0), (s_6 + 5.3));
    return (((((0.11 * _e6) + (0.05 * _e13)) + (0.024 * _e21)) + (0.011 * _e29)) / sqrt(fq));
}

vec3 hu_channel(vec2 px_2, vec2 sa, vec2 sb, float s_7, float w_3, bool pin, float fq_1, float jag) {
    vec2 ab_3 = (sb - sa);
    float L_4 = max(length(ab_3), 1.0);
    vec2 dir_3 = (ab_3 / vec2(L_4));
    vec2 nrm_1 = vec2(-(dir_3.y), dir_3.x);
    vec2 ap_1 = (px_2 - sa);
    float u_21 = clamp((dot(ap_1, dir_3) / L_4), 0.0, 1.0);
    float env = ((pin ? (sqrt(max((1.0 - u_21), 0.0)) * 1.15) : 1.0) * smoothstep(0.0, 0.04, u_21));
    float _e37 = hu_kink(u_21, s_7, fq_1);
    float k0_ = ((_e37 * env) * jag);
    float _e42 = hu_kink((u_21 + 0.002), s_7, fq_1);
    float k1_ = ((_e42 * env) * jag);
    float slope = ((k1_ - k0_) / 0.002);
    float off_2 = ((dot(ap_1, nrm_1) - (k0_ * L_4)) / sqrt((1.0 + (slope * slope))));
    float d_16 = length(vec2(off_2, (dot(ap_1, dir_3) - (u_21 * L_4))));
    float g_4 = (1.0 / (1.0 + pow((d_16 / (w_3 * 9.0)), 2.0)));
    return vec3(exp(-(pow((d_16 / w_3), 2.0))), (g_4 * g_4), u_21);
}

vec2 hu_bolt(vec2 px_3, vec3 a_15, vec3 b_5, float seed_24, float near, float ct, float ca) {
    bool local_64 = false;
    float core = 0.0;
    float glow = 0.0;
    int k_13 = 0;
    vec3 _e7 = project_rel(a_15);
    vec3 _e8 = project_rel(b_5);
    if (!((_e7.z < 0.0))) {
        local_64 = (_e8.z < 0.0);
    } else {
        local_64 = true;
    }
    bool _e19 = local_64;
    if (_e19) {
        return vec2(0.0);
    }
    vec4 _e24 = _group_0_binding_4_fs.resolution;
    vec2 res = _e24.xy;
    vec2 sa_1 = (_e7.xy * res);
    vec2 sb_1 = (_e8.xy * res);
    vec2 ab_4 = (sb_1 - sa_1);
    float L_5 = max(length(ab_4), 1.0);
    float la = length(a_15);
    float lb = length(b_5);
    float _e40 = _group_0_binding_4_fs.view_params.w;
    float focal = (res.y / (2.0 * tan((_e40 * 0.5))));
    float w_9 = clamp(((0.5 * focal) / (0.5 * (la + lb))), 0.7, 4.0);
    float u0_ = clamp((dot((px_3 - sa_1), ab_4) / (L_5 * L_5)), 0.0, 1.0);
    if ((length((px_3 - (sa_1 + (ab_4 * u0_)))) > ((0.45 * L_5) + (40.0 * w_9)))) {
        return vec2(0.0);
    }
    float fq_2 = max((length((a_15 - b_5)) / 100.0), 1.0);
    vec3 _e81 = hu_channel(px_3, sa_1, sb_1, seed_24, w_9, true, fq_2, 1.35);
    float dm = mix(la, lb, _e81.z);
    float seen = (((near > (dm - 3.0)) ? 1.0 : 0.0) * ((dm > ct) ? ca : 1.0));
    core = (_e81.x * seen);
    glow = (_e81.y * seen);
    vec2 dir_4 = (ab_4 / vec2(L_5));
    vec2 nrm_2 = vec2(-(dir_4.y), dir_4.x);
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e213 = k_13;
            k_13 = (_e213 + 1);
        }
        loop_init_12 = false;
        int _e108 = k_13;
        if ((_e108 < 3)) {
        } else {
            break;
        }
        {
            int _e111 = k_13;
            float fk = float(_e111);
            float u_22 = (0.15 + (0.55 * fract(((seed_24 * 0.618) + (fk * 0.377)))));
            float _e125 = hu_kink(u_22, seed_24, fq_2);
            vec2 root = ((sa_1 + (ab_4 * u_22)) + (((((nrm_2 * _e125) * sqrt((1.0 - u_22))) * 1.15) * 1.35) * L_5));
            float side = ((fract(((seed_24 * 0.71) + (fk * 0.53))) > 0.5) ? 1.0 : -1.0);
            vec2 bdir = normalize((dir_4 + ((nrm_2 * side) * (0.55 + (0.6 * fract(((seed_24 * 1.3) + (fk * 0.7))))))));
            vec3 _e184 = hu_channel(px_3, root, (root + ((bdir * L_5) * (0.16 + (0.26 * fract(((seed_24 * 0.9) + (fk * 0.77))))))), ((seed_24 + 7.0) + (fk * 3.3)), (w_9 * 0.6), false, fq_2, 1.6);
            float fs = ((((near > (mix(la, lb, u_22) - 3.0)) ? 1.0 : 0.0) * ((mix(la, lb, u_22) > ct) ? ca : 1.0)) * pow((1.0 - _e184.z), 1.6));
            float _e203 = core;
            core = (_e203 + (_e184.x * fs));
            float _e207 = glow;
            glow = (_e207 + ((_e184.y * fs) * 0.7));
        }
    }
    float _e216 = core;
    float _e217 = glow;
    return vec2(_e216, _e217);
}

vec2 hu_beam(vec2 px_4, vec3 a_16, vec3 b_6, float seed_25, float ue, float near_1, float ct_1, float ca_1) {
    bool local_65 = false;
    bool local_66 = false;
    vec3 _e8 = project_rel(a_16);
    vec3 _e9 = project_rel(b_6);
    if (!((_e8.z < 0.0))) {
        local_65 = (_e9.z < 0.0);
    } else {
        local_65 = true;
    }
    bool _e20 = local_65;
    if (!(_e20)) {
        local_66 = (ue <= 0.01);
    } else {
        local_66 = true;
    }
    bool _e27 = local_66;
    if (_e27) {
        return vec2(0.0);
    }
    vec4 _e32 = _group_0_binding_4_fs.resolution;
    vec2 res_1 = _e32.xy;
    vec2 sa_2 = (_e8.xy * res_1);
    vec2 sb_2 = (_e9.xy * res_1);
    vec2 ab_5 = (sb_2 - sa_2);
    float L_6 = max(length(ab_5), 1.0);
    vec2 dir_5 = (ab_5 / vec2(L_6));
    vec2 nrm_3 = vec2(-(dir_5.y), dir_5.x);
    float la_1 = length(a_16);
    float lb_1 = length(b_6);
    float _e54 = _group_0_binding_4_fs.view_params.w;
    float focal_1 = (res_1.y / (2.0 * tan((_e54 * 0.5))));
    vec2 ap_2 = (px_4 - sa_2);
    float u_23 = clamp((dot(ap_2, dir_5) / L_6), 0.0, 1.0);
    float dm_1 = mix(la_1, lb_1, u_23);
    float wc = max(((HU_BEAM_R * focal_1) / max(dm_1, 1.0)), 1.2);
    float off0_ = dot(ap_2, nrm_3);
    if ((abs(off0_) > ((0.12 * L_6) + (14.0 * wc)))) {
        return vec2(0.0);
    }
    float _e87 = hu_lin((u_23 * 3.0), seed_25);
    float _e94 = hu_lin((u_23 * 8.0), (seed_25 + 1.7));
    float wave = ((((0.03 * _e87) + (0.015 * _e94)) * L_6) * smoothstep(0.0, 0.05, u_23));
    float along_1 = (dot(ap_2, dir_5) - (u_23 * L_6));
    float d_17 = length(vec2((off0_ - wave), along_1));
    float taper = (sqrt(clamp(((ue - u_23) / 0.18), 0.0, 1.0)) * smoothstep(0.0, 0.03, u_23));
    float r_32 = (wc * taper);
    float seen_1 = ((((near_1 > (dm_1 - 3.0)) ? 1.0 : 0.0) * ((dm_1 > ct_1) ? ca_1 : 1.0)) * step(u_23, ue));
    float core_2 = (exp(-(pow((d_17 / max((r_32 * 0.7), 0.6)), 2.0))) * step(0.001, taper));
    float halo = ((1.0 / (1.0 + pow((d_17 / max((r_32 * 2.2), 1.0)), 2.0))) * taper);
    return (vec2(core_2, (halo * halo)) * seen_1);
}

HuVol hu_volume(vec3 rd_8, float len_1, float dlen, vec3 C_5, float t_40, float St_12, float j_3, vec3 L_2, vec3 amb0_, vec3 sunc0_, vec4 flv, bool fine) {
    vec4 acc_1 = vec4(0.0, 0.0, 0.0, 1.0);
    float tmid = 0.0;
    float wmid = 0.0;
    vec3 lc = vec3(0.0);
    float t0_1 = 0.0;
    float t1_1 = 0.0;
    bool local_67 = false;
    bool local_68 = false;
    bool local_69 = false;
    float dt = 0.0;
    float tt_1 = 0.0;
    int i_20 = 0;
    bool local_70 = false;
    bool local_71 = false;
    float sun_t = 0.0;
    bool local_72 = false;
    vec3 c_15 = vec3(0.0);
    float r0_3 = 0.0;
    float r1_ = 0.0;
    bool local_73 = false;
    float tr = 1.0;
    vec3 cr = vec3(0.0);
    int i_21 = 0;
    float fall = 0.0;
    float den = 0.0;
    bool local_74 = false;
    bool local_75 = false;
    bool local_76 = false;
    bool local_77 = false;
    float d0_ = 0.0;
    float d1_ = 0.0;
    vec4 da = vec4(0.0, 0.0, 0.0, 1.0);
    float dtm = 0.0;
    int i_22 = 0;
    bool local_78 = false;
    HuVol v_8 = HuVol(vec4(0.0), 0.0, vec3(0.0));
    vec3 o_10 = -(C_5);
    float _e26 = hu_form(t_40);
    float _e27 = hu_fade(t_40);
    float _e28 = hu_eye(t_40);
    vec3 amb_1 = (amb0_ * mix(1.0, 0.6, _e26));
    vec3 sunc_1 = (sunc0_ * mix(1.0, 0.55, _e26));
    float qa_1 = dot(rd_8.xz, rd_8.xz);
    float qb_2 = dot(o_10.xz, rd_8.xz);
    float _e43 = hu_wall_top(t_40);
    float _e44 = hu_deck_r(t_40);
    float reach = (_e44 + 60.0);
    t1_1 = dlen;
    if ((abs(rd_8.y) > 1e-5)) {
        float ta_3 = ((-6.0 - o_10.y) / rd_8.y);
        float tb_3 = ((HU_YHI - o_10.y) / rd_8.y);
        float _e64 = t0_1;
        t0_1 = max(_e64, min(ta_3, tb_3));
        float _e67 = t1_1;
        t1_1 = min(_e67, max(ta_3, tb_3));
    } else {
        if (!((o_10.y < -6.0))) {
            local_67 = (o_10.y > HU_YHI);
        } else {
            local_67 = true;
        }
        bool _e78 = local_67;
        if (_e78) {
            t1_1 = -1.0;
        }
    }
    float qc_1 = (dot(o_10.xz, o_10.xz) - (reach * reach));
    float disc_2 = ((qb_2 * qb_2) - (qa_1 * qc_1));
    if (!((disc_2 <= 0.0))) {
        local_68 = (qa_1 < 1e-8);
    } else {
        local_68 = true;
    }
    bool _e96 = local_68;
    if (_e96) {
        if ((qc_1 > 0.0)) {
            t1_1 = -1.0;
        }
    } else {
        float sq_2 = sqrt(disc_2);
        float _e101 = t0_1;
        t0_1 = max(_e101, ((-(qb_2) - sq_2) / qa_1));
        float _e106 = t1_1;
        t1_1 = min(_e106, ((-(qb_2) + sq_2) / qa_1));
    }
    float ly_1 = max(L_2.y, 0.12);
    vec3 flc = vec3(2.0279999, 2.158, 2.6);
    float _e118 = t1_1;
    float _e119 = t0_1;
    float span = (_e118 - _e119);
    float _e121 = t1_1;
    t1_1 = min(_e121, len_1);
    float _e123 = t1_1;
    float _e124 = t0_1;
    if ((_e123 > _e124)) {
        local_69 = ((_e26 * _e27) > 0.001);
    } else {
        local_69 = false;
    }
    bool _e132 = local_69;
    if (_e132) {
        int n_12 = (fine ? 56 : 40);
        float dt0_ = clamp((span / float(n_12)), 3.0, 30.0);
        dt = dt0_;
        float _e142 = t0_1;
        float _e143 = dt;
        tt_1 = (_e142 + (min(_e143, 8.0) * j_3));
        bool loop_init_13 = true;
        while(true) {
            if (!loop_init_13) {
                int _e502 = i_20;
                i_20 = (_e502 + 1);
            }
            loop_init_13 = false;
            int _e151 = i_20;
            if ((_e151 < 96)) {
            } else {
                break;
            }
            {
                float _e154 = tt_1;
                float _e155 = t1_1;
                if (!((_e154 > _e155))) {
                    float _e161 = acc_1.w;
                    local_70 = (_e161 < 0.05);
                } else {
                    local_70 = true;
                }
                bool _e165 = local_70;
                if (_e165) {
                    break;
                }
                float _e166 = tt_1;
                vec3 q_17 = (o_10 + (rd_8 * _e166));
                if (fine) {
                    float _e172 = acc_1.w;
                    local_71 = (_e172 > 0.25);
                } else {
                    local_71 = false;
                }
                bool _e176 = local_71;
                HuDen _e180 = hu_den(q_17, t_40, St_12, (_e176 ? 2 : 1));
                float r_33 = length(q_17.xz);
                float win_2 = _e180.face;
                float _e184 = tt_1;
                float lod_1 = max(dt0_, (0.006 * _e184));
                if ((_e180.d > 0.004)) {
                    float dv = ((max((_e180.top - q_17.y), 0.0) + 2.0) / ly_1);
                    sun_t = ((0.72 * exp((-0.035 * dv))) + (0.28 * exp((-0.005 * dv))));
                    float face_2 = (_e28 * (1.0 - smoothstep(win_2, (win_2 + 22.0), r_33)));
                    if ((face_2 > 0.01)) {
                        float _e219 = sun_t;
                        float _e220 = hu_eyelit(q_17, r_33, win_2, _e43, L_2, t_40);
                        sun_t = max(_e219, (_e220 * _e28));
                    }
                    float _e224 = hu_wall_out(q_17.y, t_40);
                    float fs_1 = (dot(q_17.xz, L_2.xz) / max((r_33 * length(L_2.xz)), 0.001));
                    float moat = max(((240.0 + (0.16 * q_17.y)) - r_33), 0.0);
                    float _e242 = hu_inten(t_40);
                    float ml = ((((_e242 * smoothstep(0.0, 0.5, fs_1)) * exp((-0.06 * max((_e224 - r_33), 0.0)))) * smoothstep((_e224 - 60.0), (_e224 - 10.0), r_33)) * smoothstep((_e43 - 120.0), (_e43 - 30.0), (q_17.y + ((moat * L_2.y) / max(length(L_2.xz), 0.05)))));
                    float _e275 = sun_t;
                    sun_t = max(_e275, ((0.85 * ml) * smoothstep(30.0, 170.0, q_17.y)));
                    float _e284 = sun_t;
                    if ((_e284 > 0.12)) {
                        float _e290 = acc_1.w;
                        local_72 = (_e290 > 0.3);
                    } else {
                        local_72 = false;
                    }
                    bool _e294 = local_72;
                    if (_e294) {
                        float _e295 = sun_t;
                        HuDen _e300 = hu_den((q_17 + (L_2 * 7.0)), t_40, St_12, 0);
                        sun_t = (_e295 * (0.35 + (0.65 * exp((-1.6 * _e300.d)))));
                    }
                    float deep = max((_e180.top - q_17.y), 0.0);
                    float ak = (mix(0.3, 1.0, exp((-(deep) / 90.0))) + (0.45 * face_2));
                    vec3 alb = mix(vec3(0.92, 0.93, 0.95), vec3(0.4, 0.42, 0.45), max((_e180.arm * 0.7), (((_e180.wall * (1.0 - smoothstep(0.0, 140.0, q_17.y))) * 0.8) * (1.0 - face_2))));
                    float _e354 = sun_t;
                    c_15 = (alb * (((amb0_ * ak) * 1.25) + (sunc0_ * ((_e354 * 1.4) + ((0.12 * face_2) * smoothstep(0.0, 0.4, L_2.y))))));
                    if ((flv.w > 0.001)) {
                        vec3 fd = (q_17 - flv.xyz);
                        vec3 _e374 = c_15;
                        c_15 = (_e374 + (((flc * flv.w) / vec3((1.0 + (dot(fd, fd) * 0.00022222222)))) * mix(1.0, 0.35, exp((-(deep) / 60.0)))));
                    }
                    float _e399 = dt;
                    float ext = ((_e180.d * mix(0.35, 0.09, _e180.soft)) * _e399);
                    float al_1 = (1.0 - exp(-(ext)));
                    vec3 _e405 = c_15;
                    hu_over(acc_1, _e405, al_1);
                    vec3 _e406 = c_15;
                    lc = _e406;
                    float _e407 = tmid;
                    float _e409 = acc_1.w;
                    float _e411 = tt_1;
                    tmid = (_e407 + ((_e409 * al_1) * _e411));
                    float _e414 = wmid;
                    float _e416 = acc_1.w;
                    wmid = (_e414 + (_e416 * al_1));
                    float _e419 = tt_1;
                    int _e427 = i_20;
                    float _e439 = acc_1.w;
                    dt = ((min(lod_1, (4.0 + (0.004 * _e419))) * (0.6 + (0.8 * fract(((j_3 * 3.17) + (float(_e427) * 0.618)))))) * ((_e439 < 0.3) ? 2.0 : 1.0));
                } else {
                    float _e450 = tt_1;
                    int _e460 = i_20;
                    dt = (clamp((-(_e180.raw) * 10.0), (2.0 + (0.002 * _e450)), (lod_1 * 3.5)) * (0.65 + (0.7 * fract(((j_3 * 7.31) + (float(_e460) * 0.618))))));
                }
                if ((_e180.clear > 0.5)) {
                    float _e477 = hu_eyelit(q_17, r_33, max(win_2, (r_33 + 1.0)), _e43, L_2, t_40);
                    float _e478 = dt;
                    float hz = (((1.0 - exp((-0.0007 * _e478))) * _e180.clear) * (0.3 + (0.7 * _e477)));
                    hu_over(acc_1, ((sunc0_ * (0.15 + (0.8 * _e477))) + (amb0_ * 0.5)), hz);
                }
                float _e499 = tt_1;
                float _e500 = dt;
                tt_1 = (_e499 + _e500);
            }
        }
    }
    float _e505 = hu_rain(t_40);
    float rk = (_e505 * _e27);
    if ((rk > 0.001)) {
        float _e509 = hu_deck_r(t_40);
        float rr_1 = (_e509 * 0.8);
        r1_ = len_1;
        if ((abs(rd_8.y) > 1e-5)) {
            float ta_4 = ((-8.0 - o_10.y) / rd_8.y);
            float tb_4 = ((98.0 - o_10.y) / rd_8.y);
            float _e529 = r0_3;
            r0_3 = max(_e529, min(ta_4, tb_4));
            float _e532 = r1_;
            r1_ = min(_e532, max(ta_4, tb_4));
        }
        float qc2_ = (dot(o_10.xz, o_10.xz) - (rr_1 * rr_1));
        float disc2_ = ((qb_2 * qb_2) - (qa_1 * qc2_));
        if ((disc2_ > 0.0)) {
            local_73 = (qa_1 > 1e-8);
        } else {
            local_73 = false;
        }
        bool _e550 = local_73;
        if (_e550) {
            float sq_3 = sqrt(disc2_);
            float _e552 = r0_3;
            r0_3 = max(_e552, ((-(qb_2) - sq_3) / qa_1));
            float _e557 = r1_;
            r1_ = min(_e557, ((-(qb_2) + sq_3) / qa_1));
        } else {
            if ((qc2_ > 0.0)) {
                r1_ = -1.0;
            }
        }
        float _e565 = r1_;
        float _e566 = r0_3;
        float _e570 = tmid;
        float _e571 = wmid;
        float _e575 = wmid;
        r1_ = min(min(_e565, (_e566 + 900.0)), ((_e575 > 0.05) ? (_e570 / max(_e571, 0.0001)) : 1000000000.0));
        float _e581 = r1_;
        float _e582 = r0_3;
        if ((_e581 > _e582)) {
            int nr = (fine ? 10 : 5);
            float _e587 = r1_;
            float _e588 = r0_3;
            float dtr = ((_e587 - _e588) / float(nr));
            bool loop_init_14 = true;
            while(true) {
                if (!loop_init_14) {
                    int _e740 = i_21;
                    i_21 = (_e740 + 1);
                }
                loop_init_14 = false;
                int _e599 = i_21;
                if ((_e599 < nr)) {
                } else {
                    break;
                }
                {
                    float _e601 = r0_3;
                    int _e602 = i_21;
                    float tt_2 = (_e601 + ((float(_e602) + j_3) * dtr));
                    vec3 q_18 = (o_10 + (rd_8 * tt_2));
                    float r_34 = length(q_18.xz);
                    float _e612 = hu_arm_turn(St_12);
                    vec2 _e620 = rot2_(q_18.xz, (-(_e612) - ((0.004 * q_18.y) * HU_SPIN)));
                    vec2 _e621 = hu_arm(_e620, r_34, t_40);
                    float arm_1 = _e621.x;
                    float _e633 = gnoise3_(vec3((_e620.x * 0.033333335), (q_18.y * 0.008333334), (_e620.y * 0.033333335)));
                    fall = 0.6;
                    if (fine) {
                        float _e650 = vnoise(vec2(((_e620.x * 0.25) + (_e620.y * 0.2)), ((q_18.y + (40.0 * t_40)) * 0.03846154)));
                        fall = _e650;
                    }
                    float _e659 = hu_wall_out(q_18.y, t_40);
                    float _e663 = hu_wall_out(q_18.y, t_40);
                    float _e672 = fall;
                    den = ((((rk * mix(0.25, 1.0, smoothstep(0.4, 0.8, arm_1))) * smoothstep((_e659 - 20.0), (_e663 + 30.0), r_34)) * smoothstep(0.38, 0.62, _e633)) * (0.55 + (0.9 * smoothstep(0.45, 0.75, _e672))));
                    float _e682 = den;
                    den = (((_e682 * (1.0 - smoothstep((rr_1 * 0.75), rr_1, r_34))) * smoothstep(HU_R_EYE, 56.0, r_34)) * smoothstep(20.0, 90.0, tt_2));
                    float _e697 = den;
                    den = ((_e697 * smoothstep(-6.0, 4.0, q_18.y)) * (1.0 - smoothstep(HU_BASE, 96.0, q_18.y)));
                    float _e710 = den;
                    if ((_e710 > 0.001)) {
                        vec3 c_32 = (vec3(0.42, 0.45, 0.48) * ((amb_1 * 0.85) + (sunc_1 * 0.12)));
                        float _e723 = den;
                        float al_2 = (1.0 - exp(((-(_e723) * 0.04) * dtr)));
                        vec3 _e731 = cr;
                        float _e732 = tr;
                        cr = (_e731 + ((_e732 * al_2) * c_32));
                        float _e736 = tr;
                        tr = (_e736 * (1.0 - al_2));
                    }
                }
            }
            float _e743 = r1_;
            float _e744 = r0_3;
            float murk = exp((((-(max((_e743 - max(_e744, 40.0)), 0.0)) * 0.0018) * rk) * _e26));
            vec3 mc_1 = (vec3(0.4, 0.43, 0.46) * ((amb_1 * 0.9) + (sunc_1 * 0.1)));
            vec3 _e766 = cr;
            float _e767 = tr;
            cr = (_e766 + ((_e767 * (1.0 - murk)) * mc_1));
            float _e773 = tr;
            tr = (_e773 * murk);
            float _e775 = tr;
            float keep = max(_e775, 0.3);
            vec3 _e778 = cr;
            float _e782 = tr;
            cr = ((_e778 * (1.0 - keep)) / vec3(max((1.0 - _e782), 0.0001)));
            vec3 _e789 = cr;
            vec4 _e790 = acc_1;
            float _e795 = acc_1.w;
            acc_1 = vec4((_e789 + (keep * _e790.xyz)), (keep * _e795));
            float _e798 = tr;
            if ((_e798 < 0.98)) {
                float _e803 = wmid;
                local_74 = (_e803 < 0.001);
            } else {
                local_74 = false;
            }
            bool _e807 = local_74;
            if (_e807) {
                float _e808 = r0_3;
                float _e809 = r1_;
                tmid = (0.5 * (_e808 + _e809));
                wmid = 1.0;
            }
        }
    }
    float _e815 = hu_ring_on(HU_R_W, t_40);
    if (!((_e815 > 0.01))) {
        if ((t_40 > HU_FLING)) {
            local_76 = (t_40 < 58.0);
        } else {
            local_76 = false;
        }
        bool _e828 = local_76;
        local_75 = _e828;
    } else {
        local_75 = true;
    }
    bool _e830 = local_75;
    if (_e830) {
        float rd0_ = ((t_40 > HU_FLING) ? 330.0 : 230.0);
        float qc3_ = (dot(o_10.xz, o_10.xz) - (rd0_ * rd0_));
        float disc3_ = ((qb_2 * qb_2) - (qa_1 * qc3_));
        if ((disc3_ > 0.0)) {
            local_77 = (qa_1 > 1e-8);
        } else {
            local_77 = false;
        }
        bool _e851 = local_77;
        if (_e851) {
            float sq_4 = sqrt(disc3_);
            d0_ = max(((-(qb_2) - sq_4) / qa_1), 0.0);
            d1_ = min(((-(qb_2) + sq_4) / qa_1), len_1);
            if ((abs(rd_8.y) > 1e-5)) {
                float ta_5 = ((-50.0 - o_10.y) / rd_8.y);
                float tb_5 = ((250.0 - o_10.y) / rd_8.y);
                float _e878 = d0_;
                d0_ = max(_e878, min(ta_5, tb_5));
                float _e881 = d1_;
                d1_ = min(_e881, max(ta_5, tb_5));
            }
            float _e884 = d1_;
            float _e885 = d0_;
            if ((_e884 > _e885)) {
                int nd = (fine ? 24 : 16);
                float _e890 = d1_;
                float _e891 = d0_;
                float ddt = ((_e890 - _e891) / float(nd));
                float _e905 = hu_ground(vec2(0.0));
                bool loop_init_15 = true;
                while(true) {
                    if (!loop_init_15) {
                        int _e974 = i_22;
                        i_22 = (_e974 + 1);
                    }
                    loop_init_15 = false;
                    int _e908 = i_22;
                    if ((_e908 < nd)) {
                    } else {
                        break;
                    }
                    {
                        float _e910 = d0_;
                        int _e911 = i_22;
                        float tt_3 = (_e910 + ((float(_e911) + j_3) * ddt));
                        vec3 q_19 = (o_10 + (rd_8 * tt_3));
                        vec2 _e918 = hu_dust(q_19, t_40, St_12, _e905);
                        vec2 dd_1 = (_e918 * smoothstep(8.0, 50.0, tt_3));
                        if (((dd_1.x + dd_1.y) > 0.002)) {
                            vec3 c_33 = ((((vec3(0.3, 0.26, 0.21) * dd_1.x) + (vec3(0.12, 0.1, 0.085) * dd_1.y)) / vec3((dd_1.x + dd_1.y))) * ((amb_1 * 1.2) + (sunc_1 * 0.25)));
                            float al_3 = (1.0 - exp((-(((dd_1.x * 0.05) + (dd_1.y * 0.014))) * ddt)));
                            float _e964 = dtm;
                            float _e967 = da.w;
                            dtm = (_e964 + ((tt_3 * al_3) * _e967));
                            hu_over(da, c_33, al_3);
                            float _e971 = da.w;
                            if ((_e971 < 0.05)) {
                                break;
                            }
                        }
                    }
                }
                float _e978 = da.w;
                if ((_e978 < 0.999)) {
                    float _e981 = dtm;
                    float _e983 = da.w;
                    float dmid = (_e981 / max((1.0 - _e983), 0.001));
                    float _e989 = tmid;
                    float _e990 = wmid;
                    float cmid = (_e989 / max(_e990, 0.0001));
                    float _e994 = wmid;
                    if (!((_e994 < 0.001))) {
                        local_78 = (dmid < cmid);
                    } else {
                        local_78 = true;
                    }
                    bool _e1002 = local_78;
                    if (_e1002) {
                        vec4 _e1003 = da;
                        float _e1006 = da.w;
                        vec4 _e1007 = acc_1;
                        float _e1012 = da.w;
                        float _e1014 = acc_1.w;
                        acc_1 = vec4((_e1003.xyz + (_e1006 * _e1007.xyz)), (_e1012 * _e1014));
                    } else {
                        vec4 _e1017 = acc_1;
                        float _e1020 = acc_1.w;
                        vec4 _e1021 = da;
                        float _e1026 = da.w;
                        float _e1028 = acc_1.w;
                        acc_1 = vec4((_e1017.xyz + (_e1020 * _e1021.xyz)), (_e1026 * _e1028));
                    }
                }
            }
        }
    }
    vec4 _e1033 = acc_1;
    v_8.c = _e1033;
    float _e1035 = tmid;
    float _e1036 = wmid;
    float _e1040 = wmid;
    v_8.t = ((_e1040 > 0.0001) ? (_e1035 / max(_e1036, 0.0001)) : 1000000000.0);
    vec3 _e1046 = lc;
    v_8.lc = _e1046;
    HuVol _e1047 = v_8;
    return _e1047;
}

vec3 hu_bolts(vec2 px_5, HuFlash fl_1, vec3 C_6, float near_2, float ct_2, float ca_2, uint seed_26, float t_41) {
    vec3 c_16 = vec3(0.0);
    int j_4 = 0;
    vec3 tip = vec3(0.0);
    bool local_79 = false;
    bool loop_init_16 = true;
    while(true) {
        if (!loop_init_16) {
            int _e152 = j_4;
            j_4 = (_e152 + 1);
        }
        loop_init_16 = false;
        int _e13 = j_4;
        if ((_e13 < 3)) {
        } else {
            break;
        }
        {
            int _e17 = j_4;
            vec4 b_20 = fl_1.b[_e17];
            if ((b_20.w < 0.01)) {
                continue;
            }
            int _e23 = j_4;
            vec3 root_1 = fl_1.p[_e23].xyz;
            int _e27 = j_4;
            float a_31 = fl_1.a[_e27];
            int _e30 = j_4;
            uint n_13 = fl_1.n[_e30];
            uint _e35 = pcg((floatBitsToUint(b_20.x) ^ seed_26));
            float s0_2 = (float((_e35 & 1023u)) * 0.37);
            float _e41 = hu_lead_k(a_31, n_13);
            if ((_e41 > 0.0)) {
                float shape = float(uint((a_31 * 30.0)));
                tip = (C_6 + b_20.xyz);
                if ((a_31 > HU_LEAD)) {
                    local_79 = ((n_13 & 16u) != 0u);
                } else {
                    local_79 = false;
                }
                bool _e60 = local_79;
                if (_e60) {
                    vec3 side_1 = (normalize(vec3(-(root_1.z), 0.0, root_1.x)) * (((n_13 & 32u) != 0u) ? 1.0 : -1.0));
                    tip = (((C_6 + root_1) + (side_1 * (70.0 + ((50.0 * float(((n_13 >> 6u) & 7u))) / 7.0)))) - vec3(0.0, 25.0, 0.0));
                }
                vec3 _e95 = tip;
                vec2 _e99 = hu_bolt(px_5, (C_6 + root_1), _e95, (s0_2 + (shape * 5.3)), near_2, ct_2, ca_2);
                vec3 _e100 = c_16;
                c_16 = (_e100 + ((((vec3(1.0, 0.98, 1.0) * _e99.x) * 2.4) + ((vec3(0.62, 0.6, 1.0) * _e99.y) * 0.6)) * _e41));
            }
            float _e120 = hu_beam_k(a_31, n_13);
            if ((_e120 > 0.0)) {
                float ue_1 = (1.0 - smoothstep(0.17, 0.27, a_31));
                vec2 _e131 = hu_beam(px_5, (C_6 + root_1), (C_6 + b_20.xyz), s0_2, ue_1, near_2, ct_2, ca_2);
                vec3 _e132 = c_16;
                c_16 = (_e132 + ((((vec3(1.0, 0.98, 1.0) * _e131.x) * 3.0) + ((vec3(0.66, 0.64, 1.0) * _e131.y) * 1.1)) * _e120));
            }
        }
    }
    vec3 _e155 = c_16;
    return _e155;
}

float hu_rain_lines(vec3 rd_9, vec3 cq, vec3 vel, float near_3, float time_1) {
    float sum = 0.0;
    int k_14 = 0;
    vec2 last_1 = vec2(0.0);
    int n_8 = 0;
    vec2 p_20 = vec2(0.0);
    float ts_1 = 0.0;
    bool local_80 = false;
    float spd = length(vel);
    vec3 w_10 = (vel / vec3(max(spd, 0.001)));
    vec3 e1_1 = normalize(cross(w_10, ((abs(w_10.x) < 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))));
    vec3 e2_1 = cross(w_10, e1_1);
    vec2 c2_ = vec2(dot(cq, e1_1), dot(cq, e2_1));
    vec2 r2_1 = vec2(dot(rd_9, e1_1), dot(rd_9, e2_1));
    float rr_2 = dot(r2_1, r2_1);
    float rw = dot(rd_9, w_10);
    float aw0_ = dot(cq, w_10);
    float _e38 = _group_0_binding_4_fs.resolution.y;
    float _e42 = _group_0_binding_4_fs.view_params.w;
    float focal_2 = (_e38 / (2.0 * tan((_e42 * 0.5))));
    bool loop_init_17 = true;
    while(true) {
        if (!loop_init_17) {
            int _e353 = k_14;
            k_14 = (_e353 + 1);
        }
        loop_init_17 = false;
        int _e53 = k_14;
        if ((_e53 < 4)) {
        } else {
            break;
        }
        {
            int _e56 = k_14;
            float fk_1 = float(_e56);
            float cell_2 = (0.45 * pow(2.1, fk_1));
            float ta_6 = (1.3 * pow(2.1, fk_1));
            float tb_6 = min((ta_6 * 2.1), near_3);
            if ((ta_6 >= tb_6)) {
                break;
            }
            vec2 pa = (c2_ + (r2_1 * ta_6));
            vec2 pb = (c2_ + (r2_1 * tb_6));
            last_1 = vec2(1000000000.0);
            n_8 = 0;
            bool loop_init_18 = true;
            while(true) {
                if (!loop_init_18) {
                    int _e350 = n_8;
                    n_8 = (_e350 + 1);
                }
                loop_init_18 = false;
                int _e79 = n_8;
                if ((_e79 < 5)) {
                } else {
                    break;
                }
                {
                    int _e82 = n_8;
                    vec2 g_5 = floor((mix(pa, pb, ((float(_e82) + 0.5) / 5.0)) / vec2(cell_2)));
                    vec2 _e92 = last_1;
                    if (all(equal(g_5, _e92))) {
                        continue;
                    }
                    last_1 = g_5;
                    int _e105 = k_14;
                    uint _e110 = pcg(((uint(int(g_5.y)) * 2246822507u) ^ (uint(_e105) * 668265263u)));
                    uint _e112 = pcg(((uint(int(g_5.x)) * 2654435761u) ^ _e110));
                    float _e124 = vnoise((((g_5 * cell_2) * 0.02631579) + vec2(0.0, (((time_1 * 0.9) * spd) / 38.0))));
                    if (((float((_e112 & 65535u)) / 65535.0) > ((0.4 + (0.12 * fk_1)) * (0.25 + ((1.5 * _e124) * _e124))))) {
                        continue;
                    }
                    uint _e141 = pcg(_e112);
                    p_20 = (((g_5 + vec2(0.15, 0.15)) + ((0.7 * vec2(float((_e141 & 65535u)), float((_e141 >> 16u)))) / vec2(65535.0))) * cell_2);
                    vec2 _e164 = p_20;
                    ts_1 = clamp(((rr_2 > 1e-6) ? (dot((_e164 - c2_), r2_1) / rr_2) : (0.5 * (ta_6 + tb_6))), ta_6, tb_6);
                    vec2 tilt = (((vec2(float(((_e141 >> 3u) & 255u)), float(((_e141 >> 11u) & 255u))) / vec2(255.0)) - vec2(0.5)) * 0.14);
                    vec2 _e192 = p_20;
                    float _e193 = ts_1;
                    p_20 = (_e192 + (tilt * (aw0_ + (rw * _e193))));
                    vec2 _e201 = p_20;
                    ts_1 = clamp(((rr_2 > 1e-6) ? (dot((_e201 - c2_), r2_1) / rr_2) : (0.5 * (ta_6 + tb_6))), ta_6, tb_6);
                    float _e209 = ts_1;
                    vec2 _e212 = p_20;
                    float d_18 = length(((c2_ + (r2_1 * _e209)) - _e212));
                    float _e216 = ts_1;
                    float px_8 = ((d_18 * focal_2) / _e216);
                    float wpx = (0.55 + (1.1 / (1.0 + fk_1)));
                    if ((px_8 > (3.0 * wpx))) {
                        continue;
                    }
                    uint _e229 = pcg((_e141 ^ 81u));
                    float period = (cell_2 * (1.6 + ((2.4 * float((_e229 & 255u))) / 255.0)));
                    float hl = (float(((_e229 >> 8u) & 255u)) / 255.0);
                    float len_3 = (((cell_2 * (0.15 + ((0.9 * hl) * hl))) + (spd * 0.008)) / (1.0 + (0.3 * fk_1)));
                    float _e261 = ts_1;
                    float half_t = min((((wpx * _e261) / focal_2) / max(sqrt(rr_2), 0.001)), (0.5 * (tb_6 - ta_6)));
                    float _e272 = ts_1;
                    float x0_1 = ((((aw0_ + (rw * (_e272 - half_t))) - ((spd * (0.9 + ((0.2 * float(((_e229 >> 16u) & 255u))) / 255.0))) * time_1)) / period) + (float((_e229 >> 24u)) / 255.0));
                    float x1_1 = (x0_1 + (((2.0 * abs(rw)) * half_t) / period));
                    float lf = (len_3 / period);
                    float fx = fract(x0_1);
                    if (!((floor(x1_1) != floor(x0_1)))) {
                        local_80 = ((x1_1 - x0_1) >= 1.0);
                    } else {
                        local_80 = true;
                    }
                    bool _e323 = local_80;
                    float on_1 = (_e323 ? 0.7 : (step(fx, lf) * (0.25 + (0.75 * smoothstep(0.0, lf, fx)))));
                    float hb2_ = (float((_e141 & 255u)) / 255.0);
                    float _e331 = sum;
                    sum = (_e331 + (((on_1 * exp(((-(px_8) * px_8) / (wpx * wpx)))) * (0.6 - (0.07 * fk_1))) * (0.3 + ((1.2 * hb2_) * hb2_))));
                }
            }
        }
    }
    float _e356 = sum;
    return _e356;
}

vec3 hu_lit(HuHit h_5, vec3 L_3, vec3 amb, vec3 sunc, float under) {
    float _e6 = hu_lod(h_5.t);
    vec3 _e10 = hu_face(h_5.bk, h_5.face, h_5.uv, _e6);
    vec3 alb_1 = (_e10 * h_5.shade);
    vec3 n_14 = h_5.n;
    float dif = (max(dot(n_14, L_3), 0.0) * mix(1.0, 0.25, under));
    return (alb_1 * (((amb * (1.5 + (0.6 * n_14.y))) + ((sunc * dif) * 0.9)) + vec3(0.012)));
}

PlOut hurricane(StageIn in_1, uint stage, HuJoin hj) {
    vec2 uv_6 = vec2(0.0);
    float d_4 = 0.0;
    vec3 col = vec3(0.0);
    HuHit hit_1 = HuHit(0.0, vec3(0.0), 0u, 0u, vec2(0.0), 0.0, vec2(0.0), 0.0, 0u, 0.0, 0u, 0.0);
    bool local_81 = false;
    int n_9 = 0;
    vec4 up = vec4(0.0);
    float ct_3 = 0.0;
    bool local_82 = false;
    bool local_83 = false;
    vec4 glass = vec4(0.0);
    float gt = 1000000000.0;
    float eye = 0.0;
    HuHit g_1 = HuHit(0.0, vec3(0.0), 0u, 0u, vec2(0.0), 0.0, vec2(0.0), 0.0, 0u, 0.0, 0u, 0.0);
    bool local_84 = false;
    bool local_85 = false;
    vec4 flv_1 = vec4(0.0);
    uv_6 = in_1.uv;
    float _e5 = now();
    float _e6 = intensity_v();
    float _e7 = seed_v();
    uint seed_27 = uint(_e7);
    vec2 _e9 = anchor_xz();
    vec4 _e12 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e12.xyz;
    float _e14 = block_y();
    float _e18 = hu_w(1u);
    bool _e19 = hu_have();
    float gy_2 = ((_e14 + 1.0) + (_e19 ? _e18 : 0.0));
    vec3 _e27 = camera_rest();
    vec3 C_7 = ((vec3(_e9.x, gy_2, _e9.y) - cam_1) - _e27);
    vec4 _e31 = _group_0_binding_4_fs.sun;
    vec3 sun = _e31.xyz;
    float day = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_7 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    if ((stage == 1u)) {
        vec4 _e75 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e75.xy);
        ivec2 q_20 = (ivec2(floor(in_1.position.xy)) * 2);
        ivec2 q1_2 = min((q_20 + ivec2(1)), (full - ivec2(1)));
        vec4 _e97 = _group_0_binding_4_fs.resolution;
        float _e100 = depth_at(((vec2(q_20) + vec2(0.5)) * _e97.zw));
        vec4 _e111 = _group_0_binding_4_fs.resolution;
        float _e114 = depth_at(((vec2(float(q1_2.x), float(q_20.y)) + vec2(0.5)) * _e111.zw));
        vec4 _e125 = _group_0_binding_4_fs.resolution;
        float _e128 = depth_at(((vec2(float(q_20.x), float(q1_2.y)) + vec2(0.5)) * _e125.zw));
        vec4 _e135 = _group_0_binding_4_fs.resolution;
        float _e138 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e135.zw));
        ivec2 hq = ivec2(floor(in_1.position.xy));
        d_4 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e100, _e114), max(_e128, _e138)) : min(min(_e100, _e114), min(_e128, _e138)));
        vec4 _e163 = _group_0_binding_4_fs.resolution;
        uv_6 = ((vec2(q_20) + vec2(1.0)) * _e163.zw);
    } else {
        vec2 _e166 = uv_6;
        float _e167 = depth_at(_e166);
        d_4 = _e167;
    }
    float _e168 = d_4;
    bool _e169 = is_sky(_e168);
    vec2 _e170 = uv_6;
    float _e171 = d_4;
    vec3 _e174 = world_offset(_e170, (_e169 ? 0.5 : _e171));
    float scene_len_1 = (!(_e169) ? length(_e174) : 1000000000.0);
    vec2 _e179 = uv_6;
    vec3 _e181 = world_offset(_e179, RAY_DEPTH);
    vec3 rd_10 = normalize(_e181);
    vec2 _e185 = uv_6;
    vec4 _e187 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e185), 0.0);
    vec3 _e189 = srgb_to_linear(_e187.xyz);
    col = _e189;
    float _e191 = hu_form(_e5);
    float _e192 = hu_fade(_e5);
    float form = (_e191 * _e192);
    float _e194 = hu_spin_int(_e5);
    float _e197 = hu_spin_int(min(_e5, HU_FLING));
    vec4 _e200 = _group_0_binding_4_fs.sky_color;
    vec3 _e202 = srgb_to_linear(_e200.xyz);
    vec3 amb0_1 = mix(vec3(0.02, 0.025, 0.035), ((_e202 * 0.55) + vec3(0.03)), day);
    vec3 amb_2 = (amb0_1 * mix(1.0, 0.6, form));
    vec3 sunc0_1 = ((mix(vec3(1.25, 1.18, 1.05), vec3(1.4, 0.62, 0.3), warm) * sun_up) + (vec3(0.05, 0.07, 0.11) * moon));
    vec3 sunc_2 = (sunc0_1 * mix(1.0, 0.55, form));
    vec3 cq_1 = -(C_7);
    float _e238 = hu_eye(_e5);
    float _e240 = hu_wall_in(cq_1.y, _e5);
    float _e244 = hu_wall_in(cq_1.y, _e5);
    float in_eye = (_e238 * (1.0 - smoothstep((_e240 - 8.0), (_e244 + 2.0), length(cq_1.xz))));
    float _e253 = hu_wall_top(_e5);
    float _e256 = hu_wall_top(_e5);
    float over = smoothstep((_e253 - 60.0), (_e256 + 30.0), cq_1.y);
    float open = max(in_eye, over);
    HuHit _e262 = hu_none();
    hit_1 = _e262;
    if ((_e5 < HU_LEN)) {
        bool _e268 = hu_have();
        local_81 = _e268;
    } else {
        local_81 = false;
    }
    bool _e270 = local_81;
    if (_e270) {
        if ((stage == 2u)) {
            bool loop_init_19 = true;
            while(true) {
                if (!loop_init_19) {
                    int _e296 = n_9;
                    n_9 = (_e296 + 1);
                }
                loop_init_19 = false;
                int _e275 = n_9;
                if ((_e275 < 4)) {
                } else {
                    break;
                }
                {
                    int _e279 = n_9;
                    vec2 id_3 = hj.ids[_e279];
                    if ((id_3.x <= -2047.0)) {
                        continue;
                    }
                    if ((id_3.x < 0.0)) {
                        hu_trees(rd_10, C_7, _e5, _e194, _e197, seed_27, int((-(id_3.x) - 0.5)), hit_1);
                    } else {
                        ivec3 _e292 = hu_unpack(id_3);
                        hu_block(rd_10, C_7, _e292.x, _e292.y, _e292.z, _e5, _e194, _e197, seed_27, hit_1);
                    }
                }
            }
        } else {
            hu_debris(rd_10, C_7, min(scene_len_1, 2500.0), _e5, _e194, _e197, seed_27, ((stage == 1u) ? 145 : 240), hit_1);
            hu_trees(rd_10, C_7, _e5, _e194, _e197, seed_27, -1, hit_1);
        }
    }
    float _e308 = hit_1.t;
    float hit_len = min(scene_len_1, _e308);
    up = hj.up;
    ct_3 = hj.ct;
    float ml_1 = hj.ml;
    if ((stage == 2u)) {
        float _e320 = hit_1.t;
        local_82 = (_e320 < scene_len_1);
    } else {
        local_82 = false;
    }
    bool _e323 = local_82;
    if (_e323) {
        float _e328 = hit_1.t;
        float _e332 = hit_1.t;
        local_83 = (abs((hj.ml - _e328)) < ((0.08 * _e332) + 3.0));
    } else {
        local_83 = false;
    }
    bool _e339 = local_83;
    if (_e339) {
        up = hj.upn;
        ct_3 = hj.ctn;
    }
    HuFlash _e342 = hu_flashes(_e5, seed_27);
    if ((stage != 1u)) {
        if (!(_e169)) {
            float rr_3 = length((_e174 - C_7).xz);
            float _e354 = hu_deck_r(_e5);
            float _e357 = hu_arm_turn(_e194);
            vec2 _e359 = rot2_((_e174 - C_7).xz, -(_e357));
            float _e366 = hu_gn2_(((_e359 * 0.002631579) + vec2(41.0, 13.0)));
            float ce = (_e354 * (0.95 + (0.4 * (_e366 - 0.5))));
            float cover = (form * (1.0 - smoothstep((ce * 0.55), ce, rr_3)));
            float _e380 = hu_rain(_e5);
            float _e381 = hu_fade(_e5);
            float _e383 = hu_deck_r(_e5);
            float _e386 = hu_deck_r(_e5);
            float wet = ((_e380 * _e381) * (1.0 - smoothstep((_e383 * 0.6), (_e386 * 0.85), rr_3)));
            float _e393 = hu_deck_r(_e5);
            float _e394 = hu_deck_r(_e5);
            float shade = (form * (1.0 - smoothstep(_e393, (_e394 * 1.8), rr_3)));
            vec3 gq = (_e174 - C_7);
            float _e402 = hu_eye(_e5);
            eye = (_e402 * (1.0 - smoothstep(22.0, 32.0, rr_3)));
            float _e410 = eye;
            if ((_e410 > 0.0)) {
                float _e413 = eye;
                float _e415 = hu_wall_in(gq.y, _e5);
                float _e416 = hu_wall_top(_e5);
                float _e417 = hu_eyelit(gq, rr_3, _e415, _e416, L_7, _e5);
                eye = (_e413 * (0.35 + (0.65 * _e417)));
            }
            vec3 _e423 = col;
            float _e424 = hu_flash_at(_e342, gq);
            col = (_e423 * (1.0 + ((1.6 * _e424) * form)));
            vec3 _e431 = col;
            float _e438 = eye;
            col = (((_e431 * ((1.0 - (0.28 * form)) - ((0.4 * cover) * (1.0 - (0.7 * _e438))))) * (1.0 - ((0.25 * shade) * (1.0 - cover)))) * mix(vec3(1.0), vec3(0.86, 0.9, 0.94), wet));
        } else {
            vec3 _e462 = col;
            float lum = dot(_e462, vec3(0.2126, 0.7152, 0.0722));
            float gf = (form * (1.0 - open));
            vec3 _e471 = col;
            col = (mix(_e471, (vec3(lum) * vec3(0.93, 0.97, 1.0)), (0.65 * gf)) * (1.0 - (0.55 * gf)));
            vec3 _e486 = col;
            vec3 _e487 = col;
            col = mix(_e486, (_e487 * vec3(0.62, 0.78, 1.08)), ((0.6 * in_eye) * form));
        }
        float _e498 = hit_1.t;
        if ((_e498 < scene_len_1)) {
            float _e500 = hu_eye(_e5);
            float under_1 = (form * (1.0 - (_e500 * 0.6)));
            float _e507 = hit_1.t;
            vec3 hq_1 = ((rd_10 * _e507) - C_7);
            HuDen _e511 = hu_den(hq_1, _e5, _e194, 0);
            float inc = ((stage == 0u) ? (_e511.d * form) : 0.0);
            HuHit _e518 = hit_1;
            vec3 _e519 = hu_lit(_e518, L_7, amb_2, sunc_2, under_1);
            float _e520 = hu_flash_at(_e342, hq_1);
            col = ((_e519 * (1.0 + ((1.6 * _e520) * form))) * mix(1.0, 0.3, inc));
        }
        HuHit _e531 = hu_none();
        g_1 = _e531;
        float _e534 = hit_1.gt;
        float _e536 = hit_1.t;
        if ((_e534 < min(scene_len_1, _e536))) {
            g_1.lo = -1.0;
            uint _e542 = hit_1.gid;
            vec2 _e543 = orb_unpack_h(_e542);
            ivec3 _e544 = hu_unpack(_e543);
            hu_block(rd_10, C_7, _e544.x, _e544.y, _e544.z, _e5, _e194, _e197, seed_27, g_1);
        }
        float _e549 = g_1.t;
        float _e551 = hit_1.t;
        if ((_e549 < min(scene_len_1, _e551))) {
            float _e555 = g_1.t;
            vec3 gq_1 = ((rd_10 * _e555) - C_7);
            HuHit _e558 = g_1;
            float _e559 = hu_eye(_e5);
            vec3 _e565 = hu_lit(_e558, L_7, amb_2, sunc_2, (form * (1.0 - (_e559 * 0.6))));
            float _e566 = hu_flash_at(_e342, gq_1);
            uint _e574 = g_1.bk;
            uint _e576 = g_1.face;
            vec2 _e578 = g_1.uv;
            float _e580 = g_1.t;
            vec2 _e581 = hu_see(_e574, _e576, _e578, _e580);
            glass = vec4((_e565 * (1.0 + ((1.6 * _e566) * form))), (0.2 + (0.75 * _e581.x)));
            float _e589 = g_1.t;
            gt = _e589;
        }
    }
    float _e591 = up.w;
    float _e602 = hit_1.t;
    float hidden = ((_e602 < scene_len_1) ? (1.0 - smoothstep(0.06, 0.4, ((stage != 2u) ? 1.0 : _e591))) : 0.0);
    if ((stage == 2u)) {
        float _e609 = hit_1.t;
        if ((_e609 < scene_len_1)) {
            float _e613 = ct_3;
            local_84 = (_e613 < 100000000.0);
        } else {
            local_84 = false;
        }
        bool _e617 = local_84;
        if (_e617) {
            float _e621 = hit_1.t;
            float _e624 = ct_3;
            local_85 = ((_e621 + 6.0) < min(_e624, ml_1));
        } else {
            local_85 = false;
        }
        bool front = local_85;
        if (!(front)) {
            vec3 _e630 = col;
            vec4 _e631 = up;
            float _e636 = up.w;
            float _e645 = up.w;
            float _e653 = hit_1.t;
            col = (mix(_e630, ((0.55 * _e631.xyz) / vec3(max((1.0 - _e636), 0.001))), hidden) * ((_e653 < scene_len_1) ? mix(0.35, 1.0, smoothstep(0.35, 0.85, _e645)) : 1.0));
            vec3 _e658 = col;
            vec4 _e659 = glass;
            float _e662 = glass.w;
            float _e663 = ct_3;
            float _e664 = gt;
            col = mix(_e658, _e659.xyz, (_e662 * step(_e663, _e664)));
            vec3 _e668 = col;
            float _e670 = up.w;
            vec4 _e672 = up;
            col = ((_e668 * _e670) + _e672.xyz);
        }
        vec3 _e675 = col;
        vec4 _e676 = glass;
        float _e679 = glass.w;
        float _e680 = gt;
        float _e681 = ct_3;
        col = mix(_e675, _e676.xyz, (_e679 * (front ? 1.0 : step(_e680, _e681))));
        vec3 _e687 = col;
        float _e690 = ct_3;
        float _e692 = up.w;
        vec3 _e693 = hu_bolts(in_1.position.xy, _e342, C_7, hit_len, _e690, _e692, seed_27, _e5);
        col = (_e687 + (_e693 * _e6));
    } else {
        if ((_e5 < HU_LEN)) {
            uvec2 pj = uvec2(floor(in_1.position.xy));
            uint _e712 = pcg(((pj.y * 2246822507u) ^ uint((_e5 * 60.0))));
            uint _e714 = pcg(((pj.x * 2654435761u) ^ _e712));
            float j_6 = (float((_e714 & 65535u)) / 65536.0);
            flv_1 = _e342.p[0];
            float _e727 = flv_1.w;
            if ((_e342.p[1].w > _e727)) {
                flv_1 = _e342.p[1];
            }
            float _e735 = flv_1.w;
            if ((_e342.p[2].w > _e735)) {
                flv_1 = _e342.p[2];
            }
            vec4 _e739 = flv_1;
            HuVol _e742 = hu_volume(rd_10, hit_len, scene_len_1, C_7, _e5, _e194, j_6, L_7, amb0_1, sunc0_1, _e739, (stage == 0u));
            vec2 _e744 = hit_1.id;
            uint _e746 = hit_1.cid;
            vec2 _e747 = orb_unpack_h(_e746);
            float _e749 = hit_1.ct;
            float _e751 = hit_1.t;
            vec2 hid = ((_e749 < min(_e751, scene_len_1)) ? _e747 : _e744);
            if ((stage == 0u)) {
                float _e758 = hit_1.t;
                if ((_e758 < scene_len_1)) {
                    vec3 _e760 = col;
                    col = (mix(_e760, (0.55 * _e742.lc), (1.0 - smoothstep(0.06, 0.4, _e742.c.w))) * mix(0.35, 1.0, smoothstep(0.35, 0.85, _e742.c.w)));
                }
                vec3 _e781 = col;
                vec4 _e782 = glass;
                float _e785 = glass.w;
                float _e787 = gt;
                col = mix(_e781, _e782.xyz, (_e785 * step(_e742.t, _e787)));
                vec3 _e791 = col;
                col = ((_e791 * mix(1.0, _e742.c.w, _e6)) + (_e742.c.xyz * _e6));
                vec3 _e801 = col;
                vec4 _e802 = glass;
                float _e805 = glass.w;
                float _e806 = gt;
                col = mix(_e801, _e802.xyz, (_e805 * step(_e806, _e742.t)));
                vec3 _e811 = col;
                vec3 _e817 = hu_bolts(in_1.position.xy, _e342, C_7, hit_len, _e742.t, _e742.c.w, seed_27, _e5);
                col = (_e811 + (_e817 * _e6));
            } else {
                return PlOut(vec4((_e742.c.xyz * _e6), mix(1.0, _e742.c.w, _e6)), vec4(min(hit_len, 60000.0), ((_e742.t < 100000000.0) ? _e742.t : 1000000000.0), hid.x, hid.y));
            }
        }
    }
    float _e840 = hu_rain(_e5);
    float _e841 = hu_fade(_e5);
    float rk_1 = (_e840 * _e841);
    if ((rk_1 > 0.01)) {
        float rc_1 = length(cq_1.xz);
        float _e847 = hu_deck_r(_e5);
        float _e850 = hu_deck_r(_e5);
        float near_7 = ((((1.0 - smoothstep((_e847 * 0.6), (_e850 * 0.8), rc_1)) * (1.0 - in_eye)) * (1.0 - smoothstep(HU_BASE, 138.0, cq_1.y))) * smoothstep(HU_R_EYE, 46.0, rc_1));
        if ((near_7 > 0.01)) {
            vec2 tang = normalize(((vec2(-(cq_1.z), cq_1.x) * HU_SPIN) + vec2(0.0001, 0.0)));
            float _e886 = hu_shape(max(rc_1, 1.0));
            float _e888 = hu_spin(_e5);
            float wv = (((HU_V * _e886) * _e888) * 1.4);
            float _e899 = hit_1.t;
            float _e901 = hu_rain_lines(rd_10, cq_1, vec3((tang.x * wv), -14.0, (tang.y * wv)), min(scene_len_1, _e899), _e5);
            float _e902 = hu_flash_at(_e342, cq_1);
            vec3 _e903 = col;
            col = (_e903 + (((((vec3(0.55, 0.59, 0.65) * _e901) * rk_1) * near_7) * (((amb0_1 * 0.8) + vec3(0.03)) + ((vec3(0.8, 0.85, 1.0) * _e902) * 0.6))) * _e6));
        }
    }
    vec3 _e927 = col;
    vec3 _e931 = linear_to_srgb(max(_e927, vec3(0.0)));
    float _e932 = capture();
    if ((_e932 > 2.5)) {
        vec2 sp = floor(in_1.position.xy);
        float chk = fract(((sp.x + sp.y) * 0.5));
        float ycc_y = ((_e931.y * 0.5) + ((_e931.x + _e931.z) * 0.25));
        float ycc_co = (_e931.x - _e931.z);
        float ycc_cg = (_e931.y - ((_e931.x + _e931.z) * 0.5));
        return PlOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return PlOut(vec4(_e931, 1.0), vec4(0.0));
}

HuJoin hu_no_join() {
    HuJoin j_5 = HuJoin(vec4(0.0), 0.0, vec4(0.0), 0.0, 0.0, vec2[4](vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0)));
    j_5.up = vec4(0.0, 0.0, 0.0, 1.0);
    j_5.ct = 1000000000.0;
    vec4 _e11 = j_5.up;
    j_5.upn = _e11;
    j_5.ctn = 1000000000.0;
    j_5.ml = 1000000000.0;
    j_5.ids = vec2[4](vec2(-2048.0), vec2(-2048.0), vec2(-2048.0), vec2(-2048.0));
    HuJoin _e26 = j_5;
    return _e26;
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    HuJoin _e2 = hu_no_join();
    PlOut _e3 = hurricane(in_, 0u, _e2);
    _fs2p_location0 = _e3.c;
    return;
}

