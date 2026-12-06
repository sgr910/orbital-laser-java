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
struct SbLine {
    vec2 o;
    vec2 d;
};
struct SbCrack {
    float d;
    float age;
    float tip;
    float w;
    vec2 cp;
    float chip;
    vec2 nq;
    float sw;
};
struct SbSeg {
    float d;
    float s;
    vec2 cp;
    vec2 nq;
    float sw;
    float sg;
};
struct SbPose {
    vec4 q;
    vec3 c;
    int st;
    float u;
};
struct EyF {
    vec3 e;
    vec3 x;
    vec3 y;
    vec3 z;
    vec3 g;
};
struct SbImpact {
    bool ok;
    float hit;
    vec3 foot;
    float size;
    bool hand;
};
struct SbDustK {
    float rf;
    float w;
    float hw;
    float hp;
    float rp;
    float fill;
    float fade;
};
struct LfPose {
    vec3 c;
    vec4 q;
};
struct LfHit {
    float t;
    vec3 c;
    float y;
};
struct LfPress {
    float bow;
    float dark;
    float white;
};
struct HdPose {
    vec3 p;
    vec3 ax;
    vec3 ay;
    vec3 az;
    vec4 fl;
    float th;
    float spread;
    float side;
    vec3 w;
    vec3 el;
    vec3 sh;
    float k;
    float sc;
};
struct HdBone {
    vec3 a;
    vec3 f;
    vec3 u;
    vec3 r;
    float len;
    float w0_;
    float w1_;
};
struct SbOut {
    vec4 c;
    vec4 e;
};
struct HdHit {
    float t;
    float op;
    vec3 c;
};
struct HdDustK {
    vec2 s;
    float g;
    float a;
    float rc;
    float hc;
    float th;
    float rf;
    float hf;
    float fade;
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
const float SB_H = 560.0;
const int SB_K = 15;
const float SB_FAR = 7000.0;
const float SB_LEAD = 8.75;
const float SB_CRACK = 9.0;
const float SB_SPREAD = 9.25;
const float SB_COLLAPSE = 9.03;
const float SB_SAG = 1.3;
const float SB_HEAL = 40.0;
const float SB_HEALED = 46.5;
const float SB_LEN = 49.5;
const uint SB_NC = 14u;
const uint SB_NS2_ = 10u;
const uint SB_SEC = 32u;
const uint SB_SECW = 76u;
const uint SB_RAD = 1172u;
const uint SB_CELL = 1232u;
const uint SB_CPS = 64u;
const uint SB_SH = 2192u;
const uint SB_SW = 40u;
const uint SB_FR = 2472u;
const uint SB_FW = 16u;
const int SB_NS = 7;
const int SB_NF = 40;
const float SB_SLAM = 0.34;
const float SB_SLAM_A = 0.13;
const float SB_SETTLE = 0.85;
const float SB_EYE_R = 78.0;
const float EY_LID = 1.1;
const float EY_CR = 0.64;
const float EY_CD = 0.485;
const float EY_LZ = 0.851;
const float EY_IZ = 0.8;
const float EY_IR = 0.53;
const float EY_N = 1.336;
const float EY_FACE = 2.4;
const float EY_LIT = 1.4;
const float SB_ARRIVE = 12.0;
const float SB_THERE = 14.0;
const float SB_OPEN = 15.2;
const float SB_LOCK = 19.15;
const float SB_BLINK = 30.15;
const float SB_AWAY = 35.55;
const float SB_SHUT = 35.75;
const float HD_FLARE = 35.1;
const float HD_DM = 0.6;
const uint HD = 24576u;
const float HD_PRESS = 37.5;
const float HD_KNOCK = 37.72;
const float SB_FG = 48.0;
const float SB_FTH = 4.0;
const uint HD_HP = 24592u;
const uint HD_HP_W = 26u;
const float HD_SC = 2.8;
const uint LF_W = 12288u;
const uint LF_RIM = 12320u;
const uint LF_PATH = 12352u;
const int LF_NP = 200;
const uint LF_PW = 8u;
const float LF_DT = 0.03333333;
const uint LF_BITS = 13952u;
const int LF_NB = 48;
const uint LF_BW = 12u;
const uint LF_ORB = 14528u;
const int LF_NO = 16;
const uint LF_OW = 8u;
const uint LF_PAL = 14656u;
const uint LF_KW = 12u;
const uint LF_GRID = 15232u;
const int LF_N = 24;
const int LF_NY = 48;
const float LF_RING = 0.08;
const float LF_CUT = 0.55;
const float LF_TEAR = 0.6;
const float LF_TOUCH = 4.2;
const float LF_IN = 5.15;
const float LF_STAR = 5.3;
const float LF_RIPPLE = 5.4;
const float LF_PRESS = 7.0;
const float LF_CURL = 8.35;
const float LF_PUNCH = 8.75;
const float LF_HS = 3.4;
const float LF_HAND = 6.3;
const bool HD_LAB = false;
const bool HD_LP = false;
const vec4 HD_LP_TS = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 HD_LP_FL = vec4(0.0, 0.0, 0.0, 0.0);
const bool HD_BAKE = true;
const uint HB = 65536u;
const uint HB_WORDS = 95133u;
const vec3 HB_PLO = vec3(-14.0, -13.0, -37.5);
const vec3 HB_PHI = vec3(17.2, 6.5, 12.6);
const float HB_RAD[15] = float[15](4.84, 3.91, 3.32, 5.0, 4.05, 3.58, 4.72, 4.05, 3.17, 4.34, 3.6, 2.88, 8.85, 6.44, 3.91);
const float HD_SK = 6.0;
const float HD_SB = 18.0;
const float HD_LET_GO = 10.0;
const float HD_DOWN = 36.0;
const bool HD_CLAY = false;
const int HD_SHADOW = 8;
const float HB_LO = -5.0;
const float HB_STEP = 0.01173021;
const float HB_UZ = -57.0;
const float HB_FZ = 7.6;
const float HB_RF = 23.33;
const float HB_RU = 20.0;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

ivec2 orbMixI(ivec2 a, ivec2 c, bvec2 s) { return ivec2(s.x ? c.x : a.x, s.y ? c.y : a.y); }
ivec3 orbMixI(ivec3 a, ivec3 c, bvec3 s) { return ivec3(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z); }
ivec4 orbMixI(ivec4 a, ivec4 c, bvec4 s) { return ivec4(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z, s.w ? c.w : a.w); }
uvec2 orbMixI(uvec2 a, uvec2 c, bvec2 s) { return uvec2(s.x ? c.x : a.x, s.y ? c.y : a.y); }
uvec3 orbMixI(uvec3 a, uvec3 c, bvec3 s) { return uvec3(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z); }
uvec4 orbMixI(uvec4 a, uvec4 c, bvec4 s) { return uvec4(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z, s.w ? c.w : a.w); }

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

uniform sampler2D _group_0_binding_8_fs;
vec4 orbBlockLod(vec3 c, float lod) {
    int tile = clamp(int(c.z + 0.5), 0, 4095);
    vec2 inner = clamp(fract(c.xy), vec2(0.5 / 16.0), vec2(15.5 / 16.0));
    vec2 uv = (vec2(float(tile % 64), float(tile / 64)) + inner) / 64.0;
    return textureLod(_group_0_binding_8_fs, uv, 0.0);
}


vec4 hd_hk = vec4(0.0);

HdPose hd_h = HdPose(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec4(0.0), 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0);

bool hb_on = false;

vec4 hd_kn[4] = vec4[4](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));

HdBone hd_fb[15] = HdBone[15](HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0), HdBone(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0));

vec4 hd_fc[4] = vec4[4](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));

vec4 hd_tr = vec4(0.0);

float hd_lf = 0.0;

vec3 hd_ad = vec3(0.0);

vec3 hd_x0_ = vec3(0.0);

vec3 hd_x1_ = vec3(0.0);

vec3 hd_r0_ = vec3(0.0);

vec3 hd_r1_ = vec3(0.0);

vec3 hd_ue = vec3(0.0);

vec3 hd_uh = vec3(0.0);

float hd_cv = 0.0;

vec4 hd_tc = vec4(0.0);

vec3 hd_bc = vec3(0.0);

vec3 hd_bh = vec3(0.0);

float hb_df = 0.0;

float hb_zw = 0.0;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_28 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_28.x | (c_28.y << 8u)) | (c_28.z << 16u)) | (c_28.w << 24u));
}

uint md_len() {
    uvec2 d_12 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_12.x) - 1), (int(d_12.y) - 1)));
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
    float n_12 = _group_0_binding_4_fs.view_params.x;
    float f_8 = _group_0_binding_4_fs.view_params.y;
    return ((n_12 * f_8) / ((depth_1 * (f_8 - n_12)) + n_12));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_42 = (_e16 * ndc);
    return (p_42.xyz / vec3(p_42.w));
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
    int i_57 = int((_e5 + 0.5));
    if ((i_57 <= 0)) {
        return c_3;
    }
    switch(i_57) {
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
    vec2 i_58 = floor(p_2);
    vec2 f_9 = fract(p_2);
    vec2 u_8 = ((f_9 * f_9) * (vec2(3.0) - (2.0 * f_9)));
    float _e10 = hash21_(i_58);
    float _e15 = hash21_((i_58 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_58 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_58 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_8.x), mix(_e20, _e25, u_8.x), u_8.y);
}

float fbm(vec2 p_3) {
    vec2 o_3 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_3);
    vec2 q2_1 = ((q1_ * 2.03) + o_3);
    vec2 q3_ = ((q2_1 * 2.03) + o_3);
    vec2 q4_ = ((q3_ * 2.03) + o_3);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_1);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_59 = floor(p_4);
    vec3 f_10 = fract(p_4);
    vec3 u_9 = ((f_10 * f_10) * (vec3(3.0) - (2.0 * f_10)));
    float _e10 = hash31_(i_59);
    float _e16 = hash31_((i_59 + vec3(1.0, 0.0, 0.0)));
    float a_25 = mix(_e10, _e16, u_9.x);
    float _e24 = hash31_((i_59 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_59 + vec3(1.0, 1.0, 0.0)));
    float b_20 = mix(_e24, _e30, u_9.x);
    float _e38 = hash31_((i_59 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_59 + vec3(1.0, 0.0, 1.0)));
    float c_29 = mix(_e38, _e44, u_9.x);
    float _e52 = hash31_((i_59 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_59 + vec3(1.0, 1.0, 1.0)));
    float d_13 = mix(_e52, _e58, u_9.x);
    return mix(mix(a_25, b_20, u_9.y), mix(c_29, d_13, u_9.y), u_9.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_23 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_9 = ((q_23 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_23);
    float _e22 = vnoise3_(r_9);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_12 = ((x * 747796405u) + 2891336453u);
    uint w_4 = (((s_12 >> ((s_12 >> 28u) + 4u)) ^ s_12) * 277803737u);
    return ((w_4 >> 22u) ^ w_4);
}

float fh21_(vec2 p_6) {
    uvec2 q_24 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_24.y);
    uint _e8 = pcg((q_24.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_25 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_25.z);
    uint _e9 = pcg((q_25.y ^ _e7));
    uint _e11 = pcg((q_25.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_60 = floor(p_8);
    vec2 f_11 = fract(p_8);
    vec2 u_10 = ((f_11 * f_11) * (vec2(3.0) - (2.0 * f_11)));
    float _e10 = fh21_(i_60);
    float _e15 = fh21_((i_60 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_60 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_60 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_10.x), mix(_e22, _e27, u_10.x), u_10.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_61 = floor(p_10);
    vec3 f_12 = fract(p_10);
    vec3 u_11 = ((f_12 * f_12) * (vec3(3.0) - (2.0 * f_12)));
    float _e10 = fh31_(i_61);
    float _e16 = fh31_((i_61 + vec3(1.0, 0.0, 0.0)));
    float a_26 = mix(_e10, _e16, u_11.x);
    float _e24 = fh31_((i_61 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_61 + vec3(1.0, 1.0, 0.0)));
    float b_21 = mix(_e24, _e30, u_11.x);
    float _e38 = fh31_((i_61 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_61 + vec3(1.0, 0.0, 1.0)));
    float c_30 = mix(_e38, _e44, u_11.x);
    float _e52 = fh31_((i_61 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_61 + vec3(1.0, 1.0, 1.0)));
    float d_14 = mix(_e52, _e58, u_11.x);
    return mix(mix(a_26, b_21, u_11.y), mix(c_30, d_14, u_11.y), u_11.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_4 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_4));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_4));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_4));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_4));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_5 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_5));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_5));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_5));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_6 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_6));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_6));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_6));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_6));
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
    float c_31 = cos(_e0);
    float s_13 = sin(_e0);
    return vec4(c_31, s_13, -(s_13), c_31);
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
    vec2 nrm_1 = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_12 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_12, seed_1, tq_1);
    float off_1 = (dot(ap, nrm_1) - _e23);
    float along_1 = (dot(ap, dir_1) - (u_12 * len_1));
    float d_15 = length(vec2(off_1, along_1));
    float w_5 = (wid * (1.0 - (0.75 * u_12)));
    float core = exp(-(pow((d_15 / w_5), 2.0)));
    float g_3 = (1.0 / (1.0 + pow((d_15 / (w_5 * 3.0)), 2.0)));
    return vec3(core, (g_3 * g_3), u_12);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_13 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_16 = length((p_14 - (a_2 + (ab_1 * u_13))));
    float ww = (w * (1.0 - (0.65 * u_13)));
    return vec2(exp(-(pow((d_16 / ww), 2.0))), (1.0 / (1.0 + pow((d_16 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_27 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_17 = ((r * cos(a_27)) - (R * 0.5));
    return (exp(-(pow((d_17 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 q_26 = (d_2 * 140.0);
    vec3 f_13 = (fract(q_26) - vec3(0.5));
    float _e11 = fh31_((floor(q_26) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_13, f_13)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_7 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_7));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_7));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_7));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_7));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_32 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_32, _e14, (sky_env * 0.94));
    }
    return c_32;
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
    float c_33 = cos(ang_1);
    float s_14 = sin(ang_1);
    return (((v_3 * c_33) + (cross(a_3, v_3) * s_14)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_33)));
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
    float z_2 = sqrt(clamp((1.0 - (rs / max(r_3, 0.001))), 0.0, 1.0));
    return vec3(pow(z_2, 0.7), pow(z_2, 1.6), pow(z_2, 2.6));
}

vec4 bh_chunk(vec3 c_9, vec3 rd, vec3 u_4, float k, float hs, vec3 ax, float ang_2, vec3 H, float rs_1) {
    bool local_2 = false;
    bool local_3 = false;
    float sk = sqrt(k);
    vec3 ro_22 = -(c_9);
    vec3 ro_s = (((ro_22 - (u_4 * dot(u_4, ro_22))) * sk) + ((u_4 * dot(u_4, ro_22)) / vec3(k)));
    vec3 rd_s = (((rd - (u_4 * dot(u_4, rd))) * sk) + ((u_4 * dot(u_4, rd)) / vec3(k)));
    vec3 _e30 = rot_axis(ro_s, ax, -(ang_2));
    vec3 ro_l = (_e30 / vec3(hs));
    vec3 _e34 = rot_axis(rd_s, ax, -(ang_2));
    vec3 rd_l = (_e34 / vec3(hs));
    vec3 inv_1 = (vec3(1.0) / mix(rd_l, vec3(1e-6), lessThan(abs(rd_l), vec3(1e-6))));
    vec3 ta_1 = ((vec3(-1.0) - ro_l) * inv_1);
    vec3 tb_1 = ((vec3(1.0) - ro_l) * inv_1);
    vec3 tlo = min(ta_1, tb_1);
    vec3 thi = max(ta_1, tb_1);
    float tn = max(max(tlo.x, tlo.y), tlo.z);
    float tf_1 = min(min(thi.x, thi.y), thi.z);
    if (!((tf_1 < tn))) {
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
    vec3 al_1 = abs(lp);
    nl = vec3(0.0, sign(lp.y), 0.0);
    if ((al_1.x >= al_1.y)) {
        local_4 = (al_1.x >= al_1.z);
    } else {
        local_4 = false;
    }
    bool _e21 = local_4;
    if (_e21) {
        nl = vec3(sign(lp.x), 0.0, 0.0);
    } else {
        if ((al_1.z >= al_1.y)) {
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
    float s_15 = (min(ft, BH_END) - _e24);
    if ((s_15 <= 0.0)) {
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
    float ub = (s_15 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_14 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_14);
    float th_4 = (_e31 - (((3.0 + (3.0 * _e37)) * u_14) * u_14));
    float lift = smoothstep(0.0, 0.45, u_14);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy_1 = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy_1, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy_1 - cam.y), (tgt.z - cam.z)) + (vec3(cos(th_4), 0.0, sin(th_4)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_14));
    vec3 dp_1 = (H_1 + (((E1_ * cos(th_4)) + (E2_ * sin(th_4))) * _e89));
    c_10 = (mix(gp, dp_1, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_15);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_14, lag_2);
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
        float dt_2 = ((ub - u_f) * T_in);
        vec3 tdir = ((E1_ * sin(th_4)) - (E2_ * cos(th_4)));
        vec3 _e187 = c_10;
        c_10 = (_e187 + (((tdir * 65.0) + (n * 16.0)) * dt_2));
        float _e195 = alive;
        alive = (_e195 * (1.0 - smoothstep(2.5, 4.0, dt_2)));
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
    pc.tide = vec4(_e32, l0_2, u_14, lag_2);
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
    float b_22 = length((H_2 - (rd_1 * tc_1)));
    float t0_3 = max((tc_1 - infl), 0.0);
    if ((b_22 < infl)) {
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
                float r_10 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_10);
                if ((r_10 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_10 > 12.5)) {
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
                float dt_3 = clamp(((r_10 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_10 * r_10);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_10))) * dt_3)));
                vec3 _e128 = pp;
                vec3 _e129 = v_4;
                pp = (_e128 + (_e129 * dt_3));
                float _e132 = travel;
                travel = (_e132 + (dt_3 * rs_l));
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
                    vec3 x_10 = mix(prev, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_10);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_10, e1_), dot(x_10, e2_));
                        float rot = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_27 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_27 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_10));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_4 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_4) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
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
    vec3 i_62 = floor(p_15);
    vec3 f_14 = (p_15 - i_62);
    vec3 u_15 = (((f_14 * f_14) * f_14) * ((f_14 * ((f_14 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_62);
    float n000_ = dot(_e15, f_14);
    vec3 _e22 = grad3_((i_62 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_14 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_62 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_14 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_62 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_14 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_62 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_14 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_62 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_14 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_62 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_14 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_62 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_14 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_15.x), mix(n010_, n110_, u_15.x), u_15.y);
    float x1_ = mix(mix(n001_, n101_, u_15.x), mix(n011_, n111_, u_15.x), u_15.y);
    return ((mix(x0_, x1_, u_15.z) * 0.75) + 0.5);
}

float gfbm3_(vec3 p_16, int octaves) {
    vec3 q_2 = vec3(0.0);
    float a_4 = 0.5;
    float s = 0.0;
    float w_2 = 0.0;
    int o = 0;
    mat3x3 m_15 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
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
            q_2 = (((m_15 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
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
    vec2 i_63 = floor(p_17);
    vec2 f_15 = (p_17 - i_63);
    vec2 u_16 = (((f_15 * f_15) * f_15) * ((f_15 * ((f_15 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_63);
    float a_28 = dot(_e15, f_15);
    vec2 _e21 = grad2_((i_63 + vec2(1.0, 0.0)));
    float b_23 = dot(_e21, (f_15 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_63 + vec2(0.0, 1.0)));
    float c_34 = dot(_e31, (f_15 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_63 + vec2(1.0, 1.0)));
    float d_18 = dot(_e41, (f_15 - vec2(1.0, 1.0)));
    return ((mix(mix(a_28, b_23, u_16.x), mix(c_34, d_18, u_16.x), u_16.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_16 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_16 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_2 = (((m_16 * q1_1) * 2.01) + vec2(5.3, 2.8));
    float _e22 = gnoise2_(p_18);
    float _e25 = gnoise2_(q1_1);
    float _e29 = gnoise2_(q2_2);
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
    uint i_64 = uint(fi_4);
    uint s_16 = uint(seed_11);
    float _e5 = mh(i_64, s_16, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_64, s_16, 6u);
        uint c_35 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_35, s_16, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_35, s_16, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_64, s_16, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_64, s_16, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_35, s_16, 3u);
        float _e54 = mh(i_64, s_16, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_64, s_16, 1u);
    float a_29 = (_e60 * TAU);
    float _e65 = mh(i_64, s_16, 2u);
    float r_11 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_64, s_16, 3u);
    return vec3((cos(a_29) * r_11), (sin(a_29) * r_11), (2.5 + (9.5 * _e75)));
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
    float t_46 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_46) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_46) - (a_5 + (ab_2 * _e37)))), t_46, _e42);
}

float sb_w(uint i_8) {
    uint _e1 = md_len();
    if ((i_8 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_8);
    return uintBitsToFloat(_e4);
}

uint sb_u(uint i_9) {
    uint _e1 = md_len();
    if ((i_9 >= _e1)) {
        return 0u;
    }
    uint _e4 = md_at(i_9);
    return _e4;
}

uint sb_sec(int k_3) {
    return (SB_SEC + (uint((((k_3 % SB_K) + SB_K) % SB_K)) * SB_SECW));
}

float sb_bear(int k0_) {
    uint _e1 = sb_sec(k0_);
    float _e2 = sb_w(_e1);
    return (_e2 + ((k0_ >= SB_K) ? TAU : 0.0));
}

SbLine sb_line(int k_4, int i_10) {
    uint _e2 = sb_sec(k_4);
    if ((i_10 == 0)) {
        float _e5 = sb_w(_e2);
        return SbLine(vec2(0.0), vec2(cos(_e5), sin(_e5)));
    }
    float _e14 = sb_bear((k_4 + 1));
    if ((i_10 == 1)) {
        return SbLine(vec2(0.0), vec2(cos(_e14), sin(_e14)));
    }
    float _e23 = sb_w(_e2);
    float _e26 = sb_w((_e2 + 2u));
    float ar = ((_e26 > 1.5) ? _e14 : _e23);
    float _e32 = sb_w((_e2 + 3u));
    float _e38 = sb_w((_e2 + 4u));
    return SbLine((vec2(cos(ar), sin(ar)) * _e38), vec2(cos(_e32), sin(_e32)));
}

vec2 sb_chord(int k_5, int p_19, int n_2) {
    uint off_2 = ((p_19 == 0) ? 8u : ((p_19 == 1) ? 36u : 56u));
    uint _e12 = sb_sec(k_5);
    uint i_65 = ((_e12 + off_2) + (2u * uint(n_2)));
    float _e18 = sb_w(i_65);
    float _e21 = sb_w((i_65 + 1u));
    return vec2(_e18, _e21);
}

int sb_count(int k_6, int p_20) {
    uint _e2 = sb_sec(k_6);
    float _e13 = sb_w((_e2 + ((p_20 == 0) ? 1u : ((p_20 == 1) ? 5u : 6u))));
    return int(_e13);
}

ivec2 sb_sides(int k_7, int p_21) {
    if ((p_21 == 0)) {
        return ivec2(0, 1);
    }
    uint _e7 = sb_sec(k_7);
    float _e10 = sb_w((_e7 + 2u));
    bool near_left = (_e10 < 1.5);
    if ((p_21 == 1)) {
        return (near_left ? ivec2(0, 2) : ivec2(2, 1));
    }
    return (near_left ? ivec2(2, 1) : ivec2(0, 2));
}

vec2 sb_line_t0_(int k_8, int i_11) {
    if ((i_11 == 2)) {
        uint r_12 = (SB_RAD + (4u * uint((((k_8 % SB_K) + SB_K) % SB_K))));
        float _e17 = sb_w((r_12 + 2u));
        float _e20 = sb_w((r_12 + 3u));
        return vec2(_e17, _e20);
    }
    int kk_2 = ((((k_8 + i_11) % SB_K) + SB_K) % SB_K);
    uint r_13 = (SB_RAD + (4u * uint(kk_2)));
    float _e34 = sb_w(r_13);
    float _e37 = sb_w((r_13 + 1u));
    return vec2(_e34, _e37);
}

float sb_reach(int k_9, int i_12, float t_1) {
    vec2 _e3 = sb_line_t0_(k_9, i_12);
    return (_e3.x + (_e3.y * (1.0 - sqrt(max((1.0 - (t_1 / SB_FAR)), 0.0)))));
}

float sb_run(int k_10, int i_13, float tt) {
    vec2 _e3 = sb_line_t0_(k_10, i_13);
    float u_17 = clamp(((tt - _e3.x) / max(_e3.y, 0.1)), 0.0, 1.0);
    return (SB_FAR * (1.0 - ((1.0 - u_17) * (1.0 - u_17))));
}

float sb_cross2_(vec2 a_6, vec2 b_4) {
    return ((a_6.x * b_4.y) - (a_6.y * b_4.x));
}

bool sb_beyond(vec2 q_3, vec2 a_7, vec2 b_5) {
    float _e5 = sb_cross2_((b_5 - a_7), (q_3 - a_7));
    return (_e5 < 0.0);
}

ivec2 sb_cell(vec2 q_4) {
    int k_11 = 0;
    float best = 1000000000.0;
    int kk = 0;
    int n_3 = 0;
    int m_1 = 0;
    bool local_18 = false;
    int m2_ = 0;
    int m_2 = 0;
    if ((length(q_4) > SB_FAR)) {
        return ivec2(0, -9);
    }
    float a_30 = atan(q_4.y, q_4.x);
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e31 = kk;
            kk = (_e31 + 1);
        }
        loop_init_2 = false;
        int _e16 = kk;
        if ((_e16 < SB_K)) {
        } else {
            break;
        }
        {
            int _e19 = kk;
            uint _e20 = sb_sec(_e19);
            float _e21 = sb_w(_e20);
            float d_19 = (fract(((a_30 - _e21) / TAU)) * TAU);
            float _e28 = best;
            if ((d_19 < _e28)) {
                best = d_19;
                int _e30 = kk;
                k_11 = _e30;
            }
        }
    }
    int _e34 = k_11;
    SbLine _e36 = sb_line(_e34, 0);
    int _e37 = k_11;
    SbLine _e39 = sb_line(_e37, 1);
    int _e40 = k_11;
    int _e42 = sb_count(_e40, 0);
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e71 = m_1;
            m_1 = (_e71 + 1);
        }
        loop_init_3 = false;
        int _e47 = m_1;
        if ((_e47 < 14)) {
        } else {
            break;
        }
        {
            int _e50 = m_1;
            if ((_e50 >= _e42)) {
                break;
            }
            int _e52 = k_11;
            int _e54 = m_1;
            vec2 _e55 = sb_chord(_e52, 0, _e54);
            bool _e66 = sb_beyond(q_4, (_e36.o + (_e36.d * _e55.x)), (_e39.o + (_e39.d * _e55.y)));
            if (!(_e66)) {
                break;
            }
            int _e68 = n_3;
            n_3 = (_e68 + 1);
        }
    }
    int _e74 = k_11;
    uint _e75 = sb_sec(_e74);
    float _e78 = sb_w((_e75 + 2u));
    int _e79 = n_3;
    if (!((_e79 < _e42))) {
        local_18 = (_e78 < 0.5);
    } else {
        local_18 = true;
    }
    bool _e87 = local_18;
    if (_e87) {
        int _e88 = k_11;
        int _e89 = n_3;
        return ivec2(_e88, _e89);
    }
    int _e91 = k_11;
    SbLine _e93 = sb_line(_e91, 2);
    float _e97 = sb_cross2_(_e93.d, (q_4 - _e93.o));
    bool ccw = (_e97 > 0.0);
    int p_43 = ((_e78 > 1.5) ? (ccw ? 1 : 2) : (ccw ? 2 : 1));
    int _e109 = k_11;
    ivec2 _e110 = sb_sides(_e109, p_43);
    int _e111 = k_11;
    SbLine _e113 = sb_line(_e111, _e110.x);
    int _e114 = k_11;
    SbLine _e116 = sb_line(_e114, _e110.y);
    int _e117 = k_11;
    int _e118 = sb_count(_e117, p_43);
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e146 = m_2;
            m_2 = (_e146 + 1);
        }
        loop_init_4 = false;
        int _e123 = m_2;
        if ((_e123 < 10)) {
        } else {
            break;
        }
        {
            int _e126 = m_2;
            if ((_e126 >= _e118)) {
                break;
            }
            int _e128 = k_11;
            int _e129 = m_2;
            vec2 _e130 = sb_chord(_e128, p_43, _e129);
            bool _e141 = sb_beyond(q_4, (_e113.o + (_e113.d * _e130.x)), (_e116.o + (_e116.d * _e130.y)));
            if (!(_e141)) {
                break;
            }
            int _e143 = m2_;
            m2_ = (_e143 + 1);
        }
    }
    int _e149 = k_11;
    int _e152 = m2_;
    return ivec2(_e149, ((p_43 * 21) + _e152));
}

vec2 sb_seg(vec2 q_5, vec2 a_8, vec2 b_6) {
    vec2 e_2 = (b_6 - a_8);
    float s_17 = clamp((dot((q_5 - a_8), e_2) / max(dot(e_2, e_2), 1e-6)), 0.0, 1.0);
    return vec2(length(((q_5 - a_8) - (e_2 * s_17))), s_17);
}

float sb_cell_hash(int k_12, int j, uint salt) {
    float _e9 = seed_v();
    float _e11 = mh(uint((((k_12 * 64) + j) + 1)), uint(_e9), salt);
    return _e11;
}

float sb_kink(float x_6, float key) {
    float i_66 = floor(x_6);
    float _e4 = fh21_(vec2(i_66, key));
    float _e8 = fh21_(vec2((i_66 + 1.0), key));
    return ((mix(_e4, _e8, (x_6 - i_66)) * 2.0) - 1.0);
}

SbSeg sb_wseg(vec2 q_6, vec2 a_9, vec2 b_7, bool chord, float key_1) {
    bool local_19 = false;
    vec2 e_3 = (b_7 - a_9);
    float len_2 = max(length(e_3), 0.001);
    vec2 _e9 = sb_seg(q_6, a_9, b_7);
    vec2 p_44 = (a_9 + (e_3 * _e9.y));
    if (!((_e9.y <= 0.0))) {
        local_19 = (_e9.y >= 1.0);
    } else {
        local_19 = true;
    }
    bool _e23 = local_19;
    if (_e23) {
        return SbSeg(_e9.x, _e9.y, p_44, q_6, 0.0, 1.0);
    }
    float along_2 = (_e9.y * len_2);
    float amp_1 = (chord ? (min((0.035 * len_2), 4.0) * sin((3.14159 * _e9.y))) : min((0.008 * along_2), 5.0));
    float _e47 = sb_kink((along_2 / 47.0), key_1);
    float _e52 = sb_kink((along_2 / 13.0), (key_1 + 17.0));
    float wv = (amp_1 * (_e47 + (0.2 * _e52)));
    vec2 nrm_2 = (vec2(-(e_3.y), e_3.x) / vec2(len_2));
    float _e64 = sb_cross2_(e_3, (q_6 - a_9));
    float sd_2 = (_e64 / len_2);
    float sg_2 = ((sd_2 >= 0.0) ? 1.0 : -1.0);
    return SbSeg(abs((sd_2 - wv)), _e9.y, (p_44 + (nrm_2 * wv)), (p_44 - ((nrm_2 * sg_2) * 1.5)), ((((sd_2 - wv) * sd_2) < 0.0) ? 1.0 : 0.0), (((sd_2 - wv) >= 0.0) ? 1.0 : -1.0));
}

float sb_chips(float along, float key_2, float r_4) {
    float cell_6 = floor((along / 3.0));
    float _e8 = seed_v();
    float _e11 = fh21_(vec2(cell_6, ((key_2 * 7.31) + _e8)));
    float thr = mix(0.86, 0.97, smoothstep(30.0, 900.0, r_4));
    float f_16 = fract((along / 3.0));
    float side_1 = ((fract((_e11 * 37.0)) < 0.5) ? 1.0 : -1.0);
    return ((((_e11 > thr) ? ((0.3 + ((0.9 * (_e11 - thr)) / (1.0 - thr))) * (1.0 - abs(((f_16 * 2.0) - 1.0)))) : 0.0) * mix(1.6, 1.0, smoothstep(40.0, 600.0, r_4))) * side_1);
}

void sb_take(inout SbCrack c_11, SbSeg g, float age, float w_3, float chip) {
    float ch = max((chip * g.sg), 0.0);
    float _e12 = c_11.d;
    float _e14 = c_11.chip;
    if (((g.d - ch) < (_e12 - _e14))) {
        c_11.d = g.d;
        c_11.age = age;
        c_11.w = w_3;
        c_11.cp = g.cp;
        c_11.chip = ch;
        c_11.nq = g.nq;
        c_11.sw = g.sw;
        return;
    } else {
        return;
    }
}

void sb_edge_line(vec2 q_7, int k_13, int i_14, float t_2, inout SbCrack c_12) {
    SbLine _e5 = sb_line(k_13, i_14);
    float _e6 = sb_run(k_13, i_14, t_2);
    if ((_e6 <= 0.0)) {
        return;
    }
    float key_3 = ((i_14 == 2) ? ((float(k_13) * 5.3) + 40.0) : (float(((((k_13 + i_14) % SB_K) + SB_K) % SB_K)) * 3.7));
    SbSeg _e34 = sb_wseg(q_7, _e5.o, (_e5.o + (_e5.d * SB_FAR)), false, key_3);
    float along_3 = (_e34.s * SB_FAR);
    if ((along_3 < _e6)) {
        float _e39 = sb_reach(k_13, i_14, along_3);
        float _e48 = sb_chips(along_3, key_3, length(_e34.cp));
        sb_take(c_12, _e34, (t_2 - _e39), ((i_14 == 2) ? 0.85 : 1.0), _e48);
    }
    if ((_e6 < SB_FAR)) {
        float _e53 = c_12.tip;
        c_12.tip = min(_e53, length((q_7 - (_e5.o + (_e5.d * _e6)))));
        return;
    } else {
        return;
    }
}

void sb_edge_chord(vec2 q_8, int k_14, int p_22, int n_4, float t_3, inout SbCrack c_13) {
    ivec2 _e6 = sb_sides(k_14, p_22);
    vec2 _e7 = sb_chord(k_14, p_22, n_4);
    float key_4 = float((((k_14 * 64) + (p_22 * 21)) + n_4));
    float _e17 = sb_reach(k_14, _e6.x, _e7.x);
    float _e20 = sb_reach(k_14, _e6.y, _e7.y);
    float _e38 = sb_cell_hash(k_14, ((p_22 * 21) + n_4), 145u);
    float t0_4 = ((max(_e17, _e20) + 0.004) + ((0.025 + (0.11 * smoothstep(30.0, 2500.0, max(_e7.x, _e7.y)))) * _e38));
    if ((t_3 < t0_4)) {
        return;
    }
    SbLine _e43 = sb_line(k_14, _e6.x);
    SbLine _e45 = sb_line(k_14, _e6.y);
    float _e50 = sb_cell_hash(k_14, ((p_22 * 21) + n_4), 147u);
    bool flip = (_e50 < 0.5);
    vec2 a_31 = (flip ? (_e45.o + (_e45.d * _e7.y)) : (_e43.o + (_e43.d * _e7.x)));
    vec2 b_24 = (flip ? (_e43.o + (_e43.d * _e7.x)) : (_e45.o + (_e45.d * _e7.y)));
    float len_3 = length((b_24 - a_31));
    float _e81 = sb_cell_hash(k_14, ((p_22 * 21) + n_4), 148u);
    float tg = (0.035 + (0.05 * _e81));
    float grown = ((len_3 * (t_3 - t0_4)) / tg);
    SbSeg _e94 = sb_wseg(q_8, a_31, b_24, true, (50.0 + (key_4 * 0.37)));
    if (((_e94.s * len_3) < grown)) {
        float _e109 = sb_chips((_e94.s * len_3), (key_4 + 0.5), length(_e94.cp));
        sb_take(c_13, _e94, ((t_3 - t0_4) - (_e94.s * tg)), 0.62, _e109);
    }
    if ((grown < len_3)) {
        float _e113 = c_13.tip;
        c_13.tip = min(_e113, (length((q_8 - (a_31 + ((b_24 - a_31) * (grown / len_3))))) * 1.4));
        return;
    } else {
        return;
    }
}

SbCrack sb_cracks(vec2 q_9, ivec2 cell, float t_4) {
    SbCrack c_14 = SbCrack(0.0, 0.0, 0.0, 0.0, vec2(0.0), 0.0, vec2(0.0), 0.0);
    float f1_ = 9.0;
    float f2_ = 9.0;
    int m_3 = 0;
    c_14 = SbCrack(1000000000.0, 0.0, 1000000000.0, 1.0, vec2(0.0), 0.0, q_9, 0.0);
    int k_39 = cell.x;
    int p_45 = (cell.y / 21);
    int n_13 = (cell.y % 21);
    ivec2 _e20 = sb_sides(k_39, p_45);
    sb_edge_line(q_9, k_39, _e20.x, t_4, c_14);
    sb_edge_line(q_9, k_39, _e20.y, t_4, c_14);
    if ((n_13 > 0)) {
        sb_edge_chord(q_9, k_39, p_45, (n_13 - 1), t_4, c_14);
    } else {
        if ((p_45 == 2)) {
            int _e31 = sb_count(k_39, 0);
            sb_edge_chord(q_9, k_39, 0, (_e31 - 1), t_4, c_14);
        }
    }
    int _e34 = sb_count(k_39, p_45);
    if ((n_13 < _e34)) {
        sb_edge_chord(q_9, k_39, p_45, n_13, t_4, c_14);
    }
    float r_14 = length(q_9);
    if ((r_14 < 70.0)) {
        float tw = (9.004 + (r_14 / 1500.0));
        if ((t_4 > tw)) {
            vec2 g_5 = vec2((log(max(r_14, 0.5)) * 3.0), (atan(q_9.y, q_9.x) * 7.002817));
            vec2 gi = floor(g_5);
            bool loop_init_5 = true;
            while(true) {
                if (!loop_init_5) {
                    int _e117 = m_3;
                    m_3 = (_e117 + 1);
                }
                loop_init_5 = false;
                int _e62 = m_3;
                if ((_e62 < 9)) {
                } else {
                    break;
                }
                {
                    int _e65 = m_3;
                    int _e71 = m_3;
                    vec2 o_4 = vec2(float(((_e65 % 3) - 1)), float(((_e71 / 3) - 1)));
                    vec2 c_36 = (gi + o_4);
                    vec2 cw = vec2(c_36.x, (c_36.y - (44.0 * floor((c_36.y / 44.0)))));
                    float _e89 = seed_v();
                    float _e93 = fh21_((cw + vec2(_e89, 3.0)));
                    float _e94 = seed_v();
                    float _e98 = fh21_((cw + vec2(7.0, _e94)));
                    vec2 h_8 = vec2(_e93, _e98);
                    float dd = length(((((c_36 + vec2(0.15)) + (0.7 * h_8)) - g_5) * vec2(0.55, 1.0)));
                    float _e112 = f1_;
                    if ((dd < _e112)) {
                        float _e114 = f1_;
                        f2_ = _e114;
                        f1_ = dd;
                    } else {
                        float _e115 = f2_;
                        if ((dd < _e115)) {
                            f2_ = dd;
                        }
                    }
                }
            }
            float fade_1 = smoothstep(70.0, 25.0, r_14);
            float _e123 = f2_;
            float _e124 = f1_;
            float dv = ((((((_e123 - _e124) * r_14) * 0.14279968) * 0.5) + 0.2) / max(fade_1, 0.05));
            float _e137 = c_14.d;
            if ((dv < _e137)) {
                c_14.d = dv;
                c_14.age = (t_4 - tw);
                c_14.w = 0.4;
                c_14.cp = q_9;
                c_14.chip = 0.0;
                c_14.nq = q_9;
                c_14.sw = 0.0;
            }
        }
    }
    SbCrack _e150 = c_14;
    return _e150;
}

float sb_hash(int i_15, int k_15, uint s_2) {
    uint _e11 = pcg((((uint(i_15) * 73856093u) ^ (uint(k_15) * 19349663u)) ^ s_2));
    return (float(_e11) * 2.3283064e-10);
}

float sb_vn(float x_7, float z, uint s_3) {
    float ix_1 = floor(x_7);
    float iz = floor(z);
    float tx = (x_7 - ix_1);
    float tz = (z - iz);
    float sx = ((tx * tx) * (3.0 - (2.0 * tx)));
    float sz = ((tz * tz) * (3.0 - (2.0 * tz)));
    int i_67 = int(ix_1);
    int k_40 = int(iz);
    float _e21 = sb_hash(i_67, k_40, s_3);
    float _e24 = sb_hash((i_67 + 1), k_40, s_3);
    float _e27 = sb_hash(i_67, (k_40 + 1), s_3);
    float _e32 = sb_hash((i_67 + 1), (k_40 + 1), s_3);
    return (((_e21 + ((_e24 - _e21) * sx)) + ((_e27 - _e21) * sz)) + (((((_e21 - _e24) - _e27) + _e32) * sx) * sz));
}

int sb_sky(float qx, float qz) {
    float _e2 = seed_v();
    uint s_18 = uint(_e2);
    float cx = floor((qx / 6.0));
    float cz = floor((qz / 6.0));
    float _e20 = sb_vn(((cx + 0.5) / 6.0), ((cz + 0.5) / 6.0), (s_18 ^ 961u));
    float _e25 = sb_hash(int(cx), int(cz), (s_18 ^ 962u));
    float n_14 = (_e20 + (0.16 * (_e25 - 0.5)));
    if ((n_14 > 0.62)) {
        return 2;
    }
    float _e40 = sb_vn((qx / 23.0), (qz / 23.0), (s_18 ^ 963u));
    return ((_e40 > 0.66) ? 1 : 0);
}

vec3 sb_block_rgb(int m_4) {
    switch(m_4) {
        case 0: {
            return vec3(0.45490196, 0.65882355, 0.99215686);
        }
        case 1: {
            return vec3(0.5568628, 0.7058824, 0.98039216);
        }
        case 2: {
            return vec3(0.9764706, 0.99607843, 0.99607843);
        }
        case 3: {
            return vec3(0.5568628, 0.7058824, 0.98039216);
        }
        case 4: {
            return vec3(0.4, 0.6, 0.84705883);
        }
        case 5: {
            return vec3(0.05882353, 0.043137256, 0.09803922);
        }
        default: {
            return vec3(0.12941177, 0.039215688, 0.23529412);
        }
    }
}

vec3 sb_qrot(vec4 q_10, vec3 v_6) {
    vec3 t_47 = (2.0 * cross(q_10.xyz, v_6));
    return ((v_6 + (q_10.w * t_47)) + cross(q_10.xyz, t_47));
}

vec3 sb_qinv(vec4 q_11, vec3 v_7) {
    vec3 _e6 = sb_qrot(vec4(-(q_11.xyz), q_11.w), v_7);
    return _e6;
}

vec4 sb_slerp(vec4 a_10, vec4 b0_, float u_6) {
    vec4 b_8 = vec4(0.0);
    float d_3 = 0.0;
    b_8 = b0_;
    vec4 _e4 = b_8;
    d_3 = dot(a_10, _e4);
    float _e7 = d_3;
    if ((_e7 < 0.0)) {
        vec4 _e10 = b_8;
        b_8 = -(_e10);
        float _e12 = d_3;
        d_3 = -(_e12);
    }
    float _e14 = d_3;
    if ((_e14 > 0.9995)) {
        vec4 _e17 = b_8;
        return normalize(mix(a_10, _e17, u_6));
    }
    float _e20 = d_3;
    float th_5 = acos(clamp(_e20, -1.0, 1.0));
    vec4 _e30 = b_8;
    return (((a_10 * sin(((1.0 - u_6) * th_5))) + (_e30 * sin((u_6 * th_5)))) / vec4(sin(th_5)));
}

bool t_sag(float t_5, int i_16) {
    bool local_20 = false;
    float _e9 = sb_w(((SB_SH + (uint(i_16) * SB_SW)) + 12u));
    if ((t_5 > (_e9 - SB_SAG))) {
        local_20 = (t_5 < _e9);
    } else {
        local_20 = false;
    }
    bool _e17 = local_20;
    return _e17;
}

vec4 sb_axis_q(vec3 ax_2, float ang_4) {
    return vec4((ax_2 * sin((ang_4 * 0.5))), cos((ang_4 * 0.5)));
}

vec4 sb_qmul(vec4 a_11, vec4 b_9) {
    return vec4((((a_11.w * b_9.xyz) + (b_9.w * a_11.xyz)) + cross(a_11.xyz, b_9.xyz)), ((a_11.w * b_9.w) - dot(a_11.xyz, b_9.xyz)));
}

vec2 sb_slam(float a_12) {
    if ((a_12 < 0.0)) {
        return vec2(0.13, 0.0);
    }
    if ((a_12 < SB_SLAM)) {
        float x_11 = (a_12 / SB_SLAM);
        return vec2((SB_SLAM_A * (1.0 - (x_11 * x_11))), (0.8 * sin(((3.14159 * x_11) * 0.5))));
    }
    float y = clamp(((a_12 - SB_SLAM) / 0.51), 0.0, 1.0);
    return vec2(((0.018 * sin((3.14159 * y))) * (1.0 - y)), (((0.8 * (1.0 - y)) * (1.0 - y)) * (1.0 + (2.0 * y))));
}

SbPose sb_pose(int i_17, float t_6) {
    bool local_21 = false;
    vec4 q_12 = vec4(0.0);
    uint b_25 = (SB_SH + (uint(i_17) * SB_SW));
    float _e9 = sb_w((b_25 + 12u));
    float _e12 = sb_w((b_25 + 13u));
    float _e15 = sb_w((b_25 + 9u));
    float _e18 = sb_w((b_25 + 10u));
    float _e25 = sb_w((b_25 + 11u));
    vec3 c0_2 = vec3(_e18, (SB_H + (0.5 * _e15)), _e25);
    float _e29 = sb_w((b_25 + 16u));
    float _e32 = sb_w((b_25 + 17u));
    float _e35 = sb_w((b_25 + 18u));
    float _e38 = sb_w((b_25 + 19u));
    vec4 q1_2 = vec4(_e29, _e32, _e35, _e38);
    float _e42 = sb_w((b_25 + 20u));
    float _e45 = sb_w((b_25 + 21u));
    float _e48 = sb_w((b_25 + 22u));
    vec3 c1_ = vec3(_e42, _e45, _e48);
    float _e52 = sb_w((b_25 + 14u));
    if ((t_6 < (_e9 - SB_SAG))) {
        return SbPose(vec4(0.0, 0.0, 0.0, 1.0), c0_2, 0, 0.0);
    }
    float _e66 = sb_w((b_25 + 25u));
    float _e69 = sb_w((b_25 + 26u));
    float _e72 = sb_w((b_25 + 27u));
    vec3 foot_1 = vec3(_e66, _e69, _e72);
    vec3 v1_ = (c1_ - foot_1);
    vec3 hg = normalize((vec3(-(v1_.z), 0.0, v1_.x) + vec3(0.0001, 0.0, 0.0)));
    vec2 _e87 = sb_slam((t_6 - _e12));
    vec4 _e89 = sb_axis_q(hg, _e87.x);
    vec4 _e90 = sb_qmul(_e89, q1_2);
    vec3 _e91 = sb_qrot(_e89, v1_);
    vec3 ce = ((foot_1 + _e91) - vec3(0.0, _e87.y, 0.0));
    if ((t_6 >= _e12)) {
        if ((_e52 > 0.0)) {
            local_21 = (t_6 > (_e52 + 0.1));
        } else {
            local_21 = false;
        }
        bool _e107 = local_21;
        return SbPose(_e90, ce, (_e107 ? 3 : 2), 1.0);
    }
    float _e115 = sb_w((b_25 + 23u));
    float _e118 = sb_w((b_25 + 24u));
    vec2 lay = vec2(_e115, _e118);
    vec3 hinge = normalize((vec3(-(lay.y), 0.0, lay.x) + vec3(0.0001, 0.0, 0.0)));
    float s_19 = smoothstep((_e9 - SB_SAG), _e9, t_6);
    vec4 _e137 = sb_axis_q(hinge, ((-0.07 * s_19) * s_19));
    vec3 cs = (c0_2 - vec3(0.0, ((4.0 * s_19) * s_19), 0.0));
    if ((t_6 < _e9)) {
        return SbPose(_e137, cs, 1, 0.0);
    }
    float u_18 = clamp(((t_6 - _e9) / max((_e12 - _e9), 0.1)), 0.0, 1.0);
    vec4 _e158 = sb_slerp(_e137, _e90, smoothstep(0.0, 1.0, u_18));
    q_12 = _e158;
    float wob = (((0.05 * sin(((2.51328 * (t_6 - _e9)) + (float(i_17) * 1.7)))) * sin((3.14159 * u_18))) + ((0.025 * sin(((1.445136 * (t_6 - _e9)) + float(i_17)))) * sin((3.14159 * u_18))));
    vec4 _e197 = sb_axis_q(normalize((vec3(lay.x, 0.0, lay.y) + vec3(0.0001, 0.0, 0.0))), wob);
    vec4 _e198 = q_12;
    vec4 _e199 = sb_qmul(_e197, _e198);
    q_12 = _e199;
    vec3 c_37 = vec3(mix(cs.x, ce.x, pow(u_18, 1.5)), mix(cs.y, ce.y, pow(u_18, 2.3)), mix(cs.z, ce.z, pow(u_18, 1.5)));
    vec4 _e216 = q_12;
    return SbPose(_e216, c_37, 1, u_18);
}

vec3 sb_poly(vec3 ro, vec3 rd_3, uint b_10, float th, float grow) {
    float t0_ = -1000000000.0;
    float t1_ = 1000000000.0;
    float face = 0.0;
    int k_16 = 0;
    float h_9 = ((0.5 * th) + grow);
    if ((abs(rd_3.y) < 1e-6)) {
        if ((abs(ro.y) > h_9)) {
            return vec3(1.0, -1.0, 0.0);
        }
    } else {
        float a_32 = ((-(h_9) - ro.y) / rd_3.y);
        float c_38 = ((h_9 - ro.y) / rd_3.y);
        t0_ = min(a_32, c_38);
        t1_ = max(a_32, c_38);
        face = ((rd_3.y > 0.0) ? 0.0 : 1.0);
    }
    float _e44 = sb_w((b_10 + 8u));
    int n_15 = int(_e44);
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e127 = k_16;
            k_16 = (_e127 + 1);
        }
        loop_init_6 = false;
        int _e48 = k_16;
        if ((_e48 < 4)) {
        } else {
            break;
        }
        {
            int _e51 = k_16;
            if ((_e51 >= n_15)) {
                break;
            }
            int _e53 = k_16;
            int k1_ = ((_e53 + 1) % n_15);
            int _e57 = k_16;
            float _e62 = sb_w((b_10 + uint((2 * _e57))));
            int _e63 = k_16;
            float _e70 = sb_w((b_10 + uint(((2 * _e63) + 1))));
            vec2 p_46 = vec2(_e62, _e70);
            float _e76 = sb_w((b_10 + uint((2 * k1_))));
            float _e83 = sb_w((b_10 + uint(((2 * k1_) + 1))));
            vec2 q_28 = vec2(_e76, _e83);
            vec2 e_4 = (q_28 - p_46);
            float el = max(length(e_4), 0.0001);
            float al_2 = (((e_4.x * (ro.z - p_46.y)) - (e_4.y * (ro.x - p_46.x))) + (grow * el));
            float be = ((e_4.x * rd_3.z) - (e_4.y * rd_3.x));
            if ((abs(be) < 1e-7)) {
                if ((al_2 < 0.0)) {
                    return vec3(1.0, -1.0, 0.0);
                }
                continue;
            }
            float c_39 = (-(al_2) / be);
            if ((be > 0.0)) {
                float _e122 = t0_;
                if ((c_39 > _e122)) {
                    t0_ = c_39;
                    face = 2.0;
                }
            } else {
                float _e125 = t1_;
                t1_ = min(_e125, c_39);
            }
        }
    }
    float _e130 = t0_;
    float _e131 = t1_;
    float _e132 = face;
    return vec3(_e130, _e131, _e132);
}

vec3 sb_prism(vec3 ro_1, vec3 rd_4, int i_18, float grow_1) {
    uint b_26 = (SB_SH + (uint(i_18) * SB_SW));
    float _e11 = sb_w((b_26 + 9u));
    vec3 _e12 = sb_poly(ro_1, rd_4, b_26, _e11, grow_1);
    return _e12;
}

float sb_inset(vec2 l_1, int i_19) {
    float d_4 = 1000000000.0;
    int k_17 = 0;
    uint b_27 = (SB_SH + (uint(i_19) * SB_SW));
    float _e9 = sb_w((b_27 + 8u));
    int n_16 = int(_e9);
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            int _e61 = k_17;
            k_17 = (_e61 + 1);
        }
        loop_init_7 = false;
        int _e15 = k_17;
        if ((_e15 < 4)) {
        } else {
            break;
        }
        {
            int _e18 = k_17;
            if ((_e18 >= n_16)) {
                break;
            }
            int _e20 = k_17;
            int k1_1 = ((_e20 + 1) % n_16);
            int _e24 = k_17;
            float _e29 = sb_w((b_27 + uint((2 * _e24))));
            int _e30 = k_17;
            float _e37 = sb_w((b_27 + uint(((2 * _e30) + 1))));
            vec2 p_47 = vec2(_e29, _e37);
            float _e43 = sb_w((b_27 + uint((2 * k1_1))));
            float _e50 = sb_w((b_27 + uint(((2 * k1_1) + 1))));
            vec2 q_29 = vec2(_e43, _e50);
            vec2 e_5 = (q_29 - p_47);
            float _e53 = d_4;
            float _e55 = sb_cross2_(e_5, (l_1 - p_47));
            d_4 = min(_e53, (_e55 / max(length(e_5), 0.0001)));
        }
    }
    float _e64 = d_4;
    return _e64;
}

float sb_crumb(vec3 cell_1, int i_20) {
    float _e9 = fh31_((cell_1 + vec3((float(i_20) * 31.7), 0.0, 7.0)));
    float _e21 = gnoise3_(((cell_1 * 0.085) + vec3((float(i_20) * 5.0), 0.0, 0.0)));
    return clamp(((0.45 * _e9) + (0.55 * (0.5 + (1.6 * (_e21 - 0.5))))), 0.0, 1.0);
}

int sb_block_of(vec3 l_2, int i_21, vec3 cellw) {
    uint b_28 = (SB_SH + (uint(i_21) * SB_SW));
    float _e10 = sb_w((b_28 + 9u));
    float d_20 = (l_2.y + (0.5 * _e10));
    float _e16 = sb_inset(l_2.xz, i_21);
    if ((_e16 < 1.0)) {
        return 4;
    }
    if ((d_20 < 1.15)) {
        float _e25 = sb_w((b_28 + 10u));
        float _e30 = sb_w((b_28 + 11u));
        int _e32 = sb_sky((l_2.x + _e25), (l_2.z + _e30));
        return _e32;
    }
    if ((d_20 > (_e10 - 1.15))) {
        ivec3 wc = ivec3(floor(cellw));
        float _e44 = seed_v();
        float _e48 = sb_hash(((wc.x * 7) + wc.y), wc.z, (uint(_e44) ^ 965u));
        return ((_e48 < 0.07) ? 6 : 5);
    }
    return 3;
}

float sb_lids(float t_7) {
    float peer = (0.075 * smoothstep(12.5, 13.6, t_7));
    float slit = (0.05 * smoothstep(14.4, 15.099999, t_7));
    float wide_1 = smoothstep(15.349999, 17.3, t_7);
    float blink = (1.0 - (smoothstep(SB_BLINK, 30.39, t_7) * (1.0 - smoothstep(30.51, 31.1, t_7))));
    float shut = (1.0 - smoothstep(SB_SHUT, 36.75, t_7));
    return ((max(max(peer, slit), wide_1) * blink) * shut);
}

float sb_stare(float t_8) {
    float lock = (smoothstep(19.449999, 19.699999, t_8) * (1.0 - smoothstep(20.35, 23.65, t_8)));
    float fl = (smoothstep(34.3, 35.0, t_8) * (1.0 - smoothstep(SB_AWAY, SB_SHUT, t_8)));
    return max(lock, fl);
}

float sb_eye_d(float t_9) {
    float d_21 = mix((97.600006 + 70.0), 97.600006, smoothstep(SB_ARRIVE, 14.6, t_9));
    return mix(d_21, 1600.0, smoothstep(36.75, 40.75, t_9));
}

float sb_eye_off(float t_10) {
    float x_12 = clamp(((t_10 - SB_ARRIVE) / 2.0), 0.0, 1.0);
    float c_40 = (x_12 - 1.0);
    float come = ((1.0 + (((1.25 * c_40) * c_40) * c_40)) + ((0.25 * c_40) * c_40));
    float y_1 = clamp(((t_10 - SB_AWAY) / 1.4), 0.0, 1.0);
    return ((2.3 * (1.0 - come)) + (((2.5 * y_1) * y_1) * (3.0 - (2.0 * y_1))));
}

EyF sb_eye_head(float t_11) {
    float _e1 = seed_v();
    vec3 H_3 = vec3(0.0, 560.0, 0.0);
    vec4 _e9 = _group_0_binding_4_fs.mod_params[3];
    vec2 _e11 = anchor_xz();
    vec2 me = (_e9.xz - _e11);
    vec3 m3_ = ((dot(me, me) > 1.0) ? vec3(me.x, 0.0, me.y) : vec3(0.0, 0.0, 300.0));
    vec3 w_7 = normalize((H_3 - m3_));
    vec3 z0_ = normalize(mix(vec3(0.0, -1.0, 0.0), -(w_7), 0.7));
    vec3 x0_1 = normalize(cross(normalize(vec3(m3_.x, 0.0, m3_.z)), z0_));
    float sg_3 = ((fract((_e1 * 0.137)) > 0.5) ? 1.0 : -1.0);
    vec3 side_2 = (-(x0_1) * sg_3);
    float _e52 = sb_eye_off(t_11);
    float _e53 = sb_eye_d(t_11);
    vec3 e_6 = ((H_3 + (w_7 * _e53)) + ((side_2 * _e52) * 150.0));
    vec3 z_3 = normalize((z0_ - ((side_2 * 0.25) * min(_e52, 1.5))));
    vec3 x1_1 = normalize((x0_1 - (z_3 * dot(x0_1, z_3))));
    vec3 y_2 = cross(z_3, x1_1);
    vec3 x_13 = (x1_1 * sg_3);
    return EyF(e_6, x_13, y_2, z_3, vec3(0.0, 0.0, 1.0));
}

vec3 sb_eye_gaze(EyF h, vec3 ro_2, float t_12) {
    vec3 g_1 = vec3(0.0);
    float _e3 = seed_v();
    vec3 e_7 = h.e;
    float u_19 = (max((t_12 - SB_ARRIVE), 0.0) * 1.3);
    float k_41 = floor(u_19);
    float _e16 = fh21_(vec2(k_41, (_e3 + 5.0)));
    float sm = clamp(((fract(u_19) - (0.3 * _e16)) / 0.14), 0.0, 1.0);
    float c_41 = (sm - 1.0);
    float jm = ((1.0 + (((1.6 * c_41) * c_41) * c_41)) + ((0.6 * c_41) * c_41));
    float _e38 = fh21_(vec2((k_41 - 1.0), _e3));
    float _e44 = fh21_(vec2((k_41 - 1.0), (_e3 + 3.0)));
    vec2 p0_ = (vec2(_e38, _e44) - vec2(0.5));
    float _e50 = fh21_(vec2(k_41, _e3));
    float _e54 = fh21_(vec2(k_41, (_e3 + 3.0)));
    vec2 p1_ = (vec2(_e50, _e54) - vec2(0.5));
    vec2 pl_2 = (mix(p0_, p1_, jm) * 320.0);
    vec3 srch = normalize((vec3(pl_2.x, 0.0, pl_2.y) - e_7));
    float xl = clamp(((t_12 - SB_LOCK) / 0.6), 0.0, 1.0);
    float cl = (xl - 1.0);
    float f_17 = ((t_12 < SB_LOCK) ? 0.0 : ((1.0 + (((1.8 * cl) * cl) * cl)) + ((0.8 * cl) * cl)));
    float tt_2 = (max(((t_12 - SB_LOCK) - 0.6), 0.0) / 1.9);
    float kk_3 = floor(tt_2);
    float jm2_ = smoothstep(0.0, 0.05, fract(tt_2));
    float _e105 = fh21_(vec2((kk_3 - 1.0), _e3));
    float _e111 = fh21_(vec2((kk_3 - 1.0), (_e3 + 3.0)));
    vec2 j0_ = vec2(_e105, _e111);
    float _e114 = fh21_(vec2(kk_3, _e3));
    float _e118 = fh21_(vec2(kk_3, (_e3 + 3.0)));
    vec2 j1_ = vec2(_e114, _e118);
    vec2 jit = (((mix(j0_, j1_, jm2_) - vec2(0.5)) * 0.05) * smoothstep(19.75, 20.15, t_12));
    vec3 gv = normalize((mix(srch, normalize((ro_2 - e_7)), f_17) + (((h.x * jit.x) + (h.y * jit.y)) * f_17)));
    g_1 = vec3(dot(gv, h.x), dot(gv, h.y), dot(gv, h.z));
    float _e152 = g_1.z;
    float ang_6 = acos(clamp(_e152, -1.0, 1.0));
    float a2_ = (0.62 * tanh((ang_6 / 0.62)));
    vec3 _e162 = g_1;
    return vec3((normalize((_e162.xy + vec2(1e-5, 0.0))) * sin(a2_)), cos(a2_));
}

float ey_pn(vec2 p_23, float n_5) {
    vec2 i_68 = floor(p_23);
    vec2 f_18 = (p_23 - i_68);
    vec2 u_20 = (((f_18 * f_18) * f_18) * ((f_18 * ((f_18 * 6.0) - vec2(15.0))) + vec2(10.0)));
    float i0_ = (i_68.x - (n_5 * floor((i_68.x / n_5))));
    float i1_ = (((i0_ + 1.0) >= n_5) ? 0.0 : (i0_ + 1.0));
    vec2 _e31 = grad2_(vec2(i0_, i_68.y));
    float a_33 = dot(_e31, f_18);
    vec2 _e35 = grad2_(vec2(i1_, i_68.y));
    float b_29 = dot(_e35, (f_18 - vec2(1.0, 0.0)));
    vec2 _e45 = grad2_(vec2(i0_, (i_68.y + 1.0)));
    float c_42 = dot(_e45, (f_18 - vec2(0.0, 1.0)));
    vec2 _e55 = grad2_(vec2(i1_, (i_68.y + 1.0)));
    float d_22 = dot(_e55, (f_18 - vec2(1.0, 1.0)));
    return (mix(mix(a_33, b_29, u_20.x), mix(c_42, d_22, u_20.x), u_20.y) * 0.9);
}

float ey_smax(float a_13, float b_11, float k_18) {
    float h_10 = clamp((0.5 + ((0.5 * (b_11 - a_13)) / k_18)), 0.0, 1.0);
    return (mix(a_13, b_11, h_10) + ((k_18 * h_10) * (1.0 - h_10)));
}

float ey_face(vec2 p_24) {
    float z_1 = 0.0;
    vec2 q_30 = vec2((p_24.x * 0.85), (p_24.y * ((p_24.y > 0.0) ? 1.55 : 1.35)));
    float rr = length(q_30);
    z_1 = (0.4 + (0.65 * smoothstep(0.85, 1.7, rr)));
    float _e22 = z_1;
    z_1 = (_e22 + ((0.15 * smoothstep(0.8, 1.4, p_24.y)) * (1.0 - smoothstep(0.7, 1.7, p_24.x))));
    float _e37 = z_1;
    z_1 = (_e37 + ((0.45 * (1.0 - smoothstep(-1.9, -1.0, p_24.x))) * (1.0 - smoothstep(-0.3, 1.2, p_24.y))));
    float _e54 = z_1;
    z_1 = (_e54 - (0.4 * smoothstep(1.2, 2.4, p_24.x)));
    float _e62 = z_1;
    return _e62;
}

float ey_h(vec2 p_25, vec3 cb, float op) {
    float lid = 0.0;
    float r2_1 = dot(p_25, p_25);
    lid = sqrt(max((1.21 - r2_1), 0.0));
    vec2 dc = (p_25 - (cb.xy * 2.0618556));
    float _e14 = lid;
    lid = (_e14 + (0.075 * exp((-(dot(dc, dc)) / 0.17))));
    float u_21 = clamp((p_25.x / 1.05), -1.0, 1.0);
    float yc = ((0.58 + (0.2 * (1.0 - (u_21 * u_21)))) - (0.05 * u_21));
    float fo = ((p_25.y - yc) / 0.07);
    float _e43 = lid;
    lid = (_e43 - (((0.035 + (0.05 * op)) * exp((-(fo) * fo))) * (1.0 - (u_21 * u_21))));
    float yl = (-0.62 - (0.1 * (1.0 - (u_21 * u_21))));
    float fl_1 = ((p_25.y - yl) / 0.1);
    float _e68 = lid;
    lid = (_e68 - ((0.025 * exp((-(fl_1) * fl_1))) * (1.0 - (u_21 * u_21))));
    float _e79 = lid;
    float _e80 = ey_face(p_25);
    float _e82 = ey_smax(_e79, _e80, 0.22);
    return _e82;
}

vec2 ey_fiss(vec2 p_26, float op_1, float wide, float gy) {
    float u_22 = clamp((p_26.x / 0.9), -1.0, 1.0);
    float b_30 = max((1.0 - (u_22 * u_22)), 1e-5);
    float mid = ((-0.1 + (0.05 * b_30)) + (0.05 * u_22));
    float fo_1 = ((gy * sqrt(b_30)) * op_1);
    float up_1 = ((mid + ((((0.47 + (0.15 * wide)) * pow(b_30, 0.62)) * (1.0 - (0.1 * u_22))) * op_1)) + (0.3 * fo_1));
    float lo_5 = ((mid - (((0.36 * pow(b_30, 0.85)) * (1.0 + (0.08 * u_22))) * sqrt(op_1))) + (0.14 * fo_1));
    return vec2(min((p_26.y - lo_5), (up_1 - p_26.y)), (up_1 - p_26.y));
}

vec3 ey_env(vec3 pw, vec3 r_5, float t_13, vec3 world) {
    vec3 up_2 = (world * 0.22);
    if ((r_5.y > -0.01)) {
        return up_2;
    }
    vec2 q_31 = (pw.xz + (r_5.xz * (min((SB_H - pw.y), 0.0) / r_5.y)));
    ivec2 _e20 = sb_cell(q_31);
    float o_5 = (0.85 * (1.0 - smoothstep(0.0, 260.0, length(q_31))));
    float _e32 = sb_cell_hash(_e20.x, _e20.y, 129u);
    float glass_1 = (0.2 + (0.25 * _e32));
    float k_42 = ((1.0 - smoothstep(-0.3, -0.02, r_5.y)) * (1.0 - smoothstep(1200.0, 3000.0, length(q_31))));
    return mix(up_2, (world * mix(glass_1, 1.0, o_5)), k_42);
}

float hd_flare(float t_14) {
    float a_34 = (t_14 - HD_FLARE);
    return (smoothstep(-0.05, 0.03, a_34) * exp((-(max((a_34 - 0.03), 0.0)) / 0.75)));
}

vec4 sb_eye(vec3 ro_3, vec3 rd_5, float t_15, float px_2, float nk) {
    EyF f = EyF(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    float ta = 0.0;
    float tb = 0.0;
    bool hit_1 = false;
    int i_22 = 1;
    int i_23 = 0;
    float th_1 = 0.0;
    vec3 p_27 = vec3(0.0);
    vec2 fs = vec2(0.0);
    int kind_1 = 0;
    bool corn = false;
    float kk_1 = 1.0;
    bool local_22 = false;
    float te = 1000000000.0;
    bool local_23 = false;
    bool local_24 = false;
    float a_14 = 0.0;
    float b_12 = 0.0;
    int i_24 = 0;
    vec3 n_6 = vec3(0.0);
    vec3 col = vec3(0.0);
    vec3 alb = vec3(0.0);
    float cover = 1.0;
    bool local_25 = false;
    bool local_26 = false;
    bool local_27 = false;
    bool local_28 = false;
    vec3 bump = vec3(0.0);
    float tight = 0.0;
    int i_25 = 0;
    vec3 glow = vec3(0.0);
    vec3 iris = vec3(0.0);
    vec3 inner = vec3(0.0);
    EyF _e5 = sb_eye_head(t_15);
    f = _e5;
    vec3 _e8 = f.e;
    vec3 ocw = ((ro_3 - _e8) / vec3(78.0));
    vec3 _e14 = f.x;
    vec3 _e17 = f.y;
    vec3 _e20 = f.z;
    vec3 o_6 = vec3(dot(ocw, _e14), dot(ocw, _e17), dot(ocw, _e20));
    vec3 _e24 = f.x;
    vec3 _e27 = f.y;
    vec3 _e30 = f.z;
    vec3 d_23 = vec3(dot(rd_5, _e24), dot(rd_5, _e27), dot(rd_5, _e30));
    if ((d_23.z > -0.06)) {
        return vec4(0.0);
    }
    float t0_5 = ((1.7 - o_6.z) / d_23.z);
    float t1_2 = ((0.3 - o_6.z) / d_23.z);
    if ((length((o_6.xy + (d_23.xy * (0.5 * (t0_5 + t1_2))))) > (EY_FACE + ((0.5 * (t1_2 - t0_5)) * length(d_23.xy))))) {
        return vec4(0.0);
    }
    EyF _e68 = f;
    vec3 _e69 = sb_eye_gaze(_e68, ro_3, t_15);
    f.g = _e69;
    vec3 _e71 = f.g;
    vec3 cb_1 = (_e71 * EY_CD);
    float _e74 = sb_lids(t_15);
    float _e75 = sb_stare(t_15);
    ta = t0_5;
    tb = t1_2;
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e97 = i_22;
            i_22 = (_e97 + 1);
        }
        loop_init_8 = false;
        int _e82 = i_22;
        if ((_e82 <= 24)) {
        } else {
            break;
        }
        {
            int _e85 = i_22;
            float tt_3 = mix(t0_5, t1_2, (float(_e85) / 24.0));
            vec3 p_48 = (o_6 + (d_23 * tt_3));
            float _e94 = ey_h(p_48.xy, cb_1, _e74);
            if ((p_48.z < _e94)) {
                tb = tt_3;
                hit_1 = true;
                break;
            }
            ta = tt_3;
        }
    }
    bool _e100 = hit_1;
    if (!(_e100)) {
        return vec4(0.0);
    }
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            int _e120 = i_23;
            i_23 = (_e120 + 1);
        }
        loop_init_9 = false;
        int _e106 = i_23;
        if ((_e106 < 6)) {
        } else {
            break;
        }
        {
            float _e109 = ta;
            float _e110 = tb;
            float tm_1 = (0.5 * (_e109 + _e110));
            vec3 p_49 = (o_6 + (d_23 * tm_1));
            float _e118 = ey_h(p_49.xy, cb_1, _e74);
            if ((p_49.z < _e118)) {
                tb = tm_1;
            } else {
                ta = tm_1;
            }
        }
    }
    float _e123 = tb;
    th_1 = _e123;
    float _e125 = th_1;
    p_27 = (o_6 + (d_23 * _e125));
    vec3 _e129 = p_27;
    vec3 _e131 = p_27;
    float _e137 = f.g.y;
    vec2 _e138 = ey_fiss((_e129.xy / vec2(length(_e131))), _e74, _e75, _e137);
    fs = _e138;
    float _e147 = fs.x;
    if ((_e147 > 0.0)) {
        vec3 _e152 = p_27;
        vec3 _e154 = p_27;
        local_22 = (dot(_e152.xy, _e154.xy) < 1.0);
    } else {
        local_22 = false;
    }
    bool _e160 = local_22;
    if (_e160) {
        float bq = dot(o_6, d_23);
        float disc = ((bq * bq) - (dot(o_6, o_6) - 1.0));
        if ((disc > 0.0)) {
            te = (-(bq) - sqrt(disc));
        }
        vec3 oc2_ = (o_6 - cb_1);
        float bq2_ = dot(oc2_, d_23);
        float disc2_ = ((bq2_ * bq2_) - (dot(oc2_, oc2_) - 0.4096));
        if ((disc2_ > 0.0)) {
            float tc_2 = (-(bq2_) - sqrt(disc2_));
            float _e186 = te;
            if ((tc_2 < _e186)) {
                vec3 _e193 = f.g;
                local_23 = (dot((o_6 + (d_23 * tc_2)), _e193) > EY_LZ);
            } else {
                local_23 = false;
            }
            bool _e198 = local_23;
            if (_e198) {
                te = tc_2;
                corn = true;
            }
        }
        float _e200 = te;
        vec3 pe = (o_6 + (d_23 * _e200));
        float _e203 = te;
        if ((_e203 < 100000000.0)) {
            float _e214 = f.g.y;
            vec2 _e215 = ey_fiss((pe.xy / vec2(length(pe))), _e74, _e75, _e214);
            local_24 = (_e215.x > 0.0);
        } else {
            local_24 = false;
        }
        bool _e220 = local_24;
        if (_e220) {
            kind_1 = 2;
            float _e222 = te;
            th_1 = _e222;
        } else {
            float _e223 = th_1;
            a_14 = _e223;
            float _e225 = te;
            float _e226 = th_1;
            b_12 = min(_e225, (_e226 + 0.7));
            bool loop_init_10 = true;
            while(true) {
                if (!loop_init_10) {
                    int _e254 = i_24;
                    i_24 = (_e254 + 1);
                }
                loop_init_10 = false;
                int _e233 = i_24;
                if ((_e233 < 6)) {
                } else {
                    break;
                }
                {
                    float _e236 = a_14;
                    float _e237 = b_12;
                    float m_17 = (0.5 * (_e236 + _e237));
                    vec3 pm = (o_6 + (d_23 * m_17));
                    float _e249 = f.g.y;
                    vec2 _e250 = ey_fiss((pm.xy / vec2(length(pm))), _e74, _e75, _e249);
                    if ((_e250.x > 0.0)) {
                        a_14 = m_17;
                    } else {
                        b_12 = m_17;
                    }
                }
            }
            kind_1 = 1;
            float _e258 = b_12;
            vec3 _e264 = p_27;
            kk_1 = clamp(((length((o_6 + (d_23 * _e258))) - 1.0) / max((length(_e264) - 1.0), 0.001)), 0.0, 1.0);
            float _e272 = b_12;
            th_1 = _e272;
            corn = false;
        }
        float _e274 = th_1;
        p_27 = (o_6 + (d_23 * _e274));
        vec3 _e277 = p_27;
        vec3 _e279 = p_27;
        float _e285 = f.g.y;
        vec2 _e286 = ey_fiss((_e277.xy / vec2(length(_e279))), _e74, _e75, _e285);
        fs = _e286;
    }
    float _e287 = th_1;
    float aa = max((px_2 * _e287), 0.0015);
    float _e291 = seed_v();
    vec3 _e293 = f.e;
    vec3 _e295 = f.x;
    float _e297 = p_27.x;
    vec3 _e300 = f.y;
    float _e302 = p_27.y;
    vec3 _e306 = f.z;
    float _e308 = p_27.z;
    vec3 pw_1 = (_e293 + ((((_e295 * _e297) + (_e300 * _e302)) + (_e306 * _e308)) * SB_EYE_R));
    vec3 hc = vec3(0.0, 560.0, 0.0);
    vec3 lv = (hc - pw_1);
    float l2_2 = dot(lv, lv);
    vec3 ld = (lv * inversesqrt(l2_2));
    float night = mix(0.18, 1.0, nk);
    vec4 _e327 = _group_0_binding_4_fs.sky_color;
    vec3 _e329 = srgb_to_linear(_e327.xyz);
    vec3 world_1 = (((_e329 * 0.55) + vec3(0.15, 0.17, 0.14)) * night);
    vec3 lc = ((((world_1 * EY_LIT) * 7200.0) / vec3((7200.0 + l2_2))) * clamp(((-(ld.y) * 1.3) + 0.15), 0.0, 1.0));
    float _e357 = _group_0_binding_4_fs.sun.x;
    float _e361 = _group_0_binding_4_fs.sun.z;
    vec3 sh = vec3(_e357, 0.0, _e361);
    vec3 ls = normalize(((hc + (sh * (40.0 / max(length(sh), 0.05)))) - pw_1));
    vec3 _e373 = p_27;
    n_6 = _e373;
    int _e376 = kind_1;
    if ((_e376 == 0)) {
        vec3 _e379 = p_27;
        float _e381 = ey_h(_e379.xy, cb_1, _e74);
        vec3 _e382 = p_27;
        float _e387 = ey_h((_e382.xy + vec2(0.004, 0.0)), cb_1, _e74);
        vec3 _e391 = p_27;
        float _e396 = ey_h((_e391.xy + vec2(0.0, 0.004)), cb_1, _e74);
        n_6 = normalize(vec3((-((_e387 - _e381)) / 0.004), (-((_e396 - _e381)) / 0.004), 1.0));
    } else {
        int _e403 = kind_1;
        if ((_e403 == 1)) {
            vec3 _e406 = p_27;
            vec3 _e408 = p_27;
            vec2 dp_2 = (_e406.xy / vec2(length(_e408)));
            float s0_1 = fs.x;
            float _e419 = f.g.y;
            vec2 _e420 = ey_fiss((dp_2 + vec2(0.004, 0.0)), _e74, _e75, _e419);
            float sx_1 = (_e420.x - s0_1);
            float _e428 = f.g.y;
            vec2 _e429 = ey_fiss((dp_2 + vec2(0.0, 0.004)), _e74, _e75, _e428);
            float sy = (_e429.x - s0_1);
            vec3 _e440 = p_27;
            vec3 _e445 = p_27;
            vec3 _e446 = p_27;
            float _e450 = kk_1;
            n_6 = normalize(mix(normalize((vec3(normalize((vec2(sx_1, sy) + vec2(1e-6, 0.0))), 0.0) + (_e440 * 0.55))), (_e445 / vec3(length(_e446))), smoothstep(0.4, 1.0, _e450)));
        } else {
            bool _e456 = corn;
            if (_e456) {
                vec3 _e457 = p_27;
                n_6 = ((_e457 - cb_1) / vec3(0.64));
            }
        }
    }
    vec3 _e463 = f.x;
    float _e465 = n_6.x;
    vec3 _e468 = f.y;
    float _e470 = n_6.y;
    vec3 _e474 = f.z;
    float _e476 = n_6.z;
    vec3 nw = (((_e463 * _e465) + (_e468 * _e470)) + (_e474 * _e476));
    vec3 rw = reflect(rd_5, nw);
    float hs_3 = clamp(dot(rw, ls), 0.0, 1.0);
    float _e483 = fs.x;
    float _e491 = fs.y;
    float lid_ao = (mix(0.12, 1.0, smoothstep(0.0, 0.16, _e483)) * mix(0.4, 1.0, smoothstep(0.0, 0.36, _e491)));
    vec3 _e508 = f.g;
    vec3 gr = normalize((cross(_e508, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
    vec3 _e521 = f.g;
    vec3 gu = cross(gr, _e521);
    float _e523 = hd_flare(t_15);
    float _e525 = fs.x;
    float _e528 = fs.y;
    float lm = max(-(_e525), max(_e528, 0.0));
    float _e533 = p_27.x;
    float _e537 = p_27.x;
    float lx0_ = ((_e533 * 46.0) + (0.6 * sin(((_e537 * 9.0) + _e291))));
    float _e549 = fh21_(vec2(floor(lx0_), (_e291 + 11.0)));
    float _e559 = p_27.x;
    float _e563 = gnoise2_(vec2((_e559 * 13.0), _e291));
    float lx = ((lx0_ + ((((_e549 - 0.5) * 2.5) * lm) / 0.08)) + (0.8 * (_e563 - 0.5)));
    float _e573 = fh21_(vec2(floor(lx), (_e291 + 17.0)));
    float llen = (0.03 + ((0.07 * _e573) * _e573));
    float lw = clamp((1.5 - (aa * 170.0)), 0.0, 1.0);
    float ltip = (1.0 - smoothstep((0.3 * llen), llen, lm));
    float strand_x = mix(0.35, ((1.0 - smoothstep(0.04, (0.05 + (0.13 * ltip)), abs((fract(lx) - 0.5)))) * step(0.2, (_e573 + 0.25))), lw);
    float _e609 = p_27.x;
    vec3 _e610 = p_27;
    float lmid = (1.0 - smoothstep(0.55, 0.85, abs((_e609 / max(length(_e610), 0.001)))));
    int _e621 = kind_1;
    if ((_e621 < 2)) {
        float _e625 = fs.x;
        float m_18 = max(-(_e625), 0.0);
        float _e630 = fs.y;
        float ul = (1.0 - smoothstep(0.0, 0.1, _e630));
        vec3 _e640 = p_27;
        float _e647 = gnoise2_(((_e640.xy * 6.0) + vec2(_e291, 0.0)));
        vec3 _e653 = p_27;
        float _e657 = gnoise2_((_e653.xy * 23.0));
        alb = ((vec3(0.3, 0.215, 0.205) * (0.7 + (0.6 * _e647))) * (0.85 + (0.3 * _e657)));
        float cw_1 = clamp((1.0 - (aa * 140.0)), 0.0, 1.0);
        if ((cw_1 > 0.0)) {
            vec3 _e672 = p_27;
            float _e681 = gnoise2_(((_e672.xy * vec2(4.0, 9.0)) + vec2(_e291, 1.0)));
            vec3 _e700 = p_27;
            float _e704 = gnoise2_((_e700.xy * 11.0));
            float crs = ((((smoothstep(0.6, 1.0, sin(((m_18 * 95.0) + (6.0 * _e681)))) * smoothstep(0.035, 0.06, m_18)) * (1.0 - smoothstep(0.08, 0.22, m_18))) * cw_1) * (0.4 + (0.6 * _e704)));
            vec3 _e710 = alb;
            alb = (_e710 * (1.0 - (0.3 * crs)));
        }
        if ((aa < 0.003)) {
            local_25 = (m_18 > 0.03);
        } else {
            local_25 = false;
        }
        bool _e723 = local_25;
        if (_e723) {
            local_26 = (m_18 < 0.6);
        } else {
            local_26 = false;
        }
        bool _e729 = local_26;
        if (_e729) {
            vec3 _e732 = p_27;
            float _e741 = gnoise2_(((_e732.xy * vec2(3.0, 12.0)) + vec2(_e291, 4.0)));
            vec3 _e772 = p_27;
            float _e779 = gnoise2_(((_e772.xy * 17.0) + vec2(2.0, _e291)));
            float fine_1 = (((((smoothstep(0.55, 1.0, sin(((m_18 * 230.0) + (9.0 * _e741)))) * smoothstep(0.03, 0.08, m_18)) * (1.0 - smoothstep(0.3, 0.6, m_18))) * clamp((1.0 - (aa * 330.0)), 0.0, 1.0)) * (0.35 + (0.65 * (1.0 - _e74)))) * (0.3 + (0.7 * _e779)));
            vec3 _e785 = alb;
            alb = (_e785 * (1.0 - (0.28 * fine_1)));
        }
        if ((aa < 0.016)) {
            local_27 = (m_18 > 0.04);
        } else {
            local_27 = false;
        }
        bool _e798 = local_27;
        if (_e798) {
            local_28 = (m_18 < 0.7);
        } else {
            local_28 = false;
        }
        bool _e804 = local_28;
        if (_e804) {
            vec3 _e805 = p_27;
            float _e812 = gnoise2_(((_e805.xy * 5.5) + vec2(_e291, 9.0)));
            vec3 _e815 = p_27;
            float _e822 = gnoise2_(((_e815.xy * 13.0) + vec2(1.0, _e291)));
            float lv_1 = abs(((_e812 - 0.5) + (0.35 * (_e822 - 0.5))));
            float lvk = ((((1.0 - smoothstep(0.0, (0.012 + (aa * 1.5)), lv_1)) * smoothstep(0.04, 0.12, m_18)) * (1.0 - smoothstep(0.35, 0.7, m_18))) * clamp((1.0 - (aa * 60.0)), 0.0, 1.0));
            vec3 _e853 = alb;
            alb = mix(_e853, mix(vec3(0.2, 0.09, 0.14), vec3(0.03, 0.028, 0.06), 0.72), (0.53 * lvk));
        }
        float _e867 = kk_1;
        float wet = (1.0 - smoothstep(0.3, 0.9, _e867));
        vec3 _e873 = alb;
        alb = mix(_e873, mix(vec3(0.22, 0.12, 0.12), vec3(0.1, 0.06, 0.06), ul), wet);
        float _e896 = kk_1;
        float lash = ((((1.0 - smoothstep(0.0, mix((0.45 * llen), llen, ul), m_18)) * mix(0.55, 0.95, ul)) * strand_x) * smoothstep(0.6, 1.0, _e896));
        vec3 _e901 = alb;
        alb = (_e901 * (1.0 - lash));
        float _e906 = p_27.x;
        float u_23 = clamp((_e906 / 1.05), -1.0, 1.0);
        float _e913 = p_27.y;
        float fo_2 = ((_e913 - ((0.58 + (0.2 * (1.0 - (u_23 * u_23)))) - (0.05 * u_23))) / 0.09);
        float fold = (1.0 - (((0.35 + (0.35 * _e74)) * exp((-(fo_2) * fo_2))) * (1.0 - (u_23 * u_23))));
        float _e942 = p_27.z;
        float _e959 = kk_1;
        float ao = ((((0.45 + (0.55 * smoothstep(0.35, 0.95, _e942))) * (0.5 + (0.5 * smoothstep(0.0, 0.12, m_18)))) * fold) * mix(0.3, 1.0, smoothstep(0.0, 0.5, _e959)));
        if ((cw_1 > 0.0)) {
            vec3 _e972 = p_27;
            float _e979 = gnoise2_(((_e972.xy * 14.0) + vec2(3.0, _e291)));
            vec3 _e983 = f.x;
            vec3 _e985 = p_27;
            float _e992 = gnoise2_(((_e985.xy * 14.0) + vec2(_e291, 7.0)));
            vec3 _e996 = f.y;
            bump = (((_e979 - 0.5) * _e983) + ((_e992 - 0.5) * _e996));
        }
        vec3 _e999 = p_27;
        float _e1006 = gnoise2_(((_e999.xy * 4.0) + vec2(5.0, _e291)));
        vec3 _e1010 = f.x;
        vec3 _e1012 = p_27;
        float _e1019 = gnoise2_(((_e1012.xy * 4.0) + vec2(_e291, 2.0)));
        vec3 _e1023 = f.y;
        vec3 bump2_ = (((_e1006 - 0.5) * _e1010) + ((_e1019 - 0.5) * _e1023));
        vec3 _e1026 = bump;
        vec3 nb_1 = normalize(((nw + ((_e1026 * 0.35) * cw_1)) + (bump2_ * 0.3)));
        vec3 hv_1 = normalize((ls - rd_5));
        float _e1038 = p_27.x;
        float _e1042 = gnoise2_(vec2((_e1038 * 20.0), _e291));
        float rn = smoothstep(0.35, 0.75, _e1042);
        float _e1062 = kk_1;
        float rim = (((exp(((-(m_18) * m_18) / max(6.4e-5, (aa * aa)))) * (0.5 + (0.5 * smoothstep(0.0, 0.1, _e74)))) * rn) * smoothstep(0.5, 1.0, _e1062));
        float _e1067 = kk_1;
        float _e1071 = kk_1;
        float wl = (exp(((-((_e1067 - 0.12)) * (_e1071 - 0.12)) / 0.006)) * (0.6 + (0.4 * rn)));
        vec3 _e1083 = alb;
        col = ((((_e1083 * lc) * clamp(((dot(nb_1, ld) * 0.75) + 0.25), 0.0, 1.0)) * ao) + (lc * (((pow(clamp(dot(nb_1, hv_1), 0.0, 1.0), 14.0) * 0.012) * ao) + ((rim * 0.3) * pow(hs_3, 4.0)))));
        float edk = clamp((HD_DM * (((0.9 * (1.0 - clamp((dot(nb_1, ld) + 0.05), 0.0, 1.0))) + (0.6 * (1.0 - fold))) + (0.25 * (1.0 - smoothstep(0.0, 0.12, m_18))))), 0.0, 1.0);
        vec3 _e1132 = col;
        col = (mix((_e1132 * 0.85), (vec3(0.008, 0.007, 0.018) * lc), (0.9 * edk)) + (lc * (((pow(hs_3, 40.0) * 0.15) * wet) + (wl * (0.04 + (0.5 * pow(hs_3, 4.0)))))));
        vec3 _e1160 = p_27;
        cover = (1.0 - smoothstep(1.6000001, EY_FACE, length((_e1160.xy * vec2(0.8, 1.0)))));
    } else {
        bool _e1170 = corn;
        if (!(_e1170)) {
            vec3 _e1172 = p_27;
            vec3 _e1174 = p_27;
            vec3 _e1176 = p_27;
            vec3 _e1178 = f.g;
            vec3 q_32 = vec3(dot(_e1172, gr), dot(_e1174, gu), dot(_e1176, _e1178));
            float tb2_ = acos(clamp(q_32.z, -1.0, 1.0));
            float pb_2 = ((atan(q_32.y, q_32.x) / TAU) + 0.5);
            float _e1200 = ey_pn(vec2((pb_2 * 14.0), ((tb2_ * 3.2) + _e291)), 14.0);
            float _e1209 = ey_pn(vec2((pb_2 * 37.0), ((tb2_ * 7.0) + 3.0)), 37.0);
            float vw = (0.022 + (aa * 1.5));
            float vein = (((1.0 - smoothstep(0.0, vw, abs((_e1200 + (0.3 * _e1209))))) * 0.9) + ((1.0 - smoothstep(0.0, (vw * 0.7), abs(_e1209))) * 0.5));
            float vk = (((vein * smoothstep(0.6, 1.15, tb2_)) * (0.45 + (0.55 * abs(q_32.x)))) * clamp((1.0 - (aa * 25.0)), 0.0, 1.0));
            float _e1268 = gnoise2_(vec2((pb_2 * 40.0), (tb2_ * 10.0)));
            alb = (mix(vec3(0.85, 0.8, 0.8), vec3(0.62, 0.54, 0.48), smoothstep(0.85, 1.45, tb2_)) * (0.88 + (0.24 * _e1268)));
            vec3 _e1274 = alb;
            alb = mix(_e1274, vec3(0.42, 0.05, 0.06), clamp(vk, 0.0, 1.0));
            vec3 _e1281 = alb;
            alb = (_e1281 * (1.0 - (0.65 * (1.0 - smoothstep(0.555, 0.68, tb2_)))));
            float fr = (0.025 + (0.975 * pow((1.0 - clamp(dot(-(rd_5), nw), 0.0, 1.0)), 5.0)));
            vec3 _e1303 = alb;
            vec3 _e1315 = ey_env(pw_1, rw, t_15, (world_1 * 0.35));
            col = ((((_e1303 * lc) * clamp(((dot(nw, ld) * 0.5) + 0.55), 0.0, 1.0)) * lid_ao) + (((_e1315 * fr) + (world_1 * ((pow(hs_3, 250.0) * 0.6) + (pow(hs_3, 30.0) * 0.02)))) * lid_ao));
            float _e1331 = fs.x;
            float _e1336 = fs.x;
            float _e1346 = fs.y;
            float _e1348 = fs.x;
            float tear = (exp(((-((_e1331 - 0.012)) * (_e1336 - 0.012)) / max(3.6e-5, (aa * aa)))) * step(0.0, ((_e1346 - _e1348) - 0.02)));
            vec3 _e1355 = col;
            col = (_e1355 + (((world_1 * tear) * pow(hs_3, 4.0)) * 0.3));
            vec3 _e1363 = col;
            float _e1367 = fs.y;
            col = (_e1363 * (1.0 - (((0.85 * (1.0 - smoothstep(0.0, (0.6 * llen), _e1367))) * strand_x) * lmid)));
        } else {
            vec3 _e1380 = n_6;
            float cosv = clamp(dot(-(d_23), _e1380), 0.0, 1.0);
            float fr_1 = (0.025 + (0.975 * pow((1.0 - cosv), 5.0)));
            vec3 _e1391 = n_6;
            vec3 dr_1 = refract(d_23, _e1391, 0.748503);
            vec3 _e1395 = p_27;
            vec3 _e1397 = f.g;
            vec3 _e1401 = f.g;
            float ti = ((EY_IZ - dot(_e1395, _e1397)) / min(dot(dr_1, _e1401), -0.001));
            vec3 _e1406 = p_27;
            vec3 _e1410 = f.g;
            vec3 v_9 = ((_e1406 + (dr_1 * ti)) - (_e1410 * EY_IZ));
            float ri0_ = length(v_9);
            float ph = ((atan(dot(v_9, gu), dot(v_9, gr)) / TAU) + 0.5);
            float _e1425 = sb_w(0u);
            int np = int(_e1425);
            bool loop_init_11 = true;
            while(true) {
                if (!loop_init_11) {
                    int _e1458 = i_25;
                    i_25 = (_e1458 + 1);
                }
                loop_init_11 = false;
                int _e1429 = i_25;
                if ((_e1429 < SB_NS)) {
                } else {
                    break;
                }
                {
                    int _e1432 = i_25;
                    if ((_e1432 >= np)) {
                        break;
                    }
                    int _e1435 = i_25;
                    float _e1442 = sb_w(((SB_SH + (uint(_e1435) * SB_SW)) + 12u));
                    float ai = ((t_15 - _e1442) + SB_SAG);
                    float _e1446 = tight;
                    tight = (_e1446 + (smoothstep(0.0, 0.35, ai) * exp((-(max(ai, 0.0)) / 2.6))));
                }
            }
            float snap = (smoothstep(19.57, 19.65, t_15) * exp((-(max(((t_15 - SB_LOCK) - 0.5), 0.0)) / 2.8)));
            float _e1482 = tight;
            float pr0_ = max(((((0.27 + (0.012 * sin((t_15 * 0.31)))) - (0.05 * min(_e1482, 1.0))) - (0.16 * snap)) + (0.04 * smoothstep(25.75, 32.75, t_15))), 0.035);
            float pr = mix(mix(pr0_, 0.035, smoothstep(34.399998, 35.05, t_15)), 0.15, _e523);
            float iaa = (aa * 1.6);
            float lr = log(max(ri0_, 0.001));
            float _e1520 = ey_pn(vec2(((ph * 100.0) + (t_15 * 0.015)), (lr * 2.4)), 100.0);
            float _e1532 = ey_pn(vec2(((ph * 270.0) - (t_15 * 0.02)), ((lr * 5.0) + 3.0)), 270.0);
            float f2_1 = (_e1532 * clamp((2.0 - (iaa * 280.0)), 0.0, 1.0));
            float _e1545 = ey_pn(vec2((ph * 636.0), (lr * 9.0)), 636.0);
            float f3_ = (_e1545 * clamp((2.0 - (iaa * 650.0)), 0.0, 1.0));
            float fib = clamp((((0.32 + (0.7 * _e1520)) + (0.45 * f2_1)) + (0.25 * f3_)), 0.0, 1.0);
            float r_15 = (ri0_ / EY_IR);
            float ri = clamp(((ri0_ - pr) / (EY_IR - pr)), 0.0, 1.0);
            vec3 pale = vec3(0.2, 0.34, 0.62);
            float collar = exp(((-((ri - 0.3)) * (ri - 0.3)) / 0.004));
            float strand = smoothstep(0.2, 0.85, fib);
            glow = ((vec3(0.004, 0.008, 0.024) * (0.5 + (1.5 * fib))) + (pale * ((((strand * strand) * ((0.55 * (1.0 - ri)) + 0.1)) + ((collar * 0.18) * strand)) + (0.22 * exp((-(ri) / 0.06))))));
            vec3 _e1617 = glow;
            glow = (_e1617 * (1.0 - (0.92 * smoothstep(0.76, 0.97, r_15))));
            float cq = ((ri0_ - (pr * 1.04)) / max((pr * 0.05), iaa));
            vec3 _e1633 = glow;
            glow = (_e1633 + ((vec3(0.6, 0.75, 1.0) * exp(((-(cq) * cq) * 0.3))) * 0.1));
            float _e1656 = ey_pn(vec2((ph * 34.0), (((lr * 3.5) + 7.0) + _e291)), 34.0);
            float crypt = ((smoothstep(0.1, 0.28, _e1656) * smoothstep(0.25, 0.4, ri)) * (1.0 - smoothstep(0.75, 0.9, ri)));
            vec3 _e1670 = glow;
            glow = (_e1670 * (1.0 - (0.75 * crypt)));
            vec3 _e1677 = f.x;
            vec3 _e1680 = f.y;
            vec3 _e1683 = f.z;
            vec3 ll = vec3(dot(ld, _e1677), dot(ld, _e1680), dot(ld, _e1683));
            vec2 lt = vec2(dot(ll, gr), dot(ll, gu));
            vec2 vd = (vec2(dot(v_9, gr), dot(v_9, gu)) / vec2(max(ri0_, 0.0001)));
            float caus = ((pow(clamp(-(dot(vd, normalize((lt + vec2(1e-5, 0.0))))), 0.0, 1.0), 3.0) * smoothstep(0.45, 0.95, r_15)) * clamp((length(lt) * 1.6), 0.0, 1.0));
            vec3 ialb = ((vec3(0.12, 0.19, 0.3) * (0.35 + (1.1 * strand))) * (1.0 - (0.85 * smoothstep(0.78, 0.98, r_15))));
            vec3 _e1732 = glow;
            vec3 _e1742 = f.g;
            iris = ((_e1732 * 0.55) + ((((ialb * (1.0 - (0.6 * crypt))) * lc) * clamp(((dot(ll, _e1742) * 0.5) + 0.5), 0.0, 1.0)) * (1.0 + (2.0 * caus))));
            if ((_e523 > 0.0)) {
                float blaze = (((1.0 - smoothstep(0.46639997, 0.54059994, ri0_)) * (0.35 + (1.8 * strand))) * (0.5 + (2.2 * exp((-(ri) / 0.25)))));
                float ring_2 = exp(((-((ri0_ - pr)) * (ri0_ - pr)) / max(((pr * pr) * 0.02), 1e-5)));
                vec3 _e1789 = iris;
                iris = (_e1789 + ((((vec3(0.45, 0.66, 1.0) * blaze) * 1.5) + ((vec3(0.9, 0.95, 1.0) * ring_2) * 2.5)) * _e523));
            }
            vec3 _e1811 = iris;
            inner = mix(vec3(0.001, 0.0015, 0.003), _e1811, smoothstep((pr - iaa), (pr + iaa), ri0_));
            vec3 _e1817 = inner;
            inner = mix(_e1817, vec3(0.006, 0.007, 0.01), smoothstep((EY_IR - iaa), (EY_IR + iaa), ri0_));
            vec3 _e1828 = p_27;
            vec3 _e1830 = f.g;
            float lzr = dot(_e1828, _e1830);
            vec3 _e1832 = inner;
            inner = (_e1832 * (1.0 - (0.5 * (1.0 - smoothstep(EY_LZ, 0.911, lzr)))));
            vec3 _e1843 = inner;
            vec3 _e1850 = ey_env(pw_1, rw, t_15, (world_1 * 0.35));
            col = (((_e1843 * (1.0 - fr_1)) * lid_ao) + (((_e1850 * fr_1) + (world_1 * ((pow(hs_3, 280.0) * 2.6) + (pow(hs_3, 50.0) * 0.06)))) * mix(0.3, 1.0, lid_ao)));
            vec3 _e1868 = col;
            col = (_e1868 + ((((vec3(0.3, 0.45, 0.8) * _e523) * 0.12) * smoothstep((pr * 0.9), (pr * 1.3), ri0_)) * (1.0 - smoothstep(EY_IR, 0.60949993, ri0_))));
            vec3 _e1889 = col;
            float _e1893 = fs.y;
            col = (_e1889 * (1.0 - (((0.85 * (1.0 - smoothstep(0.0, (0.6 * llen), _e1893))) * strand_x) * lmid)));
        }
    }
    if ((_e523 > 0.0)) {
        vec3 _e1908 = f.g;
        vec3 _e1911 = p_27;
        vec3 dl = ((_e1908 * 1.125) - _e1911);
        vec3 _e1927 = n_6;
        vec3 orbgl_1 = ((((_e523 * vec3(0.45, 0.66, 1.0)) * 2.5) / vec3((1.0 + (dot(dl, dl) * 4.0)))) * clamp(((dot(_e1927, normalize((dl + vec3(0.0, 0.0, 0.0001)))) * 0.7) + 0.3), 0.0, 1.0));
        vec3 _e1941 = col;
        vec3 _e1942 = alb;
        bool _e1947 = corn;
        col = (_e1941 + ((max(_e1942, vec3(0.15)) * orbgl_1) * (_e1947 ? 0.0 : 1.0)));
        vec3 _e1954 = f.e;
        vec3 _e1956 = f.x;
        float _e1959 = f.g.x;
        vec3 _e1962 = f.y;
        float _e1965 = f.g.y;
        vec3 _e1969 = f.z;
        float _e1972 = f.g.z;
        vec3 ap_1 = normalize(((_e1954 + (((((_e1956 * _e1959) + (_e1962 * _e1965)) + (_e1969 * _e1972)) * 1.125) * SB_EYE_R)) - ro_3));
        vec3 _e1988 = f.e;
        float ga = ((acos(clamp(dot(rd_5, ap_1), -1.0, 1.0)) * length((_e1988 - ro_3))) / SB_EYE_R);
        vec3 _e1994 = col;
        col = (_e1994 + (((vec3(0.5, 0.7, 1.1) * _e523) * _e523) * ((1.1 * exp(((-(ga) * ga) / 0.09))) + (0.55 * exp((-(ga) / 0.6))))));
    }
    vec3 _e2017 = col;
    float _e2018 = cover;
    return vec4(_e2017, _e2018);
}

vec3 sb_void(vec3 ro_4, vec3 rd_6, float t_16, float px_3, bool eye, float nk_1) {
    vec4 ec = vec4(0.0);
    bool local_29 = false;
    bool local_30 = false;
    vec3 c_15 = vec3(0.0);
    int l_3 = 0;
    float seen = (smoothstep(SB_ARRIVE, 12.4, t_16) * (1.0 - smoothstep(37.75, 38.75, t_16)));
    if (eye) {
        local_29 = (seen > 0.0);
    } else {
        local_29 = false;
    }
    bool _e23 = local_29;
    if (_e23) {
        vec4 _e24 = sb_eye(ro_4, rd_6, t_16, px_3, nk_1);
        ec = _e24;
        float _e27 = ec.w;
        ec.w = (_e27 * seen);
        float _e29 = hd_flare(t_16);
        if ((_e29 > 0.0)) {
            local_30 = (rd_6.y > 0.0);
        } else {
            local_30 = false;
        }
        bool _e38 = local_30;
        if (_e38) {
            float dq = length((ro_4.xz + (rd_6.xz * ((SB_H - ro_4.y) / rd_6.y))));
            vec4 _e49 = ec;
            float _e63 = ec.w;
            ec = vec4((_e49.xyz - ((vec3(0.12, 0.17, 0.36) * _e29) * exp((-(dq) / 260.0)))), _e63);
        }
        float _e66 = ec.w;
        if ((_e66 > 0.999)) {
            vec4 _e69 = ec;
            return _e69.xyz;
        }
    }
    float _e71 = seed_v();
    float _e81 = gfbm3_(((rd_6 * 3.1) + vec3((_e71 * 0.17), 0.0, 0.0)), 2);
    c_15 = ((vec3(0.004, 0.003, 0.009) + (vec3(0.01, 0.006, 0.022) * clamp(((_e81 * 1.4) + 0.4), 0.0, 1.0))) + (vec3(0.0, 0.01, 0.012) * clamp((-(_e81) * 1.6), 0.0, 1.0)));
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e187 = l_3;
            l_3 = (_e187 + 1);
        }
        loop_init_12 = false;
        int _e110 = l_3;
        if ((_e110 < 2)) {
        } else {
            break;
        }
        {
            int _e113 = l_3;
            float sc_1 = ((_e113 == 1) ? 120.0 : 260.0);
            vec3 g_6 = (rd_6 * sc_1);
            vec3 gi_1 = floor(g_6);
            int _e121 = l_3;
            float _e128 = fh31_((gi_1 + vec3(_e71, (float(_e121) * 17.0), 3.0)));
            int _e129 = l_3;
            if ((_e128 > (0.985 - (0.01 * float(_e129))))) {
                float _e139 = fh31_((gi_1 + vec3(1.3)));
                float _e143 = fh31_((gi_1 + vec3(2.7)));
                float _e147 = fh31_((gi_1 + vec3(5.1)));
                vec3 o_7 = vec3(_e139, _e143, _e147);
                float d_24 = (length((((g_6 - gi_1) - vec3(0.2)) - (0.6 * o_7))) / sc_1);
                float rad = max((px_3 * 0.7), 0.0004);
                float hb = (max((_e128 - 0.97), 0.0) / 0.03);
                float b_31 = (exp(((-(d_24) * d_24) / (rad * rad))) * (0.4 + (((2.5 * hb) * hb) * hb)));
                vec3 _e180 = c_15;
                c_15 = (_e180 + (vec3(0.85, 0.9, 1.0) * b_31));
            }
        }
    }
    vec3 _e190 = c_15;
    vec4 _e191 = ec;
    float _e194 = ec.w;
    return mix(_e190, _e191.xyz, _e194);
}

SbImpact sb_impact(int i_26, int n_7) {
    if ((i_26 == SB_NS)) {
        float _e5 = sb_w(24582u);
        float _e10 = sb_w(HD);
        float _e12 = sb_w(24581u);
        float _e14 = sb_w(24577u);
        return SbImpact((_e5 > 1.0), HD_PRESS, vec3(_e10, _e12, _e14), 190.0, true);
    }
    if ((i_26 >= n_7)) {
        return SbImpact(false, 0.0, vec3(0.0), 0.0, false);
    }
    uint b_32 = (SB_SH + (uint(i_26) * SB_SW));
    float _e35 = sb_w((b_32 + 13u));
    float _e38 = sb_w((b_32 + 25u));
    float _e41 = sb_w((b_32 + 26u));
    float _e44 = sb_w((b_32 + 27u));
    float _e48 = sb_w((b_32 + 28u));
    return SbImpact(true, _e35, vec3(_e38, _e41, _e44), _e48, false);
}

SbDustK sb_dust_k(float size, float a_15) {
    float e1_1 = (1.0 - exp((-(a_15) / 1.5)));
    float rf = ((0.4 * size) + (((0.35 * size) + 58.0) * e1_1));
    float w_8 = (10.0 + (14.0 * (1.0 - exp((-(a_15) / 2.0)))));
    float hw = ((16.0 + (16.0 * (1.0 - exp((-(a_15) / 2.5))))) * exp((-(a_15) / 12.0)));
    float hp = (((42.0 + (0.6 * size)) * (1.0 - exp((-(a_15) / 0.8)))) + (4.0 * a_15));
    float rp = (((0.42 * size) + 18.0) + (5.0 * a_15));
    float fill = ((5.0 + (5.0 * (1.0 - exp((-(a_15) / 3.0))))) * exp((-(a_15) / 7.0)));
    float fade_2 = ((smoothstep(0.0, 0.12, a_15) * (1.0 - smoothstep(3.5, 12.0, a_15))) * (1.0 - (0.55 * smoothstep(1.5, 6.0, a_15))));
    return SbDustK(rf, w_8, hw, hp, rp, fill, fade_2);
}

float sb_dust_at(vec3 p_28, vec3 foot, SbDustK k_19, float a_16, int i_27, int oct) {
    vec3 d_25 = (p_28 - foot);
    if ((d_25.y < -4.0)) {
        return 0.0;
    }
    vec3 o_8 = vec3((float(i_27) * 17.3), 0.0, (float(i_27) * 5.1));
    float ang_7 = atan(d_25.z, d_25.x);
    float _e34 = gnoise2_(vec2(((ang_7 * 2.2) + (float(i_27) * 3.1)), ((ang_7 * 0.9) + (a_16 * 0.05))));
    float r_16 = (length(d_25.xz) / (1.0 + (0.2 * _e34)));
    if ((r_16 > (k_19.rf + (2.5 * k_19.w)))) {
        return 0.0;
    }
    float _e63 = gfbm3_((vec3((d_25.x * 0.028), ((d_25.y * 0.04) - (a_16 * 0.14)), (d_25.z * 0.028)) + o_8), oct);
    float _e77 = gnoise3_((vec3((d_25.x * 0.055), (d_25.y * 0.05), (d_25.z * 0.055)) + (o_8 * 0.7)));
    float clump = ((oct > 1) ? _e77 : 0.0);
    float wq = ((r_16 - k_19.rf) / k_19.w);
    float wall = ((k_19.hw * exp((-(wq) * wq))) * (0.65 + (0.7 * clamp((clump + 0.4), 0.0, 1.0))));
    float pu = (r_16 / k_19.rp);
    float plume = ((k_19.hp * sqrt(max((1.0 - (pu * pu)), 0.0))) * (0.8 + (0.4 * clump)));
    float fill_1 = ((k_19.fill * smoothstep((k_19.rf + k_19.w), (k_19.rf - (2.0 * k_19.w)), r_16)) * (0.5 + (0.8 * clamp((clump + 0.5), 0.0, 1.0))));
    float h_11 = (max(max(wall, plume), fill_1) * (0.62 + (0.85 * _e63)));
    float thin = ((fill_1 > max(wall, plume)) ? 0.35 : 1.0);
    float den_2 = ((clamp(((h_11 - d_25.y) / 4.0), 0.0, 1.0) * (0.7 + (0.6 * _e63))) * thin);
    return ((den_2 * 0.1) * k_19.fade);
}

vec4 sb_dust(vec3 ro_5, vec3 rd_7, float far_1, float t_17, vec2 px_4, vec3 sunc, vec3 amb, vec3 L_1) {
    vec3 acc_1 = vec3(0.0);
    float tr = 1.0;
    int left = 88;
    int i_28 = 0;
    bool local_31 = false;
    bool local_32 = false;
    bool local_33 = false;
    float dt = 0.0;
    float s_4 = 0.0;
    int m_5 = 0;
    bool local_34 = false;
    float _e14 = sb_w(0u);
    int n_17 = int(_e14);
    float _e16 = ign(px_4);
    bool loop_init_13 = true;
    while(true) {
        if (!loop_init_13) {
            int _e260 = i_28;
            i_28 = (_e260 + 1);
        }
        loop_init_13 = false;
        int _e21 = i_28;
        if ((_e21 <= SB_NS)) {
        } else {
            break;
        }
        {
            int _e24 = left;
            if (!((_e24 <= 0))) {
                float _e30 = tr;
                local_31 = (_e30 < 0.02);
            } else {
                local_31 = true;
            }
            bool _e34 = local_31;
            if (_e34) {
                break;
            }
            int _e35 = i_28;
            SbImpact _e36 = sb_impact(_e35, n_17);
            float a_35 = (t_17 - _e36.hit);
            if (!(!(_e36.ok))) {
                local_32 = (a_35 < 0.0);
            } else {
                local_32 = true;
            }
            bool _e47 = local_32;
            if (!(_e47)) {
                local_33 = (a_35 > 12.0);
            } else {
                local_33 = true;
            }
            bool _e54 = local_33;
            if (_e54) {
                continue;
            }
            if (_e36.hand) {
                continue;
            }
            vec3 foot_2 = _e36.foot;
            SbDustK _e58 = sb_dust_k(_e36.size, a_35);
            float R_1 = (_e58.rf + (3.0 * _e58.w));
            float top_1 = ((max(max(_e58.hw, _e58.hp), _e58.fill) * 1.6) + 4.0);
            vec3 lo_6 = (foot_2 + vec3(-(R_1), -4.0, -(R_1)));
            vec3 hi_5 = (foot_2 + vec3(R_1, top_1, R_1));
            vec3 inv_2 = (vec3(1.0) / mix(rd_7, vec3(1e-6), lessThan(abs(rd_7), vec3(1e-6))));
            vec3 ta_2 = ((lo_6 - ro_5) * inv_2);
            vec3 tb_2 = ((hi_5 - ro_5) * inv_2);
            float t0_6 = max(max(max(min(ta_2.x, tb_2.x), min(ta_2.y, tb_2.y)), min(ta_2.z, tb_2.z)), 0.0);
            float t1_3 = min(min(min(max(ta_2.x, tb_2.x), max(ta_2.y, tb_2.y)), max(ta_2.z, tb_2.z)), far_1);
            if ((t1_3 <= t0_6)) {
                continue;
            }
            float dt0_ = (clamp(((t1_3 - t0_6) / 34.0), 1.8, 8.0) * (1.0 + (0.8 * (1.0 - clamp((_e58.fade * 1.5), 0.0, 1.0)))));
            dt = dt0_;
            float _e138 = dt;
            s_4 = (t0_6 + (_e138 * _e16));
            m_5 = 0;
            bool loop_init_14 = true;
            while(true) {
                if (!loop_init_14) {
                    int _e257 = m_5;
                    m_5 = (_e257 + 1);
                }
                loop_init_14 = false;
                int _e144 = m_5;
                if ((_e144 < 64)) {
                } else {
                    break;
                }
                {
                    float _e147 = s_4;
                    if (!((_e147 > t1_3))) {
                        int _e152 = left;
                        local_34 = (_e152 <= 0);
                    } else {
                        local_34 = true;
                    }
                    bool _e156 = local_34;
                    if (_e156) {
                        break;
                    }
                    int _e157 = left;
                    left = (_e157 - 1);
                    float _e160 = s_4;
                    vec3 p_50 = (ro_5 + (rd_7 * _e160));
                    int _e163 = i_28;
                    float _e164 = s_4;
                    float _e170 = sb_dust_at(p_50, foot_2, _e58, a_35, _e163, ((_e164 > 240.0) ? 2 : 3));
                    float _e171 = dt;
                    dt = ((_e170 > 0.002) ? dt0_ : min((_e171 * 1.5), (dt0_ * 2.5)));
                    if ((_e170 > 0.002)) {
                        int _e185 = i_28;
                        float _e187 = sb_dust_at((p_50 + (L_1 * 11.0)), foot_2, _e58, a_35, _e185, 1);
                        float sh_1 = exp((-(_e187) * 22.0));
                        float hy = clamp(((p_50.y - foot_2.y) / max((top_1 * 0.6), 1.0)), 0.0, 1.0);
                        float ice = (exp((-(a_35) / 1.5)) * (_e36.hand ? 0.0 : 0.25));
                        vec3 base_1 = mix(mix(vec3(0.19, 0.16, 0.13), vec3(0.36, 0.32, 0.28), hy), vec3(0.6, 0.68, 0.78), ice);
                        vec3 lit_1 = (base_1 * (((sunc * (0.1 + (0.9 * sh_1))) * 0.8) + (amb * (0.3 + (0.45 * hy)))));
                        float _e239 = dt;
                        float ab_3 = exp((-(_e170) * _e239));
                        vec3 _e242 = acc_1;
                        float _e243 = tr;
                        acc_1 = (_e242 + ((_e243 * (1.0 - ab_3)) * lit_1));
                        float _e249 = tr;
                        tr = (_e249 * ab_3);
                        float _e251 = tr;
                        if ((_e251 < 0.02)) {
                            break;
                        }
                    }
                    float _e254 = s_4;
                    float _e255 = dt;
                    s_4 = (_e254 + _e255);
                }
            }
        }
    }
    vec3 _e263 = acc_1;
    float _e264 = tr;
    return vec4(_e263, _e264);
}

vec3 sb_spray_light(vec3 ro_6, vec3 rd_8, float far_2, float t_18, float px_a, vec3 sunc_1, vec3 amb_1) {
    vec3 acc_2 = vec3(0.0);
    int i_29 = 0;
    bool local_35 = false;
    int m_6 = 0;
    bool local_36 = false;
    float _e11 = sb_w(0u);
    int n_18 = int(_e11);
    bool loop_init_15 = true;
    while(true) {
        if (!loop_init_15) {
            int _e212 = i_29;
            i_29 = (_e212 + 1);
        }
        loop_init_15 = false;
        int _e15 = i_29;
        if ((_e15 < SB_NS)) {
        } else {
            break;
        }
        {
            int _e18 = i_29;
            if ((_e18 >= n_18)) {
                break;
            }
            int _e21 = i_29;
            uint b_33 = (SB_SH + (uint(_e21) * SB_SW));
            float _e28 = sb_w((b_33 + 13u));
            float a_36 = (t_18 - _e28);
            if (!((a_36 < 0.0))) {
                local_35 = (a_36 > 5.0);
            } else {
                local_35 = true;
            }
            bool _e38 = local_35;
            if (_e38) {
                continue;
            }
            float _e41 = sb_w((b_33 + 25u));
            float _e44 = sb_w((b_33 + 26u));
            float _e47 = sb_w((b_33 + 27u));
            vec3 foot_3 = vec3(_e41, _e44, _e47);
            float _e51 = sb_w((b_33 + 28u));
            float R_2 = (8.0 + (((0.5 * _e51) + 50.0) * (1.0 - exp((-(a_36) / 0.5)))));
            vec3 c_43 = (foot_3 + vec3(0.0, ((0.25 * R_2) - ((9.0 * a_36) * a_36)), 0.0));
            float k_43 = (exp((-(a_36) / 1.4)) * smoothstep(0.0, 0.05, a_36));
            vec3 oc = (ro_6 - c_43);
            float bq_1 = dot(oc, rd_8);
            float cq_1 = (dot(oc, oc) - (R_2 * R_2));
            float disc_1 = ((bq_1 * bq_1) - cq_1);
            if ((disc_1 <= 0.0)) {
                continue;
            }
            float sq = sqrt(disc_1);
            float t0_7 = max((-(bq_1) - sq), 0.0);
            float t1_4 = min((-(bq_1) + sq), far_2);
            if ((t1_4 <= t0_7)) {
                continue;
            }
            float dt_4 = ((t1_4 - t0_7) / float(14));
            m_6 = 0;
            bool loop_init_16 = true;
            while(true) {
                if (!loop_init_16) {
                    int _e209 = m_6;
                    m_6 = (_e209 + 1);
                }
                loop_init_16 = false;
                int _e107 = m_6;
                if ((_e107 < 14)) {
                } else {
                    break;
                }
                {
                    int _e109 = m_6;
                    vec3 pp_1 = (ro_6 + (rd_8 * (t0_7 + (dt_4 * (float(_e109) + 0.5)))));
                    vec3 u_24 = ((pp_1 - c_43) / vec3(R_2));
                    vec3 cell_7 = floor((u_24 * 9.0));
                    int _e123 = i_29;
                    float _e127 = seed_v();
                    float _e131 = fh31_((cell_7 + vec3((float(_e123) * 7.0), 11.0, _e127)));
                    if ((_e131 > 0.9)) {
                        local_36 = (pp_1.y > (foot_3.y - 1.0));
                    } else {
                        local_36 = false;
                    }
                    bool _e142 = local_36;
                    if (_e142) {
                        float _e146 = fh31_((cell_7 + vec3(1.7)));
                        float _e150 = fh31_((cell_7 + vec3(3.1)));
                        float _e154 = fh31_((cell_7 + vec3(4.9)));
                        vec3 o_9 = vec3(_e146, _e150, _e154);
                        vec3 sp_1 = (c_43 + (((cell_7 + o_9) / vec3(9.0)) * R_2));
                        vec3 w_9 = (sp_1 - ro_6);
                        float along_4 = dot(w_9, rd_8);
                        float dperp = length((w_9 - (rd_8 * along_4)));
                        float ps_2 = max(((along_4 * px_a) * 0.9), 0.12);
                        float _e182 = fh31_((cell_7 + vec3(floor(((t_18 * 11.0) + (_e131 * 30.0))), 2.0, 9.0)));
                        vec3 _e183 = acc_2;
                        acc_2 = (_e183 + ((((vec3(0.85, 0.93, 1.0) * exp(((-(dperp) * dperp) / (ps_2 * ps_2)))) * (0.4 + (((3.0 * _e182) * _e182) * _e182))) * k_43) * ((sunc_1 * 0.6) + (amb_1 * 0.6))));
                    }
                }
            }
        }
    }
    vec3 _e215 = acc_2;
    return _e215;
}

float sb_shift(float t_19) {
    float u_25 = ((t_19 - SB_SPREAD) + 0.07);
    if ((u_25 <= 0.0)) {
        return 0.0;
    }
    return (1.0 - (exp((-(u_25) * 9.0)) * cos((u_25 * 24.0))));
}

vec2 sb_open(ivec2 cell_2, float t_20) {
    bool local_37 = false;
    if ((cell_2.y < 0)) {
        return vec2(0.0);
    }
    uint _e16 = sb_u(((SB_CELL + (uint(cell_2.x) * SB_CPS)) + uint(cell_2.y)));
    if (!((_e16 == 63u))) {
        local_37 = (_e16 == 62u);
    } else {
        local_37 = true;
    }
    bool _e25 = local_37;
    if (_e25) {
        float tc_3 = ((_e16 == 63u) ? SB_CRACK : 37.82);
        float o_10 = smoothstep((tc_3 - 0.03), (tc_3 + 0.12), t_20);
        return vec2(o_10, (smoothstep((tc_3 - 0.5), tc_3, t_20) * (1.0 - o_10)));
    }
    if ((_e16 >= 64u)) {
        uint fb = (SB_FR + ((_e16 - 64u) * SB_FW));
        float _e53 = sb_w((fb + 11u));
        float _e57 = sb_w((fb + 15u));
        float tf_2 = ((_e57 > 0.5) ? SB_CRACK : _e53);
        float o_11 = smoothstep((tf_2 - 0.03), (tf_2 + 0.12), t_20);
        return vec2(o_11, (smoothstep((tf_2 - 0.6), tf_2, t_20) * (1.0 - o_11)));
    }
    if ((_e16 >= 1u)) {
        float _e83 = sb_w(((SB_SH + ((_e16 - 1u) * SB_SW)) + 12u));
        float o_12 = smoothstep((_e83 - SB_SAG), ((_e83 - SB_SAG) + 0.15), t_20);
        return vec2(o_12, (smoothstep(((_e83 - SB_SAG) - 1.4), (_e83 - SB_SAG), t_20) * (1.0 - o_12)));
    }
    return vec2(0.0);
}

float sb_frag_a(int f_1, float t_21) {
    float _e9 = sb_w(((SB_FR + (uint(f_1) * SB_FW)) + 11u));
    return (t_21 - _e9);
}

float hd_py(float t_22) {
    float x_14 = clamp(((t_22 - 6.3) * 30.0), 0.0, 198.0);
    uint i_69 = uint(floor(x_14));
    uint b_34 = min((i_69 + 1u), 198u);
    float _e20 = sb_w(((HD_HP + (i_69 * HD_HP_W)) + 1u));
    float _e27 = sb_w(((HD_HP + (i_69 * HD_HP_W)) + 10u));
    float ya = (_e20 + ((_e27 * 24.0) * HD_SC));
    float _e39 = sb_w(((HD_HP + (b_34 * HD_HP_W)) + 1u));
    float _e46 = sb_w(((HD_HP + (b_34 * HD_HP_W)) + 10u));
    float yb = (_e39 + ((_e46 * 24.0) * HD_SC));
    return mix(ya, yb, (x_14 - floor(x_14)));
}

vec3 hd_drag(float t_23, vec3 c0_) {
    float _e2 = hd_py(t_23);
    float _e4 = hd_py(9.1);
    float up_3 = (_e2 - _e4);
    float pull = (0.4 * clamp((up_3 / 120.0), 0.0, 1.0));
    float y_3 = (min((c0_.y + (up_3 * 0.92)), 546.0) - c0_.y);
    return vec3((-(c0_.x) * pull), y_3, (-(c0_.z) * pull));
}

SbPose sb_frag_pose(int f_2, float a_17) {
    vec3 c0_1 = vec3(0.0);
    bool local_38 = false;
    uint b_35 = (SB_FR + (uint(f_2) * SB_FW));
    float _e9 = sb_w((b_35 + 9u));
    float _e13 = sb_w((b_35 + 10u));
    c0_1 = vec3(_e9, 562.0, _e13);
    float _e18 = sb_w((b_35 + 11u));
    float _e21 = sb_w((b_35 + 15u));
    bool dragged = (_e21 > 0.5);
    if ((_e18 < 25.0)) {
        local_38 = !(dragged);
    } else {
        local_38 = false;
    }
    bool punch = local_38;
    vec3 _e31 = c0_1;
    vec2 out_4 = normalize((_e31.xz + vec2(0.001, 0.0)));
    vec3 _e38 = c0_1;
    float rc = length(_e38.xz);
    float _e43 = sb_w((b_35 + 12u));
    float _e47 = sb_w((b_35 + 12u));
    vec3 ax_3 = vec3(cos(_e43), 0.0, sin(_e47));
    if (dragged) {
        vec3 _e53 = c0_1;
        vec3 _e54 = hd_drag(min((_e18 + a_17), _e18), _e53);
        vec3 _e55 = c0_1;
        c0_1 = (_e55 + _e54);
        if ((a_17 < 0.0)) {
            float sway = ((0.25 * sin((((_e18 + a_17) * 2.3) + float(f_2)))) * clamp((((_e18 + a_17) - SB_CRACK) / 0.6), 0.0, 1.0));
            vec4 _e74 = sb_axis_q(ax_3, sway);
            vec3 _e75 = c0_1;
            return SbPose(_e74, _e75, 1, 1.0);
        }
    }
    float v0_1 = (punch ? ((70.0 * exp((-(rc) / 50.0))) + 16.0) : 2.0);
    float vo_1 = (punch ? ((26.0 * exp((-(rc) / 60.0))) + 8.0) : 7.0);
    vec3 _e99 = c0_1;
    vec3 c_44 = (_e99 + vec3(((out_4.x * vo_1) * a_17), -((((24.0 * a_17) * a_17) + (v0_1 * a_17))), ((out_4.y * vo_1) * a_17)));
    float _e116 = sb_w((b_35 + 13u));
    vec4 _e129 = sb_axis_q(ax_3, ((_e116 * (((0.5 * a_17) * a_17) + (0.3 * a_17))) + (punch ? (2.2 * a_17) : 0.0)));
    float _e132 = sb_w((b_35 + 14u));
    return SbPose(_e129, c_44, 1, (1.0 - smoothstep(_e132, (_e132 + 0.3), a_17)));
}

vec4 sb_glitter(int f_3, float bb) {
    uint b_36 = (SB_FR + (uint(f_3) * SB_FW));
    float _e9 = sb_w((b_36 + 14u));
    SbPose _e10 = sb_frag_pose(f_3, _e9);
    float v0_2 = (SB_FG * _e9);
    float drop = ((34.0 * bb) + (((v0_2 - 34.0) * 1.1) * (1.0 - exp((-(bb) / 1.1)))));
    float r_17 = ((6.0 + (26.0 * (1.0 - exp((-(bb) / 0.7))))) + (4.0 * bb));
    return vec4((_e10.c - vec3(0.0, drop, 0.0)), r_17);
}

vec3 sb_glitter_light(vec3 ro_7, vec3 rd_9, float far_3, float t_24, float px_a_1, vec3 sunc_2, vec3 amb_2) {
    vec3 acc_3 = vec3(0.0);
    int f_4 = 0;
    bool local_39 = false;
    int m_7 = 0;
    float _e11 = sb_w(1u);
    int nf = int(_e11);
    bool loop_init_17 = true;
    while(true) {
        if (!loop_init_17) {
            int _e221 = f_4;
            f_4 = (_e221 + 1);
        }
        loop_init_17 = false;
        int _e15 = f_4;
        if ((_e15 < SB_NF)) {
        } else {
            break;
        }
        {
            int _e18 = f_4;
            if ((_e18 >= nf)) {
                break;
            }
            int _e21 = f_4;
            uint b_37 = (SB_FR + (uint(_e21) * SB_FW));
            int _e26 = f_4;
            float _e27 = sb_frag_a(_e26, t_24);
            float _e30 = sb_w((b_37 + 14u));
            float bb_1 = (_e27 - _e30);
            if (!((bb_1 < 0.0))) {
                local_39 = (bb_1 > 11.0);
            } else {
                local_39 = true;
            }
            bool _e40 = local_39;
            if (_e40) {
                continue;
            }
            int _e41 = f_4;
            vec4 _e42 = sb_glitter(_e41, bb_1);
            float k_44 = (((1.0 - smoothstep(4.0, 11.0, bb_1)) * smoothstep(0.0, 0.08, bb_1)) * (0.6 + (0.8 * exp((-(bb_1) / 0.6)))));
            vec3 oc_1 = (ro_7 - _e42.xyz);
            float bq_2 = dot(oc_1, rd_9);
            float cq_2 = (dot(oc_1, oc_1) - (_e42.w * _e42.w));
            float disc_2 = ((bq_2 * bq_2) - cq_2);
            if ((disc_2 <= 0.0)) {
                continue;
            }
            float sq_1 = sqrt(disc_2);
            float t0_8 = max((-(bq_2) - sq_1), 0.0);
            float t1_5 = min((-(bq_2) + sq_1), far_3);
            if ((t1_5 <= t0_8)) {
                continue;
            }
            float dt_5 = ((t1_5 - t0_8) / float(14));
            m_7 = 0;
            bool loop_init_18 = true;
            while(true) {
                if (!loop_init_18) {
                    int _e218 = m_7;
                    m_7 = (_e218 + 1);
                }
                loop_init_18 = false;
                int _e88 = m_7;
                if ((_e88 < 14)) {
                } else {
                    break;
                }
                {
                    int _e90 = m_7;
                    vec3 pp_2 = (ro_7 + (rd_9 * (t0_8 + (dt_5 * (float(_e90) + 0.5)))));
                    vec3 cell_8 = floor(((pp_2 - _e42.xyz) / vec3(2.6)));
                    int _e104 = f_4;
                    float _e108 = seed_v();
                    float _e112 = fh31_((cell_8 + vec3((float(_e104) * 13.0), 5.0, _e108)));
                    if ((_e112 > 0.955)) {
                        float _e118 = fh31_((cell_8 + vec3(1.7)));
                        float _e122 = fh31_((cell_8 + vec3(3.1)));
                        float _e126 = fh31_((cell_8 + vec3(4.9)));
                        vec3 o_13 = vec3(_e118, _e122, _e126);
                        vec3 sp_2 = (_e42.xyz + ((cell_8 + o_13) * 2.6));
                        vec3 w0_ = (sp_2 - ro_7);
                        float s1_1 = clamp((dot(w0_, rd_9) - 0.0), 0.0, 1000000000.0);
                        vec3 st_1 = vec3(0.0, 0.7, 0.0);
                        vec3 wv_1 = ((sp_2 + (st_1 * clamp((dot(((ro_7 + (rd_9 * s1_1)) - sp_2), st_1) / dot(st_1, st_1)), -1.0, 1.0))) - ro_7);
                        float along_5 = dot(wv_1, rd_9);
                        float dperp_1 = length((wv_1 - (rd_9 * along_5)));
                        float ps_3 = max(((along_5 * px_a_1) * 0.8), 0.1);
                        float _e175 = fh31_((cell_8 + vec3(floor(((t_24 * 9.0) + (_e112 * 40.0))), 2.0, 9.0)));
                        float r2_2 = (length((sp_2 - _e42.xyz)) / _e42.w);
                        float near_k = smoothstep(12.0, 40.0, along_5);
                        vec3 _e184 = acc_3;
                        acc_3 = (_e184 + ((((((near_k * vec3(0.9, 0.95, 1.0)) * exp(((-(dperp_1) * dperp_1) / (ps_3 * ps_3)))) * (0.2 + ((((2.6 * _e175) * _e175) * _e175) * _e175))) * k_44) * max((1.0 - (r2_2 * r2_2)), 0.0)) * ((sunc_2 * 0.5) + (amb_2 * 0.4))));
                    }
                }
            }
        }
    }
    vec3 _e224 = acc_3;
    return _e224;
}

vec4 sb_shock(vec3 ro_8, vec3 rd_10, float far_4, float t_25, vec3 sunc_3, vec3 amb_3) {
    vec3 acc_4 = vec3(0.0);
    float tr_1 = 1.0;
    int i_30 = 0;
    bool local_40 = false;
    bool local_41 = false;
    int sd = 0;
    bool local_42 = false;
    float A = dot(rd_10.xz, rd_10.xz);
    if ((A < 1e-6)) {
        vec3 _e16 = acc_4;
        float _e17 = tr_1;
        return vec4(_e16, _e17);
    }
    float _e20 = sb_w(0u);
    int n_19 = int(_e20);
    bool loop_init_19 = true;
    while(true) {
        if (!loop_init_19) {
            int _e234 = i_30;
            i_30 = (_e234 + 1);
        }
        loop_init_19 = false;
        int _e24 = i_30;
        if ((_e24 < SB_NS)) {
        } else {
            break;
        }
        {
            int _e27 = i_30;
            SbImpact _e28 = sb_impact(_e27, n_19);
            float a_37 = (t_25 - _e28.hit);
            if (!(!(_e28.ok))) {
                local_40 = (a_37 < 0.0);
            } else {
                local_40 = true;
            }
            bool _e39 = local_40;
            if (!(_e39)) {
                local_41 = (a_37 > 2.4);
            } else {
                local_41 = true;
            }
            bool _e46 = local_41;
            if (_e46) {
                continue;
            }
            float rs_3 = ((0.35 * _e28.size) + (343.0 * (a_37 + (0.35 * (1.0 - exp((-(a_37) / 0.3)))))));
            float hr = (((8.0 + (0.09 * _e28.size)) * exp((-(a_37) / 1.2))) + 3.0);
            float k_45 = (smoothstep(0.0, 0.06, a_37) * exp((-(a_37) / 0.85)));
            vec2 o_14 = (ro_8.xz - _e28.foot.xz);
            float B = dot(o_14, rd_10.xz);
            float disc_3 = ((B * B) - (A * (dot(o_14, o_14) - (rs_3 * rs_3))));
            if ((disc_3 <= 0.0)) {
                continue;
            }
            float sq_2 = sqrt(disc_3);
            sd = 0;
            bool loop_init_20 = true;
            while(true) {
                if (!loop_init_20) {
                    int _e231 = sd;
                    sd = (_e231 + 1);
                }
                loop_init_20 = false;
                int _e99 = sd;
                if ((_e99 < 2)) {
                } else {
                    break;
                }
                {
                    int _e104 = sd;
                    float ts = ((-(B) + ((_e104 == 1) ? -(sq_2) : sq_2)) / A);
                    if (!((ts <= 0.0))) {
                        local_42 = (ts > far_4);
                    } else {
                        local_42 = true;
                    }
                    bool _e117 = local_42;
                    if (_e117) {
                        continue;
                    }
                    vec3 p_51 = (ro_8 + (rd_10 * ts));
                    float y_4 = (p_51.y - _e28.foot.y);
                    float ang_8 = atan((p_51.z - _e28.foot.z), (p_51.x - _e28.foot.x));
                    int _e138 = i_30;
                    float _e144 = gnoise2_(vec2(((ang_8 * rs_3) / 24.0), ((a_37 * 1.4) + (float(_e138) * 3.0))));
                    float top_2 = (hr * (0.55 + (0.9 * clamp(_e144, 0.0, 1.0))));
                    float prof = (smoothstep(-3.0, 0.5, y_4) * (1.0 - smoothstep((top_2 * 0.35), top_2, y_4)));
                    float cs_1 = abs(dot(normalize(rd_10.xz), normalize(((p_51.xz - _e28.foot.xz) + vec2(0.0001, 0.0)))));
                    float slant = (smoothstep(0.0, 0.3, cs_1) / max(cs_1, 0.4));
                    float _e188 = gnoise2_(vec2(((ang_8 * rs_3) / 8.0), ((y_4 * 0.35) - (a_37 * 3.0))));
                    float tear_1 = (0.55 + (0.7 * clamp(_e188, 0.0, 1.0)));
                    float den_3 = min(((((prof * k_45) * 0.3) * slant) * tear_1), 0.7);
                    vec3 lit_2 = (mix(vec3(0.3, 0.26, 0.22), vec3(0.62, 0.7, 0.8), (0.4 * exp((-(a_37) / 0.5)))) * ((sunc_3 * 0.6) + (amb_3 * 0.85)));
                    vec3 _e222 = acc_4;
                    float _e223 = tr_1;
                    acc_4 = (_e222 + ((_e223 * den_3) * lit_2));
                    float _e227 = tr_1;
                    tr_1 = (_e227 * (1.0 - den_3));
                }
            }
        }
    }
    vec3 _e237 = acc_4;
    float _e238 = tr_1;
    return vec4(_e237, _e238);
}

float lf_h(uint i_31) {
    float _e3 = sb_w((LF_W + i_31));
    return _e3;
}

float lf_rim(float a_18) {
    float u_26 = (fract((a_18 / TAU)) * 32.0);
    uint i_70 = uint(floor(u_26));
    float f_19 = (u_26 - floor(u_26));
    float _e14 = sb_w((LF_RIM + (i_70 % 32u)));
    float _e21 = sb_w((LF_RIM + ((i_70 + 1u) % 32u)));
    return mix(_e14, _e21, ((f_19 * f_19) * (3.0 - (2.0 * f_19))));
}

vec3 lf_pc(int i_32) {
    uint b_38 = (LF_PATH + (uint(min(max(i_32, 0), 199)) * LF_PW));
    float _e9 = sb_w(b_38);
    float _e12 = sb_w((b_38 + 1u));
    float _e15 = sb_w((b_38 + 2u));
    return vec3(_e9, _e12, _e15);
}

vec4 lf_pq(int i_33) {
    uint b_39 = ((LF_PATH + (uint(min(max(i_33, 0), 199)) * LF_PW)) + 3u);
    float _e11 = sb_w(b_39);
    float _e14 = sb_w((b_39 + 1u));
    float _e17 = sb_w((b_39 + 2u));
    float _e20 = sb_w((b_39 + 3u));
    return vec4(_e11, _e14, _e17, _e20);
}

LfPose lf_pose(float t_26) {
    vec4 q2_ = vec4(0.0);
    float x_15 = clamp((t_26 / LF_DT), 0.0, 198.999);
    int i_71 = int(floor(x_15));
    float f_20 = (x_15 - floor(x_15));
    vec3 _e12 = lf_pc((i_71 - 1));
    vec3 _e13 = lf_pc(i_71);
    vec3 _e16 = lf_pc((i_71 + 1));
    vec3 _e19 = lf_pc((i_71 + 2));
    vec3 c_45 = (0.5 * ((((2.0 * _e13) + ((_e16 - _e12) * f_20)) + ((((((2.0 * _e12) - (5.0 * _e13)) + (4.0 * _e16)) - _e19) * f_20) * f_20)) + (((((((3.0 * _e13) - _e12) - (3.0 * _e16)) + _e19) * f_20) * f_20) * f_20)));
    vec4 _e50 = lf_pq(i_71);
    vec4 _e53 = lf_pq((i_71 + 1));
    q2_ = _e53;
    vec4 _e55 = q2_;
    if ((dot(_e50, _e55) < 0.0)) {
        vec4 _e59 = q2_;
        q2_ = -(_e59);
    }
    float tr_7 = ((0.07 * smoothstep(LF_CUT, LF_TEAR, t_26)) * (1.0 - smoothstep(0.65000004, 1.0, t_26)));
    vec3 jit_1 = (vec3(sin((t_26 * 91.0)), (0.6 * sin(((t_26 * 77.0) + 1.3))), sin(((t_26 * 83.0) + 2.1))) * tr_7);
    vec4 _e90 = q2_;
    return LfPose((c_45 + jit_1), normalize((mix(_e50, _e90, f_20) + vec4(0.0, 0.0, 0.0, 1e-6))));
}

uint lf_cell(ivec3 c_16) {
    bool local_43 = false;
    bool local_44 = false;
    bool local_45 = false;
    bool local_46 = false;
    bool local_47 = false;
    if (!((c_16.x < 0))) {
        local_43 = (c_16.y < 0);
    } else {
        local_43 = true;
    }
    bool _e11 = local_43;
    if (!(_e11)) {
        local_44 = (c_16.z < 0);
    } else {
        local_44 = true;
    }
    bool _e19 = local_44;
    if (!(_e19)) {
        local_45 = (c_16.x >= LF_N);
    } else {
        local_45 = true;
    }
    bool _e27 = local_45;
    if (!(_e27)) {
        local_46 = (c_16.y >= LF_NY);
    } else {
        local_46 = true;
    }
    bool _e35 = local_46;
    if (!(_e35)) {
        local_47 = (c_16.z >= LF_N);
    } else {
        local_47 = true;
    }
    bool _e43 = local_47;
    if (_e43) {
        return 0u;
    }
    uint idx = uint(((((c_16.y * LF_N) + c_16.z) * LF_N) + c_16.x));
    uint _e59 = sb_u((LF_GRID + (idx >> 2u)));
    return ((_e59 >> ((idx & 3u) * 8u)) & 255u);
}

vec3 lf_565_(uint c_17) {
    vec3 _e21 = srgb_to_linear(vec3((float(((c_17 >> 11u) & 31u)) / 31.0), (float(((c_17 >> 5u) & 63u)) / 63.0), (float((c_17 & 31u)) / 31.0)));
    return _e21;
}

vec3 lf_tint(uint c_18) {
    if ((c_18 == 65535u)) {
        return vec3(1.0);
    }
    return vec3((float(((c_18 >> 11u) & 31u)) / 31.0), (float(((c_18 >> 5u) & 63u)) / 63.0), (float((c_18 & 31u)) / 31.0));
}

vec2 lf_st(uint m_8, vec2 uv_3) {
    vec3 q_33 = (vec3((uvec3(m_8, (m_8 >> 2u), (m_8 >> 4u)) & uvec3(3u))) - vec3(1.0));
    vec3 r_18 = (vec3((uvec3((m_8 >> 6u), (m_8 >> 8u), (m_8 >> 10u)) & uvec3(3u))) - vec3(1.0));
    return fract(((vec2(((q_33.x + (uv_3.x * q_33.z)) + (uv_3.y * r_18.y)), ((q_33.y + (uv_3.x * r_18.x)) + (uv_3.y * r_18.z))) * 0.99999) + vec2(5e-6)));
}

float lf_lod(float t_27) {
    float _e4 = _group_0_binding_4_fs.view_params.w;
    float _e13 = _group_0_binding_4_fs.resolution.w;
    float px_8 = ((2.0 * tan((0.5 * _e4))) * _e13);
    return log2(max(((t_27 * px_8) * 16.0), 0.0001));
}

vec4 lf_face(uint k_20, uint face_1, vec2 uv_4, float lod) {
    bool local_48 = false;
    bool local_49 = false;
    vec3 rgb = vec3(0.0);
    float al = 1.0;
    bool local_50 = false;
    bool local_51 = false;
    uint o_15 = (LF_PAL + (k_20 * LF_KW));
    uint _e8 = sb_u(o_15);
    uint _e11 = sb_u((o_15 + 1u));
    bool cross_ = ((_e11 >> 31u) == 1u);
    vec3 _e28 = lf_565_(((face_1 == 0u) ? (_e8 & 65535u) : ((face_1 == 1u) ? (_e11 & 65535u) : (_e8 >> 16u))));
    uint _e34 = sb_u(((o_15 + 2u) + (3u * face_1)));
    if (!(((_e34 & 1u) == 0u))) {
        local_48 = (lod > 3.5);
    } else {
        local_48 = true;
    }
    bool _e45 = local_48;
    if (_e45) {
        if (cross_) {
            float w_10 = ((0.3 * (1.0 - uv_4.y)) + 0.05);
            if ((abs((uv_4.x - 0.5)) < w_10)) {
                local_49 = (uv_4.y < 0.75);
            } else {
                local_49 = false;
            }
            bool _e64 = local_49;
            return vec4(_e28, (_e64 ? 1.0 : 0.0));
        }
        return vec4(_e28, 1.0);
    }
    uint _e76 = sb_u(((o_15 + 4u) + (3u * face_1)));
    vec2 _e77 = lf_st(_e76, uv_4);
    float lv_2 = clamp(lod, 0.0, float((uint(1) - 1u)));
    vec4 c0_3 = orbBlockLod(vec3(_e77, int(((_e34 >> 2u) & 8191u))), lv_2);
    vec3 _e96 = lf_tint((_e34 >> 16u));
    vec3 _e98 = srgb_to_linear((c0_3.xyz * _e96));
    rgb = _e98;
    if (((_e34 & 2u) != 0u)) {
        local_50 = (c0_3.w < 0.5);
    } else {
        local_50 = false;
    }
    bool _e112 = local_50;
    if (_e112) {
        al = 0.0;
    }
    uint _e119 = sb_u(((o_15 + 3u) + (3u * face_1)));
    if (((_e119 & 1u) != 0u)) {
        local_51 = !(cross_);
    } else {
        local_51 = false;
    }
    bool _e128 = local_51;
    if (_e128) {
        vec4 c1_1 = orbBlockLod(vec3(_e77, int(((_e119 >> 2u) & 8191u))), lv_2);
        vec3 _e137 = rgb;
        vec3 _e141 = lf_tint((_e119 >> 16u));
        vec3 _e143 = srgb_to_linear((c1_1.xyz * _e141));
        rgb = mix(_e137, _e143, c1_1.w);
    }
    vec3 _e146 = rgb;
    float _e147 = al;
    return vec4(_e146, _e147);
}

vec3 lf_lit(vec3 alb_1, vec3 n_8, vec3 L_2, vec3 sunc_4, vec3 amb_4) {
    float shade = ((0.76 + (0.24 * n_8.y)) - (0.06 * abs(n_8.x)));
    float day_1 = clamp((dot(amb_4, vec3(0.2126, 0.7152, 0.0722)) * 2.4), 0.06, 1.0);
    return (alb_1 * (vec3((day_1 * shade)) + ((sunc_4 * 0.12) * max(dot(n_8, L_2), 0.0))));
}

LfHit lf_island(vec3 ro_9, vec3 rd_11, float far_5, LfPose ps, float t_28, float gone, vec3 L_3, vec3 sunc_5, vec3 amb_5) {
    LfHit out_ = LfHit(1000000000.0, vec3(0.0), 0.0);
    int axis = 1;
    bool local_52 = false;
    ivec3 cell_3 = ivec3(0);
    vec3 tm = vec3(0.0);
    float tc = 0.0;
    int m_9 = 0;
    bool local_53 = false;
    bool local_54 = false;
    float best_1 = 0.0;
    vec3 bc = vec3(0.0);
    int pl = 0;
    bool local_55 = false;
    bool local_56 = false;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    vec3 nl_1 = vec3(0.0);
    vec2 uv_5 = vec2(0.0);
    bool local_60 = false;
    bool local_61 = false;
    float _e16 = lf_h(7u);
    float _e18 = lf_h(8u);
    float _e20 = lf_h(9u);
    vec3 piv = vec3(_e16, _e18, _e20);
    float _e23 = lf_h(4u);
    float _e25 = lf_h(5u);
    float _e27 = lf_h(6u);
    vec3 g0_ = vec3(_e23, _e25, _e27);
    float _e30 = lf_h(17u);
    vec3 oc_2 = (ro_9 - ps.c);
    float bq_3 = dot(oc_2, rd_11);
    if ((((bq_3 * bq_3) - (dot(oc_2, oc_2) - (_e30 * _e30))) <= 0.0)) {
        LfHit _e41 = out_;
        return _e41;
    }
    vec3 _e43 = sb_qinv(ps.q, oc_2);
    vec3 o_16 = ((piv + _e43) - g0_);
    vec3 _e47 = sb_qinv(ps.q, rd_11);
    float _e49 = lf_h(10u);
    float _e51 = lf_h(11u);
    float _e53 = lf_h(12u);
    vec3 b0_1 = vec3(_e49, _e51, _e53);
    float _e56 = lf_h(13u);
    float _e58 = lf_h(14u);
    float _e60 = lf_h(15u);
    vec3 b1_ = vec3(_e56, _e58, _e60);
    vec3 ad = max(abs(_e47), vec3(1e-6));
    vec3 inv_3 = mix((vec3(-1.0) / ad), (vec3(1.0) / ad), greaterThanEqual(_e47, vec3(0.0)));
    vec3 ta_3 = ((b0_1 - o_16) * inv_3);
    vec3 tb_3 = ((b1_ - o_16) * inv_3);
    vec3 tn_1 = min(ta_3, tb_3);
    vec3 tf_3 = max(ta_3, tb_3);
    float t0_9 = max(max(tn_1.x, tn_1.y), max(tn_1.z, 0.0));
    float t1_6 = min(min(tf_3.x, tf_3.y), min(tf_3.z, far_5));
    if ((t0_9 >= t1_6)) {
        LfHit _e96 = out_;
        return _e96;
    }
    if ((tn_1.x >= tn_1.y)) {
        local_52 = (tn_1.x >= tn_1.z);
    } else {
        local_52 = false;
    }
    bool _e108 = local_52;
    if (_e108) {
        axis = 0;
    } else {
        if ((tn_1.z >= tn_1.y)) {
            axis = 2;
        }
    }
    vec3 p0_1 = (o_16 + (_e47 * (t0_9 + 0.0001)));
    cell_3 = ivec3(floor(p0_1));
    ivec3 stp = ivec3(orbMixI(ivec3(-1), ivec3(1), greaterThanEqual(_e47, vec3(0.0))));
    vec3 tdel = abs(inv_3);
    ivec3 _e131 = cell_3;
    tm = (((vec3(_e131) + mix(vec3(0.0), vec3(1.0), greaterThanEqual(_e47, vec3(0.0)))) - o_16) * inv_3);
    tc = t0_9;
    float _e146 = lf_lod(t0_9);
    bool loop_init_21 = true;
    while(true) {
        if (!loop_init_21) {
            int _e484 = m_9;
            m_9 = (_e484 + 1);
        }
        loop_init_21 = false;
        int _e149 = m_9;
        if ((_e149 < 110)) {
        } else {
            break;
        }
        {
            float _e152 = tc;
            if ((_e152 > t1_6)) {
                break;
            }
            ivec3 _e154 = cell_3;
            uint _e155 = lf_cell(_e154);
            float _e157 = tm.x;
            float _e159 = tm.y;
            float _e162 = tm.z;
            float tx_1 = min(min(_e157, _e159), _e162);
            if ((_e155 != 0u)) {
                if (!((gone <= 0.0))) {
                    ivec3 _e173 = cell_3;
                    float _e175 = seed_v();
                    float _e180 = fh31_((vec3(_e173) + vec3(_e175, 3.0, 1.0)));
                    local_54 = (_e180 > gone);
                } else {
                    local_54 = true;
                }
                bool _e183 = local_54;
                local_53 = _e183;
            } else {
                local_53 = false;
            }
            bool _e185 = local_53;
            if (_e185) {
                uint k_46 = (_e155 - 1u);
                uint _e194 = sb_u(((LF_PAL + (k_46 * LF_KW)) + 1u));
                bool cross_1 = ((_e194 >> 31u) == 1u);
                ivec3 _e199 = cell_3;
                vec3 cf = vec3(_e199);
                if (cross_1) {
                    best_1 = 1000000000.0;
                    bc = vec3(0.0);
                    pl = 0;
                    bool loop_init_22 = true;
                    while(true) {
                        if (!loop_init_22) {
                            int _e303 = pl;
                            pl = (_e303 + 1);
                        }
                        loop_init_22 = false;
                        int _e208 = pl;
                        if ((_e208 < 2)) {
                        } else {
                            break;
                        }
                        {
                            int _e217 = pl;
                            float den_4 = ((_e217 == 0) ? (_e47.x - _e47.z) : (_e47.x + _e47.z));
                            if ((abs(den_4) < 1e-5)) {
                                continue;
                            }
                            int _e240 = pl;
                            float s_20 = (((_e240 == 0) ? ((cf.x - o_16.x) - (cf.z - o_16.z)) : (((cf.x - o_16.x) + (cf.z - o_16.z)) + 1.0)) / den_4);
                            float _e245 = tc;
                            if (!((s_20 < (_e245 - 0.0001)))) {
                                local_55 = (s_20 > (tx_1 + 0.0001));
                            } else {
                                local_55 = true;
                            }
                            bool _e256 = local_55;
                            if (!(_e256)) {
                                float _e260 = best_1;
                                local_56 = (s_20 >= _e260);
                            } else {
                                local_56 = true;
                            }
                            bool _e263 = local_56;
                            if (_e263) {
                                continue;
                            }
                            vec3 lp_1 = ((o_16 + (_e47 * s_20)) - cf);
                            if (!((lp_1.x < 0.0))) {
                                local_57 = (lp_1.x > 1.0);
                            } else {
                                local_57 = true;
                            }
                            bool _e277 = local_57;
                            if (!(_e277)) {
                                local_58 = (lp_1.y < 0.0);
                            } else {
                                local_58 = true;
                            }
                            bool _e285 = local_58;
                            if (!(_e285)) {
                                local_59 = (lp_1.y > 1.0);
                            } else {
                                local_59 = true;
                            }
                            bool _e293 = local_59;
                            if (_e293) {
                                continue;
                            }
                            vec4 _e298 = lf_face(k_46, 0u, vec2(lp_1.x, lp_1.y), _e146);
                            if ((_e298.w > 0.5)) {
                                best_1 = s_20;
                                bc = _e298.xyz;
                            }
                        }
                    }
                    float _e306 = best_1;
                    if ((_e306 < 100000000.0)) {
                        vec3 _e314 = sb_qrot(ps.q, vec3(0.0, 1.0, 0.0));
                        vec3 nw_1 = normalize(((_e314 * 0.6) - (rd_11 * 0.4)));
                        float _e321 = best_1;
                        vec3 _e322 = bc;
                        vec3 _e323 = lf_lit(_e322, nw_1, L_3, sunc_5, amb_5);
                        float _e328 = best_1;
                        out_ = LfHit(_e321, (_e323 * 0.9), (ro_9.y + (rd_11.y * _e328)));
                        LfHit _e332 = out_;
                        return _e332;
                    }
                } else {
                    float _e333 = tc;
                    vec3 lp_2 = ((o_16 + (_e47 * _e333)) - cf);
                    nl_1 = vec3(0.0);
                    uv_5 = vec2(0.0);
                    int _e343 = axis;
                    if ((_e343 == 0)) {
                        nl_1.x = -(float(stp.x));
                        uv_5 = lp_2.zy;
                    } else {
                        int _e351 = axis;
                        if ((_e351 == 1)) {
                            nl_1.y = -(float(stp.y));
                            uv_5 = lp_2.xz;
                        } else {
                            nl_1.z = -(float(stp.z));
                            uv_5 = lp_2.xy;
                        }
                    }
                    float _e368 = nl_1.y;
                    int _e372 = axis;
                    uint face_3 = ((_e372 == 1) ? ((_e368 > 0.0) ? 0u : 1u) : 2u);
                    vec2 _e376 = uv_5;
                    vec4 _e382 = lf_face(k_46, face_3, clamp(_e376, vec2(0.0), vec2(1.0)), _e146);
                    if ((_e382.w > 0.5)) {
                        vec3 _e387 = nl_1;
                        vec3 _e388 = sb_qrot(ps.q, _e387);
                        float _e390 = uv_5.x;
                        float _e392 = uv_5.x;
                        float _e397 = uv_5.y;
                        float _e399 = uv_5.y;
                        float e_8 = min(min(_e390, (1.0 - _e392)), min(_e397, (1.0 - _e399)));
                        if ((e_8 < 0.05)) {
                            local_60 = (_e146 > 2.0);
                        } else {
                            local_60 = false;
                        }
                        bool _e411 = local_60;
                        float edge_1 = (_e411 ? 0.8 : 1.0);
                        float _e415 = tc;
                        vec3 _e417 = lf_lit(_e382.xyz, _e388, L_3, sunc_5, amb_5);
                        float _e421 = tc;
                        out_ = LfHit(_e415, (_e417 * edge_1), (ro_9.y + (rd_11.y * _e421)));
                        LfHit _e425 = out_;
                        return _e425;
                    }
                }
            }
            float _e427 = tm.x;
            float _e429 = tm.y;
            if ((_e427 < _e429)) {
                float _e434 = tm.x;
                float _e436 = tm.z;
                local_61 = (_e434 < _e436);
            } else {
                local_61 = false;
            }
            bool _e439 = local_61;
            if (_e439) {
                float _e441 = tm.x;
                tc = _e441;
                float _e444 = tm.x;
                tm.x = (_e444 + tdel.x);
                int _e449 = cell_3.x;
                cell_3.x = (_e449 + stp.x);
                axis = 0;
            } else {
                float _e454 = tm.y;
                float _e456 = tm.z;
                if ((_e454 < _e456)) {
                    float _e459 = tm.y;
                    tc = _e459;
                    float _e462 = tm.y;
                    tm.y = (_e462 + tdel.y);
                    int _e467 = cell_3.y;
                    cell_3.y = (_e467 + stp.y);
                    axis = 1;
                } else {
                    float _e472 = tm.z;
                    tc = _e472;
                    float _e475 = tm.z;
                    tm.z = (_e475 + tdel.z);
                    int _e480 = cell_3.z;
                    cell_3.z = (_e480 + stp.z);
                    axis = 2;
                }
            }
        }
    }
    LfHit _e487 = out_;
    return _e487;
}

LfHit lf_block(vec3 ro_10, vec3 rd_12, vec3 c_19, float hs_1, vec4 q_13, uint k_21, float best_2, vec3 L_4, vec3 sunc_6, vec3 amb_6) {
    LfHit out_1 = LfHit(1000000000.0, vec3(0.0), 0.0);
    bool local_62 = false;
    bool local_63 = false;
    bool local_64 = false;
    vec3 nl_2 = vec3(0.0);
    vec2 uv_6 = vec2(0.0);
    vec3 oc_3 = (ro_10 - c_19);
    float bq_4 = dot(oc_3, rd_12);
    if ((((bq_4 * bq_4) - (dot(oc_3, oc_3) - ((3.0 * hs_1) * hs_1))) <= 0.0)) {
        LfHit _e27 = out_1;
        return _e27;
    }
    vec3 _e28 = sb_qinv(q_13, oc_3);
    vec3 _e29 = sb_qinv(q_13, rd_12);
    vec3 ad_1 = max(abs(_e29), vec3(1e-6));
    vec3 inv_4 = mix((vec3(-1.0) / ad_1), (vec3(1.0) / ad_1), greaterThanEqual(_e29, vec3(0.0)));
    vec3 ta_4 = ((vec3(-(hs_1)) - _e28) * inv_4);
    vec3 tb_4 = ((vec3(hs_1) - _e28) * inv_4);
    vec3 tn_2 = min(ta_4, tb_4);
    vec3 tf_4 = max(ta_4, tb_4);
    float tnear = max(max(tn_2.x, tn_2.y), tn_2.z);
    float tfar = min(min(tf_4.x, tf_4.y), tf_4.z);
    if (!((tnear > tfar))) {
        local_62 = (tfar < 0.0);
    } else {
        local_62 = true;
    }
    bool _e70 = local_62;
    if (!(_e70)) {
        local_63 = (tnear >= best_2);
    } else {
        local_63 = true;
    }
    bool _e76 = local_63;
    if (!(_e76)) {
        local_64 = (tnear < 0.5);
    } else {
        local_64 = true;
    }
    bool _e83 = local_64;
    if (_e83) {
        LfHit _e84 = out_1;
        return _e84;
    }
    vec3 lp_3 = (((_e28 + (_e29 * tnear)) / vec3((2.0 * hs_1))) + vec3(0.5));
    uv_6 = lp_3.xz;
    if ((tnear == tn_2.x)) {
        nl_2.x = -(sign(_e29.x));
        uv_6 = lp_3.zy;
    } else {
        if ((tnear == tn_2.y)) {
            nl_2.y = -(sign(_e29.y));
        } else {
            nl_2.z = -(sign(_e29.z));
            uv_6 = lp_3.xy;
        }
    }
    float _e121 = nl_2.y;
    float _e126 = nl_2.y;
    uint face_4 = ((abs(_e126) > 0.5) ? ((_e121 > 0.0) ? 0u : 1u) : 2u);
    vec2 _e131 = uv_6;
    float _e140 = lf_lod((tnear / (2.0 * hs_1)));
    vec4 _e141 = lf_face(k_21, face_4, clamp(_e131, vec2(0.0), vec2(1.0)), _e140);
    vec3 _e143 = nl_2;
    vec3 _e144 = sb_qrot(q_13, _e143);
    vec3 _e145 = lf_lit(_e141.xyz, _e144, L_4, sunc_6, amb_6);
    out_1 = LfHit(tnear, _e145, (ro_10 + (rd_12 * tnear)).y);
    LfHit _e150 = out_1;
    return _e150;
}

LfHit lf_bits(vec3 ro_11, vec3 rd_13, float best0_, LfPose ps_1, float t_29, vec3 L_5, vec3 sunc_7, vec3 amb_7, float plane) {
    LfHit out_2 = LfHit(0.0, vec3(0.0), 0.0);
    int i_34 = 0;
    bool local_65 = false;
    bool local_66 = false;
    int i_35 = 0;
    out_2 = LfHit(best0_, vec3(0.0), 0.0);
    float _e15 = lf_h(18u);
    int nb_2 = int(_e15);
    float _e18 = lf_h(20u);
    float _e21 = lf_h(2u);
    int real = ((_e21 > 0.5) ? int(_e18) : 0);
    i_34 = real;
    bool loop_init_23 = true;
    while(true) {
        if (!loop_init_23) {
            int _e139 = i_34;
            i_34 = (_e139 + 1);
        }
        loop_init_23 = false;
        int _e27 = i_34;
        if ((_e27 < LF_NB)) {
        } else {
            break;
        }
        {
            int _e30 = i_34;
            if ((_e30 >= nb_2)) {
                break;
            }
            int _e33 = i_34;
            uint b_40 = (LF_BITS + (uint(_e33) * LF_BW));
            float _e38 = sb_w(b_40);
            float a_38 = (t_29 - _e38);
            if (!((a_38 < 0.0))) {
                local_65 = (a_38 > 6.0);
            } else {
                local_65 = true;
            }
            bool _e48 = local_65;
            if (_e48) {
                continue;
            }
            float _e51 = sb_w((b_40 + 4u));
            float _e54 = sb_w((b_40 + 5u));
            float _e57 = sb_w((b_40 + 6u));
            vec3 v0_3 = vec3(_e51, _e54, _e57);
            float e_9 = (1.0 - exp((-(a_38) / 0.5)));
            float _e68 = sb_w((b_40 + 1u));
            float _e71 = sb_w((b_40 + 2u));
            float _e74 = sb_w((b_40 + 3u));
            vec3 c_46 = (vec3(_e68, _e71, _e74) + vec3(((v0_3.x * 0.5) * e_9), ((-34.0 * a_38) + (((v0_3.y - -34.0) * 0.5) * e_9)), ((v0_3.z * 0.5) * e_9)));
            if (!((c_46.y < -40.0))) {
                local_66 = (c_46.y > plane);
            } else {
                local_66 = true;
            }
            bool _e99 = local_66;
            if (_e99) {
                continue;
            }
            float _e102 = sb_w((b_40 + 8u));
            float sz_1 = ((_e102 * 0.5) * (1.0 - smoothstep(3.5, 5.5, a_38)));
            if ((sz_1 < 0.02)) {
                continue;
            }
            float _e115 = sb_w((b_40 + 9u));
            float _e123 = sb_w((b_40 + 10u));
            vec4 _e125 = sb_axis_q(normalize(vec3(cos(_e115), 0.5, sin(_e115))), (a_38 * _e123));
            float _e128 = sb_w((b_40 + 7u));
            float _e133 = out_2.t;
            LfHit _e134 = lf_block(ro_11, rd_13, c_46, sz_1, _e125, (uint(_e128) - 1u), _e133, L_5, sunc_7, amb_7);
            float _e137 = out_2.t;
            if ((_e134.t < _e137)) {
                out_2 = _e134;
            }
        }
    }
    float _e143 = lf_h(19u);
    int no = int(_e143);
    bool loop_init_24 = true;
    while(true) {
        if (!loop_init_24) {
            int _e266 = i_35;
            i_35 = (_e266 + 1);
        }
        loop_init_24 = false;
        int _e147 = i_35;
        if ((_e147 < LF_NO)) {
        } else {
            break;
        }
        {
            int _e150 = i_35;
            if ((_e150 >= no)) {
                break;
            }
            int _e153 = i_35;
            uint b_41 = (LF_ORB + (uint(_e153) * LF_OW));
            float _e158 = sb_w(b_41);
            float a_39 = (t_29 - _e158);
            if ((a_39 < 0.0)) {
                continue;
            }
            float _e164 = sb_w((b_41 + 1u));
            float _e165 = lf_rim(_e164);
            float r0_3 = (_e165 + 0.6);
            float _e172 = sb_w((b_41 + 2u));
            vec3 start = vec3((cos(_e164) * r0_3), (_e172 + 0.4), (sin(_e164) * r0_3));
            float _e180 = sb_w((b_41 + 5u));
            float ph_1 = (_e164 + ((_e180 * a_39) * smoothstep(0.0, 1.5, a_39)));
            float pull_1 = (1.0 - (0.9 * smoothstep(3.7999997, LF_IN, t_29)));
            float _e196 = sb_w((b_41 + 3u));
            float rr_1 = (_e196 * pull_1);
            float _e203 = sb_w((b_41 + 4u));
            vec3 orbit = (ps_1.c + vec3((cos(ph_1) * rr_1), ((_e203 * pull_1) + (0.8 * sin(((1.7 * a_39) + (_e164 * 3.0))))), (sin(ph_1) * rr_1)));
            float u_27 = smoothstep(0.0, 1.6, a_39);
            vec3 c_47 = mix(start, orbit, ((u_27 * u_27) * (3.0 - (2.0 * u_27))));
            if ((c_47.y > plane)) {
                continue;
            }
            float _e232 = sb_w((b_41 + 7u));
            float sz_2 = (_e232 * 0.5);
            vec4 _e252 = sb_axis_q(normalize(vec3(sin((_e164 * 5.0)), 0.6, cos((_e164 * 3.0)))), (a_39 * (1.5 + (2.0 * fract((_e164 * 7.3))))));
            float _e255 = sb_w((b_41 + 6u));
            float _e260 = out_2.t;
            LfHit _e261 = lf_block(ro_11, rd_13, c_47, sz_2, _e252, (uint(_e255) - 1u), _e260, L_5, sunc_7, amb_7);
            float _e264 = out_2.t;
            if ((_e261.t < _e264)) {
                out_2 = _e261;
            }
        }
    }
    LfHit _e269 = out_2;
    return _e269;
}

void lf_draw(vec3 ro_12, vec3 rd_14, float t_30, float scene_len_1, vec3 L_6, vec3 sunc_8, vec3 amb_8, vec3 skyl, inout float near, inout bool hit_2, inout vec3 pc_1) {
    bool local_67 = false;
    float far_6 = 0.0;
    float plane_1 = 1000000000.0;
    LfHit h_1 = LfHit(0.0, vec3(0.0), 0.0);
    bool local_68 = false;
    vec3 c_20 = vec3(0.0);
    float _e12 = sb_w(LF_W);
    if (!((_e12 < 0.5))) {
        local_67 = (t_30 > 7.15);
    } else {
        local_67 = true;
    }
    bool _e21 = local_67;
    if (_e21) {
        return;
    }
    LfPose _e22 = lf_pose(t_30);
    float _e23 = near;
    far_6 = _e23;
    if ((ro_12.y < SB_H)) {
        plane_1 = SB_H;
        if ((rd_14.y > 0.0)) {
            float _e34 = far_6;
            far_6 = min(_e34, ((SB_H - ro_12.y) / rd_14.y));
        }
    }
    float gone_1 = smoothstep(LF_IN, 6.3500004, t_30);
    float _e44 = far_6;
    LfHit _e45 = lf_island(ro_12, rd_14, _e44, _e22, t_30, gone_1, L_6, sunc_8, amb_8);
    h_1 = _e45;
    float _e48 = h_1.t;
    float _e49 = far_6;
    float _e51 = plane_1;
    LfHit _e52 = lf_bits(ro_12, rd_14, min(_e48, _e49), _e22, t_30, L_6, sunc_8, amb_8, _e51);
    float _e55 = h_1.t;
    if ((_e52.t < _e55)) {
        h_1 = _e52;
    }
    float _e58 = h_1.t;
    float _e59 = far_6;
    if ((_e58 < _e59)) {
        float _e64 = h_1.t;
        float _e68 = h_1.t;
        local_68 = (_e64 < ((scene_len_1 - 0.05) - (0.004 * _e68)));
    } else {
        local_68 = false;
    }
    bool _e74 = local_68;
    if (_e74) {
        float _e76 = h_1.t;
        near = _e76;
        hit_2 = true;
        vec3 _e79 = h_1.c;
        c_20 = _e79;
        if ((ro_12.y < SB_H)) {
            float _e86 = h_1.y;
            float m_19 = (exp((-(max((SB_H - _e86), 0.0)) / 1.2)) * smoothstep(4.1499996, 4.2999997, t_30));
            vec3 _e98 = c_20;
            c_20 = mix(_e98, ((skyl * 1.15) + vec3(0.08, 0.1, 0.14)), (m_19 * 0.85));
        }
        vec3 _e109 = c_20;
        float _e113 = h_1.t;
        pc_1 = mix(_e109, (skyl * 0.95), ((1.0 - exp((-(_e113) / 2600.0))) * 0.7));
        return;
    } else {
        return;
    }
}

vec3 lf_ground(vec3 col_1, vec3 p_29, float t_31, float pxw) {
    bool local_69 = false;
    bool local_70 = false;
    bool local_71 = false;
    float line = 0.0;
    if (!((t_31 < LF_RING))) {
        local_69 = (t_31 > 1.6);
    } else {
        local_69 = true;
    }
    bool _e12 = local_69;
    if (!(_e12)) {
        float _e17 = sb_w(LF_RIM);
        local_70 = (_e17 < 1.0);
    } else {
        local_70 = true;
    }
    bool _e21 = local_70;
    if (_e21) {
        return col_1;
    }
    float r_19 = length(p_29.xz);
    if (!((r_19 > 14.0))) {
        local_71 = (abs(p_29.y) > 4.0);
    } else {
        local_71 = true;
    }
    bool _e34 = local_71;
    if (_e34) {
        return col_1;
    }
    float a_40 = atan(p_29.z, p_29.x);
    float _e38 = lf_rim(a_40);
    float _e41 = seed_v();
    float _e44 = mh(5u, uint(_e41), 496u);
    float a0_ = (TAU * _e44);
    float da = (abs((fract((((a_40 - a0_) / TAU) + 0.5)) - 0.5)) * TAU);
    float run = (((t_31 - LF_RING) / 0.3) * 3.1416);
    float formed = smoothstep(run, (run - 0.3), da);
    float _e71 = gnoise2_(vec2(((a_40 * _e38) * 0.9), 3.0));
    float jag = ((0.22 * (_e71 - 0.5)) + (0.1 * sin(((a_40 * _e38) * 2.3))));
    float w_11 = (0.12 + (0.3 * smoothstep(LF_RING, LF_CUT, t_31)));
    float dr_2 = abs(((r_19 - _e38) - jag));
    line = (((1.0 - smoothstep(w_11, (w_11 + max(pxw, 0.05)), dr_2)) * min((w_11 / max(pxw, 0.001)), 1.0)) * formed);
    float s_21 = floor(((((a_40 - a0_) / TAU) * 13.0) + 0.5));
    float _e115 = seed_v();
    float _e117 = fh21_(vec2(s_21, _e115));
    float ac = (a0_ + (((s_21 + (0.3 * (_e117 - 0.5))) * TAU) / 13.0));
    float _e127 = seed_v();
    float _e131 = fh21_(vec2(s_21, (_e127 + 7.0)));
    float ln_2 = (1.0 + (2.5 * _e131));
    float along_6 = (r_19 - _e38);
    float off_3 = (abs(sin((a_40 - ac))) * r_19);
    float grow_2 = smoothstep(0.23, 0.48000002, t_31);
    float _e144 = line;
    line = max(_e144, ((((1.0 - smoothstep(0.06, (0.06 + max(pxw, 0.05)), off_3)) * step(0.0, along_6)) * step(along_6, (ln_2 * grow_2))) * min((0.06 / max(pxw, 0.001)), 1.0)));
    float fade_3 = (1.0 - smoothstep(0.70000005, 1.6, t_31));
    float _e172 = line;
    return (col_1 * (1.0 - ((0.8 * _e172) * fade_3)));
}

float lf_dust_at(vec3 p_30, float a_19, float gh) {
    bool local_72 = false;
    float y_5 = (p_30.y - gh);
    if (!((y_5 > 7.5))) {
        local_72 = (y_5 < -2.0);
    } else {
        local_72 = true;
    }
    bool _e13 = local_72;
    if (_e13) {
        return 0.0;
    }
    float r_20 = length(p_30.xz);
    float ang_9 = atan(p_30.z, p_30.x);
    float _e20 = lf_rim(ang_9);
    float front = ((_e20 + 1.0) + (20.0 * (1.0 - exp((-(a_19) / 0.8)))));
    float w_12 = (1.6 + (3.0 * (1.0 - exp((-(a_19) / 1.3)))));
    float wq_1 = ((r_20 - front) / w_12);
    float env = max(exp((-(wq_1) * wq_1)), ((0.22 * smoothstep((front + (0.5 * w_12)), (_e20 + 1.0), r_20)) * step((_e20 - 0.5), r_20)));
    if ((env < 0.02)) {
        return 0.0;
    }
    float _e75 = seed_v();
    float _e83 = gfbm3_((vec3((p_30.x * 0.3), ((y_5 * 0.38) - (a_19 * 0.7)), (p_30.z * 0.3)) + vec3((_e75 * 0.1), 0.0, 0.0)), 3);
    float _e93 = seed_v();
    float _e100 = gnoise3_((vec3((p_30.x * 0.12), (y_5 * 0.15), (p_30.z * 0.12)) + vec3(3.0, (_e93 * 0.07), 1.0)));
    float clump_1 = clamp(((_e100 * 1.6) - 0.3), 0.0, 1.0);
    float ht = (((1.8 + (3.4 * (1.0 - exp((-(a_19) / 0.5))))) * (0.65 + (0.7 * clump_1))) * (0.7 + (0.6 * _e83)));
    float wall_1 = (exp((-(wq_1) * wq_1)) * (0.55 + (0.7 * clump_1)));
    float pall = (((0.22 * smoothstep((front + (0.5 * w_12)), (_e20 + 1.0), r_20)) * step((_e20 - 0.5), r_20)) * (0.5 + clump_1));
    float den_5 = (((max(wall_1, pall) * clamp(((ht - y_5) / 1.0), 0.0, 1.0)) * smoothstep(-2.0, 0.0, y_5)) * clamp(((_e83 * 2.4) - 0.75), 0.0, 1.0));
    return (((den_5 * 0.22) * smoothstep(0.0, 0.1, a_19)) * (1.0 - smoothstep(1.0, 4.5, a_19)));
}

vec4 lf_dust(vec3 ro_13, vec3 rd_15, float far_7, float t_32, vec2 px_5, vec3 sunc_9, vec3 amb_9, vec3 L_7) {
    bool local_73 = false;
    bool local_74 = false;
    vec3 acc_5 = vec3(0.0);
    float tr_2 = 1.0;
    float s_5 = 0.0;
    int m_10 = 0;
    float a_41 = (t_32 - LF_TEAR);
    if (!((a_41 < 0.0))) {
        local_73 = (a_41 > 4.5);
    } else {
        local_73 = true;
    }
    bool _e18 = local_73;
    if (!(_e18)) {
        float _e23 = sb_w(LF_RIM);
        local_74 = (_e23 < 1.0);
    } else {
        local_74 = true;
    }
    bool _e27 = local_74;
    if (_e27) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float R_3 = ((10.0 + (20.0 * (1.0 - exp((-(a_41) / 0.8))))) + 9.0);
    vec3 lo_7 = vec3(-(R_3), (0.0 - 3.0), -(R_3));
    vec3 hi_6 = vec3(R_3, (0.0 + 7.5), R_3);
    vec3 ad_2 = max(abs(rd_15), vec3(1e-6));
    vec3 inv_5 = mix((vec3(-1.0) / ad_2), (vec3(1.0) / ad_2), greaterThanEqual(rd_15, vec3(0.0)));
    vec3 ta_5 = ((lo_7 - ro_13) * inv_5);
    vec3 tb_5 = ((hi_6 - ro_13) * inv_5);
    float t0_10 = max(max(max(min(ta_5.x, tb_5.x), min(ta_5.y, tb_5.y)), min(ta_5.z, tb_5.z)), 0.0);
    float t1_7 = min(min(min(max(ta_5.x, tb_5.x), max(ta_5.y, tb_5.y)), max(ta_5.z, tb_5.z)), far_7);
    if ((t1_7 <= t0_10)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float dt_6 = ((t1_7 - t0_10) / float(22));
    float _e112 = ign(px_5);
    s_5 = (t0_10 + (dt_6 * _e112));
    bool loop_init_25 = true;
    while(true) {
        if (!loop_init_25) {
            int _e171 = m_10;
            m_10 = (_e171 + 1);
        }
        loop_init_25 = false;
        int _e118 = m_10;
        if ((_e118 < 22)) {
        } else {
            break;
        }
        {
            float _e120 = s_5;
            vec3 p_52 = (ro_13 + (rd_15 * _e120));
            float _e123 = lf_dust_at(p_52, a_41, 0.0);
            if ((_e123 > 0.002)) {
                float hy_1 = clamp(((p_52.y - 0.0) / 7.0), 0.0, 1.0);
                vec3 base_2 = mix(vec3(0.22, 0.18, 0.14), vec3(0.42, 0.37, 0.31), hy_1);
                vec3 lit_3 = (base_2 * (((sunc_9 * (0.35 + (0.65 * hy_1))) * 0.8) + (amb_9 * (0.45 + (0.4 * hy_1)))));
                float ab_4 = exp((-(_e123) * dt_6));
                vec3 _e157 = acc_5;
                float _e158 = tr_2;
                acc_5 = (_e157 + ((_e158 * (1.0 - ab_4)) * lit_3));
                float _e164 = tr_2;
                tr_2 = (_e164 * ab_4);
                float _e166 = tr_2;
                if ((_e166 < 0.02)) {
                    break;
                }
            }
            float _e169 = s_5;
            s_5 = (_e169 + dt_6);
        }
    }
    vec3 _e174 = acc_5;
    float _e175 = tr_2;
    return vec4(_e174, _e175);
}

vec4 lf_trail(vec3 ro_14, vec3 rd_16, float far_8, float t_33, vec3 sunc_10, vec3 amb_10) {
    bool local_75 = false;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    int lo = 18;
    int hi = 0;
    int k_22 = 0;
    vec4 none = vec4(0.0, 0.0, 0.0, 1.0);
    if (!((t_33 < 1.0))) {
        local_75 = (t_33 > 8.65);
    } else {
        local_75 = true;
    }
    bool _e19 = local_75;
    if (!(_e19)) {
        float _e24 = sb_w(LF_W);
        local_76 = (_e24 < 0.5);
    } else {
        local_76 = true;
    }
    bool _e28 = local_76;
    if (_e28) {
        return none;
    }
    LfPose _e31 = lf_pose(min(t_33, LF_IN));
    float _e33 = lf_h(21u);
    vec2 o_17 = (ro_14.xz - _e31.c.xz);
    float dd_1 = dot(rd_16.xz, rd_16.xz);
    if ((dd_1 < 1e-5)) {
        return none;
    }
    float s_22 = (-(dot(o_17, rd_16.xz)) / dd_1);
    if (!((s_22 < 0.0))) {
        local_77 = (s_22 > far_8);
    } else {
        local_77 = true;
    }
    bool _e54 = local_77;
    if (_e54) {
        return none;
    }
    float dh_1 = length((o_17 + (rd_16.xz * s_22)));
    float y_6 = (ro_14.y + (rd_16.y * s_22));
    float top_3 = min((_e31.c.y - _e33), SB_H);
    if (!((y_6 < 0.0))) {
        local_78 = (y_6 > top_3);
    } else {
        local_78 = true;
    }
    bool _e75 = local_78;
    if (!(_e75)) {
        local_79 = (dh_1 > 40.0);
    } else {
        local_79 = true;
    }
    bool _e82 = local_79;
    if (_e82) {
        return none;
    }
    hi = min((int((t_33 / LF_DT)) + 1), 199);
    bool loop_init_26 = true;
    while(true) {
        if (!loop_init_26) {
            int _e107 = k_22;
            k_22 = (_e107 + 1);
        }
        loop_init_26 = false;
        int _e95 = k_22;
        if ((_e95 < 8)) {
        } else {
            break;
        }
        {
            int _e98 = lo;
            int _e99 = hi;
            int mid_1 = ((_e98 + _e99) / 2);
            vec3 _e103 = lf_pc(mid_1);
            if (((_e103.y - _e33) < y_6)) {
                lo = mid_1;
            } else {
                hi = mid_1;
            }
        }
    }
    int _e110 = hi;
    float age_1 = max((t_33 - (float(_e110) * LF_DT)), 0.0);
    float r_21 = ((1.8 + (2.2 * age_1)) + (0.004 * y_6));
    float _e129 = seed_v();
    float _e133 = gnoise2_(vec2(((y_6 * 0.07) - (age_1 * 0.4)), (_e129 * 0.3)));
    float lump = (0.55 + (0.9 * _e133));
    float sin_a = sqrt(dd_1);
    float tau_1 = (((((((((0.045 * exp((-(age_1) / 1.3))) * smoothstep(0.0, 0.2, (age_1 + 0.05))) * exp(((-(dh_1) * dh_1) / (r_21 * r_21)))) * r_21) * 1.77) / max(sin_a, 0.12)) * lump) * smoothstep(0.0, 6.0, y_6)) * (1.0 - smoothstep(540.0, SB_H, y_6)));
    float a_42 = (1.0 - exp(-(tau_1)));
    vec3 lit_4 = (vec3(0.4, 0.35, 0.3) * ((sunc_10 * 0.35) + (amb_10 * 0.9)));
    return vec4((lit_4 * a_42), (1.0 - a_42));
}

LfPress lf_press(float t_34) {
    float bow = 0.0;
    float dark = 0.0;
    float white = 0.0;
    float s_23 = smoothstep(7.12, 7.95, t_34);
    bow = ((((((22.0 * s_23) * s_23) * (3.0 - (2.0 * s_23))) * 0.85) + (3.0 * smoothstep(7.5, 7.62, t_34))) + (4.0 * smoothstep(7.9, 8.03, t_34)));
    dark = (0.66 * smoothstep(8.25, 8.5, t_34));
    white = (0.55 * smoothstep(7.3, 8.05, t_34));
    float back = smoothstep(8.05, 8.5, t_34);
    float _e42 = bow;
    bow = (_e42 - (9.0 * back));
    float p_53 = clamp(((t_34 - LF_PUNCH) / 0.25), 0.0, 1.0);
    float _e51 = bow;
    bow = (_e51 + (((40.0 * p_53) * p_53) * p_53));
    float _e57 = dark;
    float _e58 = dark;
    dark = (_e57 + (((0.9 - _e58) * p_53) * p_53));
    float _e64 = white;
    float _e65 = white;
    white = (_e64 + (((1.0 - _e65) * p_53) * p_53));
    float end = (1.0 - smoothstep(SB_CRACK, 9.15, t_34));
    float _e76 = bow;
    float _e78 = dark;
    float _e80 = white;
    return LfPress((_e76 * end), (_e78 * end), (_e80 * end));
}

HdPose hd_lab(float t_35) {
    if (HD_LP) {
        vec3 z0_1 = vec3(0.0, cos(0.0), sin(0.0));
        vec3 b0_2 = vec3(0.0, -(sin(0.0)), cos(0.0));
        vec3 az = vec3(((z0_1.x * cos(0.0)) + (z0_1.z * sin(0.0))), z0_1.y, ((z0_1.z * cos(0.0)) - (z0_1.x * sin(0.0))));
        vec3 bk = vec3(((b0_2.x * cos(0.0)) + (b0_2.z * sin(0.0))), b0_2.y, ((b0_2.z * cos(0.0)) - (b0_2.x * sin(0.0))));
        vec3 w_13 = (vec3(0.0, 235.0, 0.0) - (az * 90.0));
        vec3 el_1 = (w_13 - ((az * 96.0) * HD_SC));
        return HdPose((w_13 + ((az * 24.0) * HD_SC)), cross(bk, az), bk, az, HD_LP_FL, 0.0, 0.0, 1.0, w_13, el_1, (el_1 - ((az * 138.0) * HD_SC)), 1.0, HD_SC);
    }
    float c_48 = clamp((fract(t_35) * 1.25), 0.0, 1.0);
    float a_43 = (floor(t_35) * 0.7854);
    vec3 bk_1 = vec3(sin(a_43), 0.0, cos(a_43));
    vec3 w_14 = vec3(0.0, 300.0, 0.0);
    vec3 az_1 = vec3(0.0, -1.0, 0.0);
    vec4 fl_2 = (vec4(clamp(((c_48 * 1.3) - 0.3), 0.0, 1.0), clamp(((c_48 * 1.3) - 0.2), 0.0, 1.0), clamp(((c_48 * 1.3) - 0.1), 0.0, 1.0), clamp((c_48 * 1.3), 0.0, 1.0)) + (vec4(0.08, 0.1, 0.14, 0.2) * (1.0 - c_48)));
    vec3 el_2 = (w_14 + vec3(0.0, 268.8, 0.0));
    return HdPose((w_14 + ((az_1 * 24.0) * HD_SC)), cross(bk_1, az_1), bk_1, az_1, fl_2, clamp(((c_48 * 1.4) - 0.4), 0.0, 1.0), (0.4 * (1.0 - c_48)), 1.0, w_14, el_2, (el_2 + vec3(0.0, 386.4, 0.0)), 1.0, HD_SC);
}

HdPose hd_none() {
    return HdPose(vec3(0.0), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0), vec4(0.0), 0.0, 0.0, 1.0, vec3(0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 2.0, 0.0), 0.0, 2.8);
}

vec3 hd_hpv(uint i_36, uint k_23) {
    uint b_42 = ((HD_HP + (i_36 * HD_HP_W)) + k_23);
    float _e7 = sb_w(b_42);
    float _e10 = sb_w((b_42 + 1u));
    float _e13 = sb_w((b_42 + 2u));
    return vec3(_e7, _e10, _e13);
}

vec4 hd_hpf(uint i_37, uint k_24) {
    uint b_43 = ((HD_HP + (i_37 * HD_HP_W)) + k_24);
    float _e7 = sb_w(b_43);
    float _e10 = sb_w((b_43 + 1u));
    float _e13 = sb_w((b_43 + 2u));
    float _e16 = sb_w((b_43 + 3u));
    return vec4(_e7, _e10, _e13, _e16);
}

HdPose hd_pose(float t_36) {
    uint base = 0u;
    uint n_9 = 199u;
    float t0_1 = 6.3;
    float side = 1.0;
    bool local_80 = false;
    bool local_81 = false;
    vec3 ay = vec3(0.0);
    if (HD_LAB) {
        HdPose _e2 = hd_lab(t_36);
        return _e2;
    }
    if ((t_36 > 25.0)) {
        base = 199u;
        n_9 = 277u;
        t0_1 = 33.8;
        float _e17 = sb_w(24580u);
        side = ((_e17 >= 0.0) ? 1.0 : -1.0);
    }
    float _e23 = t0_1;
    float x_16 = ((t_36 - _e23) * 30.0);
    if (!((x_16 < 0.0))) {
        uint _e32 = n_9;
        local_80 = (x_16 > float((_e32 - 1u)));
    } else {
        local_80 = true;
    }
    bool _e38 = local_80;
    if (!(_e38)) {
        uint _e42 = md_len();
        uint _e44 = base;
        uint _e45 = n_9;
        local_81 = (_e42 < (HD_HP + ((_e44 + _e45) * HD_HP_W)));
    } else {
        local_81 = true;
    }
    bool _e52 = local_81;
    if (_e52) {
        HdPose _e53 = hd_none();
        return _e53;
    }
    uint i_72 = uint(floor(x_16));
    float u_28 = (x_16 - floor(x_16));
    uint _e58 = base;
    uint a_44 = (_e58 + i_72);
    uint _e60 = base;
    uint _e63 = n_9;
    uint b_44 = (_e60 + min((i_72 + 1u), (_e63 - 1u)));
    vec3 _e69 = hd_hpv(a_44, 0u);
    vec3 _e71 = hd_hpv(b_44, 0u);
    vec3 w_15 = mix(_e69, _e71, u_28);
    vec3 _e74 = hd_hpv(a_44, 9u);
    vec3 _e76 = hd_hpv(b_44, 9u);
    vec3 az_2 = normalize(mix(_e74, _e76, u_28));
    vec3 _e80 = hd_hpv(a_44, 12u);
    vec3 _e82 = hd_hpv(b_44, 12u);
    ay = mix(_e80, _e82, u_28);
    vec3 _e85 = ay;
    vec3 _e86 = ay;
    ay = normalize(((_e85 - (az_2 * dot(_e86, az_2))) + vec3(1e-5, 0.0, 0.0)));
    vec4 _e97 = hd_hpf(a_44, 18u);
    vec4 _e99 = hd_hpf(b_44, 18u);
    vec4 rest = mix(_e97, _e99, u_28);
    vec4 _e103 = hd_hpf(a_44, 22u);
    vec4 _e105 = hd_hpf(b_44, 22u);
    hd_hk = mix(_e103, _e105, u_28);
    vec3 _e112 = ay;
    vec3 _e114 = ay;
    vec4 _e116 = hd_hpf(a_44, 15u);
    vec4 _e118 = hd_hpf(b_44, 15u);
    float _e122 = side;
    vec3 _e124 = hd_hpv(a_44, 3u);
    vec3 _e126 = hd_hpv(b_44, 3u);
    vec3 _e129 = hd_hpv(a_44, 6u);
    vec3 _e131 = hd_hpv(b_44, 6u);
    return HdPose((w_15 + ((az_2 * 24.0) * HD_SC)), cross(_e112, az_2), _e114, az_2, mix(_e116, _e118, u_28), rest.y, rest.z, _e122, w_15, mix(_e124, _e126, u_28), mix(_e129, _e131, u_28), rest.w, HD_SC);
}

float hd_off(vec2 q_14, vec2 a_20, vec2 b_13) {
    vec2 ba = (b_13 - a_20);
    return length(((q_14 - a_20) - (ba * clamp((dot((q_14 - a_20), ba) / max(dot(ba, ba), 0.001)), 0.0, 1.0))));
}

vec4 hd_knuckle(int i_38) {
    vec4 k_25[4] = vec4[4](vec4(10.9, 0.9, 7.0, 4.0), vec4(3.5, 1.6, 7.7, 4.2), vec4(-3.9, 1.1, 4.8, 3.8), vec4(-11.0, -0.3, 1.6, 3.3));
    vec4 _e24 = k_25[i_38];
    return _e24;
}

vec4 hd_digit_dims(int i_39) {
    vec4 d_5[4] = vec4[4](vec4(29.5, 3.8, 0.07, 0.05), vec4(33.1, 3.9, 0.012, -0.03), vec4(31.7, 3.65, -0.05, -0.15), vec4(25.2, 3.25, -0.14, -0.28));
    vec4 _e24 = d_5[i_39];
    return _e24;
}

vec2 hd_fore_ab(float c_21, float sc) {
    return (sc * vec2((((10.2 + (1.0 * c_21)) + (7.7 * smoothstep(0.03, 0.72, c_21))) - (3.4 * smoothstep(0.82, 1.0, c_21))), (((6.3 + (1.6 * c_21)) + (7.7 * smoothstep(0.03, 0.68, c_21))) - (2.0 * smoothstep(0.84, 1.0, c_21)))));
}

void hd_set(HdPose h_2) {
    bool local_82 = false;
    bool local_83 = false;
    bool local_84 = false;
    int i_40 = 0;
    vec4 kn = vec4(0.0);
    vec3 u_7 = vec3(0.0);
    float ang_5[3] = float[3](0.0, 0.0, 0.0);
    float lens[3] = float[3](0.0, 0.0, 0.0);
    vec2 wd[3] = vec2[3](vec2(0.0), vec2(0.0), vec2(0.0));
    vec3 p_31 = vec3(0.0);
    int s_6 = 0;
    vec3 tf[3] = vec3[3](vec3(0.0), vec3(0.0), vec3(0.0));
    vec3 tl[3] = vec3[3](vec3(15.6, 4.7, 4.3), vec3(10.8, 4.3, 4.1), vec3(8.6, 4.15, 3.4));
    vec3 tp = vec3(8.6, -3.4, -16.5);
    float roll[3] = float[3](0.4, 0.8, 1.0);
    int k_26 = 0;
    vec3 uk = vec3(0.0);
    vec3 lo_1 = vec3(-17.0, -10.0, -31.0);
    vec3 hi_1 = vec3(17.0, 8.0, 13.0);
    int k_27 = 0;
    int k_28 = 0;
    int i_41 = 0;
    float r_6 = 0.0;
    int s_7 = 0;
    float tr_3 = 0.0;
    int k_29 = 12;
    hd_h = h_2;
    if (HD_BAKE) {
        uint _e6 = md_len();
        local_82 = (_e6 >= 160669u);
    } else {
        local_82 = false;
    }
    bool _e10 = local_82;
    if (_e10) {
        uint _e14 = md_at(HB);
        local_83 = (_e14 == 1396852804u);
    } else {
        local_83 = false;
    }
    bool _e18 = local_83;
    if (_e18) {
        uint _e22 = md_at(65539u);
        local_84 = (_e22 == HB_WORDS);
    } else {
        local_84 = false;
    }
    bool _e26 = local_84;
    hb_on = _e26;
    bool loop_init_27 = true;
    while(true) {
        if (!loop_init_27) {
            int _e242 = i_40;
            i_40 = (_e242 + 1);
        }
        loop_init_27 = false;
        int _e29 = i_40;
        if ((_e29 < 4)) {
        } else {
            break;
        }
        {
            int _e32 = i_40;
            vec4 _e33 = hd_knuckle(_e32);
            kn = _e33;
            int _e35 = i_40;
            vec4 _e36 = hd_digit_dims(_e35);
            int _e38 = i_40;
            float c_49 = h_2.fl[_e38];
            float _e42 = kn.y;
            int _e48 = i_40;
            int _e54 = i_40;
            kn.y = (_e42 - (clamp(dot(h_2.fl, vec4(0.25)), 0.0, 1.0) * ((_e54 > 1) ? ((_e48 == 3) ? 1.7 : 0.7) : 0.0)));
            int _e62 = i_40;
            vec4 _e64 = kn;
            hd_kn[_e62] = _e64;
            float spl = ((_e36.z * (1.0 + (1.6 * h_2.spread))) * (1.0 - (0.6 * clamp(c_49, 0.0, 1.0))));
            vec3 f_21 = vec3(sin(spl), 0.0, cos(spl));
            u_7 = vec3((_e36.w * clamp((c_49 * 1.4), 0.0, 1.0)), 1.0, 0.0);
            vec3 _e91 = u_7;
            vec3 _e92 = u_7;
            u_7 = normalize((_e91 - (f_21 * dot(_e92, f_21))));
            int _e98 = i_40;
            float _e100 = hd_hk[_e98];
            float t1_8 = (1.5 * (c_49 - (0.5 * _e100)));
            int _e107 = i_40;
            float _e109 = hd_hk[_e107];
            float t2_ = (1.92 * clamp((c_49 + (0.5 * _e109)), 0.0, 1.0));
            float t3_ = (0.67 * t2_);
            ang_5 = float[3](t1_8, (t1_8 + t2_), ((t1_8 + t2_) + t3_));
            lens = float[3](0.48, 0.29, 0.23);
            wd = vec2[3](vec2(1.0, 0.94), vec2(0.94, 0.86), vec2(0.85, 0.74));
            vec4 _e139 = kn;
            p_31 = _e139.xyz;
            s_6 = 0;
            bool loop_init_28 = true;
            while(true) {
                if (!loop_init_28) {
                    int _e206 = s_6;
                    s_6 = (_e206 + 1);
                }
                loop_init_28 = false;
                int _e144 = s_6;
                if ((_e144 < 3)) {
                } else {
                    break;
                }
                {
                    int _e147 = s_6;
                    float _e149 = ang_5[_e147];
                    vec3 _e152 = u_7;
                    int _e153 = s_6;
                    float _e155 = ang_5[_e153];
                    vec3 fs_1 = ((f_21 * cos(_e149)) - (_e152 * sin(_e155)));
                    vec3 _e159 = u_7;
                    int _e160 = s_6;
                    float _e162 = ang_5[_e160];
                    int _e165 = s_6;
                    float _e167 = ang_5[_e165];
                    vec3 us = ((_e159 * cos(_e162)) + (f_21 * sin(_e167)));
                    int _e172 = i_40;
                    int _e175 = s_6;
                    vec3 _e178 = p_31;
                    int _e180 = s_6;
                    float _e182 = lens[_e180];
                    int _e185 = s_6;
                    float _e188 = wd[_e185].x;
                    int _e191 = s_6;
                    float _e194 = wd[_e191].y;
                    hd_fb[((_e172 * 3) + _e175)] = HdBone(_e178, fs_1, us, cross(us, fs_1), (_e182 * _e36.x), (_e188 * _e36.y), (_e194 * _e36.y));
                    vec3 _e198 = p_31;
                    int _e199 = s_6;
                    float _e201 = lens[_e199];
                    p_31 = (_e198 + ((fs_1 * _e201) * _e36.x));
                }
            }
            int _e210 = i_40;
            vec4 _e212 = kn;
            vec3 _e214 = p_31;
            vec3 _e218 = p_31;
            vec4 _e219 = kn;
            hd_fc[_e210] = vec4(((_e212.xyz + _e214) * 0.5), (((0.5 * length((_e218 - _e219.xyz))) + (0.3 * _e36.x)) + _e36.y));
            int _e233 = i_40;
            hd_tr[_e233] = (0.5 * (1.0 - (0.7 * clamp(c_49, 0.0, 1.0))));
        }
    }
    float c_50 = clamp(h_2.th, 0.0, 1.0);
    float s_24 = h_2.spread;
    vec3 o1_ = vec3((0.54 + (0.2 * s_24)), -0.28, 0.78);
    vec3 o2_ = vec3((0.5 + (0.22 * s_24)), -0.24, 0.83);
    vec3 c1_2 = vec3(-0.52, -0.59, 0.62);
    vec3 c2_ = vec3(-0.95, 0.0, 0.3);
    vec3 m1_ = vec3(0.3, -0.5, 0.81);
    tf = vec3[3](normalize(mix(vec3((0.7 + (0.2 * s_24)), -0.33, (0.63 - (0.15 * s_24))), m1_, c_50)), normalize(mix(o1_, c1_2, c_50)), normalize(mix(o2_, c2_, c_50)));
    vec3 up_4 = normalize(mix(vec3(0.8, 0.55, -0.2), vec3(0.25, -0.95, 0.15), c_50));
    bool loop_init_29 = true;
    while(true) {
        if (!loop_init_29) {
            int _e396 = k_26;
            k_26 = (_e396 + 1);
        }
        loop_init_29 = false;
        int _e328 = k_26;
        if ((_e328 < 3)) {
        } else {
            break;
        }
        {
            uk = up_4;
            bool _e333 = hb_on;
            if (_e333) {
                int _e342 = k_26;
                float _e344 = roll[_e342];
                uk = normalize(mix(vec3(0.8, 0.55, -0.2), vec3(0.25, -0.95, 0.15), (c_50 * _e344)));
            }
            vec3 _e348 = uk;
            int _e349 = k_26;
            vec3 _e351 = tf[_e349];
            vec3 _e352 = uk;
            int _e353 = k_26;
            vec3 _e355 = tf[_e353];
            vec3 tu = normalize((_e348 - (_e351 * dot(_e352, _e355))));
            int _e361 = k_26;
            vec3 _e365 = tp;
            int _e366 = k_26;
            vec3 _e368 = tf[_e366];
            int _e369 = k_26;
            vec3 _e371 = tf[_e369];
            int _e373 = k_26;
            float _e376 = tl[_e373].x;
            int _e377 = k_26;
            float _e380 = tl[_e377].y;
            int _e381 = k_26;
            float _e384 = tl[_e381].z;
            hd_fb[(12 + _e361)] = HdBone(_e365, _e368, tu, cross(tu, _e371), _e376, _e380, _e384);
            vec3 _e386 = tp;
            int _e387 = k_26;
            vec3 _e389 = tf[_e387];
            int _e390 = k_26;
            float _e393 = tl[_e390].x;
            tp = (_e386 + (_e389 * _e393));
        }
    }
    vec3 A_1 = (h_2.el - h_2.w);
    hd_lf = length(A_1);
    float _e406 = hd_lf;
    hd_ad = (A_1 / vec3(max(_e406, 0.001)));
    vec3 _e414 = hd_ad;
    vec3 _e417 = hd_ad;
    hd_x0_ = normalize(((h_2.ax - (_e414 * dot(h_2.ax, _e417))) + vec3(0.0001, 0.0, 0.0)));
    vec3 _e428 = hd_x0_;
    vec3 _e430 = hd_ad;
    vec3 y0_ = cross(_e428, _e430);
    float tw_1 = (0.95 * h_2.side);
    vec3 _e437 = hd_x0_;
    hd_x1_ = ((_e437 * cos(tw_1)) + (y0_ * sin(tw_1)));
    vec3 _e445 = hd_x0_;
    vec3 _e447 = hd_x1_;
    vec3 x_r0_ = normalize(mix(_e445, _e447, 0.28));
    vec2 _e451 = hd_fore_ab(0.28, h_2.sc);
    vec2 _e454 = hd_fore_ab(1.0, h_2.sc);
    vec3 _e458 = hd_ad;
    float _e461 = hd_lf;
    vec3 _e472 = hd_ad;
    hd_r0_ = (((h_2.w + ((_e458 * 0.28) * _e461)) + (((x_r0_ * h_2.side) * _e451.x) * 0.72)) + ((cross(x_r0_, _e472) * _e451.y) * 0.25));
    vec3 _e482 = hd_ad;
    float _e486 = hd_lf;
    vec3 _e490 = hd_x1_;
    vec3 _e499 = hd_x1_;
    vec3 _e501 = hd_ad;
    hd_r1_ = (((h_2.w + ((_e482 * 1.04) * _e486)) + (((_e490 * h_2.side) * _e454.x) * 0.6)) + ((cross(_e499, _e501) * _e454.y) * 0.3));
    hd_ue = normalize((h_2.el - h_2.sh));
    vec3 _e516 = hd_ad;
    vec3 _e523 = hd_x0_;
    hd_uh = (((h_2.w + ((_e516 * 2.4) * h_2.sc)) - (((_e523 * h_2.side) * 6.9) * h_2.sc)) + ((y0_ * 1.7) * h_2.sc));
    hd_cv = clamp(dot(h_2.fl, vec4(0.25)), 0.0, 1.0);
    bool loop_init_30 = true;
    while(true) {
        if (!loop_init_30) {
            int _e584 = k_27;
            k_27 = (_e584 + 1);
        }
        loop_init_30 = false;
        int _e554 = k_27;
        if ((_e554 < 15)) {
        } else {
            break;
        }
        {
            int _e558 = k_27;
            HdBone bn = hd_fb[_e558];
            vec3 e_10 = (bn.a + (bn.f * bn.len));
            vec3 _e566 = lo_1;
            lo_1 = min(_e566, (min(bn.a, e_10) - vec3((bn.w0_ + 1.0))));
            vec3 _e575 = hi_1;
            hi_1 = max(_e575, (max(bn.a, e_10) + vec3((bn.w0_ + 1.0))));
        }
    }
    vec3 _e587 = lo_1;
    vec3 _e591 = hd_fb[12].a;
    lo_1 = min(_e587, (_e591 - vec3(9.0)));
    bool _e597 = hb_on;
    if (_e597) {
        lo_1 = vec3(vec2(-14.0, -13.0), -33.0);
        hi_1 = HB_PHI;
        bool loop_init_31 = true;
        while(true) {
            if (!loop_init_31) {
                int _e636 = k_28;
                k_28 = (_e636 + 1);
            }
            loop_init_31 = false;
            int _e606 = k_28;
            if ((_e606 < 15)) {
            } else {
                break;
            }
            {
                int _e610 = k_28;
                HdBone bn_1 = hd_fb[_e610];
                vec3 e_11 = (bn_1.a + (bn_1.f * bn_1.len));
                vec3 _e618 = lo_1;
                int _e622 = k_28;
                lo_1 = min(_e618, (min(bn_1.a, e_11) - vec3(HB_RAD[_e622])));
                vec3 _e627 = hi_1;
                int _e631 = k_28;
                hi_1 = max(_e627, (max(bn_1.a, e_11) + vec3(HB_RAD[_e631])));
            }
        }
        bool loop_init_32 = true;
        while(true) {
            if (!loop_init_32) {
                int _e693 = i_41;
                i_41 = (_e693 + 1);
            }
            loop_init_32 = false;
            int _e641 = i_41;
            if ((_e641 < 4)) {
            } else {
                break;
            }
            {
                int _e645 = i_41;
                vec4 _e647 = hd_fc[_e645];
                vec3 c_51 = _e647.xyz;
                r_6 = 0.0;
                s_7 = 0;
                bool loop_init_33 = true;
                while(true) {
                    if (!loop_init_33) {
                        int _e685 = s_7;
                        s_7 = (_e685 + 1);
                    }
                    loop_init_33 = false;
                    int _e653 = s_7;
                    if ((_e653 < 3)) {
                    } else {
                        break;
                    }
                    {
                        int _e657 = i_41;
                        int _e660 = s_7;
                        HdBone bn_2 = hd_fb[((_e657 * 3) + _e660)];
                        float _e664 = r_6;
                        int _e677 = i_41;
                        int _e680 = s_7;
                        r_6 = max(_e664, (max(length((bn_2.a - c_51)), length(((bn_2.a + (bn_2.f * bn_2.len)) - c_51))) + HB_RAD[((_e677 * 3) + _e680)]));
                    }
                }
                int _e689 = i_41;
                float _e691 = r_6;
                hd_fc[_e689] = vec4(c_51, _e691);
            }
        }
        vec3 _e699 = hd_fb[12].a;
        vec3 _e703 = hd_fb[14].a;
        vec3 _e708 = hd_fb[14].f;
        float _e712 = hd_fb[14].len;
        vec3 tc_4 = (0.5 * ((_e699 + _e703) + (_e708 * _e712)));
        bool loop_init_34 = true;
        while(true) {
            if (!loop_init_34) {
                int _e745 = k_29;
                k_29 = (_e745 + 1);
            }
            loop_init_34 = false;
            int _e721 = k_29;
            if ((_e721 < 15)) {
            } else {
                break;
            }
            {
                int _e725 = k_29;
                HdBone bn_3 = hd_fb[_e725];
                float _e728 = tr_3;
                int _e741 = k_29;
                tr_3 = max(_e728, (max(length((bn_3.a - tc_4)), length(((bn_3.a + (bn_3.f * bn_3.len)) - tc_4))) + HB_RAD[_e741]));
            }
        }
        float _e749 = tr_3;
        hd_tc = vec4(tc_4, _e749);
        vec3 _e753 = hd_ad;
        vec3 fw = ((h_2.w + ((_e753 * 13.0) * h_2.sc)) - h_2.p);
        vec2 fl_3 = (vec2((dot(fw, h_2.ax) * h_2.side), dot(fw, h_2.ay)) / vec2(h_2.sc));
        vec3 _e771 = lo_1;
        float _e778 = lo_1.z;
        lo_1 = vec3(min(_e771.xy, (fl_3 - vec2(11.0))), _e778);
        vec3 _e780 = hi_1;
        float _e787 = hi_1.z;
        hi_1 = vec3(max(_e780.xy, (fl_3 + vec2(11.0))), _e787);
    }
    vec3 _e790 = lo_1;
    vec3 _e791 = hi_1;
    hd_bc = (0.5 * (_e790 + _e791));
    vec3 _e796 = hi_1;
    vec3 _e797 = lo_1;
    hd_bh = (0.5 * (_e796 - _e797));
    return;
}

vec4 hd_shade_cap(vec4 o0_, vec2 q_15, vec3 a_21, vec3 b_14, float ra, float rb, float fade, int feet) {
    vec4 o_1 = vec4(0.0);
    int k_30 = 0;
    vec2 ba_1 = (b_14.xz - a_21.xz);
    vec2 qa = (q_15 - a_21.xz);
    float u_29 = clamp((dot(qa, ba_1) / max(dot(ba_1, ba_1), 0.001)), 0.0, 1.0);
    float lo_8 = (((b_14.y - rb) < (a_21.y - ra)) ? 1.0 : 0.0);
    o_1 = o0_;
    bool loop_init_35 = true;
    while(true) {
        if (!loop_init_35) {
            int _e75 = k_30;
            k_30 = (_e75 + 1);
        }
        loop_init_35 = false;
        int _e30 = k_30;
        if ((_e30 < feet)) {
        } else {
            break;
        }
        {
            int _e32 = k_30;
            float v_10 = ((_e32 == 1) ? lo_8 : u_29);
            float r_22 = mix(ra, rb, v_10);
            float hgt = max(((mix(a_21.y, b_14.y, v_10) - r_22) - SB_H), 0.0);
            int _e57 = k_30;
            float w_16 = (exp((((r_22 - length((qa - (ba_1 * v_10)))) / HD_SK) - (0.05 * hgt))) * ((_e57 == 1) ? abs((lo_8 - u_29)) : 1.0));
            vec4 _e63 = o_1;
            o_1 = (_e63 + (w_16 * vec4(1.0, hgt, (1.0 - (fade * smoothstep(0.1, 0.8, v_10))), 0.0)));
        }
    }
    vec4 _e78 = o_1;
    return _e78;
}

vec3 hd_shade(vec2 q_16, float t_37, float soft) {
    bool local_85 = false;
    vec4 o_2 = vec4(0.0);
    int k_31 = 0;
    int i_42 = 0;
    int i_43 = 0;
    if (HD_LAB) {
        return vec3(0.0);
    }
    HdPose _e6 = hd_pose(t_37);
    if (!((_e6.w.y < 280.0))) {
        float _e25 = hd_off(q_16, (_e6.p.xz + ((_e6.az.xz * 40.0) * _e6.sc)), _e6.w.xz);
        float _e30 = hd_off(q_16, _e6.w.xz, _e6.el.xz);
        float _e35 = hd_off(q_16, _e6.el.xz, _e6.sh.xz);
        local_85 = (min(_e25, min(_e30, _e35)) > (330.0 * soft));
    } else {
        local_85 = true;
    }
    bool _e42 = local_85;
    if (_e42) {
        return vec3(0.0);
    }
    hd_set(_e6);
    vec3 X = ((_e6.ax * _e6.side) * _e6.sc);
    vec3 Y = (_e6.ay * _e6.sc);
    vec3 Z = (_e6.az * _e6.sc);
    bool loop_init_36 = true;
    while(true) {
        if (!loop_init_36) {
            int _e106 = k_31;
            k_31 = (_e106 + 1);
        }
        loop_init_36 = false;
        int _e61 = k_31;
        if ((_e61 < 15)) {
        } else {
            break;
        }
        {
            int _e65 = k_31;
            HdBone bn_4 = hd_fb[_e65];
            vec3 e_12 = (bn_4.a + (bn_4.f * bn_4.len));
            vec4 _e73 = o_2;
            vec4 _e105 = hd_shade_cap(_e73, q_16, (((_e6.p + (X * bn_4.a.x)) + (Y * bn_4.a.y)) + (Z * bn_4.a.z)), (((_e6.p + (X * e_12.x)) + (Y * e_12.y)) + (Z * e_12.z)), (bn_4.w0_ * _e6.sc), (bn_4.w1_ * _e6.sc), 0.0, 2);
            o_2 = _e105;
        }
    }
    bool loop_init_37 = true;
    while(true) {
        if (!loop_init_37) {
            int _e172 = i_42;
            i_42 = (_e172 + 1);
        }
        loop_init_37 = false;
        int _e111 = i_42;
        if ((_e111 < 3)) {
        } else {
            break;
        }
        {
            int _e115 = i_42;
            HdBone b0_3 = hd_fb[(_e115 * 3)];
            int _e121 = i_42;
            HdBone b1_1 = hd_fb[((_e121 * 3) + 3)];
            vec3 e0_ = (b0_3.a + ((b0_3.f * b0_3.len) * 0.34));
            vec3 e1_2 = (b1_1.a + ((b1_1.f * b1_1.len) * 0.34));
            vec4 _e142 = o_2;
            vec4 _e171 = hd_shade_cap(_e142, q_16, (((_e6.p + (X * e0_.x)) + (Y * e0_.y)) + (Z * e0_.z)), (((_e6.p + (X * e1_2.x)) + (Y * e1_2.y)) + (Z * e1_2.z)), (3.3 * _e6.sc), (3.3 * _e6.sc), 0.0, 2);
            o_2 = _e171;
        }
    }
    bool loop_init_38 = true;
    while(true) {
        if (!loop_init_38) {
            int _e218 = i_43;
            i_43 = (_e218 + 1);
        }
        loop_init_38 = false;
        int _e177 = i_43;
        if ((_e177 < 4)) {
        } else {
            break;
        }
        {
            int _e181 = i_43;
            vec4 kn_1 = hd_kn[_e181];
            vec4 _e184 = o_2;
            vec4 _e217 = hd_shade_cap(_e184, q_16, (((_e6.p + ((X * kn_1.x) * 0.8)) - (Y * 1.0)) - (Z * 21.0)), (((_e6.p + (X * kn_1.x)) + (Y * (kn_1.y - 1.0))) + (Z * kn_1.z)), (6.2 * _e6.sc), (5.4 * _e6.sc), 0.0, 2);
            o_2 = _e217;
        }
    }
    vec4 _e221 = o_2;
    vec4 _e250 = hd_shade_cap(_e221, q_16, (((_e6.p - (X * 7.0)) - (Y * 3.0)) - (Z * 21.0)), (((_e6.p + (X * 7.0)) - (Y * 3.0)) - (Z * 20.0)), (7.0 * _e6.sc), (7.2 * _e6.sc), 0.0, 2);
    o_2 = _e250;
    vec4 _e251 = o_2;
    vec4 _e280 = hd_shade_cap(_e251, q_16, (((_e6.p + (X * 9.0)) - (Y * 4.0)) - (Z * 18.0)), (((_e6.p + (X * 11.0)) - (Y * 2.5)) - (Z * 4.0)), (6.4 * _e6.sc), (5.2 * _e6.sc), 0.0, 2);
    o_2 = _e280;
    vec3 fm = mix(_e6.w, _e6.el, 0.62);
    vec4 _e285 = o_2;
    vec4 _e295 = hd_shade_cap(_e285, q_16, _e6.w, fm, (11.0 * _e6.sc), (17.0 * _e6.sc), 0.0, 1);
    o_2 = _e295;
    vec4 _e296 = o_2;
    vec4 _e306 = hd_shade_cap(_e296, q_16, fm, _e6.el, (17.0 * _e6.sc), (14.5 * _e6.sc), 0.0, 1);
    o_2 = _e306;
    vec4 _e307 = o_2;
    vec4 _e318 = hd_shade_cap(_e307, q_16, _e6.el, _e6.sh, (16.5 * _e6.sc), (19.0 * _e6.sc), 1.0, 1);
    o_2 = _e318;
    float _e320 = o_2.x;
    float s_25 = max(_e320, 1e-36);
    float _e324 = o_2.y;
    float hgt_1 = (_e324 / s_25);
    float d_26 = ((-6.0 * log(s_25)) - (0.3 * hgt_1));
    float bl = ((HD_SB + (0.3 * hgt_1)) * soft);
    float _e338 = o_2.z;
    float kp = (_e338 / s_25);
    float c_52 = (1.0 - smoothstep(-(bl), bl, (d_26 * (1.0 + (1.4 * smoothstep(0.0, (0.5 * bl), -(d_26)))))));
    float dd_2 = max(d_26, 0.0);
    return (vec3((c_52 * exp((-(hgt_1) / 260.0))), (((4.0 * (1.0 - c_52)) * c_52) * exp((-(hgt_1) / 45.0))), exp((((-(dd_2) * dd_2) / 3000.0) - (hgt_1 / 40.0)))) * kp);
}

vec3 lf_sky(vec3 col_2, vec2 uv_7, vec3 ro_15, vec3 rd_17, float t_38, vec3 C, float px_a_2, vec3 skyl_1, vec3 sunc_11, vec3 amb_11, float nk_2, float day, vec3 L_8) {
    bool local_86 = false;
    bool local_87 = false;
    bool local_88 = false;
    bool local_89 = false;
    float slope = 0.0;
    vec3 add = vec3(0.0);
    vec3 c_22 = vec3(0.0);
    float crest = 0.0;
    float trough = 0.0;
    int n_10 = 0;
    vec3 hs_2 = vec3(0.0);
    bool local_90 = false;
    float dmin = 1000000000.0;
    float glint = 0.0;
    int i_44 = 0;
    bool local_91 = false;
    if (!((t_38 < 3.6))) {
        local_86 = (t_38 > 9.2);
    } else {
        local_86 = true;
    }
    bool _e21 = local_86;
    if (!(_e21)) {
        local_87 = (ro_15.y > SB_H);
    } else {
        local_87 = true;
    }
    bool _e29 = local_87;
    if (!(_e29)) {
        local_88 = (rd_17.y <= 0.0);
    } else {
        local_88 = true;
    }
    bool _e37 = local_88;
    if (!(_e37)) {
        float _e42 = sb_w(LF_W);
        local_89 = (_e42 < 0.5);
    } else {
        local_89 = true;
    }
    bool _e46 = local_89;
    if (_e46) {
        return col_2;
    }
    float tp_1 = ((SB_H - ro_15.y) / rd_17.y);
    vec2 q_34 = (ro_15.xz + (rd_17.xz * tp_1));
    float pxw_1 = ((tp_1 * px_a_2) / sqrt(max(rd_17.y, 0.06)));
    float far_c = exp((-(tp_1) / 4200.0));
    float dq_1 = length(q_34);
    vec3 _e72 = project_rel((C + vec3(0.0, 560.0, 0.0)));
    vec2 rdir = normalize(((uv_7 - _e72.xy) + vec2(1e-5, 0.0)));
    c_22 = col_2;
    LfPose _e88 = lf_pose(min(t_38, 5.65));
    float _e90 = lf_h(16u);
    float _e92 = lf_h(3u);
    float above = ((_e88.c.y + _e90) - SB_H);
    float into = clamp((above / max(_e92, 1.0)), 0.0, 1.0);
    float rs_4 = ((8.0 * (1.0 - pow(into, 1.4))) + 0.5);
    float cq_3 = length((q_34 - _e88.c.xz));
    float near_in = (smoothstep(-70.0, 0.0, above) * (1.0 - smoothstep(LF_IN, 5.33, t_38)));
    float pull_2 = ((1.5 + (4.0 * into)) * near_in);
    float dx_1 = max((cq_3 - rs_4), 0.0);
    float _e131 = slope;
    slope = (_e131 - (((pull_2 * exp((-(dx_1) / 22.0))) / 22.0) * 6.0));
    float skin = ((exp(((-(dx_1) * dx_1) / max(((pxw_1 * pxw_1) * 1.5), 0.3))) * smoothstep(-0.5, 0.5, above)) * (1.0 - smoothstep(5.1, 5.2000003, t_38)));
    vec3 _e161 = add;
    add = ((_e161 + ((((skyl_1 * 0.5) + (vec3(0.25, 0.28, 0.32) * day)) * skin) * nk_2)) + (((((skyl_1 * 0.18) * exp((-(dx_1) / 14.0))) * near_in) * smoothstep(-20.0, 0.0, above)) * nk_2));
    float pinch = (smoothstep(5.09, LF_IN, t_38) * exp((-(max((t_38 - LF_IN), 0.0)) / 0.12)));
    vec3 _e199 = add;
    add = (_e199 + (((vec3(1.0, 1.0, 1.05) * pinch) * ((exp((-(dq_1) / max((pxw_1 * 1.2), 1.0))) * 1.6) + (exp((-(dq_1) / 14.0)) * 0.12))) * mix(0.5, 1.0, nk_2)));
    float behind_1 = (smoothstep(LF_TOUCH, LF_IN, t_38) * (1.0 - smoothstep(LF_IN, 6.45, t_38)));
    float blob = exp(-(pow((cq_3 / (9.0 + (14.0 * smoothstep(LF_TOUCH, 6.15, t_38)))), 2.0)));
    bool loop_init_39 = true;
    while(true) {
        if (!loop_init_39) {
            int _e342 = n_10;
            n_10 = (_e342 + 1);
        }
        loop_init_39 = false;
        int _e254 = n_10;
        if ((_e254 < 3)) {
        } else {
            break;
        }
        {
            int _e258 = n_10;
            float a_45 = (t_38 - (5.3 + (0.09 * float(_e258))));
            if ((a_45 <= 0.0)) {
                continue;
            }
            float rr_2 = ((300.0 * a_45) * (1.0 - (0.17 * a_45)));
            float w_17 = (5.0 + (0.03 * rr_2));
            float x_17 = ((dq_1 - rr_2) / w_17);
            int _e279 = n_10;
            float amp_2 = (((pow(0.62, float(_e279)) * exp((-(a_45) / 0.75))) / sqrt((1.0 + (rr_2 / 120.0)))) * (1.0 - smoothstep(6.4, LF_PRESS, t_38)));
            float _e300 = slope;
            slope = (_e300 + (((amp_2 * (1.0 - ((2.0 * x_17) * x_17))) * exp((-(x_17) * x_17))) * 1.6));
            float _e314 = crest;
            crest = (_e314 + ((amp_2 * exp(((-(x_17) * x_17) * 3.0))) * max((1.0 - ((2.0 * x_17) * x_17)), 0.0)));
            float _e330 = trough;
            trough = (_e330 + (amp_2 * exp(((-((x_17 + 1.1)) * (x_17 + 1.1)) * 2.0))));
        }
    }
    vec3 _e345 = add;
    float _e351 = crest;
    add = (_e345 + (((((sunc_11 * 0.22) + (skyl_1 * 0.55)) * _e351) * far_c) * mix(0.4, 1.0, nk_2)));
    LfPress _e359 = lf_press(t_38);
    float g_7 = exp(((-(dq_1) * dq_1) / (230.0 * 230.0)));
    if ((t_38 > LF_PRESS)) {
        float _e368 = slope;
        slope = (_e368 + (((((_e359.bow * 2.0) * dq_1) / (230.0 * 230.0)) * g_7) * 4.0));
    }
    if ((t_38 > LF_HAND)) {
        vec3 _e385 = hd_shade(q_34, t_38, 1.0);
        hs_2 = _e385;
    }
    float _e387 = hs_2.x;
    float cover_1 = (_e387 * _e359.dark);
    float _e390 = slope;
    if ((abs(_e390) > 0.0001)) {
        float _e394 = slope;
        vec2 uv2_1 = clamp((uv_7 + ((rdir * _e394) * 0.004)), vec2(0.0), vec2(1.0));
        float _e404 = depth_at(uv2_1);
        bool _e405 = is_sky(_e404);
        if (_e405) {
            vec4 _e409 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv_7), 0.0);
            vec3 _e411 = srgb_to_linear(_e409.xyz);
            vec4 _e415 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv2_1), 0.0);
            vec3 _e417 = srgb_to_linear(_e415.xyz);
            c_22 = (_e417 + (col_2 - _e411));
        }
    }
    vec3 _e420 = c_22;
    float _e427 = trough;
    c_22 = ((_e420 * (1.0 - ((0.45 * behind_1) * blob))) * (1.0 - ((0.14 * min(_e427, 1.0)) * far_c)));
    float sh_2 = ((((_e359.bow / 30.0) * g_7) * (dq_1 / 230.0)) * dot(normalize((q_34 + vec2(0.0001, 0.0))), normalize((L_8.xz + vec2(0.0001, 0.0)))));
    vec3 _e455 = c_22;
    c_22 = ((_e455 * (1.0 + (0.35 * sh_2))) + ((sunc_11 * max(sh_2, 0.0)) * 0.08));
    if ((t_38 > LF_PRESS)) {
        float _e472 = hs_2.z;
        float strain = (clamp(((g_7 * 1.1) + ((0.7 * _e472) * _e359.dark)), 0.0, 1.0) * _e359.white);
        vec3 frost = (vec3(0.86, 0.9, 0.98) * ((amb_11 * 1.3) + (sunc_11 * 0.25)));
        float ang_10 = atan(q_34.y, q_34.x);
        float _e502 = seed_v();
        float _e508 = gfbm2_((vec2((dq_1 / 16.0), ((ang_10 * max(dq_1, 30.0)) / 22.0)) + vec2((_e502 * 0.13), 0.0)));
        float _e514 = gnoise2_((q_34 / vec2(4.0)));
        float band = ((_e508 * 0.75) + (_e514 * 0.25));
        float streak = (smoothstep((0.6 - (0.2 * strain)), (0.78 - (0.12 * strain)), band) * strain);
        vec2 cu = vec2((dq_1 / 2.4), ((ang_10 * max(dq_1, 1.0)) / 7.0));
        vec2 ci = floor(cu);
        vec2 cf_1 = (cu - ci);
        float _e538 = seed_v();
        float _e542 = fh21_((ci + vec2(_e538, 31.0)));
        float _e555 = seed_v();
        float _e559 = fh21_((ci + vec2(4.0, _e555)));
        float craze = (((step(_e542, (strain * 1.2)) * (1.0 - smoothstep(0.06, (0.06 + max((pxw_1 / 2.4), 0.02)), abs(((cf_1.x - 0.5) - (0.3 * (_e559 - 0.5))))))) * step(abs((cf_1.y - 0.5)), 0.38)) * min((0.15 / max(pxw_1, 0.001)), 1.0));
        vec3 _e585 = c_22;
        c_22 = mix(_e585, frost, (clamp((((0.12 * strain) + (0.45 * streak)) + (0.5 * craze)), 0.0, 1.0) * far_c));
    }
    vec3 _e597 = c_22;
    c_22 = ((_e597 * (1.0 - (0.8 * cover_1))) + (vec3(0.012, 0.008, 0.03) * cover_1));
    vec3 _e609 = add;
    float _e617 = hs_2.y;
    add = (_e609 + ((((vec3(0.050399996, 0.0576, 0.12) * _e359.dark) * _e617) * (1.0 - (0.6 * cover_1))) * mix(0.6, 1.0, nk_2)));
    float st_2 = (smoothstep(LF_STAR, 5.3500004, t_38) * (1.0 - smoothstep(SB_CRACK, 9.2, t_38)));
    if ((st_2 > 0.0)) {
        local_90 = (dq_1 < 60.0);
    } else {
        local_90 = false;
    }
    bool _e645 = local_90;
    if (_e645) {
        float _e646 = seed_v();
        uint s_26 = uint(_e646);
        bool loop_init_40 = true;
        while(true) {
            if (!loop_init_40) {
                int _e751 = i_44;
                i_44 = (_e751 + 1);
            }
            loop_init_40 = false;
            int _e654 = i_44;
            if ((_e654 < 7)) {
            } else {
                break;
            }
            {
                int _e658 = i_44;
                int _e660 = i_44;
                float _e663 = mh(uint(_e660), s_26, 481u);
                float a_46 = ((TAU * (float(_e658) + (0.7 * _e663))) / 7.0);
                int _e670 = i_44;
                float _e673 = mh(uint(_e670), s_26, 482u);
                float len_4 = (((8.0 + (22.0 * _e673)) * (1.0 + (0.5 * smoothstep(LF_PRESS, SB_CRACK, t_38)))) * st_2);
                vec2 dir_2 = vec2(cos(a_46), sin(a_46));
                float along_7 = dot(q_34, dir_2);
                if (!((along_7 < 0.0))) {
                    local_91 = (along_7 > len_4);
                } else {
                    local_91 = true;
                }
                bool _e698 = local_91;
                if (_e698) {
                    continue;
                }
                int _e701 = i_44;
                float _e706 = gnoise2_(vec2((along_7 * 0.25), (float(_e701) * 7.0)));
                float wob_1 = ((0.6 * (_e706 - 0.5)) * smoothstep(0.0, 6.0, along_7));
                float dd_3 = abs((dot(q_34, vec2(-(dir_2.y), dir_2.x)) - wob_1));
                float _e722 = dmin;
                if ((dd_3 < _e722)) {
                    dmin = dd_3;
                    float gk = floor((along_7 / 2.0));
                    int _e727 = i_44;
                    float _e732 = seed_v();
                    float _e734 = fh21_(vec2((gk + (float(_e727) * 31.0)), _e732));
                    glint = (step(0.72, _e734) * (0.5 + (0.5 * sin(((t_38 * (7.0 + (9.0 * _e734))) + (_e734 * 40.0))))));
                }
            }
        }
        float ew = max(0.3, (pxw_1 * 0.7));
        float _e758 = dmin;
        float _e760 = dmin;
        float line_1 = (exp(((-(_e758) * _e760) / (ew * ew))) * min((0.3 / max((pxw_1 * 0.7), 0.001)), 1.0));
        float crush = (exp((-(dq_1) / 2.5)) * 0.6);
        vec3 _e780 = add;
        float _e785 = glint;
        add = (_e780 + (((((vec3(0.85, 0.92, 1.0) * ((line_1 * (0.6 + (1.6 * _e785))) + crush)) * st_2) * (0.4 + (0.4 * day))) * mix(0.3, 1.0, nk_2)) * far_c));
        vec3 _e805 = add;
        float _e806 = glint;
        float _e808 = dmin;
        add = (_e805 + ((((sunc_11 * _e806) * exp((-(_e808) / max((pxw_1 * 1.5), 0.6)))) * 0.5) * st_2));
    }
    vec3 _e821 = c_22;
    vec3 _e822 = add;
    return (_e821 + _e822);
}

vec3 lf_land(vec3 col_3, vec3 p_32, float t_39, vec3 L_9) {
    bool local_92 = false;
    bool local_93 = false;
    bool local_94 = false;
    if (!((t_39 < LF_HAND))) {
        local_92 = (t_39 > 9.2);
    } else {
        local_92 = true;
    }
    bool _e12 = local_92;
    if (!(_e12)) {
        local_93 = (L_9.y < 0.15);
    } else {
        local_93 = true;
    }
    bool _e20 = local_93;
    if (!(_e20)) {
        float _e25 = sb_w(LF_W);
        local_94 = (_e25 < 0.5);
    } else {
        local_94 = true;
    }
    bool _e29 = local_94;
    if (_e29) {
        return col_3;
    }
    float s_27 = ((SB_H - p_32.y) / L_9.y);
    vec3 _e40 = hd_shade((p_32.xz + (L_9.xz * s_27)), t_39, 1.8);
    LfPress _e42 = lf_press(t_39);
    float cover_2 = (_e40.x * _e42.dark);
    return (col_3 * (1.0 - (0.3 * cover_2)));
}

vec3 sb_painted(float qx_1, float qz_1, vec3 skyl_2, vec3 sunc_12, vec3 amb_12) {
    int _e5 = sb_sky(qx_1, qz_1);
    vec3 blue = (skyl_2 * 1.05);
    if ((_e5 == 2)) {
        return ((vec3(0.92, 0.94, 0.97) * ((sunc_12 * 0.55) + (amb_12 * 0.9))) + (skyl_2 * 0.15));
    }
    return ((_e5 == 1) ? mix(blue, (vec3(0.8, 0.86, 0.95) * ((sunc_12 * 0.3) + amb_12)), 0.3) : blue);
}

float hd_cap(vec3 p_33, vec3 a_22, vec3 b_15, float ra_1, float rb_1) {
    vec3 pa_2 = (p_33 - a_22);
    vec3 ba_2 = (b_15 - a_22);
    float h_12 = clamp((dot(pa_2, ba_2) / max(dot(ba_2, ba_2), 0.0001)), 0.0, 1.0);
    return (length((pa_2 - (ba_2 * h_12))) - mix(ra_1, rb_1, h_12));
}

float hd_smin(float a_23, float b_16, float k_32) {
    float h_13 = (max((k_32 - abs((a_23 - b_16))), 0.0) / k_32);
    return (min(a_23, b_16) - (((h_13 * h_13) * k_32) * 0.25));
}

float hd_bone_a(vec3 l_4, HdBone b_17, float dk, float tip) {
    float dist = 0.0;
    vec3 d_27 = (l_4 - b_17.a);
    float rc_1 = ((0.92 * dk) * b_17.w1_);
    float len_5 = (b_17.len - (tip * rc_1));
    float z_4 = dot(d_27, b_17.f);
    float zc = clamp((z_4 / len_5), 0.0, 1.0);
    float sb = sin((3.1416 * clamp((z_4 / len_5), -0.4, 1.4)));
    float bump_1 = (sb * sb);
    float w_18 = (mix(b_17.w0_, b_17.w1_, zc) * (1.0 - ((0.1 * bump_1) * (1.0 - (0.5 * tip)))));
    float ht_1 = ((dk * w_18) * (1.0 - (0.07 * bump_1)));
    float hb_1 = ((dk * w_18) * (1.0 + (0.2 * bump_1)));
    float x_18 = dot(d_27, b_17.r);
    float yr = dot(d_27, b_17.u);
    float y_7 = (yr - (0.5 * (ht_1 - hb_1)));
    float hy_2 = (0.5 * (ht_1 + hb_1));
    float r2_3 = ((mix(0.97, 0.78, smoothstep(-0.5, 0.5, (y_7 / hy_2))) * dk) * w_18);
    float dz = (z_4 - (zc * len_5));
    vec2 q_35 = vec2(((abs(x_18) - w_18) + r2_3), ((abs(y_7) - hy_2) + r2_3));
    float d2_ = ((length(max(q_35, vec2(0.0))) + min(max(q_35.x, q_35.y), 0.0)) - r2_3);
    vec2 qh = vec2(q_35.x, ((length(vec2(y_7, dz)) - hy_2) + r2_3));
    float hinge_1 = ((length(max(qh, vec2(0.0))) + min(max(qh.x, qh.y), 0.0)) - r2_3);
    dist = hinge_1;
    if ((tip > 0.5)) {
        float round_ = (length(vec2(max((d2_ + rc_1), 0.0), dz)) - rc_1);
        dist = mix(hinge_1, round_, smoothstep(0.3, 0.6, (z_4 / len_5)));
        float xn = (x_18 / (0.62 * w_18));
        float cut = max(max((abs(x_18) - (0.62 * w_18)), (((0.34 + ((0.1 * xn) * xn)) * b_17.len) - z_4)), ((ht_1 - ((0.025 + ((0.06 * xn) * xn)) * w_18)) - yr));
        float _e148 = dist;
        dist = max(_e148, -(cut));
    }
    float _e151 = dist;
    return _e151;
}

float hd_finger_a(vec3 l_5, int i_45) {
    float d_6 = 0.0;
    float w_19 = hd_fb[(i_45 * 3)].w0_;
    HdBone _e12 = hd_fb[(i_45 * 3)];
    float _e15 = hd_bone_a(l_5, _e12, 0.84, 0.0);
    d_6 = _e15;
    float _e17 = d_6;
    HdBone _e24 = hd_fb[((i_45 * 3) + 1)];
    float _e27 = hd_bone_a(l_5, _e24, 0.84, 0.0);
    float _e30 = hd_smin(_e17, _e27, (0.02 * w_19));
    d_6 = _e30;
    float _e31 = d_6;
    HdBone _e38 = hd_fb[((i_45 * 3) + 2)];
    float _e41 = hd_bone_a(l_5, _e38, 0.82, 1.0);
    float _e44 = hd_smin(_e31, _e41, (0.02 * w_19));
    return _e44;
}

float hd_outline(vec2 p_34) {
    vec2 v_8[6] = vec2[6](vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0));
    float d_7 = 0.0;
    float sg = 1.0;
    int j_1 = 5;
    int i_46 = 0;
    bool local_95 = false;
    bool local_96 = false;
    bool local_97 = false;
    bool local_98 = false;
    bool local_99 = false;
    float _e2 = hd_cv;
    float e_13 = (2.6 * (1.0 - _e2));
    v_8 = vec2[6](vec2(6.06, -24.6), vec2(10.76, (4.48 + e_13)), vec2(3.68, (5.82 + e_13)), vec2(-3.63, (3.26 + e_13)), vec2(-11.01, (0.13 + e_13)), vec2(-6.68, -24.6));
    vec2 _e32 = v_8[0];
    vec2 _e35 = v_8[0];
    d_7 = dot((p_34 - _e32), (p_34 - _e35));
    bool loop_init_41 = true;
    while(true) {
        if (!loop_init_41) {
            int _e114 = i_46;
            i_46 = (_e114 + 1);
        }
        loop_init_41 = false;
        int _e45 = i_46;
        if ((_e45 < 6)) {
        } else {
            break;
        }
        {
            int _e48 = j_1;
            vec2 _e50 = v_8[_e48];
            int _e51 = i_46;
            vec2 _e53 = v_8[_e51];
            vec2 e_14 = (_e50 - _e53);
            int _e55 = i_46;
            vec2 _e57 = v_8[_e55];
            vec2 w_20 = (p_34 - _e57);
            vec2 b_45 = (w_20 - (e_14 * clamp((dot(w_20, e_14) / dot(e_14, e_14)), 0.0, 1.0)));
            float _e65 = d_7;
            d_7 = min(_e65, dot(b_45, b_45));
            int _e69 = i_46;
            float _e72 = v_8[_e69].y;
            bool c1_3 = (p_34.y >= _e72);
            int _e75 = j_1;
            float _e78 = v_8[_e75].y;
            bool c2_1 = (p_34.y < _e78);
            bool c3_ = ((e_14.x * w_20.y) > (e_14.y * w_20.x));
            if (c1_3) {
                local_95 = c2_1;
            } else {
                local_95 = false;
            }
            bool _e90 = local_95;
            if (_e90) {
                local_96 = c3_;
            } else {
                local_96 = false;
            }
            bool _e94 = local_96;
            if (!(_e94)) {
                if (!(c1_3)) {
                    local_98 = !(c2_1);
                } else {
                    local_98 = false;
                }
                bool _e103 = local_98;
                if (_e103) {
                    local_99 = !(c3_);
                } else {
                    local_99 = false;
                }
                bool _e108 = local_99;
                local_97 = _e108;
            } else {
                local_97 = true;
            }
            bool _e110 = local_97;
            if (_e110) {
                float _e111 = sg;
                sg = -(_e111);
            }
            int _e113 = i_46;
            j_1 = _e113;
        }
    }
    float _e117 = sg;
    float _e118 = d_7;
    return ((_e117 * sqrt(_e118)) - 2.4);
}

float hd_arch(float x_8) {
    float u_30 = clamp(((-(x_8) - 1.0) / 11.0), 0.0, 1.0);
    float v_11 = clamp(((x_8 - 5.0) / 8.0), 0.0, 1.0);
    float m_20 = ((x_8 - 3.0) / 11.0);
    float _e26 = hd_cv;
    return (((0.5 + (0.7 * (1.0 - min((m_20 * m_20), 1.5)))) - (((2.2 + (1.7 * _e26)) * u_30) * u_30)) - ((0.6 * v_11) * v_11));
}

float hd_hand_a(vec3 l_6) {
    float d_8 = 0.0;
    int i_47 = 0;
    float kr[4] = float[4](0.0, 0.0, 0.0, 0.0);
    float th_2 = 0.0;
    int i_48 = 0;
    float f_5 = 1000000000.0;
    int i_49 = 0;
    float t_40 = 0.0;
    float _e2 = hd_arch(l_6.x);
    float wz = smoothstep(-7.0, -25.0, l_6.z);
    float ys = (((l_6.y - _e2) + 0.5) + (0.25 * wz));
    float rb_2 = ((ys > 0.0) ? mix(2.9, 4.2, wz) : 4.1);
    float _e22 = hd_outline(l_6.xz);
    vec2 qo = vec2((_e22 + rb_2), ((abs(ys) - 4.3) + rb_2));
    d_8 = (((length(max(qo, vec2(0.0))) + min(max(qo.x, qo.y), 0.0)) - rb_2) * 0.94);
    bool loop_init_42 = true;
    while(true) {
        if (!loop_init_42) {
            int _e121 = i_47;
            i_47 = (_e121 + 1);
        }
        loop_init_42 = false;
        int _e45 = i_47;
        if ((_e45 < 4)) {
        } else {
            break;
        }
        {
            int _e49 = i_47;
            vec4 kn_2 = hd_kn[_e49];
            int _e54 = i_47;
            float _e56 = hd_h.fl[_e54];
            float kc = clamp(_e56, 0.0, 1.0);
            float x0_2 = ((kn_2.x * 0.36) + 0.5);
            float tr_8 = (1.0 - (0.65 * kc));
            float _e67 = d_8;
            float _e68 = hd_arch(x0_2);
            float _e75 = hd_arch(kn_2.x);
            float _e86 = hd_cap(l_6, vec3(x0_2, (0.4 + _e68), -24.0), vec3(kn_2.x, (3.25 + _e75), (kn_2.z - 2.4)), (0.4 * tr_8), (1.0 * tr_8));
            float _e88 = hd_smin(_e67, _e86, 1.0);
            d_8 = _e88;
            vec3 ke = (((l_6 - kn_2.xyz) - vec3(0.0, (0.8 + (1.4 * kc)), (0.5 * kc))) * vec3(0.9, 1.25, 1.0));
            kr = float[4](3.05, 3.35, 2.7, 2.05);
            float _e111 = d_8;
            int _e113 = i_47;
            float _e115 = kr[_e113];
            float _e120 = hd_smin(_e111, ((length(ke) - _e115) * 0.8), 1.3);
            d_8 = _e120;
        }
    }
    vec3 qc = vec3(((abs(l_6.x) - 9.2) + 4.2), ((abs((l_6.y + 2.7)) - 5.6) + 4.2), ((abs((l_6.z + 21.5)) - 4.8) + 4.2));
    float _e147 = d_8;
    float _e163 = hd_smin(_e147, ((length(max(qc, vec3(0.0))) + min(max(qc.x, max(qc.y, qc.z)), 0.0)) - 4.2), 3.2);
    d_8 = _e163;
    float _e174 = hd_cap(l_6, vec3(-10.2, -2.0, 2.6), vec3(0.5, -2.4, 8.0), 2.8, 3.1);
    float _e185 = hd_cap(l_6, vec3(0.5, -2.4, 8.0), vec3(9.4, -2.2, 7.6), 3.1, 3.0);
    float _e187 = hd_smin(_e174, _e185, 2.0);
    float _e188 = d_8;
    float _e190 = hd_smin(_e188, _e187, 3.8);
    d_8 = _e190;
    float _e192 = hd_cv;
    if ((_e192 > 0.6)) {
        float _e196 = hd_cv;
        float r_23 = (4.0 * smoothstep(0.6, 0.95, _e196));
        float _e202 = d_8;
        float _e211 = hd_cap(l_6, vec3(-10.0, -8.0, -1.0), vec3(11.2, -9.0, 1.5), r_23, r_23);
        float _e213 = hd_smin(_e202, _e211, 2.0);
        d_8 = _e213;
    }
    vec3 tj0_ = hd_fb[12].a;
    vec3 tj1_ = hd_fb[13].a;
    float _e236 = hd_cap(l_6, (tj0_ + vec3(-2.2, -1.0, -1.5)), (mix(tj0_, tj1_, 0.82) + vec3(-1.6, -0.8, 0.0)), 5.6, 4.4);
    th_2 = _e236;
    vec3 te_1 = (((l_6 - mix(tj0_, tj1_, 0.36)) - vec3(-4.6, -0.2, 1.8)) * vec3(1.0, 1.35, 0.78));
    float _e251 = th_2;
    float _e258 = hd_smin(_e251, ((length(te_1) - 5.9) * 0.74), 3.0);
    th_2 = _e258;
    float _e259 = d_8;
    float _e260 = th_2;
    float _e262 = hd_smin(_e259, _e260, 3.2);
    d_8 = _e262;
    float _e263 = d_8;
    float _e265 = hd_cv;
    float _e274 = hd_cv;
    float _e284 = hd_cv;
    float _e289 = hd_cap(l_6, vec3(-7.7, (-3.3 - (1.2 * _e265)), -19.0), vec3(-10.6, (-2.7 - (2.6 * _e274)), -3.0), 4.9, (3.3 + (0.8 * _e284)));
    float _e291 = hd_smin(_e263, _e289, 3.8);
    d_8 = _e291;
    float _e292 = d_8;
    float _e306 = hd_cap(l_6, (mix(tj0_, tj1_, 0.8) + vec3(-0.6, 0.2, 0.0)), vec3(11.2, -1.2, -2.5), 1.5, 1.9);
    float _e308 = hd_smin(_e292, _e306, 2.6);
    d_8 = _e308;
    float _e309 = d_8;
    float _e323 = hd_cap(l_6, (mix(tj0_, tj1_, 0.5) + vec3(-1.0, 1.2, 0.0)), vec3(10.2, 1.3, -3.5), 3.4, 2.6);
    float _e325 = hd_smin(_e309, _e323, 3.2);
    d_8 = _e325;
    bool loop_init_43 = true;
    while(true) {
        if (!loop_init_43) {
            int _e373 = i_48;
            i_48 = (_e373 + 1);
        }
        loop_init_43 = false;
        int _e328 = i_48;
        if ((_e328 < 3)) {
        } else {
            break;
        }
        {
            int _e332 = i_48;
            HdBone b0_4 = hd_fb[(_e332 * 3)];
            int _e338 = i_48;
            HdBone b1_2 = hd_fb[((_e338 * 3) + 3)];
            vec3 wa = ((b0_4.a + ((b0_4.f * b0_4.len) * 0.3)) - (b0_4.u * 1.1));
            vec3 wb = ((b1_2.a + ((b1_2.f * b1_2.len) * 0.34)) - (b1_2.u * 1.1));
            float _e367 = d_8;
            float _e370 = hd_cap(l_6, wa, wb, 1.25, 1.25);
            float _e372 = hd_smin(_e367, _e370, 0.6);
            d_8 = _e372;
        }
    }
    bool loop_init_44 = true;
    while(true) {
        if (!loop_init_44) {
            int _e420 = i_49;
            i_49 = (_e420 + 1);
        }
        loop_init_44 = false;
        int _e380 = i_49;
        if ((_e380 < 4)) {
        } else {
            break;
        }
        {
            int _e384 = i_49;
            vec4 fc = hd_fc[_e384];
            float _e392 = f_5;
            float _e393 = d_8;
            if (((length((l_6 - fc.xyz)) - fc.w) > (min(_e392, _e393) + 3.0))) {
                continue;
            }
            int _e399 = i_49;
            vec4 _e401 = hd_kn[_e399];
            float kr_1 = length((l_6 - _e401.xyz));
            float _e405 = f_5;
            float _e406 = d_8;
            int _e407 = i_49;
            float _e408 = hd_finger_a(l_6, _e407);
            float _e418 = hd_smin(_e406, _e408, (0.3 + (1.5 * (1.0 - smoothstep(4.5, 9.5, kr_1)))));
            f_5 = min(_e405, _e418);
        }
    }
    HdBone _e425 = hd_fb[12];
    float _e428 = hd_bone_a(l_6, _e425, 0.94, 0.0);
    t_40 = _e428;
    float _e430 = t_40;
    HdBone _e433 = hd_fb[13];
    float _e436 = hd_bone_a(l_6, _e433, 0.92, 0.0);
    float _e438 = hd_smin(_e430, _e436, 0.15);
    t_40 = _e438;
    float _e439 = t_40;
    HdBone _e442 = hd_fb[14];
    float _e445 = hd_bone_a(l_6, _e442, 0.82, 1.0);
    float _e447 = hd_smin(_e439, _e445, 0.15);
    t_40 = _e447;
    float _e450 = hd_cap(l_6, tj0_, tj1_, 0.0, 0.0);
    float _e451 = f_5;
    float _e452 = d_8;
    float _e453 = t_40;
    float _e463 = hd_smin(_e452, _e453, (0.3 + (1.6 * (1.0 - smoothstep(6.0, 11.0, _e450)))));
    return min(_e451, _e463);
}

float hd_arm_a(vec3 q_17) {
    float d_9 = 0.0;
    float sc_2 = hd_h.sc;
    vec3 _e6 = hd_h.w;
    vec3 v_12 = (q_17 - _e6);
    vec3 _e9 = hd_ad;
    float s_28 = dot(v_12, _e9);
    float _e12 = hd_lf;
    float c_53 = clamp((s_28 / _e12), 0.0, 1.0);
    vec3 _e18 = hd_x0_;
    vec3 _e20 = hd_x1_;
    vec3 X_1 = normalize(mix(_e18, _e20, c_53));
    vec3 _e24 = hd_ad;
    vec3 Y_1 = cross(X_1, _e24);
    vec2 _e26 = hd_fore_ab(c_53, sc_2);
    float bulge = (smoothstep(0.2, 0.62, c_53) * (1.0 - smoothstep(0.8, 1.0, c_53)));
    float _e41 = hd_h.side;
    vec2 e_15 = ((vec2(dot(v_12, X_1), dot(v_12, Y_1)) - ((vec2((-1.6 * _e41), -2.6) * sc_2) * bulge)) - vec2(0.0, (((1.8 * sc_2) * sin((3.1416 * c_53))) - ((1.5 * sc_2) * (1.0 - smoothstep(0.0, 0.4, c_53))))));
    float fl_4 = ((e_15.y < 0.0) ? 1.2 : 1.0);
    vec2 ef_1 = vec2(e_15.x, (e_15.y * fl_4));
    float pe_1 = mix(3.0, 2.0, smoothstep(0.0, 0.3, c_53));
    vec2 en = ((abs(ef_1) / _e26) + vec2(0.0001));
    vec2 en1_ = pow(en, vec2((pe_1 - 1.0)));
    float k0_1 = max(pow(dot(en1_, en), (1.0 / pe_1)), 0.001);
    d_9 = (((k0_1 - 1.0) / max((pow(k0_1, (1.0 - pe_1)) * length((en1_ / _e26))), 1e-5)) / fl_4);
    float _e111 = d_9;
    float _e118 = hd_lf;
    float _e127 = hd_smin(-(_e111), -(max((-(s_28) - (4.0 * sc_2)), ((s_28 - _e118) - (2.0 * sc_2)))), (5.0 * sc_2));
    d_9 = -(_e127);
    float _e129 = d_9;
    vec3 _e131 = hd_r0_;
    vec3 _e133 = hd_r1_;
    float _e138 = hd_cap(q_17, _e131, _e133, (1.6 * sc_2), (6.8 * sc_2));
    float _e141 = hd_smin(_e129, _e138, (4.0 * sc_2));
    d_9 = _e141;
    vec3 _e144 = hd_h.el;
    vec3 _e146 = hd_ue;
    vec3 ep = (_e144 + ((_e146 * 4.0) * sc_2));
    float _e151 = d_9;
    vec3 _e153 = hd_uh;
    float _e161 = hd_smin(_e151, (length((q_17 - _e153)) - (2.5 * sc_2)), (2.5 * sc_2));
    d_9 = _e161;
    float _e162 = d_9;
    vec3 _e164 = hd_uh;
    float _e171 = hd_h.side;
    float _e181 = hd_cap(q_17, _e164, ((ep + ((Y_1 * 6.0) * sc_2)) - (((X_1 * _e171) * 3.0) * sc_2)), (1.3 * sc_2), (4.5 * sc_2));
    float _e184 = hd_smin(_e162, _e181, (2.6 * sc_2));
    d_9 = _e184;
    float _e185 = d_9;
    vec3 _e188 = hd_h.w;
    vec3 _e191 = hd_ad;
    vec3 _e197 = hd_x0_;
    float _e200 = hd_h.side;
    float _e212 = hd_smin(_e185, (length((((q_17 - _e188) - ((_e191 * 1.2) * sc_2)) - (((_e197 * _e200) * 7.6) * sc_2))) - (2.1 * sc_2)), (2.6 * sc_2));
    d_9 = _e212;
    float _e213 = d_9;
    float _e221 = hd_smin(_e213, (length((q_17 - ep)) - (9.6 * sc_2)), (4.5 * sc_2));
    d_9 = _e221;
    float _e222 = d_9;
    vec3 _e225 = hd_h.el;
    vec3 _e228 = hd_h.sh;
    float _e233 = hd_cap(q_17, _e225, _e228, (13.0 * sc_2), (15.5 * sc_2));
    float _e236 = hd_smin(_e222, _e233, (6.0 * sc_2));
    return _e236;
}

float hb_row(uint r_7, int ix, float fx) {
    uint _e7 = md_at((r_7 + uint((ix / 3))));
    uint _e14 = md_at((r_7 + uint(((ix + 1) / 3))));
    float a_47 = float(((_e7 >> uint((10 * (ix % 3)))) & 1023u));
    float b_46 = float(((_e14 >> uint((10 * ((ix + 1) % 3)))) & 1023u));
    return mix(a_47, b_46, fx);
}

float hb_grid(vec3 p_35, uint off, ivec3 n_11, vec3 bmin, vec3 inv, float mrg) {
    vec3 g_8 = ((p_35 - bmin) * inv);
    vec3 gc = clamp(g_8, vec3(0.0), (vec3((n_11 - ivec3(1))) - vec3(0.001)));
    float out_5 = length(((g_8 - gc) / inv));
    if ((out_5 > 2.0)) {
        return (out_5 + mrg);
    }
    ivec3 i_73 = ivec3(gc);
    vec3 f_22 = (gc - vec3(i_73));
    int nxw = ((n_11.x + 2) / 3);
    uint r_24 = ((HB + off) + uint((((i_73.z * n_11.y) + i_73.y) * nxw)));
    uint ry = uint(nxw);
    uint rz = uint((n_11.y * nxw));
    float _e48 = hb_row(r_24, i_73.x, f_22.x);
    float _e52 = hb_row((r_24 + ry), i_73.x, f_22.x);
    float _e58 = hb_row((r_24 + rz), i_73.x, f_22.x);
    float _e63 = hb_row(((r_24 + rz) + ry), i_73.x, f_22.x);
    float v_13 = mix(mix(_e48, _e52, f_22.y), mix(_e58, _e63, f_22.y), f_22.z);
    float d_28 = (HB_LO + (HB_STEP * v_13));
    if ((out_5 <= 0.0)) {
        return d_28;
    }
    float dd_4 = mix(d_28, min(d_28, mrg), (out_5 * 0.5));
    return (sqrt((((max(dd_4, 0.0) * max(dd_4, 0.0)) + (out_5 * out_5)) + ((2.0 * out_5) * mrg))) + min(dd_4, 0.0));
}

float hb_piece(int id, vec3 p_36) {
    switch(id) {
        case 0: {
            float _e16 = hb_grid(p_36, 4u, ivec3(17, 18, 40), vec3(-5.1, -5.4, -4.8), vec3(1.666667, 1.666667, 1.666667), 1.231);
            return _e16;
        }
        case 1: {
            float _e31 = hb_grid(p_36, 4324u, ivec3(18, 17, 31), vec3(-4.9, -4.85, -4.3), vec3(1.818182, 1.818182, 1.818182), 1.072);
            return _e31;
        }
        case 2: {
            float _e46 = hb_grid(p_36, 7486u, ivec3(18, 18, 27), vec3(-3.75, -3.8, -3.8), vec3(2.222222, 2.222222, 2.222222), 1.055);
            return _e46;
        }
        case 3: {
            float _e61 = hb_grid(p_36, 10402u, ivec3(18, 19, 45), vec3(-5.1, -5.4, -5.4), vec3(1.666667, 1.666667, 1.666667), 1.087);
            return _e61;
        }
        case 4: {
            float _e76 = hb_grid(p_36, 15532u, ivec3(18, 17, 35), vec3(-4.35, -4.3, -4.85), vec3(1.818182, 1.818182, 1.818182), 1.242);
            return _e76;
        }
        case 5: {
            float _e91 = hb_grid(p_36, 19102u, ivec3(19, 18, 29), vec3(-3.75, -3.8, -3.8), vec3(2.222222, 2.222222, 2.222222), 1.051);
            return _e91;
        }
        case 6: {
            float _e106 = hb_grid(p_36, 22756u, ivec3(18, 18, 42), vec3(-5.1, -5.4, -4.8), vec3(1.666667, 1.666667, 1.666667), 1.262);
            return _e106;
        }
        case 7: {
            float _e121 = hb_grid(p_36, 27292u, ivec3(17, 15, 32), vec3(-4.35, -3.75, -4.3), vec3(1.818182, 1.818182, 1.818182), 1.1);
            return _e121;
        }
        case 8: {
            float _e136 = hb_grid(p_36, 30172u, ivec3(18, 18, 29), vec3(-3.75, -3.8, -3.8), vec3(2.222222, 2.222222, 2.222222), 1.203);
            return _e136;
        }
        case 9: {
            float _e151 = hb_grid(p_36, 33304u, ivec3(16, 16, 34), vec3(-3.9, -4.8, -3.6), vec3(1.666667, 1.666667, 1.666667), 1.278);
            return _e151;
        }
        case 10: {
            float _e166 = hb_grid(p_36, 36568u, ivec3(17, 15, 28), vec3(-3.8, -3.75, -4.3), vec3(1.818182, 1.818182, 1.818182), 1.074);
            return _e166;
        }
        case 11: {
            float _e181 = hb_grid(p_36, 39088u, ivec3(17, 16, 24), vec3(-3.75, -3.35, -3.35), vec3(2.222222, 2.222222, 2.222222), 1.166);
            return _e181;
        }
        case 12: {
            float _e196 = hb_grid(p_36, 41392u, ivec3(25, 24, 46), vec3(-10.5, -9.0, -9.75), vec3(1.333333, 1.333333, 1.333333), 1.978);
            return _e196;
        }
        case 13: {
            float _e211 = hb_grid(p_36, 51328u, ivec3(21, 19, 37), vec3(-7.1, -5.9, -6.0), vec3(1.666667, 1.666667, 1.666667), 1.288);
            return _e211;
        }
        case 14: {
            float _e226 = hb_grid(p_36, 56249u, ivec3(18, 18, 30), vec3(-4.5, -4.5, -4.5), vec3(2.0, 2.0, 2.0), 1.128);
            return _e226;
        }
        case 15: {
            float _e241 = hb_grid(p_36, 59489u, ivec3(40, 28, 59), vec3(-16.4, -15.4, -37.2), vec3(1.111111, 1.111111, 1.111111), 2.08);
            return _e241;
        }
        case 16: {
            float _e256 = hb_grid(p_36, 82617u, ivec3(23, 21, 52), vec3(-13.2, -16.4, -112.4), vec3(0.625, 0.625, 0.416667), 2.266);
            return _e256;
        }
        case 17: {
            float _e271 = hb_grid(p_36, 91353u, ivec3(20, 20, 27), vec3(-20.0, -20.0, -60.0), vec3(0.5, 0.5, 0.333333), 2.51);
            return _e271;
        }
        default: {
            return 1000000000.0;
        }
    }
}

float hb_bone(vec3 l_7, int k_33) {
    HdBone b_47 = hd_fb[k_33];
    vec3 v_14 = (l_7 - b_47.a);
    vec3 q_36 = vec3(dot(v_14, b_47.r), dot(v_14, b_47.u), dot(v_14, b_47.f));
    float _e14 = hb_piece(k_33, q_36);
    return _e14;
}

float hd_hand_b(vec3 l_8) {
    float d_10 = 0.0;
    vec3 pl_1 = vec3(0.0);
    float f_6 = 0.0;
    int i_50 = 0;
    float g_2 = 0.0;
    float _e2 = hb_df;
    float _e5 = hd_h.sc;
    d_10 = (_e2 / _e5);
    float wz_1 = smoothstep(-33.0, -21.0, l_8.z);
    if ((wz_1 > 0.0)) {
        pl_1 = l_8;
        float _e17 = pl_1.y;
        float _e19 = hd_cv;
        pl_1.y = (_e17 + ((_e19 * ((0.7 * clamp((-(l_8.x) / 3.9), 0.0, 1.0)) + clamp(((-(l_8.x) - 3.9) / 7.1), 0.0, 1.0))) * smoothstep(-22.0, -4.0, l_8.z)));
        vec3 _e43 = pl_1;
        float _e44 = hb_piece(15, _e43);
        float _e45 = d_10;
        d_10 = mix(_e45, _e44, wz_1);
    }
    float _e47 = d_10;
    f_6 = _e47;
    bool loop_init_45 = true;
    while(true) {
        if (!loop_init_45) {
            int _e127 = i_50;
            i_50 = (_e127 + 1);
        }
        loop_init_45 = false;
        int _e51 = i_50;
        if ((_e51 < 4)) {
        } else {
            break;
        }
        {
            int _e55 = i_50;
            vec4 c_54 = hd_fc[_e55];
            float _e63 = f_6;
            if (((length((l_8 - c_54.xyz)) - c_54.w) > (_e63 + 0.7))) {
                continue;
            }
            int _e67 = i_50;
            float _e70 = hb_bone(l_8, (_e67 * 3));
            int _e71 = i_50;
            float _e76 = hb_bone(l_8, ((_e71 * 3) + 1));
            int _e77 = i_50;
            float _e82 = hb_bone(l_8, ((_e77 * 3) + 2));
            int _e85 = i_50;
            float _e87 = hd_h.fl[_e85];
            float bend = clamp(_e87, 0.0, 1.0);
            float _e93 = hd_smin(_e70, _e76, (0.12 + (0.2 * bend)));
            float _e98 = hd_smin(_e76, _e82, (0.12 + (0.15 * bend)));
            g_2 = min(_e93, _e98);
            float pr_1 = ((4.5 * smoothstep(0.55, 1.0, bend)) + 0.01);
            float _e108 = g_2;
            float _e109 = hd_smin(_e70, _e82, pr_1);
            g_2 = min(_e108, _e109);
            float _e111 = f_6;
            float _e112 = d_10;
            float _e117 = hd_smin(_e112, _e70, (0.2 + (0.4 * bend)));
            float _e118 = g_2;
            float _e119 = d_10;
            float _e123 = hd_smin(_e119, min(_e76, _e82), (0.55 * pr_1));
            f_6 = min(_e111, min(_e117, min(_e118, _e123)));
        }
    }
    vec4 _e131 = hd_tc;
    float _e137 = hd_tc.w;
    float _e139 = f_6;
    if (((length((l_8 - _e131.xyz)) - _e137) > (_e139 + 1.3))) {
        float _e143 = f_6;
        return _e143;
    }
    float _e145 = hb_bone(l_8, 12);
    float _e147 = hb_bone(l_8, 13);
    float _e149 = hb_bone(l_8, 14);
    float _e151 = hd_smin(_e145, _e147, 0.25);
    float _e153 = hd_smin(_e147, _e149, 0.2);
    float t_48 = min(_e151, _e153);
    float _e155 = f_6;
    float _e156 = d_10;
    float _e159 = hd_h.th;
    float _e165 = hd_smin(_e156, _e145, (0.4 + (1.8 * clamp(_e159, 0.0, 1.0))));
    return min(_e155, min(_e165, t_48));
}

float hd_arm_b(vec3 q_18) {
    float sc_3 = hd_h.sc;
    vec3 _e6 = hd_h.w;
    vec3 v_15 = ((q_18 - _e6) / vec3(sc_3));
    vec3 _e11 = hd_x0_;
    vec3 _e13 = hd_ad;
    vec3 y0_1 = cross(_e11, _e13);
    float _e18 = hd_lf;
    float zs = ((96.0 * sc_3) / _e18);
    vec3 _e21 = hd_x0_;
    float _e25 = hd_h.side;
    vec3 _e29 = hd_ad;
    vec3 pf = vec3((dot(v_15, _e21) * _e25), dot(v_15, y0_1), min((-(dot(v_15, _e29)) * zs), HB_FZ));
    float _e37 = hb_piece(16, pf);
    float df = (_e37 * min(1.0, (1.0 / zs)));
    hb_df = (df * sc_3);
    vec3 _e47 = hd_ad;
    hb_zw = (-(dot(v_15, _e47)) * sc_3);
    vec3 a_48 = hd_ad;
    vec3 _e54 = hd_ue;
    vec3 b_48 = -(_e54);
    float k_47 = (1.0 / max((1.0 + dot(a_48, b_48)), 0.05));
    vec3 _e64 = hd_x0_;
    vec3 _e68 = hd_x0_;
    vec3 _e76 = hd_x0_;
    vec3 x1_2 = ((_e64 - ((a_48 + b_48) * (dot((a_48 + b_48), _e68) * k_47))) + ((2.0 * b_48) * dot(a_48, _e76)));
    vec3 y1_ = ((y0_1 - ((a_48 + b_48) * (dot((a_48 + b_48), y0_1) * k_47))) + ((2.0 * b_48) * dot(a_48, y0_1)));
    vec3 _e93 = hd_h.el;
    vec3 w_21 = ((q_18 - _e93) / vec3(sc_3));
    vec3 _e98 = hd_ue;
    float zu = dot(w_21, _e98);
    float _e103 = hd_h.side;
    vec3 pu_1 = vec3((dot(w_21, x1_2) * _e103), dot(w_21, y1_), max(zu, HB_UZ));
    float _e110 = hb_piece(17, pu_1);
    vec3 _e114 = hd_h.sh;
    vec3 _e117 = hd_h.el;
    float du = max(_e110, ((-(zu) - (length((_e114 - _e117)) / sc_3)) - 4.0));
    return (du * sc_3);
}

float hd_map_b(vec3 q_19) {
    bool local_100 = false;
    bool local_101 = false;
    float sc_4 = hd_h.sc;
    float _e4 = hd_arm_b(q_19);
    float _e6 = hb_df;
    float _e8 = hb_zw;
    float _e15 = hd_smin(max(_e6, (_e8 - (10.0 * sc_4))), _e4, (1.2 * sc_4));
    vec3 _e18 = hd_h.p;
    vec3 dq_2 = (q_19 - _e18);
    vec3 _e22 = hd_h.az;
    float hb_2 = (length((dq_2 - ((_e22 * 12.0) * sc_4))) - (52.0 * sc_4));
    if ((hb_2 > _e15)) {
        return _e15;
    }
    if ((hb_2 > (4.0 * sc_4))) {
        return min(_e15, hb_2);
    }
    vec3 _e38 = hd_h.ax;
    float _e42 = hd_h.side;
    vec3 _e46 = hd_h.ay;
    vec3 _e50 = hd_h.az;
    vec3 l_11 = (vec3((dot(dq_2, _e38) * _e42), dot(dq_2, _e46), dot(dq_2, _e50)) / vec3(sc_4));
    vec3 _e56 = hd_bc;
    vec3 _e60 = hd_bh;
    vec3 qb = (abs((l_11 - _e56)) - _e60);
    float db = (length(max(qb, vec3(0.0))) + min(max(qb.x, max(qb.y, qb.z)), 0.0));
    if ((db > 1.5)) {
        float _e81 = hd_bc.z;
        float _e84 = hd_bh.z;
        if (!((l_11.z > (_e81 - _e84)))) {
            local_101 = (db > 8.0);
        } else {
            local_101 = true;
        }
        bool _e93 = local_101;
        local_100 = _e93;
    } else {
        local_100 = false;
    }
    bool _e95 = local_100;
    if (_e95) {
        return min((db * sc_4), _e15);
    }
    float _e98 = hd_hand_b(l_11);
    float _e102 = hd_smin((_e98 * sc_4), _e4, (1.2 * sc_4));
    return _e102;
}

float hd_map(vec3 q_20) {
    bool _e2 = hb_on;
    if (_e2) {
        float _e3 = hd_map_b(q_20);
        return _e3;
    }
    float _e4 = hd_arm_a(q_20);
    vec3 _e7 = hd_h.p;
    vec3 dq_3 = (q_20 - _e7);
    vec3 _e11 = hd_h.az;
    float _e16 = hd_h.sc;
    float _e22 = hd_h.sc;
    float hb_3 = (length((dq_3 - ((_e11 * 12.0) * _e16))) - (52.0 * _e22));
    if ((hb_3 > _e4)) {
        return _e4;
    }
    float _e29 = hd_h.sc;
    if ((hb_3 > (4.0 * _e29))) {
        return min(_e4, hb_3);
    }
    vec3 _e36 = hd_h.ax;
    float _e40 = hd_h.side;
    vec3 _e44 = hd_h.ay;
    vec3 _e48 = hd_h.az;
    float _e53 = hd_h.sc;
    vec3 l_12 = (vec3((dot(dq_3, _e36) * _e40), dot(dq_3, _e44), dot(dq_3, _e48)) / vec3(_e53));
    vec3 _e57 = hd_bc;
    vec3 _e61 = hd_bh;
    vec3 qb_1 = (abs((l_12 - _e57)) - _e61);
    float db_1 = (length(max(qb_1, vec3(0.0))) + min(max(qb_1.x, max(qb_1.y, qb_1.z)), 0.0));
    if ((db_1 > 2.6)) {
        float _e79 = hd_h.sc;
        return min((db_1 * _e79), _e4);
    }
    float _e82 = hd_hand_a(l_12);
    float _e85 = hd_h.sc;
    float _e89 = hd_h.sc;
    float _e92 = hd_smin((_e82 * _e85), _e4, (0.9 * _e89));
    return _e92;
}

vec2 hd_near_seg(vec3 ro_16, vec3 rd_18, vec3 pa, vec3 pb) {
    float s_8 = 0.5;
    vec3 ba_3 = (pb - pa);
    vec3 oa_1 = (ro_16 - pa);
    float baba = dot(ba_3, ba_3);
    float bard = dot(ba_3, rd_18);
    float den_6 = (baba - (bard * bard));
    if ((den_6 > 1e-6)) {
        s_8 = clamp(((dot(ba_3, oa_1) - (bard * dot(rd_18, oa_1))) / den_6), 0.0, 1.0);
    }
    float _e20 = s_8;
    float t_49 = max(((bard * _e20) - dot(rd_18, oa_1)), 0.0);
    float _e29 = s_8;
    return vec2(t_49, length((((ro_16 + (rd_18 * t_49)) - pa) - (ba_3 * _e29))));
}

vec2 hd_seg_span(vec3 ro_17, vec3 rd_19, vec3 pa_1, vec3 pb_1, float ra_2) {
    vec2 _e5 = hd_near_seg(ro_17, rd_19, pa_1, pb_1);
    if ((_e5.y >= ra_2)) {
        return vec2(1000000000.0, -1.0);
    }
    vec3 ax_4 = normalize((pb_1 - pa_1));
    float sn = sqrt(max((1.0 - (dot(ax_4, rd_19) * dot(ax_4, rd_19))), 1e-6));
    float half_ = (min((sqrt(((ra_2 * ra_2) - (_e5.y * _e5.y))) / sn), length((pb_1 - pa_1))) + ra_2);
    return vec2(max((_e5.x - half_), 0.0), (_e5.x + half_));
}

vec3 hd_crease(vec3 l_9) {
    vec3 best_3 = vec3(1000.0, 0.0, 1.0);
    int k_34 = 0;
    bool loop_init_46 = true;
    while(true) {
        if (!loop_init_46) {
            int _e64 = k_34;
            k_34 = (_e64 + 1);
        }
        loop_init_46 = false;
        int _e8 = k_34;
        if ((_e8 < 10)) {
        } else {
            break;
        }
        {
            int _e11 = k_34;
            int _e12 = k_34;
            int _e18 = k_34;
            int _e23 = k_34;
            int j_5 = ((_e23 > 7) ? ((13 + _e18) - 8) : ((_e11 + (_e12 / 2)) + 1));
            HdBone bn_5 = hd_fb[j_5];
            HdBone pv = hd_fb[(j_5 - 1)];
            vec3 dl_1 = (l_9 - bn_5.a);
            if ((dot(dl_1, dl_1) < ((4.0 * bn_5.w0_) * bn_5.w0_))) {
                float dd_5 = abs(dot(dl_1, normalize((pv.f + bn_5.f))));
                float _e51 = best_3.x;
                if ((dd_5 < _e51)) {
                    best_3 = vec3(dd_5, (dot(dl_1, normalize((pv.u + bn_5.u))) / bn_5.w0_), dot(pv.f, bn_5.f));
                }
            }
        }
    }
    vec3 _e67 = best_3;
    return _e67;
}

float hd_nail(vec3 l_10) {
    float m_11 = 0.0;
    int k_35 = 0;
    bool loop_init_47 = true;
    while(true) {
        if (!loop_init_47) {
            int _e62 = k_35;
            k_35 = (_e62 + 1);
        }
        loop_init_47 = false;
        int _e5 = k_35;
        if ((_e5 < 5)) {
        } else {
            break;
        }
        {
            int _e9 = k_35;
            HdBone b_49 = hd_fb[((_e9 * 3) + 2)];
            vec3 dl_2 = (l_10 - b_49.a);
            float z_5 = dot(dl_2, b_49.f);
            float w_22 = mix(b_49.w0_, b_49.w1_, clamp((z_5 / b_49.len), 0.0, 1.0));
            float xn_1 = (dot(dl_2, b_49.r) / (0.62 * w_22));
            float _e31 = m_11;
            m_11 = max(_e31, (((clamp(((1.0 - abs(xn_1)) * 6.0), 0.0, 1.0) * clamp(((z_5 - ((0.34 + ((0.1 * xn_1) * xn_1)) * b_49.len)) * 3.0), 0.0, 1.0)) * step((0.4 * w_22), dot(dl_2, b_49.u))) * step(z_5, (b_49.len * 1.1))));
        }
    }
    float _e65 = m_11;
    return _e65;
}

float hd_seg2_(vec2 p_37, vec2 a_24, vec2 b_18) {
    vec2 e_16 = (b_18 - a_24);
    vec2 w_23 = (p_37 - a_24);
    return length((w_23 - (e_16 * clamp((dot(w_23, e_16) / dot(e_16, e_16)), 0.0, 1.0))));
}

vec3 hd_h3_(float x_9) {
    return (vec3(fract((x_9 * 127.1)), fract((x_9 * 311.7)), fract((x_9 * 74.7))) - vec3(0.5));
}

float hd_mote(vec3 q_21, float r_8) {
    vec3 i_74 = floor(q_21);
    float _e3 = hash31_(i_74);
    vec3 _e8 = hd_h3_(((_e3 * 7.31) + 0.137));
    if ((_e8.x < 0.1)) {
        return 0.0;
    }
    float d_29 = length((((q_21 - i_74) - vec3(0.5)) - (_e8 * (0.9 - (2.0 * r_8)))));
    return ((1.0 - smoothstep(0.0, r_8, d_29)) * (0.4 + (1.5 * (_e8.x - 0.1))));
}

float hd_ne(vec3 p_38) {
    bool _e2 = hb_on;
    if (!(_e2)) {
        return 0.25;
    }
    vec3 _e7 = hd_h.p;
    vec3 _e11 = hd_h.az;
    float _e15 = hd_h.sc;
    float z_6 = (dot((p_38 - _e7), _e11) / _e15);
    float _e19 = hd_h.sc;
    return (_e19 * mix(0.45, 1.0, smoothstep(-26.0, -36.0, z_6)));
}

HdHit hd_trace(vec3 ro_18, vec3 rd_20, float t_41, float px_a_3, float far_9, vec3 sunc_13, vec3 L_10, vec3 skyl_3, vec3 amb_13) {
    HdHit out_3 = HdHit(1000000000.0, 0.0, vec3(0.0));
    bool local_102 = false;
    bool local_103 = false;
    bool local_104 = false;
    float t0_2 = 1000000000.0;
    float t1_1 = -1.0;
    float s_9 = 0.0;
    bool hit_3 = false;
    float dmin_1 = 1000000000.0;
    float smin_t = 0.0;
    float dh = 0.0;
    float sp = 0.0;
    int phase = 0;
    int j_2 = 0;
    float lo_2 = 0.0;
    float hi_2 = 0.0;
    float eh = 0.0;
    vec3 p_39 = vec3(0.0);
    float e = 0.0;
    vec3 nacc = vec3(0.0);
    vec3 dk_1 = vec3(0.0);
    float din = 0.0;
    float tr_4 = 0.3;
    float t_in = -1.0;
    bool out_of_it = false;
    int i_51 = 0;
    bool local_105 = false;
    bool local_106 = false;
    bool local_107 = false;
    vec3 q_22 = vec3(0.0);
    bool local_108 = false;
    float th_3 = 0.3;
    vec3 c_23 = vec3(0.0);
    float op_2 = 1.0;
    vec3 alb_2 = vec3(0.0);
    float nail = 0.0;
    vec3 Ls = vec3(0.0);
    float shd = 1.0;
    float st = 0.0;
    int k_36 = 0;
    float dmi = 0.0;
    float dkm = 0.0;
    vec3 deep = vec3(0.0);
    HdPose _e15 = hd_pose(t_41);
    if ((_e15.k <= 0.001)) {
        HdHit _e19 = out_3;
        return _e19;
    }
    vec3 hc_1 = (_e15.p + ((_e15.az * 12.0) * _e15.sc));
    vec3 oc_4 = (ro_18 - hc_1);
    float bq_5 = dot(oc_4, rd_20);
    float rr_3 = (56.0 * _e15.sc);
    float disc_4 = ((bq_5 * bq_5) - (dot(oc_4, oc_4) - (rr_3 * rr_3)));
    if (HD_BAKE) {
        uint _e40 = md_len();
        local_102 = (_e40 >= 160669u);
    } else {
        local_102 = false;
    }
    bool bk_2 = local_102;
    vec2 _e52 = hd_seg_span(ro_18, rd_20, _e15.w, _e15.el, ((bk_2 ? 24.33 : 23.5) * _e15.sc));
    vec2 _e60 = hd_seg_span(ro_18, rd_20, _e15.el, _e15.sh, ((bk_2 ? 21.0 : 18.0) * _e15.sc));
    if ((disc_4 <= 0.0)) {
        local_103 = (_e52.y < _e52.x);
    } else {
        local_103 = false;
    }
    bool _e69 = local_103;
    if (_e69) {
        local_104 = (_e60.y < _e60.x);
    } else {
        local_104 = false;
    }
    bool _e76 = local_104;
    if (_e76) {
        HdHit _e77 = out_3;
        return _e77;
    }
    hd_set(_e15);
    if ((disc_4 > 0.0)) {
        vec3 lo3_ = (vec3((dot((ro_18 - _e15.p), _e15.ax) * _e15.side), dot((ro_18 - _e15.p), _e15.ay), dot((ro_18 - _e15.p), _e15.az)) / vec3(_e15.sc));
        vec3 ld3_ = vec3((dot(rd_20, _e15.ax) * _e15.side), dot(rd_20, _e15.ay), dot(rd_20, _e15.az));
        vec3 inv_6 = (vec3(1.0) / mix(ld3_, vec3(1e-6), lessThan(abs(ld3_), vec3(1e-6))));
        vec3 _e122 = hd_bc;
        vec3 _e124 = hd_bh;
        vec3 ta_6 = ((((_e122 - _e124) - vec3(3.0)) - lo3_) * inv_6);
        vec3 _e132 = hd_bc;
        vec3 _e134 = hd_bh;
        vec3 tb_6 = ((((_e132 + _e134) + vec3(3.0)) - lo3_) * inv_6);
        float b0_5 = (max(max(max(min(ta_6.x, tb_6.x), min(ta_6.y, tb_6.y)), min(ta_6.z, tb_6.z)), 0.0) * _e15.sc);
        float b1_3 = (min(min(max(ta_6.x, tb_6.x), max(ta_6.y, tb_6.y)), max(ta_6.z, tb_6.z)) * _e15.sc);
        if ((b1_3 >= b0_5)) {
            t0_2 = b0_5;
            t1_1 = b1_3;
        }
    }
    float _e170 = t0_2;
    t0_2 = min(_e170, min(_e52.x, _e60.x));
    float _e175 = t1_1;
    t1_1 = max(_e175, max(_e52.y, _e60.y));
    float _e180 = t1_1;
    t1_1 = min(_e180, far_9);
    float _e182 = t1_1;
    float _e183 = t0_2;
    if ((_e182 <= _e183)) {
        HdHit _e185 = out_3;
        return _e185;
    }
    float _e186 = t0_2;
    s_9 = _e186;
    float _e192 = t0_2;
    smin_t = _e192;
    float _e196 = s_9;
    sp = _e196;
    p_39 = ro_18;
    bool loop_init_48 = true;
    while(true) {
        if (!loop_init_48) {
            int _e470 = i_51;
            i_51 = (_e470 + 1);
        }
        loop_init_48 = false;
        int _e227 = i_51;
        if ((_e227 < 150)) {
        } else {
            break;
        }
        {
            int _e230 = phase;
            if ((_e230 == 0)) {
                float _e235 = s_9;
                float _e236 = t1_1;
                if (!((_e235 > _e236))) {
                    int _e241 = i_51;
                    local_106 = (_e241 >= 80);
                } else {
                    local_106 = true;
                }
                bool _e245 = local_106;
                local_105 = _e245;
            } else {
                local_105 = false;
            }
            bool _e247 = local_105;
            if (_e247) {
                float _e248 = smin_t;
                float pxw_2 = max((_e248 * px_a_3), 0.05);
                float _e252 = dmin_1;
                if ((_e252 < max(pxw_2, 0.6))) {
                    float _e258 = s_9;
                    float _e259 = t1_1;
                    local_107 = (_e258 <= _e259);
                } else {
                    local_107 = false;
                }
                bool _e262 = local_107;
                if (_e262) {
                    hit_3 = true;
                    float _e264 = smin_t;
                    s_9 = _e264;
                    float _e265 = dmin_1;
                    dh = max(_e265, 0.0);
                    float _e268 = s_9;
                    p_39 = (ro_18 + (rd_20 * _e268));
                    vec3 _e271 = p_39;
                    float _e272 = hd_ne(_e271);
                    float _e273 = s_9;
                    e = max(_e272, (_e273 * px_a_3));
                    phase = 2;
                    j_2 = 0;
                } else {
                    break;
                }
            }
            float _e278 = s_9;
            q_22 = (ro_18 + (rd_20 * _e278));
            int _e282 = phase;
            if ((_e282 == 1)) {
                float _e285 = lo_2;
                float _e286 = hi_2;
                q_22 = (ro_18 + (rd_20 * (0.5 * (_e285 + _e286))));
            } else {
                int _e292 = phase;
                if ((_e292 == 2)) {
                    int _e303 = j_2;
                    int _e315 = j_2;
                    int _e319 = j_2;
                    dk_1 = ((_e319 < 2) ? ((_e315 == 0) ? vec3(1.0, -1.0, -1.0) : vec3(-1.0, -1.0, 1.0)) : ((_e303 == 2) ? vec3(-1.0, 1.0, -1.0) : vec3(1.0, 1.0, 1.0)));
                    vec3 _e323 = p_39;
                    vec3 _e324 = dk_1;
                    float _e325 = e;
                    q_22 = (_e323 + (_e324 * _e325));
                } else {
                    int _e328 = phase;
                    if ((_e328 == 3)) {
                        vec3 _e331 = p_39;
                        float _e332 = din;
                        float _e333 = tr_4;
                        q_22 = (_e331 + (rd_20 * (_e332 + _e333)));
                    }
                }
            }
            vec3 _e337 = q_22;
            float _e338 = hd_map(_e337);
            int _e339 = phase;
            if ((_e339 == 0)) {
                float _e342 = dmin_1;
                if ((_e338 < _e342)) {
                    dmin_1 = _e338;
                    float _e344 = s_9;
                    smin_t = _e344;
                }
                float _e345 = s_9;
                float eps = max(0.04, ((_e345 * px_a_3) * 0.8));
                if ((_e338 < eps)) {
                    hit_3 = true;
                    dh = _e338;
                    if ((_e338 < 0.0)) {
                        float _e355 = sp;
                        lo_2 = _e355;
                        float _e356 = s_9;
                        hi_2 = _e356;
                        eh = eps;
                        phase = 1;
                        j_2 = 0;
                    } else {
                        float _e359 = s_9;
                        p_39 = (ro_18 + (rd_20 * _e359));
                        vec3 _e362 = p_39;
                        float _e363 = hd_ne(_e362);
                        float _e364 = s_9;
                        e = max(_e363, (_e364 * px_a_3));
                        phase = 2;
                        j_2 = 0;
                    }
                    continue;
                }
                float _e369 = s_9;
                sp = _e369;
                float _e370 = s_9;
                float _e375 = s_9;
                s_9 = (_e370 + max((_e338 * 0.9), max((eps * 0.6), (_e375 * 0.005))));
            } else {
                int _e381 = phase;
                if ((_e381 == 1)) {
                    float _e384 = lo_2;
                    float _e385 = hi_2;
                    float m_21 = (0.5 * (_e384 + _e385));
                    float _e389 = eh;
                    if ((_e338 > _e389)) {
                        lo_2 = m_21;
                    } else {
                        hi_2 = m_21;
                    }
                    int _e391 = j_2;
                    j_2 = (_e391 + 1);
                    int _e394 = j_2;
                    if ((_e394 == 5)) {
                        float _e397 = hi_2;
                        s_9 = _e397;
                        dh = 0.0;
                        float _e399 = s_9;
                        p_39 = (ro_18 + (rd_20 * _e399));
                        vec3 _e402 = p_39;
                        float _e403 = hd_ne(_e402);
                        float _e404 = s_9;
                        e = max(_e403, (_e404 * px_a_3));
                        phase = 2;
                        j_2 = 0;
                    }
                } else {
                    int _e409 = phase;
                    if ((_e409 == 2)) {
                        vec3 _e412 = nacc;
                        vec3 _e413 = dk_1;
                        nacc = (_e412 + (_e413 * _e338));
                        int _e416 = j_2;
                        j_2 = (_e416 + 1);
                        int _e419 = j_2;
                        if ((_e419 == 4)) {
                            float _e422 = dh;
                            din = max(_e422, 0.0);
                            phase = 3;
                            j_2 = 0;
                        }
                    } else {
                        if ((_e338 > 0.0)) {
                            float _e429 = t_in;
                            if ((_e429 >= 0.0)) {
                                float _e432 = tr_4;
                                float _e434 = t_in;
                                tr_4 = max((_e432 - _e338), (_e434 + 0.3));
                                out_of_it = true;
                                break;
                            }
                            float _e439 = tr_4;
                            tr_4 = (_e439 + max((_e338 * 1.5), 0.4));
                        } else {
                            float _e445 = t_in;
                            if ((_e445 < 0.0)) {
                                float _e448 = tr_4;
                                t_in = _e448;
                            }
                            float _e449 = tr_4;
                            float _e456 = tr_4;
                            float _e457 = t_in;
                            tr_4 = (_e449 + max((-(_e338) * 1.2), ((1.5 * _e15.sc) + ((_e456 - _e457) * 0.5))));
                        }
                        int _e464 = j_2;
                        j_2 = (_e464 + 1);
                        int _e467 = j_2;
                        if ((_e467 == 4)) {
                            break;
                        }
                    }
                }
            }
        }
    }
    bool _e473 = hit_3;
    if (!(_e473)) {
        float _e475 = smin_t;
        float pxw_3 = max((_e475 * px_a_3), 0.05);
        float _e479 = dmin_1;
        float cov = (clamp((1.0 - (_e479 / pxw_3)), 0.0, 1.0) * _e15.k);
        float _e486 = dmin_1;
        if (!((_e486 > 30.0))) {
            local_108 = (cov <= 0.0);
        } else {
            local_108 = true;
        }
        bool _e495 = local_108;
        if (_e495) {
            HdHit _e496 = out_3;
            return _e496;
        }
        float _e498 = smin_t;
        out_3.t = _e498;
        float _e499 = smin_t;
        vec3 pe_2 = (ro_18 + (rd_20 * _e499));
        out_3.op = (cov * 0.6);
        float _e522 = out_3.op;
        out_3.c = (((vec3(0.3, 0.215, 0.205) * (((sunc_13 * 0.35) + (amb_13 * 0.7)) + (skyl_3 * 0.5))) * 0.7) * _e522);
        HdHit _e524 = out_3;
        return _e524;
    }
    vec3 _e525 = nacc;
    vec3 n_20 = normalize((_e525 + vec3(0.0, 1e-6, 0.0)));
    float _e534 = t_in;
    if ((_e534 >= 0.0)) {
        float _e537 = tr_4;
        float _e538 = t_in;
        bool _e543 = out_of_it;
        th_3 = ((_e537 - _e538) + (_e543 ? 0.0 : (40.0 * _e15.sc)));
    }
    vec3 _e547 = p_39;
    vec3 d0_ = (_e547 - _e15.p);
    vec3 lp_4 = (vec3((dot(d0_, _e15.ax) * _e15.side), dot(d0_, _e15.ay), dot(d0_, _e15.az)) / vec3(_e15.sc));
    vec3 ua = (_e15.sh - _e15.el);
    vec3 _e565 = p_39;
    float up_arm = clamp((dot((_e565 - _e15.el), ua) / max(dot(ua, ua), 1.0)), 0.0, 1.0);
    bool in_arm = (lp_4.z < -24.0);
    float _e587 = p_39.y;
    float fade_4 = max((smoothstep(0.0, 0.85, up_arm) * (in_arm ? 1.0 : 0.0)), smoothstep(570.0, 820.0, _e587));
    float _e595 = seed_v();
    vec2 q2_3 = ((lp_4.xz / vec2(30.0)) + (lp_4.y * vec2(0.011, 0.017)));
    float _e606 = s_9;
    float pxl = ((_e606 * px_a_3) / _e15.sc);
    float fine_2 = clamp((1.0 - (pxl * 2.5)), 0.0, 1.0);
    float _e624 = gnoise2_(((q2_3 * 7.0) + vec2(_e595, 0.0)));
    float _e632 = gnoise2_((q2_3 * 26.0));
    float _e642 = gnoise2_((q2_3 * 90.0));
    alb_2 = (((vec3(0.3, 0.215, 0.205) * (0.76 + (0.48 * _e624))) * (0.88 + (0.24 * _e632))) * (1.0 + ((0.1 * fine_2) * (_e642 - 0.5))));
    if (!(in_arm)) {
        vec3 _e653 = hd_crease(lp_4);
        float fold_1 = (((1.0 - smoothstep(0.03, (0.3 + pxl), _e653.x)) * clamp((-(_e653.y) * 2.0), 0.0, 1.0)) * clamp((1.0 - (pxl * 0.5)), 0.0, 1.0));
        float wk = ((((pow((0.5 + (0.5 * cos((_e653.x * 14.0)))), 5.0) * (1.0 - smoothstep(0.7, 1.4, _e653.x))) * clamp((_e653.y * 2.0), 0.0, 1.0)) * smoothstep(0.7, 0.97, _e653.z)) * clamp((1.0 - (pxl * 4.0)), 0.0, 1.0));
        vec2 pq = lp_4.xz;
        float _e713 = hd_seg2_(pq, vec2(-12.5, -0.5), vec2(3.0, 4.2));
        float _e720 = hd_seg2_(pq, vec2(11.5, -1.5), vec2(-7.5, -8.5));
        float _e728 = hd_seg2_(pq, vec2(10.5, -2.0), vec2(3.8, -9.5));
        float _e735 = hd_seg2_(pq, vec2(3.8, -9.5), vec2(2.0, -21.0));
        float pl_3 = min(min(_e713, _e720), min(_e728, _e735));
        float _e758 = hd_cv;
        float palm = (((((1.0 - smoothstep(0.05, (0.35 + pxl), pl_3)) * clamp(((-(dot(n_20, _e15.ay)) * 2.0) - 0.6), 0.0, 1.0)) * step(-11.0, lp_4.y)) * (1.0 - smoothstep(0.5, 0.9, _e758))) * clamp((1.0 - (pxl * 0.7)), 0.0, 1.0));
        vec3 _e771 = alb_2;
        alb_2 = (_e771 * (((1.0 - (0.3 * fold_1)) - (0.2 * wk)) - (0.22 * palm)));
        float _e783 = hd_nail(lp_4);
        nail = (_e783 * clamp((1.0 - pxl), 0.0, 1.0));
        vec3 _e788 = alb_2;
        vec3 _e789 = alb_2;
        float _e797 = nail;
        alb_2 = mix(_e788, ((_e789 * 1.2) + vec3(0.05, 0.035, 0.035)), (0.75 * _e797));
    }
    vec3 _e801 = p_39;
    float _e807 = hd_map((_e801 + ((n_20 * 2.4) * _e15.sc)));
    float ao_1 = mix(0.16, 1.0, pow(clamp((_e807 / (2.4 * _e15.sc)), 0.0, 1.0), 1.4));
    vec3 _e818 = p_39;
    float _e824 = hd_map((_e818 + ((n_20 * 6.0) * _e15.sc)));
    float ao2_ = mix(0.35, 1.0, clamp((_e824 / (6.0 * _e15.sc)), 0.0, 1.0));
    Ls = L_10;
    if (HD_CLAY) {
        vec3 cs_2 = normalize(cross(rd_20, vec3(0.0, 1.0, 0.0)));
        Ls = normalize((((-(rd_20) * 0.55) - (cs_2 * 0.62)) + (cross(cs_2, rd_20) * 0.56)));
    }
    st = (2.5 * _e15.sc);
    bool loop_init_49 = true;
    while(true) {
        if (!loop_init_49) {
            int _e889 = k_36;
            k_36 = (_e889 + 1);
        }
        loop_init_49 = false;
        int _e860 = k_36;
        if ((_e860 < HD_SHADOW)) {
        } else {
            break;
        }
        {
            vec3 _e863 = p_39;
            vec3 _e869 = Ls;
            float _e870 = st;
            float _e873 = hd_map(((_e863 + ((n_20 * 1.2) * _e15.sc)) + (_e869 * _e870)));
            float _e874 = shd;
            float _e875 = st;
            shd = min(_e874, clamp(((_e873 / (0.07 * _e875)) + 0.35), 0.0, 1.0));
            float _e883 = st;
            st = (_e883 + max(_e873, (0.8 * _e15.sc)));
        }
    }
    if (true) {
        vec2 vq = vec2(((lp_4.x + (0.5 * lp_4.y)) / 7.0), (lp_4.z / 30.0));
        float _e909 = gnoise2_((vq + vec2(_e595, 3.0)));
        float _e917 = gnoise2_(((vq * 2.3) + vec2(7.0, _e595)));
        float vn = abs(((_e909 - 0.5) + (0.3 * (_e917 - 0.5))));
        float _e935 = gnoise2_(((vq * 0.7) + vec2(11.0, _e595)));
        float vm = (((1.0 - smoothstep(10.0, 22.0, lp_4.z)) * smoothstep(0.22, 0.55, _e935)) * clamp((0.9 + dot(n_20, _e15.ay)), 0.0, 1.0));
        float vein_1 = (((1.0 - smoothstep(0.0, ((0.006 + (0.05 * vm)) + (pxl * 0.02)), vn)) * clamp((1.0 - (pxl * 0.3)), 0.0, 1.0)) * vm);
        float _e989 = gnoise2_((vec2(((lp_4.x / 9.0) + (lp_4.y / 14.0)), (lp_4.z / 16.0)) + vec2((_e595 * 1.7), 5.0)));
        float pt = smoothstep((0.48 - (0.14 * clamp((-(lp_4.z) / 60.0), 0.0, 1.0))), 0.8, _e989);
        dmi = clamp((((0.6 * vein_1) + ((0.55 * (1.0 - smoothstep(0.0, (0.2 + (pxl * 0.03)), vn))) * vm)) + (0.6 * pt)), 0.0, 1.0);
        vec3 _e1010 = alb_2;
        alb_2 = mix(_e1010, vec3(0.035, 0.03, 0.075), (0.78000003 * vein_1));
    }
    float _e1023 = gnoise2_(((q2_3 * 60.0) + vec2(3.0, _e595)));
    float _e1033 = gnoise2_(((q2_3 * 60.0) + vec2(_e595, 7.0)));
    vec3 bmp = (((_e1023 - 0.5) * _e15.ax) + ((_e1033 - 0.5) * _e15.az));
    float _e1042 = nail;
    vec3 nb_3 = normalize((n_20 + (((bmp * 0.1) * fine_2) * (1.0 - _e1042))));
    vec3 hv_2 = normalize((L_10 - rd_20));
    float _e1056 = shd;
    float wrap = (clamp(((dot(nb_3, L_10) * 0.92) + 0.08), 0.0, 1.0) * _e1056);
    vec3 _e1058 = alb_2;
    c_23 = (_e1058 * (((sunc_13 * wrap) * (0.4 + (0.6 * ao_1))) + (((((amb_13 * 0.7) + (skyl_3 * 0.5)) * (0.55 + (0.45 * nb_3.y))) * ao_1) * ao2_)));
    vec3 _e1080 = c_23;
    vec3 _e1081 = alb_2;
    float _e1088 = th_3;
    c_23 = (_e1080 + (((((_e1081 * vec3(1.0, 0.3, 0.2)) * sunc_13) * exp((-(_e1088) / (1.4 * _e15.sc)))) * clamp((0.3 - dot(n_20, L_10)), 0.0, 1.0)) * 0.3));
    vec3 _e1104 = c_23;
    float _e1112 = nail;
    float _e1119 = shd;
    c_23 = ((_e1104 + (((((sunc_13 * pow(clamp(dot(nb_3, hv_2), 0.0, 1.0), 34.0)) * 0.2) * (1.0 + (2.0 * _e1112))) * ao_1) * _e1119)) + ((((skyl_3 * pow((1.0 - clamp(-(dot(nb_3, rd_20)), 0.0, 1.0)), 4.0)) * 0.12) * ao_1) * ao2_));
    if (true) {
        float ndv = clamp(-(dot(n_20, rd_20)), 0.0, 1.0);
        float shade_1 = (1.0 - smoothstep(-0.3, 0.45, dot(n_20, L_10)));
        float _e1147 = th_3;
        float thick = (1.0 - exp((-(_e1147) / (14.0 * _e15.sc))));
        float _e1172 = dmi;
        float dark_1 = clamp((HD_DM * (((((1.15 * shade_1) + (1.3 * (1.0 - ao_1))) + (0.6 * (1.0 - ao2_))) + (0.3 * thick)) + (1.1 * _e1172))), 0.0, 1.0);
        float glow_1 = (0.25 + (0.75 * clamp(length((skyl_3 + (sunc_13 * 0.3))), 0.0, 1.0)));
        dkm = dark_1;
        vec3 _e1187 = c_23;
        c_23 = mix((_e1187 * 0.90999997), (vec3(0.008, 0.007, 0.018) * glow_1), (0.95 * dark_1));
        vec3 vl = vec3((dot(rd_20, _e15.ax) * _e15.side), dot(rd_20, _e15.ay), dot(rd_20, _e15.az));
        vec3 q0_ = (lp_4 + (vl * 4.0));
        float _e1222 = gnoise2_(((q0_.xz / vec2(14.0)) + vec2(((q0_.y * 0.07) + (t_41 * 0.012)), _e595)));
        float _e1235 = gnoise2_(((q0_.zy / vec2(9.0)) + vec2(_e595, ((q0_.x * 0.08) - (t_41 * 0.009)))));
        float neb = (_e1222 * _e1235);
        deep = ((vec3(0.05, 0.032, 0.14) * smoothstep(0.15, 0.6, neb)) * 0.12);
        float mr = clamp((0.1 + (pxl * 0.45)), 0.1, 0.4);
        float mk = (0.01 / (mr * mr));
        vec3 drift = (vec3(0.013, 0.021, -0.017) * t_41);
        vec3 _e1263 = deep;
        float _e1277 = hd_mote(((((lp_4 + (vl * 2.2)) / vec3(2.3)) + drift) + vec3(_e595)), mr);
        deep = (_e1263 + (((vec3(0.5, 0.65, 1.0) * _e1277) * mk) * 0.7));
        vec3 _e1283 = deep;
        float _e1300 = hd_mote(((((lp_4 + (vl * 6.0)) / vec3(3.4)) - drift.zxy) + vec3((_e595 * 3.0))), mr);
        deep = (_e1283 + (((vec3(0.7, 0.55, 1.0) * _e1300) * mk) * 0.4));
        vec3 _e1306 = c_23;
        vec3 _e1307 = deep;
        c_23 = (_e1306 + ((((_e1307 * dark_1) * dark_1) * (0.3 + (0.7 * ndv))) * glow_1));
        vec3 _e1317 = c_23;
        c_23 = (_e1317 + (((vec3(0.45, 0.62, 1.0) * pow((1.0 - ndv), 3.0)) * (0.09 + (0.5 * dark_1))) * glow_1));
    }
    if (HD_CLAY) {
        vec3 _e1337 = Ls;
        float _e1340 = shd;
        vec3 _e1357 = Ls;
        float _e1365 = shd;
        c_23 = ((vec3(0.62) * (((clamp(dot(n_20, _e1337), 0.0, 1.0) * _e1340) * 1.05) + (((0.16 * ao_1) * ao2_) * (0.6 + (0.4 * n_20.y))))) + ((vec3(0.25) * pow(clamp(dot(n_20, normalize((_e1357 - rd_20))), 0.0, 1.0), 40.0)) * _e1365));
        float _e1369 = s_9;
        out_3.t = _e1369;
        out_3.op = _e15.k;
        vec3 _e1373 = c_23;
        float _e1375 = out_3.op;
        out_3.c = (_e1373 * _e1375);
        HdHit _e1377 = out_3;
        return _e1377;
    }
    op_2 = (1.0 - smoothstep(0.6, 1.0, fade_4));
    vec3 _e1383 = c_23;
    c_23 = (_e1383 * mix(1.0, 0.04, smoothstep(0.0, 0.8, fade_4)));
    float _e1392 = s_9;
    out_3.t = _e1392;
    float _e1394 = op_2;
    out_3.op = (_e1394 * _e15.k);
    float _e1397 = s_9;
    float hz = (1.0 - exp((-(_e1397) / 2600.0)));
    vec3 _e1405 = c_23;
    float _e1410 = dkm;
    float _e1418 = out_3.op;
    out_3.c = (mix(_e1405, (skyl_3 * 0.9), ((hz * 0.55) * (1.0 - (0.75 * _e1410)))) * _e1418);
    HdHit _e1420 = out_3;
    return _e1420;
}

float hd_land(vec2 xz) {
    vec2 f_23 = clamp(((xz / vec2(16.0)) + vec2(23.5)), vec2(0.0), vec2(46.999));
    uvec2 i_75 = uvec2(floor(f_23));
    vec2 u_31 = (f_23 - floor(f_23));
    uint b_50 = ((3112u + (i_75.y * 48u)) + i_75.x);
    float _e23 = sb_w(b_50);
    float _e26 = sb_w((b_50 + 1u));
    float _e31 = sb_w((b_50 + 48u));
    float _e34 = sb_w((b_50 + 49u));
    return mix(mix(_e23, _e26, u_31.x), mix(_e31, _e34, u_31.x), u_31.y);
}

float hd_dome(vec3 p_40) {
    float hmax = 0.0;
    uint c_24 = 0u;
    vec3 b_51 = floor((p_40 - vec3(0.5)));
    bool loop_init_50 = true;
    while(true) {
        if (!loop_init_50) {
            uint _e83 = c_24;
            c_24 = (_e83 + 1u);
        }
        loop_init_50 = false;
        uint _e9 = c_24;
        if ((_e9 < 8u)) {
        } else {
            break;
        }
        {
            uint _e12 = c_24;
            uint _e16 = c_24;
            uint _e22 = c_24;
            vec3 cell_9 = (b_51 + vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u))));
            uvec3 q_37 = uvec3(ivec3(cell_9));
            uint _e35 = pcg((q_37.z + 119u));
            uint _e37 = pcg((q_37.y ^ _e35));
            uint _e39 = pcg((q_37.x ^ _e37));
            vec3 jit_2 = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz_3 = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_17 = ((cell_9 + jit_2) - p_40);
            float _e71 = hmax;
            hmax = max(_e71, (sz_3 * sqrt(clamp((1.0 - ((dot(e_17, e_17) * 1.7) / (sz_3 * sz_3))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

HdDustK hd_dust_k(float t_42) {
    float a_49 = ((t_42 - HD_PRESS) - 0.02);
    float rc_2 = ((56.0 + (48.0 * (1.0 - exp((-(a_49) / 1.5))))) + (3.0 * a_49));
    float hc_2 = ((18.0 + (32.0 * (1.0 - exp((-(a_49) / 0.8))))) + (3.5 * a_49));
    float th_6 = ((18.0 + (14.0 * (1.0 - exp((-(a_49) / 1.6))))) + (1.5 * a_49));
    float rf_1 = (70.0 + (450.0 * (1.0 - exp((-(a_49) / 2.6)))));
    float hf = ((12.0 + (60.0 * exp((-(a_49) / 2.6)))) * smoothstep(0.0, 0.35, a_49));
    float fade_5 = (smoothstep(0.0, 0.12, a_49) * (1.0 - smoothstep(4.5, 12.5, a_49)));
    float _e76 = sb_w(HD);
    float _e78 = sb_w(24577u);
    float _e81 = sb_w(24581u);
    return HdDustK(vec2(_e76, _e78), _e81, a_49, rc_2, hc_2, th_6, rf_1, hf, fade_5);
}

vec2 hd_dust_at(vec3 p_41, HdDustK k_37, float gl, bool fine) {
    float den = 0.0;
    float dp = 0.0;
    float sd_1 = 0.0;
    bool local_109 = false;
    bool local_110 = false;
    float b_19 = 0.45;
    vec2 q_38 = (p_41.xz - k_37.s);
    float r_25 = length(q_38);
    float h_14 = (p_41.y - gl);
    if ((h_14 < -3.0)) {
        return vec2(0.0);
    }
    float ang_11 = atan(q_38.y, q_38.x);
    float roll_1 = (k_37.a * 0.8);
    vec2 tc_5 = vec2((r_25 - k_37.rc), (((p_41.y - k_37.g) - k_37.hc) * 0.8));
    float dt_7 = length(tc_5);
    if ((dt_7 < (k_37.th + 34.0))) {
        vec2 tr_9 = vec2(((tc_5.x * cos(roll_1)) + (tc_5.y * sin(roll_1))), ((tc_5.y * cos(roll_1)) - (tc_5.x * sin(roll_1))));
        vec3 dq_4 = ((vec3((ang_11 * k_37.rc), tr_9.x, tr_9.y) / vec3((19.0 + (3.0 * min(k_37.a, 3.0))))) + vec3(0.0, 0.0, (-0.3 * k_37.a)));
        float _e79 = gnoise2_(vec2((ang_11 * 2.4), 3.1));
        float jet = (_e79 - 0.5);
        float _e94 = hd_dome(dq_4);
        sd_1 = (((dt_7 - (k_37.th * (1.0 + ((0.5 * jet) * smoothstep(-10.0, 30.0, tc_5.y))))) - (24.0 * (_e94 - 0.45))) + (5.0 * max((k_37.a - 2.0), 0.0)));
        if (fine) {
            float _e111 = sd_1;
            local_109 = (_e111 < 8.0);
        } else {
            local_109 = false;
        }
        bool _e115 = local_109;
        if (_e115) {
            float _e116 = sd_1;
            float _e124 = hd_dome(((dq_4 * 2.6) + vec3(5.1, 2.3, 7.7)));
            sd_1 = (_e116 - (7.0 * (_e124 - 0.45)));
        }
        float _e130 = sd_1;
        den = ((((smoothstep(2.0, -3.0, _e130) * 0.16) * (1.0 - (0.5 * smoothstep(20.0, 140.0, h_14)))) * exp((-(k_37.a) / 5.5))) * smoothstep(0.3, 0.75, (r_25 / k_37.rc)));
        float _e156 = sd_1;
        dp = max(-(_e156), 0.0);
    }
    float _e168 = gnoise2_(vec2(((ang_11 * 2.6) + 1.7), (0.3 * k_37.a)));
    float lobe = (_e168 - 0.5);
    float _e180 = gnoise3_(((p_41 * 0.025) + vec3(0.0, (-0.25 * k_37.a), 9.0)));
    float H_4 = ((k_37.hf * (0.55 + (0.9 * _e180))) * (1.0 + (0.7 * lobe)));
    float sb_1 = (((k_37.rf * (1.0 + (0.13 * lobe))) - r_25) + (0.15 * min(h_14, H_4)));
    if ((sb_1 > -40.0)) {
        local_110 = (r_25 > 40.0);
    } else {
        local_110 = false;
    }
    bool _e210 = local_110;
    if (_e210) {
        if (fine) {
            float ro2_ = (k_37.a * 0.55);
            vec2 c_55 = vec2((sb_1 - (0.55 * H_4)), (h_14 - (0.45 * H_4)));
            vec2 tq_2 = vec2(((c_55.x * cos(ro2_)) - (c_55.y * sin(ro2_))), ((c_55.x * sin(ro2_)) + (c_55.y * cos(ro2_))));
            float _e247 = hd_dome((vec3((ang_11 * r_25), tq_2) / vec3((10.0 + (0.25 * k_37.hf)))));
            b_19 = _e247;
        }
        float eh_1 = ((0.55 * H_4) - length(vec2((sb_1 - (0.55 * H_4)), (h_14 - (0.45 * H_4)))));
        float eb = min((((0.7 * H_4) * mix(1.0, 0.55, smoothstep(H_4, (3.5 * H_4), sb_1))) - h_14), (sb_1 - (0.55 * H_4)));
        float _e276 = b_19;
        float e_18 = (max(eh_1, eb) + ((0.4 * H_4) * (_e276 - 0.45)));
        float body = ((((0.18 * exp((-(k_37.a) / 5.0))) * (1.0 - (0.8 * smoothstep(100.0, 420.0, r_25)))) * exp((-(max((sb_1 - (1.3 * H_4)), 0.0)) / ((0.5 * H_4) + 8.0)))) + (0.0035 * smoothstep(0.3, 0.7, _e180)));
        float w_24 = (smoothstep(-4.0, 5.0, e_18) * body);
        float _e319 = den;
        den = (_e319 + w_24);
        float _e321 = dp;
        float _e324 = den;
        dp = ((w_24 > (_e324 - w_24)) ? max(e_18, 0.0) : _e321);
    }
    float _e328 = den;
    float _e331 = dp;
    return vec2((_e328 * k_37.fade), _e331);
}

vec4 hd_dust(vec3 ro_19, vec3 rd_21, float far_10, float t_43, vec2 px_6, vec3 sunc_14, vec3 amb_14, vec3 L_11) {
    bool local_111 = false;
    bool local_112 = false;
    vec3 acc_6 = vec3(0.0);
    float tr_5 = 1.0;
    float dt_1 = 0.0;
    float s_10 = 0.0;
    int m_12 = 0;
    bool local_113 = false;
    float _e9 = sb_w(24582u);
    if (!((_e9 < 1.0))) {
        local_111 = (t_43 < HD_PRESS);
    } else {
        local_111 = true;
    }
    bool _e18 = local_111;
    if (!(_e18)) {
        local_112 = (t_43 > 51.5);
    } else {
        local_112 = true;
    }
    bool _e25 = local_112;
    if (_e25) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    HdDustK _e31 = hd_dust_k(t_43);
    float R_4 = max(((_e31.rf * 1.15) + 40.0), ((_e31.rc + _e31.th) + 60.0));
    vec3 lo_9 = vec3((_e31.s.x - R_4), (_e31.g - 50.0), (_e31.s.y - R_4));
    vec3 hi_7 = vec3((_e31.s.x + R_4), (((_e31.g + _e31.hc) + _e31.th) + 70.0), (_e31.s.y + R_4));
    vec3 inv_7 = (vec3(1.0) / mix(rd_21, vec3(1e-6), lessThan(abs(rd_21), vec3(1e-6))));
    vec3 ta_7 = ((lo_9 - ro_19) * inv_7);
    vec3 tb_7 = ((hi_7 - ro_19) * inv_7);
    float t0_11 = max(max(max(min(ta_7.x, tb_7.x), min(ta_7.y, tb_7.y)), min(ta_7.z, tb_7.z)), 0.0);
    float t1_9 = min(min(min(max(ta_7.x, tb_7.x), max(ta_7.y, tb_7.y)), max(ta_7.z, tb_7.z)), far_10);
    if ((t1_9 <= t0_11)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float dt0_1 = clamp(((t1_9 - t0_11) / 44.0), 1.8, 6.5);
    dt_1 = dt0_1;
    float _e124 = dt_1;
    float _e125 = ign(px_6);
    s_10 = (t0_11 + (_e124 * _e125));
    bool loop_init_51 = true;
    while(true) {
        if (!loop_init_51) {
            int _e255 = m_12;
            m_12 = (_e255 + 1);
        }
        loop_init_51 = false;
        int _e131 = m_12;
        if ((_e131 < 56)) {
        } else {
            break;
        }
        {
            float _e134 = s_10;
            if (!((_e134 > t1_9))) {
                float _e139 = tr_5;
                local_113 = (_e139 < 0.02);
            } else {
                local_113 = true;
            }
            bool _e143 = local_113;
            if (_e143) {
                break;
            }
            float _e144 = s_10;
            vec3 p_54 = (ro_19 + (rd_21 * _e144));
            float _e148 = hd_land(p_54.xz);
            float _e149 = s_10;
            vec2 _e152 = hd_dust_at(p_54, _e31, _e148, (_e149 < 700.0));
            float _e154 = s_10;
            float den_7 = (_e152.x * (0.3 + (0.7 * smoothstep(0.0, 30.0, _e154))));
            float _e163 = dt_1;
            dt_1 = ((den_7 > 0.002) ? dt0_1 : min((_e163 * 1.4), (dt0_1 * 2.0)));
            if ((den_7 > 0.002)) {
                vec2 _e178 = hd_dust_at((p_54 + (L_11 * 16.0)), _e31, _e148, false);
                float sh_3 = exp((-(_e178.x) * 18.0));
                float hy_3 = clamp(((p_54.y - _e148) / 70.0), 0.0, 1.0);
                float _e192 = gnoise2_((p_54.xz * 0.02));
                vec3 base_3 = mix(mix(vec3(0.12, 0.1, 0.085), vec3(0.36, 0.31, 0.25), hy_3), mix(vec3(0.1, 0.095, 0.09), vec3(0.37, 0.35, 0.33), hy_3), _e192);
                float fold_2 = exp((-(_e152.y) / 14.0));
                vec3 lit_5 = (base_3 * (((sunc_14 * (0.16 + (0.84 * sh_3))) * (0.45 + (0.55 * fold_2))) + ((amb_14 * (0.4 + (0.3 * hy_3))) * (0.7 + (0.3 * fold_2)))));
                float _e240 = dt_1;
                float ab_5 = exp((-(den_7) * _e240));
                vec3 _e243 = acc_6;
                float _e244 = tr_5;
                acc_6 = (_e243 + ((_e244 * (1.0 - ab_5)) * lit_5));
                float _e250 = tr_5;
                tr_5 = (_e250 * ab_5);
            }
            float _e252 = s_10;
            float _e253 = dt_1;
            s_10 = (_e252 + _e253);
        }
    }
    vec3 _e258 = acc_6;
    float _e259 = tr_5;
    return vec4(_e258, _e259);
}

vec4 hd_shock(vec3 ro_20, vec3 rd_22, float far_11, float t_44, vec2 px_7, float hide, vec3 sunc_15, vec3 amb_15) {
    vec3 acc_7 = vec3(0.0);
    float tr_6 = 1.0;
    bool local_114 = false;
    bool local_115 = false;
    int sg_1 = 0;
    bool local_116 = false;
    int m_13 = 0;
    bool local_117 = false;
    bool local_118 = false;
    bool local_119 = false;
    bool local_120 = false;
    float a_50 = (t_44 - HD_PRESS);
    float _e16 = sb_w(24582u);
    if (!((_e16 < 1.0))) {
        local_114 = (a_50 < 0.0);
    } else {
        local_114 = true;
    }
    bool _e25 = local_114;
    if (!(_e25)) {
        local_115 = (a_50 > 6.0);
    } else {
        local_115 = true;
    }
    bool _e32 = local_115;
    if (_e32) {
        vec3 _e33 = acc_7;
        float _e34 = tr_6;
        return vec4(_e33, _e34);
    }
    float _e37 = sb_w(HD);
    float _e39 = sb_w(24581u);
    float _e41 = sb_w(24577u);
    vec3 f_24 = vec3(_e37, _e39, _e41);
    vec3 o_18 = (ro_20 - f_24);
    float rs_5 = ((343.0 * a_50) + (30.0 * (1.0 - exp((-(a_50) / 0.08)))));
    float k_48 = (smoothstep(0.0, 0.04, a_50) * exp((-(a_50) / 1.7)));
    float rc_3 = length(o_18.xz);
    float A2_ = max(dot(rd_22.xz, rd_22.xz), 1e-6);
    float B2_ = dot(o_18.xz, rd_22.xz);
    float Ro = ((rs_5 * 1.05) + 8.0);
    float dout = ((B2_ * B2_) - (A2_ * ((rc_3 * rc_3) - (Ro * Ro))));
    float ri_1 = max((rs_5 - 45.0), 0.0);
    float si = sqrt(max(((B2_ * B2_) - (A2_ * ((rc_3 * rc_3) - (ri_1 * ri_1)))), 0.0));
    float ry_1 = ((abs(rd_22.y) < 1e-6) ? 1e-6 : rd_22.y);
    float ya_1 = ((-40.0 - o_18.y) / ry_1);
    float yb_1 = ((70.0 - o_18.y) / ry_1);
    float _e111 = ign(px_7);
    bool loop_init_52 = true;
    while(true) {
        if (!loop_init_52) {
            int _e356 = sg_1;
            sg_1 = (_e356 + 1);
        }
        loop_init_52 = false;
        int _e114 = sg_1;
        if ((_e114 < 2)) {
            local_116 = (dout > 0.0);
        } else {
            local_116 = false;
        }
        bool _e122 = local_116;
        if (_e122) {
        } else {
            break;
        }
        {
            int _e124 = sg_1;
            float sq_3 = (sqrt(dout) * ((_e124 == 1) ? 1.0 : -1.0));
            int _e135 = sg_1;
            float sa = max(max((((_e135 == 0) ? (-(B2_) + sq_3) : (-(B2_) + si)) / A2_), min(ya_1, yb_1)), 0.0);
            int _e148 = sg_1;
            float sb_2 = min(min((((_e148 == 1) ? (-(B2_) + sq_3) : (-(B2_) - si)) / A2_), max(ya_1, yb_1)), far_11);
            float dt_8 = ((sb_2 - sa) / 6.0);
            m_13 = 0;
            bool loop_init_53 = true;
            while(true) {
                if (!loop_init_53) {
                    int _e353 = m_13;
                    m_13 = (_e353 + 1);
                }
                loop_init_53 = false;
                int _e161 = m_13;
                if ((_e161 < 6)) {
                    local_117 = (sb_2 > sa);
                } else {
                    local_117 = false;
                }
                bool _e168 = local_117;
                if (_e168) {
                    float _e171 = tr_6;
                    local_118 = (_e171 > 0.03);
                } else {
                    local_118 = false;
                }
                bool _e175 = local_118;
                if (_e175) {
                } else {
                    break;
                }
                {
                    int _e176 = m_13;
                    vec3 p_55 = (o_18 + (rd_22 * (sa + (dt_8 * (float(_e176) + _e111)))));
                    float r_26 = length(p_55.xz);
                    float _e191 = hd_land((p_55.xz + f_24.xz));
                    float h_15 = ((p_55.y + f_24.y) - _e191);
                    float _e200 = gnoise2_(((p_55.xz * (3.5 / r_26)) + vec2(1.3)));
                    float x0_3 = ((rs_5 * (1.0 + (0.1 * (_e200 - 0.5)))) - r_26);
                    if (!((h_15 > 50.0))) {
                        local_119 = (x0_3 < -9.0);
                    } else {
                        local_119 = true;
                    }
                    bool _e217 = local_119;
                    if (!(_e217)) {
                        local_120 = (x0_3 > 60.0);
                    } else {
                        local_120 = true;
                    }
                    bool _e224 = local_120;
                    if (_e224) {
                        continue;
                    }
                    float _e236 = gnoise3_(((p_55 * vec3(0.07, 0.14, 0.07)) + vec3(0.0, (-1.5 * a_50), 3.0)));
                    float x_19 = (x0_3 + (12.0 * (_e236 - 0.5)));
                    float _e250 = gnoise2_(((p_55.xz / vec2(25.0)) + vec2((0.8 * a_50))));
                    float top_4 = ((9.0 + (30.0 * exp((-(a_50) / 1.3)))) * (0.3 + (1.4 * _e250)));
                    float den_8 = ((((((((0.9 * k_48) * smoothstep(-3.0, 1.0, x_19)) * exp((-(max(x_19, 0.0)) / (12.0 + (0.05 * r_26))))) * smoothstep(top_4, (0.3 * top_4), h_15)) * smoothstep(-3.0, 0.0, h_15)) * clamp((((1.6 * _e236) + (0.5 * _e250)) - 0.2), 0.0, 1.0)) * smoothstep(0.1, 0.5, (_e200 + (0.3 * _e250)))) * smoothstep(40.0, 90.0, r_26));
                    int _e313 = sg_1;
                    float al_3 = ((1.0 - exp((-(den_8) * dt_8))) * ((_e313 == 0) ? 1.0 : hide));
                    float hy_4 = clamp((((0.7 * h_15) / top_4) + (0.3 * _e236)), 0.0, 1.0);
                    vec3 _e326 = acc_7;
                    float _e327 = tr_6;
                    acc_7 = (_e326 + (((_e327 * al_3) * mix(vec3(0.16, 0.14, 0.12), vec3(0.56, 0.5, 0.42), hy_4)) * ((sunc_15 * (0.5 + (0.4 * hy_4))) + (amb_15 * 0.75))));
                    float _e349 = tr_6;
                    tr_6 = (_e349 * (1.0 - al_3));
                }
            }
        }
    }
    float tau_2 = (a_50 - (max((rc_3 - 30.0), 0.0) / 343.0));
    float _e383 = hd_land(ro_20.xz);
    float E = (((((0.6 * smoothstep(-0.05, 0.05, tau_2)) * exp((-(max(tau_2, 0.0)) / 0.8))) * k_48) * smoothstep(40.0, 8.0, ((o_18.y + f_24.y) - _e383))) * smoothstep(60.0, 120.0, rc_3));
    vec3 _e393 = acc_7;
    float _e394 = tr_6;
    acc_7 = (_e393 + (((_e394 * E) * vec3(0.5, 0.46, 0.4)) * ((sunc_15 * 0.6) + (amb_15 * 0.8))));
    float _e408 = tr_6;
    tr_6 = (_e408 * (1.0 - E));
    vec3 _e412 = acc_7;
    float _e413 = tr_6;
    return vec4(_e412, _e413);
}

vec3 hd_over(vec3 behind, HdHit h_3) {
    return ((behind * (1.0 - h_3.op)) + h_3.c);
}

vec3 hd_lens(vec3 col_4, vec3 ro_21, float t_45, vec2 pxy, vec3 lit) {
    bool local_121 = false;
    bool local_122 = false;
    float keep = 1.0;
    float shine = 0.0;
    uint i_52 = 0u;
    bool local_123 = false;
    uint j_3 = 0u;
    bool local_124 = false;
    float a_51 = (t_45 - HD_PRESS);
    float _e9 = sb_w(HD);
    float _e11 = sb_w(24577u);
    float rc_4 = length((ro_21.xz - vec2(_e9, _e11)));
    float tau_3 = (a_51 - (max((rc_4 - 30.0), 0.0) / 343.0));
    float _e24 = hd_land(ro_21.xz);
    float vis = ((smoothstep(40.0, 8.0, (ro_21.y - _e24)) * smoothstep(1400.0, 500.0, rc_4)) * smoothstep(60.0, 140.0, rc_4));
    float _e38 = sb_w(24582u);
    if (!((_e38 < 1.0))) {
        local_121 = (vis <= 0.0);
    } else {
        local_121 = true;
    }
    bool _e47 = local_121;
    if (!(_e47)) {
        local_122 = (tau_3 < 0.2);
    } else {
        local_122 = true;
    }
    bool _e54 = local_122;
    if (_e54) {
        return col_4;
    }
    vec4 _e57 = _group_0_binding_4_fs.resolution;
    vec2 res = _e57.xy;
    float _e59 = seed_v();
    uint s_29 = uint(_e59);
    bool loop_init_54 = true;
    while(true) {
        if (!loop_init_54) {
            uint _e311 = i_52;
            i_52 = (_e311 + 1u);
        }
        loop_init_54 = false;
        uint _e67 = i_52;
        if ((_e67 < 14u)) {
        } else {
            break;
        }
        {
            uint _e72 = i_52;
            float _e74 = mh(_e72, s_29, 976u);
            float age_2 = ((tau_3 - 0.25) - (1.4 * _e74));
            uint _e78 = i_52;
            float _e80 = mh(_e78, s_29, 977u);
            uint _e85 = i_52;
            float _e87 = mh(_e85, s_29, 978u);
            vec2 c_56 = (vec2((0.03 + (0.94 * _e80)), (0.02 + (0.4 * pow(_e87, 1.3)))) * res);
            uint _e96 = i_52;
            float _e98 = mh(_e96, s_29, 979u);
            float r_27 = ((0.011 + (0.026 * pow(_e98, 0.8))) * res.y);
            vec2 d0_1 = (pxy - c_56);
            if (!((age_2 <= 0.0))) {
                local_123 = (dot(d0_1, d0_1) > ((16.0 * r_27) * r_27));
            } else {
                local_123 = true;
            }
            bool _e119 = local_123;
            if (_e119) {
                continue;
            }
            uint _e123 = i_52;
            float _e125 = mh(_e123, s_29, 980u);
            float life = (smoothstep(0.0, 0.08, age_2) * (1.0 - smoothstep(5.0, 10.0, (age_2 + (3.0 * _e125)))));
            j_3 = 0u;
            bool loop_init_55 = true;
            while(true) {
                if (!loop_init_55) {
                    uint _e308 = j_3;
                    j_3 = (_e308 + 1u);
                }
                loop_init_55 = false;
                uint _e137 = j_3;
                if ((_e137 < 4u)) {
                } else {
                    break;
                }
                {
                    uint _e140 = i_52;
                    uint _e143 = j_3;
                    uint k2_ = ((_e140 * 7u) + _e143);
                    uint _e145 = j_3;
                    if ((_e145 > 0u)) {
                        float _e151 = mh(k2_, s_29, 992u);
                        local_124 = (_e151 > 0.3);
                    } else {
                        local_124 = false;
                    }
                    bool _e155 = local_124;
                    if (_e155) {
                        continue;
                    }
                    float _e157 = mh(k2_, s_29, 993u);
                    uint _e163 = j_3;
                    float rj = ((_e163 == 0u) ? r_27 : (r_27 * (0.22 + (0.3 * _e157))));
                    float _e169 = mh(k2_, s_29, 994u);
                    float ang_12 = (TAU * _e169);
                    float _e176 = mh(k2_, s_29, 995u);
                    uint _e183 = j_3;
                    vec2 dj = (pxy - ((_e183 == 0u) ? c_56 : (c_56 + ((vec2(cos(ang_12), sin(ang_12)) * r_27) * (1.4 + (0.9 * _e176))))));
                    float _e190 = mh(k2_, s_29, 996u);
                    float rot_1 = (TAU * _e190);
                    float _e203 = mh(k2_, s_29, 997u);
                    float stretch_1 = (1.0 + ((mix(0.4, 0.06, smoothstep(0.012, 0.03, (rj / res.y))) * 2.0) * _e203));
                    vec2 e_19 = vec2((((dj.x * cos(rot_1)) + (dj.y * sin(rot_1))) / stretch_1), ((dj.y * cos(rot_1)) - (dj.x * sin(rot_1))));
                    float th_7 = atan(e_19.y, e_19.x);
                    float _e228 = mh(k2_, s_29, 998u);
                    float ph_2 = (TAU * _e228);
                    float q_39 = ((length(e_19) / rj) * ((1.0 + (0.05 * sin(((3.0 * th_7) + ph_2)))) + (0.035 * sin(((5.0 * th_7) - (2.0 * ph_2))))));
                    if ((q_39 >= 1.4)) {
                        continue;
                    }
                    float body_1 = (1.0 - smoothstep(0.3, 1.38, q_39));
                    float _e258 = mh(k2_, s_29, 999u);
                    uint _e265 = j_3;
                    float op_3 = (((0.14 + (0.34 * pow(_e258, 0.7))) * ((_e265 == 0u) ? 1.0 : 0.85)) * life);
                    float _e273 = keep;
                    float _e289 = gnoise3_(vec3((e_19 / vec2((0.8 * rj))), float((k2_ % 97u))));
                    keep = (_e273 * (1.0 - (((body_1 * mix(0.9, 1.15, smoothstep(0.1, 0.8, q_39))) * (0.94 + (0.12 * _e289))) * op_3)));
                    float _e299 = shine;
                    shine = (_e299 + ((body_1 * smoothstep(0.3, -0.9, (dj.y / rj))) * op_3));
                }
            }
        }
    }
    float _e314 = keep;
    float _e325 = shine;
    return ((col_4 * mix(1.0, _e314, vis)) + ((((vec3(0.42, 0.38, 0.33) * lit) * 0.4) * min(_e325, 1.0)) * vis));
}

SbOut skybreak(StageIn in_1, uint stage, vec4 up, vec2 up_e) {
    vec2 uv_8 = vec2(0.0);
    float d_11 = 0.0;
    vec3 col_5 = vec3(0.0);
    vec3 skyl_4 = vec3(0.0);
    float nsk = 1.0;
    int s_11 = 0;
    float near_t = 0.0;
    HdHit hd = HdHit(1000000000.0, 0.0, vec3(0.0));
    bool local_125 = false;
    vec3 pane_c = vec3(0.0);
    bool pane_hit = false;
    float dust_far = 0.0;
    bool local_126 = false;
    int i_53 = 0;
    bool local_127 = false;
    bool local_128 = false;
    bool local_129 = false;
    vec3 ln = vec3(0.0);
    float best_4 = 0.0;
    int k_38 = 0;
    vec3 c_25 = vec3(0.0);
    bool local_130 = false;
    bool local_131 = false;
    bool local_132 = false;
    bool local_133 = false;
    float tt_1 = 0.0;
    vec3 cell_4 = vec3(0.0);
    vec3 tmax = vec3(0.0);
    int face_2 = 0;
    bool found = false;
    int m_14 = 0;
    bool local_134 = false;
    bool local_135 = false;
    bool local_136 = false;
    bool local_137 = false;
    bool local_138 = false;
    bool local_139 = false;
    vec3 nrm = vec3(0.0);
    bool local_140 = false;
    bool local_141 = false;
    vec3 c_26 = vec3(0.0);
    bool local_142 = false;
    bool local_143 = false;
    int f_7 = 0;
    bool local_144 = false;
    bool local_145 = false;
    bool local_146 = false;
    bool local_147 = false;
    bool local_148 = false;
    vec3 c_27 = vec3(0.0);
    bool local_149 = false;
    int i_54 = 0;
    bool local_150 = false;
    bool local_151 = false;
    bool local_152 = false;
    int j_4 = 0;
    bool local_153 = false;
    bool local_154 = false;
    vec3 ln_1 = vec3(0.0);
    bool local_155 = false;
    bool local_156 = false;
    bool local_157 = false;
    bool local_158 = false;
    bool local_159 = false;
    vec3 sky_c = vec3(0.0);
    bool local_160 = false;
    bool local_161 = false;
    bool local_162 = false;
    bool local_163 = false;
    bool local_164 = false;
    bool local_165 = false;
    float ring = 0.0;
    bool local_166 = false;
    bool local_167 = false;
    ivec2 cell_5 = ivec2(0);
    ivec2 nb = ivec2(0);
    bool local_168 = false;
    bool local_169 = false;
    float open = 0.0;
    float onb = 0.0;
    bool local_170 = false;
    vec3 glass = vec3(0.0);
    bool local_171 = false;
    vec2 duv = vec2(0.0);
    bool local_172 = false;
    vec3 vo = vec3(0.0);
    bool local_173 = false;
    bool local_174 = false;
    bool local_175 = false;
    bool local_176 = false;
    bool local_177 = false;
    bool local_178 = false;
    bool local_179 = false;
    bool local_180 = false;
    bool local_181 = false;
    bool local_182 = false;
    bool local_183 = false;
    int i_55 = 0;
    bool local_184 = false;
    vec4 dust = vec4(0.0, 0.0, 0.0, 1.0);
    bool local_185 = false;
    bool local_186 = false;
    float flash = 0.0;
    int i_56 = 0;
    bool local_187 = false;
    bool local_188 = false;
    uv_8 = in_1.uv;
    float _e6 = now();
    vec4 _e9 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e9.xyz;
    float _e14 = _group_0_binding_4_fs.view_params.w;
    float _e18 = _group_0_binding_4_fs.resolution.y;
    float px_a_4 = (_e14 / _e18);
    vec2 _e20 = anchor_xz();
    float _e21 = block_y();
    float gy_2 = (_e21 + 1.0);
    vec3 C_1 = (vec3(_e20.x, gy_2, _e20.y) - cam_1);
    vec4 _e30 = _group_0_binding_4_fs.sun;
    vec3 sun = _e30.xyz;
    float day_2 = clamp(((sun.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun.y)) * smoothstep(-0.2, -0.02, sun.y));
    float moon = smoothstep(-0.02, -0.2, sun.y);
    vec3 L_12 = normalize((((sun.y > -0.04) ? sun : -(sun)) + vec3(0.0, 0.03, 0.0)));
    uint _e68 = md_len();
    bool have = (_e68 > 2504u);
    if ((stage == 1u)) {
        vec4 _e77 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e77.xy);
        ivec2 q_40 = (ivec2(floor(in_1.position.xy)) * 2);
        ivec2 q1_3 = min((q_40 + ivec2(1)), (full - ivec2(1)));
        vec4 _e99 = _group_0_binding_4_fs.resolution;
        float _e102 = depth_at(((vec2(q_40) + vec2(0.5)) * _e99.zw));
        vec4 _e113 = _group_0_binding_4_fs.resolution;
        float _e116 = depth_at(((vec2(float(q1_3.x), float(q_40.y)) + vec2(0.5)) * _e113.zw));
        vec4 _e127 = _group_0_binding_4_fs.resolution;
        float _e130 = depth_at(((vec2(float(q_40.x), float(q1_3.y)) + vec2(0.5)) * _e127.zw));
        vec4 _e137 = _group_0_binding_4_fs.resolution;
        float _e140 = depth_at(((vec2(q1_3) + vec2(0.5)) * _e137.zw));
        ivec2 hq = ivec2(floor(in_1.position.xy));
        d_11 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e102, _e116), max(_e130, _e140)) : min(min(_e102, _e116), min(_e130, _e140)));
        vec4 _e165 = _group_0_binding_4_fs.resolution;
        uv_8 = ((vec2(q_40) + vec2(1.0)) * _e165.zw);
    } else {
        vec2 _e168 = uv_8;
        float _e169 = depth_at(_e168);
        d_11 = _e169;
    }
    float _e170 = d_11;
    bool _e171 = is_sky(_e170);
    vec2 _e172 = uv_8;
    float _e173 = d_11;
    vec3 _e176 = world_offset(_e172, (_e171 ? 0.5 : _e173));
    float scene_len_2 = (!(_e171) ? length(_e176) : 1000000000.0);
    vec2 _e181 = uv_8;
    vec3 _e183 = world_offset(_e181, RAY_DEPTH);
    vec3 rd_23 = normalize(_e183);
    vec2 _e187 = uv_8;
    vec4 _e189 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e187), 0.0);
    vec3 _e191 = srgb_to_linear(_e189.xyz);
    col_5 = _e191;
    vec3 ro_23 = -(C_1);
    vec4 _e196 = _group_0_binding_4_fs.sky_color;
    vec3 _e198 = srgb_to_linear(_e196.xyz);
    skyl_4 = _e198;
    bool loop_init_56 = true;
    while(true) {
        if (!loop_init_56) {
            int _e228 = s_11;
            s_11 = (_e228 + 1);
        }
        loop_init_56 = false;
        int _e204 = s_11;
        if ((_e204 < 3)) {
        } else {
            break;
        }
        {
            int _e207 = s_11;
            vec2 su = vec2((0.2 + (0.3 * float(_e207))), 0.04);
            float _e215 = depth_at(su);
            bool _e216 = is_sky(_e215);
            if (_e216) {
                vec3 _e217 = skyl_4;
                vec4 _e221 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su), 0.0);
                vec3 _e223 = srgb_to_linear(_e221.xyz);
                skyl_4 = (_e217 + _e223);
                float _e225 = nsk;
                nsk = (_e225 + 1.0);
            }
        }
    }
    vec3 _e231 = skyl_4;
    float _e232 = nsk;
    skyl_4 = (_e231 / vec3(_e232));
    vec3 _e235 = skyl_4;
    float nk_3 = clamp((0.06 + (2.2 * dot(_e235, vec3(0.2126, 0.7152, 0.0722)))), 0.1, 1.0);
    vec3 _e252 = skyl_4;
    vec3 amb_16 = mix(vec3(0.03, 0.035, 0.05), ((_e252 * 0.85) + vec3(0.04)), day_2);
    vec3 sunc_16 = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun.y)), warm) * sun_up) + (vec3(0.07, 0.09, 0.14) * moon));
    float fade_all = (1.0 - smoothstep(47.0, SB_LEN, _e6));
    float heal = smoothstep(SB_HEAL, SB_HEALED, _e6);
    vec3 look = (C_1 + vec3(0.0, 560.0, 0.0));
    near_t = scene_len_2;
    if (have) {
        local_125 = (stage != 1u);
    } else {
        local_125 = false;
    }
    bool _e309 = local_125;
    if (_e309) {
        vec3 _e310 = skyl_4;
        HdHit _e311 = hd_trace(ro_23, rd_23, _e6, px_a_4, scene_len_2, sunc_16, L_12, _e310, amb_16);
        hd = _e311;
        float _e313 = hd.op;
        if ((_e313 > 0.985)) {
            float _e316 = near_t;
            float _e318 = hd.t;
            near_t = min(_e316, _e318);
        }
    }
    dust_far = scene_len_2;
    if (have) {
        local_126 = (stage != 1u);
    } else {
        local_126 = false;
    }
    bool _e331 = local_126;
    if (_e331) {
        float _e333 = sb_w(0u);
        int n_21 = int(_e333);
        bool loop_init_57 = true;
        while(true) {
            if (!loop_init_57) {
                int _e1100 = i_53;
                i_53 = (_e1100 + 1);
            }
            loop_init_57 = false;
            int _e337 = i_53;
            if ((_e337 < SB_NS)) {
            } else {
                break;
            }
            {
                int _e340 = i_53;
                if ((_e340 >= n_21)) {
                    break;
                }
                int _e342 = i_53;
                SbPose _e343 = sb_pose(_e342, _e6);
                if (!((_e343.st == 0))) {
                    local_127 = (_e343.st == 3);
                } else {
                    local_127 = true;
                }
                bool _e354 = local_127;
                if (_e354) {
                    continue;
                }
                int _e356 = i_53;
                uint b_52 = (SB_SH + (uint(_e356) * SB_SW));
                float _e363 = sb_w((b_52 + 9u));
                vec3 _e367 = sb_qinv(_e343.q, (ro_23 - _e343.c));
                vec3 _e369 = sb_qinv(_e343.q, rd_23);
                if ((_e343.st == 1)) {
                    int _e373 = i_53;
                    vec3 _e375 = sb_prism(_e367, _e369, _e373, 0.0);
                    if ((_e375.x < _e375.y)) {
                        local_128 = (_e375.y > 0.0);
                    } else {
                        local_128 = false;
                    }
                    bool _e385 = local_128;
                    if (_e385) {
                        float _e389 = near_t;
                        local_129 = (_e375.x < _e389);
                    } else {
                        local_129 = false;
                    }
                    bool _e392 = local_129;
                    if (_e392) {
                        float tt_4 = max(_e375.x, 0.0);
                        near_t = tt_4;
                        pane_hit = true;
                        vec3 lp_5 = (_e367 + (_e369 * tt_4));
                        bool sky_side = (_e375.z < 0.5);
                        ln = vec3(0.0, (sky_side ? -1.0 : 1.0), 0.0);
                        if ((_e375.z > 1.5)) {
                            float _e414 = sb_w((b_52 + 8u));
                            int nn = int(_e414);
                            best_4 = 1000000000.0;
                            k_38 = 0;
                            bool loop_init_58 = true;
                            while(true) {
                                if (!loop_init_58) {
                                    int _e474 = k_38;
                                    k_38 = (_e474 + 1);
                                }
                                loop_init_58 = false;
                                int _e420 = k_38;
                                if ((_e420 < 4)) {
                                } else {
                                    break;
                                }
                                {
                                    int _e423 = k_38;
                                    if ((_e423 >= nn)) {
                                        break;
                                    }
                                    int _e425 = k_38;
                                    int k1_2 = ((_e425 + 1) % nn);
                                    int _e429 = k_38;
                                    float _e434 = sb_w((b_52 + uint((2 * _e429))));
                                    int _e435 = k_38;
                                    float _e442 = sb_w((b_52 + uint(((2 * _e435) + 1))));
                                    vec2 p0_2 = vec2(_e434, _e442);
                                    float _e448 = sb_w((b_52 + uint((2 * k1_2))));
                                    float _e455 = sb_w((b_52 + uint(((2 * k1_2) + 1))));
                                    vec2 p1_1 = vec2(_e448, _e455);
                                    vec2 e_20 = (p1_1 - p0_2);
                                    float _e460 = sb_cross2_(e_20, (lp_5.xz - p0_2));
                                    float dd_6 = (abs(_e460) / max(length(e_20), 0.0001));
                                    float _e466 = best_4;
                                    if ((dd_6 < _e466)) {
                                        best_4 = dd_6;
                                        ln = normalize(vec3(e_20.y, 0.0, -(e_20.x)));
                                    }
                                }
                            }
                        }
                        vec3 _e478 = ln;
                        vec3 _e479 = sb_qrot(_e343.q, _e478);
                        float ndl = max(dot(_e479, L_12), 0.0);
                        float fres = pow(clamp((1.0 - abs(dot(_e479, rd_23))), 0.0, 1.0), 4.0);
                        float spec = pow(max(dot(reflect(rd_23, _e479), L_12), 0.0), 220.0);
                        c_25 = vec3(0.0);
                        if ((_e375.z > 1.5)) {
                            c_25 = ((vec3(0.66, 0.82, 0.98) * ((sunc_16 * (0.45 + (0.7 * ndl))) + (amb_16 * 1.2))) + (((vec3(0.5, 0.6, 0.7) * fres) * amb_16) * 2.0));
                        } else {
                            if (sky_side) {
                                float _e527 = sb_w((b_52 + 10u));
                                float qx_2 = (lp_5.x + _e527);
                                float _e532 = sb_w((b_52 + 11u));
                                float qz_2 = (lp_5.z + _e532);
                                vec3 _e534 = skyl_4;
                                vec3 _e535 = sb_painted(qx_2, qz_2, _e534, sunc_16, amb_16);
                                vec3 painted = (_e535 * vec3(0.84, 0.92, 1.1));
                                if (_e171) {
                                    local_130 = (_e343.u < 0.001);
                                } else {
                                    local_130 = false;
                                }
                                bool _e551 = local_130;
                                c_25 = mix(_e191, painted, (smoothstep(0.0, 0.25, _e343.u) * (_e551 ? 0.0 : 1.0)));
                                vec3 _e557 = c_25;
                                c_25 = mix(_e557, painted, (!(_e171) ? 1.0 : 0.0));
                                int _e564 = i_53;
                                float _e565 = sb_inset(lp_5.xz, _e564);
                                int _e573 = i_53;
                                bool _e574 = t_sag(_e6, _e573);
                                float bev = (exp((-(max(_e565, 0.0)) / 1.6)) * smoothstep(0.0, 0.1, (_e343.u + (_e574 ? 0.2 : 0.0))));
                                vec3 _e583 = c_25;
                                vec3 _e598 = skyl_4;
                                c_25 = ((((_e583 * (0.92 + (0.12 * ndl))) + (((vec3(1.2, 1.15, 1.05) * spec) * sunc_16) * 1.5)) + ((_e598 * fres) * 0.6)) + ((vec3(0.8, 0.88, 1.0) * bev) * ((sunc_16 * 0.4) + (amb_16 * 0.9))));
                            } else {
                                vec2 g_9 = floor((lp_5.xz * 0.5));
                                float _e619 = seed_v();
                                int _e620 = i_53;
                                float _e624 = fh21_((g_9 + vec2(_e619, float(_e620))));
                                float sp_3 = step(0.985, _e624);
                                c_25 = (((vec3(0.012, 0.008, 0.022) + ((vec3(0.7, 0.75, 0.95) * sp_3) * 0.6)) + ((vec3(0.2, 0.22, 0.3) * spec) * sunc_16)) + (vec3(0.05, 0.04, 0.09) * fres));
                            }
                        }
                        float haze_1 = (1.0 - exp((-(tt_4) / 2600.0)));
                        vec3 _e658 = c_25;
                        vec3 _e659 = skyl_4;
                        pane_c = mix(_e658, (_e659 * 0.95), (haze_1 * 0.7));
                    }
                } else {
                    float _e667 = sb_w((b_52 + 14u));
                    if (!((_e667 < 0.0))) {
                        float _e679 = sb_w(2u);
                        local_131 = (_e679 < 0.5);
                    } else {
                        local_131 = true;
                    }
                    bool _e683 = local_131;
                    float du_1 = (_e683 ? (smoothstep(40.5, 46.8, _e6) * 1.12) : -1.0);
                    if ((du_1 >= 1.1)) {
                        continue;
                    }
                    vec3 _e691 = sb_qinv(_e343.q, (ro_23 - _e343.c));
                    int _e692 = i_53;
                    vec3 _e694 = sb_prism(_e691, _e369, _e692, 0.9);
                    if ((_e694.x < _e694.y)) {
                        local_132 = (_e694.y > 0.0);
                    } else {
                        local_132 = false;
                    }
                    bool _e704 = local_132;
                    if (_e704) {
                        float _e708 = near_t;
                        local_133 = (_e694.x < _e708);
                    } else {
                        local_133 = false;
                    }
                    bool _e711 = local_133;
                    if (_e711) {
                        vec3 g0_1 = (ro_23 + vec3(0.5, 0.0, 0.5));
                        tt_1 = (max(_e694.x, 0.0) + 0.001);
                        float _e723 = tt_1;
                        vec3 pp_3 = (g0_1 + (rd_23 * _e723));
                        cell_4 = floor(pp_3);
                        vec3 stp_1 = sign(rd_23);
                        vec3 tdel_1 = abs((vec3(1.0) / max(abs(rd_23), vec3(1e-6))));
                        vec3 _e737 = cell_4;
                        vec3 _e738 = cell_4;
                        float _e761 = tt_1;
                        tmax = (((mix(_e737, (_e738 + vec3(1.0)), greaterThan(rd_23, vec3(0.0))) - pp_3) / mix(-(max(abs(rd_23), vec3(1e-6))), max(abs(rd_23), vec3(1e-6)), greaterThan(rd_23, vec3(0.0)))) + vec3(_e761));
                        face_2 = 1;
                        found = false;
                        m_14 = 0;
                        bool loop_init_59 = true;
                        while(true) {
                            if (!loop_init_59) {
                                int _e885 = m_14;
                                m_14 = (_e885 + 1);
                            }
                            loop_init_59 = false;
                            int _e771 = m_14;
                            if ((_e771 < 110)) {
                            } else {
                                break;
                            }
                            {
                                float _e774 = tt_1;
                                if (!((_e774 > (_e694.y + 1.8)))) {
                                    float _e782 = tt_1;
                                    float _e783 = near_t;
                                    local_134 = (_e782 > _e783);
                                } else {
                                    local_134 = true;
                                }
                                bool _e786 = local_134;
                                if (_e786) {
                                    break;
                                }
                                vec3 _e787 = cell_4;
                                vec3 ctr = (_e787 + vec3(0.0, 0.5, 0.0));
                                vec3 _e796 = sb_qinv(_e343.q, (ctr - _e343.c));
                                if ((abs(_e796.y) <= (0.5 * _e363))) {
                                    int _e805 = i_53;
                                    float _e806 = sb_inset(_e796.xz, _e805);
                                    local_135 = (_e806 >= 0.0);
                                } else {
                                    local_135 = false;
                                }
                                bool _e810 = local_135;
                                if (_e810) {
                                    if (!((du_1 < 0.0))) {
                                        vec3 _e818 = cell_4;
                                        int _e819 = i_53;
                                        float _e820 = sb_crumb(_e818, _e819);
                                        local_137 = (_e820 > du_1);
                                    } else {
                                        local_137 = true;
                                    }
                                    bool _e823 = local_137;
                                    local_136 = _e823;
                                } else {
                                    local_136 = false;
                                }
                                bool _e825 = local_136;
                                if (_e825) {
                                    found = true;
                                    break;
                                }
                                float _e828 = tmax.x;
                                float _e830 = tmax.y;
                                if ((_e828 < _e830)) {
                                    float _e835 = tmax.x;
                                    float _e837 = tmax.z;
                                    local_138 = (_e835 < _e837);
                                } else {
                                    local_138 = false;
                                }
                                bool _e840 = local_138;
                                if (_e840) {
                                    float _e842 = tmax.x;
                                    tt_1 = _e842;
                                    float _e845 = tmax.x;
                                    tmax.x = (_e845 + tdel_1.x);
                                    float _e850 = cell_4.x;
                                    cell_4.x = (_e850 + stp_1.x);
                                    face_2 = 0;
                                } else {
                                    float _e855 = tmax.y;
                                    float _e857 = tmax.z;
                                    if ((_e855 < _e857)) {
                                        float _e860 = tmax.y;
                                        tt_1 = _e860;
                                        float _e863 = tmax.y;
                                        tmax.y = (_e863 + tdel_1.y);
                                        float _e868 = cell_4.y;
                                        cell_4.y = (_e868 + stp_1.y);
                                        face_2 = 1;
                                    } else {
                                        float _e873 = tmax.z;
                                        tt_1 = _e873;
                                        float _e876 = tmax.z;
                                        tmax.z = (_e876 + tdel_1.z);
                                        float _e881 = cell_4.z;
                                        cell_4.z = (_e881 + stp_1.z);
                                        face_2 = 2;
                                    }
                                }
                            }
                        }
                        bool _e888 = found;
                        if (_e888) {
                            float _e891 = tt_1;
                            float _e892 = near_t;
                            local_139 = (_e891 < (_e892 - 0.3));
                        } else {
                            local_139 = false;
                        }
                        bool _e897 = local_139;
                        if (_e897) {
                            float _e898 = tt_1;
                            near_t = _e898;
                            pane_hit = true;
                            vec3 _e900 = cell_4;
                            vec3 ctr_1 = (_e900 + vec3(0.0, 0.5, 0.0));
                            vec3 _e909 = sb_qinv(_e343.q, (ctr_1 - _e343.c));
                            vec3 wc_1 = ((ctr_1 + cam_1) + C_1);
                            int _e912 = i_53;
                            int _e913 = sb_block_of(_e909, _e912, wc_1);
                            nrm = vec3(0.0);
                            int _e917 = face_2;
                            if ((_e917 == 0)) {
                                nrm.x = -(stp_1.x);
                            } else {
                                int _e923 = face_2;
                                if ((_e923 == 1)) {
                                    nrm.y = -(stp_1.y);
                                } else {
                                    nrm.z = -(stp_1.z);
                                }
                            }
                            float _e932 = tt_1;
                            vec3 hp_1 = (g0_1 + (rd_23 * _e932));
                            vec3 fp = fract(hp_1);
                            int _e941 = face_2;
                            int _e951 = face_2;
                            int _e962 = face_2;
                            float ed = min(min(((_e941 == 0) ? 1.0 : min(fp.x, (1.0 - fp.x))), ((_e951 == 1) ? 1.0 : min(fp.y, (1.0 - fp.y)))), ((_e962 == 2) ? 1.0 : min(fp.z, (1.0 - fp.z))));
                            int _e968 = face_2;
                            if ((_e968 == 1)) {
                                float _e974 = nrm.y;
                                local_140 = (_e974 > 0.0);
                            } else {
                                local_140 = false;
                            }
                            bool _e978 = local_140;
                            int _e982 = face_2;
                            if ((_e982 == 1)) {
                                float _e988 = nrm.y;
                                local_141 = (_e988 < 0.0);
                            } else {
                                local_141 = false;
                            }
                            bool _e992 = local_141;
                            float shade_2 = ((_e992 ? 0.5 : (_e978 ? 1.0 : 0.8)) * ((ed < 0.05) ? 0.75 : 1.0));
                            vec3 _e1001 = sb_block_rgb(_e913);
                            vec3 _e1002 = srgb_to_linear(_e1001);
                            vec3 _e1012 = cell_4;
                            float _e1017 = fh21_((floor(((fp.xz * 8.0) + vec2((fp.y * 13.0)))) + (_e1012.xz * 3.1)));
                            float tex = (0.9 + (0.2 * _e1017));
                            vec3 _e1026 = nrm;
                            c_26 = (((_e1002 * tex) * shade_2) * (((sunc_16 * 0.75) * max(dot(_e1026, L_12), 0.0)) + (amb_16 * 1.1)));
                            if ((_e913 == 4)) {
                                vec3 _e1038 = c_26;
                                vec3 _e1043 = nrm;
                                c_26 = (_e1038 + ((vec3(0.25, 0.3, 0.4) * pow(clamp((1.0 - abs(dot(_e1043, rd_23))), 0.0, 1.0), 3.0)) * amb_16));
                            }
                            if ((_e913 == 6)) {
                                vec3 _e1056 = c_26;
                                c_26 = (_e1056 + vec3(0.08, 0.02, 0.18));
                            }
                            if ((du_1 > 0.0)) {
                                vec3 _e1064 = cell_4;
                                int _e1065 = i_53;
                                float _e1066 = sb_crumb(_e1064, _e1065);
                                float e_21 = (1.0 - clamp(((_e1066 - du_1) / 0.07), 0.0, 1.0));
                                vec3 _e1073 = c_26;
                                c_26 = (_e1073 + (((vec3(0.7, 0.82, 1.0) * e_21) * e_21) * (0.25 + (0.9 * nk_3))));
                            }
                            float _e1086 = tt_1;
                            float haze_2 = (1.0 - exp((-(_e1086) / 2600.0)));
                            vec3 _e1093 = c_26;
                            vec3 _e1094 = skyl_4;
                            pane_c = mix(_e1093, (_e1094 * 0.95), (haze_2 * 0.7));
                        }
                    }
                }
            }
        }
    }
    if (have) {
        local_142 = (stage != 1u);
    } else {
        local_142 = false;
    }
    bool _e1108 = local_142;
    if (_e1108) {
        local_143 = (_e6 > 8.53);
    } else {
        local_143 = false;
    }
    bool _e1114 = local_143;
    if (_e1114) {
        float _e1116 = sb_w(1u);
        int nf_1 = int(_e1116);
        bool loop_init_60 = true;
        while(true) {
            if (!loop_init_60) {
                int _e1319 = f_7;
                f_7 = (_e1319 + 1);
            }
            loop_init_60 = false;
            int _e1120 = f_7;
            if ((_e1120 < SB_NF)) {
            } else {
                break;
            }
            {
                int _e1123 = f_7;
                if ((_e1123 >= nf_1)) {
                    break;
                }
                int _e1125 = f_7;
                float _e1126 = sb_frag_a(_e1125, _e6);
                int _e1128 = f_7;
                uint fb_1 = (SB_FR + (uint(_e1128) * SB_FW));
                float _e1135 = sb_w((fb_1 + 15u));
                if ((_e1135 > 0.5)) {
                    local_144 = (_e6 > SB_COLLAPSE);
                } else {
                    local_144 = false;
                }
                bool riding = local_144;
                if ((_e1126 < 0.0)) {
                    local_145 = !(riding);
                } else {
                    local_145 = false;
                }
                bool _e1150 = local_145;
                if (!(_e1150)) {
                    float _e1156 = sb_w((fb_1 + 14u));
                    local_146 = (_e1126 > (_e1156 + 0.3));
                } else {
                    local_146 = true;
                }
                bool _e1161 = local_146;
                if (_e1161) {
                    continue;
                }
                int _e1162 = f_7;
                SbPose _e1163 = sb_frag_pose(_e1162, _e1126);
                float _e1169 = near_t;
                if (((dot((_e1163.c - ro_23), rd_23) - 70.0) > _e1169)) {
                    continue;
                }
                float sc_5 = max(_e1163.u, 0.02);
                vec3 _e1177 = sb_qinv(_e1163.q, (ro_23 - _e1163.c));
                vec3 lro = (_e1177 / vec3(sc_5));
                vec3 _e1181 = sb_qinv(_e1163.q, rd_23);
                vec3 _e1184 = sb_poly(lro, _e1181, fb_1, SB_FTH, 0.0);
                float tt_5 = (max(_e1184.x, 0.0) * sc_5);
                if ((_e1184.x < _e1184.y)) {
                    local_147 = (_e1184.y > 0.0);
                } else {
                    local_147 = false;
                }
                bool _e1198 = local_147;
                if (_e1198) {
                    float _e1201 = near_t;
                    local_148 = (tt_5 < _e1201);
                } else {
                    local_148 = false;
                }
                bool _e1204 = local_148;
                if (_e1204) {
                    near_t = tt_5;
                    pane_hit = true;
                    vec3 lp_6 = (lro + (_e1181 * max(_e1184.x, 0.0)));
                    vec3 ln_3 = ((_e1184.z > 1.5) ? normalize(vec3(lp_6.x, 0.0, lp_6.z)) : ((_e1184.z < 0.5) ? vec3(0.0, -1.0, 0.0) : vec3(0.0, 1.0, 0.0)));
                    vec3 _e1233 = sb_qrot(_e1163.q, ln_3);
                    float ndl_1 = max(dot(_e1233, L_12), 0.0);
                    float spec_1 = pow(max(dot(reflect(rd_23, _e1233), L_12), 0.0), 120.0);
                    c_27 = vec3(0.0);
                    if ((_e1184.z > 1.5)) {
                        c_27 = (vec3(0.66, 0.8, 0.96) * ((sunc_16 * (0.35 + (0.6 * ndl_1))) + amb_16));
                    } else {
                        if ((_e1184.z < 0.5)) {
                            float _e1266 = sb_w((fb_1 + 9u));
                            float _e1271 = sb_w((fb_1 + 10u));
                            vec3 _e1273 = skyl_4;
                            vec3 _e1274 = sb_painted((lp_6.x + _e1266), (lp_6.z + _e1271), _e1273, sunc_16, amb_16);
                            c_27 = (_e1274 * vec3(0.86, 0.93, 1.08));
                        } else {
                            c_27 = vec3(0.012, 0.008, 0.022);
                        }
                    }
                    vec3 _e1284 = c_27;
                    c_27 = (_e1284 + (((vec3(1.2, 1.15, 1.05) * spec_1) * sunc_16) * 1.2));
                    vec3 _e1294 = c_27;
                    c_27 = (_e1294 + ((vec3(0.8, 0.9, 1.0) * (1.0 - _e1163.u)) * 2.0));
                    vec3 _e1306 = c_27;
                    vec3 _e1307 = skyl_4;
                    pane_c = mix(_e1306, (_e1307 * 0.95), ((1.0 - exp((-(tt_5) / 2600.0))) * 0.7));
                }
            }
        }
    }
    if (have) {
        local_149 = (stage != 1u);
    } else {
        local_149 = false;
    }
    bool _e1327 = local_149;
    if (_e1327) {
        float _e1329 = sb_w(0u);
        int n_22 = int(_e1329);
        bool loop_init_61 = true;
        while(true) {
            if (!loop_init_61) {
                int _e1606 = i_54;
                i_54 = (_e1606 + 1);
            }
            loop_init_61 = false;
            int _e1333 = i_54;
            if ((_e1333 <= SB_NS)) {
            } else {
                break;
            }
            {
                int _e1336 = i_54;
                SbImpact _e1337 = sb_impact(_e1336, n_22);
                float a_52 = (_e6 - _e1337.hit);
                if (!(!(_e1337.ok))) {
                    local_150 = (a_52 < 0.0);
                } else {
                    local_150 = true;
                }
                bool _e1348 = local_150;
                if (!(_e1348)) {
                    local_151 = (a_52 > 5.0);
                } else {
                    local_151 = true;
                }
                bool _e1355 = local_151;
                if (_e1355) {
                    continue;
                }
                vec3 foot_4 = _e1337.foot;
                vec3 sc_6 = (foot_4 + vec3(0.0, 45.0, 0.0));
                vec3 oc_5 = (ro_23 - sc_6);
                float bq_6 = dot(oc_5, rd_23);
                float cq_4 = (dot(oc_5, oc_5) - 36100.0);
                if (!((((bq_6 * bq_6) - cq_4) <= 0.0))) {
                    local_152 = ((-(bq_6) + sqrt(max(((bq_6 * bq_6) - cq_4), 0.0))) < 0.0);
                } else {
                    local_152 = true;
                }
                bool _e1384 = local_152;
                if (_e1384) {
                    continue;
                }
                j_4 = 0;
                bool loop_init_62 = true;
                while(true) {
                    if (!loop_init_62) {
                        int _e1603 = j_4;
                        j_4 = (_e1603 + 1);
                    }
                    loop_init_62 = false;
                    int _e1387 = j_4;
                    if ((_e1387 < 30)) {
                    } else {
                        break;
                    }
                    {
                        int _e1390 = i_54;
                        int _e1393 = j_4;
                        uint hj = uint(((_e1390 * 64) + _e1393));
                        float _e1397 = seed_v();
                        float _e1400 = mh(hj, uint(_e1397), 161u);
                        float ph_3 = (TAU * _e1400);
                        float _e1402 = seed_v();
                        float _e1405 = mh(hj, uint(_e1402), 162u);
                        float vh = (16.0 + (42.0 * _e1405));
                        float _e1410 = seed_v();
                        float _e1413 = mh(hj, uint(_e1410), 163u);
                        float vy = (22.0 + (50.0 * _e1413));
                        float _e1418 = seed_v();
                        float _e1421 = mh(hj, uint(_e1418), 164u);
                        float sz_4 = (0.8 + (2.2 * pow(_e1421, 2.0)));
                        vec3 c_57 = (foot_4 + vec3(((cos(ph_3) * vh) * a_52), ((3.0 + (vy * a_52)) - ((16.0 * a_52) * a_52)), ((sin(ph_3) * vh) * a_52)));
                        if ((c_57.y < (foot_4.y - 2.0))) {
                            continue;
                        }
                        float _e1450 = mh(hj, 7u, 165u);
                        float _e1455 = mh(hj, 7u, 166u);
                        float _e1460 = mh(hj, 7u, 167u);
                        vec3 ax_5 = normalize((vec3((_e1450 - 0.5), (_e1455 - 0.5), (_e1460 - 0.5)) + vec3(0.001)));
                        float _e1470 = mh(hj, 7u, 168u);
                        vec4 _e1476 = sb_axis_q(ax_5, (a_52 * (3.0 + (6.0 * _e1470))));
                        vec3 _e1478 = sb_qinv(_e1476, (ro_23 - c_57));
                        vec3 _e1479 = sb_qinv(_e1476, rd_23);
                        vec3 inv_8 = (vec3(1.0) / mix(_e1479, vec3(1e-6), lessThan(abs(_e1479), vec3(1e-6))));
                        vec3 t0v = ((vec3(-(sz_4)) - _e1478) * inv_8);
                        vec3 t1v = ((vec3(sz_4) - _e1478) * inv_8);
                        float tn_3 = max(max(min(t0v.x, t1v.x), min(t0v.y, t1v.y)), min(t0v.z, t1v.z));
                        float tf_5 = min(min(max(t0v.x, t1v.x), max(t0v.y, t1v.y)), max(t0v.z, t1v.z));
                        if ((tn_3 < tf_5)) {
                            local_153 = (tf_5 > 0.0);
                        } else {
                            local_153 = false;
                        }
                        bool _e1525 = local_153;
                        if (_e1525) {
                            float _e1528 = near_t;
                            local_154 = (tn_3 < _e1528);
                        } else {
                            local_154 = false;
                        }
                        bool _e1531 = local_154;
                        if (_e1531) {
                            near_t = max(tn_3, 0.0);
                            pane_hit = true;
                            vec3 hp_2 = (_e1478 + (_e1479 * tn_3));
                            vec3 ah = (abs(hp_2) / vec3(sz_4));
                            ln_1 = vec3(0.0, sign(hp_2.y), 0.0);
                            if ((ah.x > ah.y)) {
                                local_155 = (ah.x > ah.z);
                            } else {
                                local_155 = false;
                            }
                            bool _e1555 = local_155;
                            if (_e1555) {
                                ln_1 = vec3(sign(hp_2.x), 0.0, 0.0);
                            } else {
                                if ((ah.z > ah.y)) {
                                    ln_1 = vec3(0.0, 0.0, sign(hp_2.z));
                                }
                            }
                            vec3 _e1569 = ln_1;
                            vec3 _e1570 = sb_qrot(_e1476, _e1569);
                            float _e1573 = mh(hj, 7u, 169u);
                            if ((_e1573 < 0.3)) {
                                local_156 = !(_e1337.hand);
                            } else {
                                local_156 = false;
                            }
                            bool ice_1 = local_156;
                            vec3 alb_3 = (ice_1 ? vec3(0.5, 0.68, 0.95) : vec3(0.2, 0.14, 0.09));
                            pane_c = (alb_3 * ((sunc_16 * (0.25 + (0.75 * max(dot(_e1570, L_12), 0.0)))) + (amb_16 * 0.8)));
                        }
                    }
                }
            }
        }
    }
    if (have) {
        local_157 = (stage != 1u);
    } else {
        local_157 = false;
    }
    bool _e1614 = local_157;
    if (_e1614) {
        vec3 _e1615 = skyl_4;
        lf_draw(ro_23, rd_23, _e6, scene_len_2, L_12, sunc_16, amb_16, _e1615, near_t, pane_hit, pane_c);
    }
    float _e1617 = hd.t;
    float _e1618 = near_t;
    if ((_e1617 > (_e1618 + 0.01))) {
        hd = HdHit(1000000000.0, 0.0, vec3(0.0));
    }
    float _e1627 = near_t;
    dust_far = _e1627;
    float _e1629 = hd.op;
    if ((_e1629 > 0.4)) {
        float _e1632 = dust_far;
        float _e1634 = hd.t;
        dust_far = min(_e1632, _e1634);
    }
    if (have) {
        local_158 = (stage != 1u);
    } else {
        local_158 = false;
    }
    bool _e1641 = local_158;
    if (_e1641) {
        local_159 = (_e6 < 9.25);
    } else {
        local_159 = false;
    }
    bool _e1647 = local_159;
    if (_e1647) {
        if (!(_e171)) {
            vec3 _e1649 = col_5;
            vec3 _e1652 = lf_ground(_e1649, (_e176 - C_1), _e6, (scene_len_2 * px_a_4));
            vec3 _e1654 = lf_land(_e1652, (_e176 - C_1), _e6, L_12);
            col_5 = _e1654;
        }
    }
    vec3 _e1655 = col_5;
    sky_c = _e1655;
    bool above_1 = (ro_23.y > SB_H);
    float _e1661 = hd.op;
    bool hand_hides = (_e1661 > 0.985);
    if (have) {
        local_160 = (stage != 1u);
    } else {
        local_160 = false;
    }
    bool _e1669 = local_160;
    if (_e1669) {
        local_161 = (above_1 ? (rd_23.y < 0.0) : (rd_23.y > 0.0));
    } else {
        local_161 = false;
    }
    bool _e1680 = local_161;
    if (_e1680) {
        local_162 = (_e6 > 8.7);
    } else {
        local_162 = false;
    }
    bool _e1686 = local_162;
    if (_e1686) {
        if (hand_hides) {
            float _e1692 = hd.t;
            local_164 = (_e1692 < ((SB_H - ro_23.y) / rd_23.y));
        } else {
            local_164 = false;
        }
        bool _e1700 = local_164;
        local_163 = !(_e1700);
    } else {
        local_163 = false;
    }
    bool _e1703 = local_163;
    if (_e1703) {
        float tp_2 = ((SB_H - ro_23.y) / rd_23.y);
        if ((tp_2 < scene_len_2)) {
            float _e1712 = near_t;
            local_165 = (tp_2 < _e1712);
        } else {
            local_165 = false;
        }
        bool _e1715 = local_165;
        if (_e1715) {
            vec2 q_41 = (ro_23.xz + (rd_23.xz * tp_2));
            float pxw_4 = ((tp_2 * px_a_4) / sqrt(max(abs(rd_23.y), 0.06)));
            float far_k = exp((-(tp_2) / 9000.0));
            float far_c_1 = exp((-(tp_2) / 4200.0));
            float rq = length(q_41);
            float dc_1 = (_e6 - SB_CRACK);
            float rr_4 = (3400.0 * (1.0 - exp((-(max(dc_1, 0.0)) / 0.16))));
            float rw_1 = (24.0 + (0.1 * rr_4));
            ring = ((exp(((-((rq - rr_4)) * (rq - rr_4)) / (rw_1 * rw_1))) * exp((-(max(dc_1, 0.0)) * 4.0))) * step(0.0, dc_1));
            float dk_2 = ((_e6 - HD_KNOCK) + 0.12);
            if ((dk_2 > 0.0)) {
                local_166 = (dk_2 < 2.0);
            } else {
                local_166 = false;
            }
            bool _e1781 = local_166;
            if (_e1781) {
                float rk = (60.0 + (2600.0 * (1.0 - exp((-(dk_2) / 0.3)))));
                float wk_1 = (20.0 + (0.08 * rk));
                float _e1796 = ring;
                ring = (_e1796 + ((exp(((-((rq - rk)) * (rq - rk)) / (wk_1 * wk_1))) * exp((-(dk_2) * 2.6))) * 0.8));
            }
            ivec2 _e1812 = sb_cell(q_41);
            if ((_e1812.y > -9)) {
                local_167 = (_e6 > 8.95);
            } else {
                local_167 = false;
            }
            bool _e1821 = local_167;
            if (_e1821) {
                SbCrack _e1822 = sb_cracks(q_41, _e1812, _e6);
                cell_5 = _e1812;
                nb = _e1812;
                if ((_e1822.w > 0.45)) {
                    local_168 = (_e1822.d < max((pxw_4 * 5.0), 18.0));
                } else {
                    local_168 = false;
                }
                bool _e1837 = local_168;
                if (_e1837) {
                    ivec2 _e1839 = sb_cell(_e1822.nq);
                    nb = _e1839;
                    if ((_e1822.sw > 0.5)) {
                        int _e1846 = nb.y;
                        local_169 = (_e1846 > -9);
                    } else {
                        local_169 = false;
                    }
                    bool _e1850 = local_169;
                    if (_e1850) {
                        ivec2 _e1851 = nb;
                        cell_5 = _e1851;
                        nb = _e1812;
                    }
                }
                ivec2 _e1852 = cell_5;
                vec2 _e1853 = sb_open(_e1852, _e6);
                open = _e1853.x;
                float tear_2 = _e1853.y;
                float _e1857 = open;
                onb = _e1857;
                int _e1860 = nb.x;
                int _e1862 = cell_5.x;
                if (!((_e1860 != _e1862))) {
                    int _e1868 = nb.y;
                    int _e1870 = cell_5.y;
                    local_170 = (_e1868 != _e1870);
                } else {
                    local_170 = true;
                }
                bool _e1873 = local_170;
                if (_e1873) {
                    ivec2 _e1874 = nb;
                    vec2 _e1875 = sb_open(_e1874, _e6);
                    onb = _e1875.x;
                }
                float _e1877 = open;
                float _e1878 = onb;
                float both = min(_e1877, _e1878);
                float heal_d = (heal * 120.0);
                float inner_1 = min(_e1822.d, 100000.0);
                float open0_ = open;
                if ((heal > 0.0)) {
                    float _e1888 = open;
                    open = (_e1888 * smoothstep((heal_d - 6.0), heal_d, inner_1));
                }
                float _e1893 = sb_shift(_e6);
                float shift_t = (_e1893 * (1.0 - heal));
                float sag = ((smoothstep(260.0, 40.0, rq) * smoothstep(SB_CRACK, 9.5, _e6)) * (1.0 - heal));
                int _e1908 = cell_5.x;
                int _e1910 = cell_5.y;
                float _e1912 = sb_cell_hash(_e1908, _e1910, 129u);
                int _e1914 = cell_5.x;
                int _e1916 = cell_5.y;
                float _e1918 = sb_cell_hash(_e1914, _e1916, 130u);
                int _e1920 = cell_5.x;
                int _e1922 = cell_5.y;
                float _e1924 = sb_cell_hash(_e1920, _e1922, 131u);
                vec2 tv = (vec2((_e1912 - 0.5), (_e1918 - 0.5)) * 2.0);
                vec3 _e1932 = col_5;
                glass = _e1932;
                if (_e171) {
                    local_171 = !(above_1);
                } else {
                    local_171 = false;
                }
                bool _e1938 = local_171;
                if (_e1938) {
                    duv = (((tv * 0.009) * shift_t) * ((1.0 + (1.6 * sag)) + (2.5 * tear_2)));
                    vec3 _e1951 = project_rel(look);
                    if ((_e1951.z > 0.0)) {
                        float _e1957 = ring;
                        local_172 = (_e1957 > 0.01);
                    } else {
                        local_172 = false;
                    }
                    bool _e1961 = local_172;
                    if (_e1961) {
                        vec2 _e1962 = duv;
                        vec2 _e1963 = uv_8;
                        float _e1971 = ring;
                        duv = (_e1962 + ((normalize(((_e1963 - _e1951.xy) + vec2(1e-5, 0.0))) * _e1971) * 0.014));
                    }
                    vec2 _e1976 = uv_8;
                    vec2 _e1977 = duv;
                    vec2 uv2_2 = clamp((_e1976 + _e1977), vec2(0.0), vec2(1.0));
                    float _e1984 = depth_at(uv2_2);
                    bool _e1985 = is_sky(_e1984);
                    if (_e1985) {
                        vec4 _e1989 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv2_2), 0.0);
                        vec3 _e1991 = srgb_to_linear(_e1989.xyz);
                        glass = _e1991;
                    }
                }
                vec3 _e1992 = glass;
                glass = ((_e1992 * (1.0 + ((((_e1924 - 0.5) * 0.16) * shift_t) * (1.0 + sag)))) + (((vec3(0.02, 0.03, 0.05) * (_e1912 - 0.3)) * shift_t) * day_2));
                float tl_1 = ((0.06 * shift_t) * ((1.0 + (2.0 * sag)) + (3.0 * tear_2)));
                vec3 nrm_3 = normalize(vec3((tv.x * tl_1), (above_1 ? -1.0 : 1.0), (tv.y * tl_1)));
                float orbgl_2 = (pow(max(dot(refract(rd_23, -(nrm_3), 0.92), L_12), 0.0), 900.0) * shift_t);
                vec3 _e2042 = glass;
                glass = (_e2042 + ((((sunc_16 * orbgl_2) * 1.4) * far_k) * (above_1 ? 0.0 : 1.0)));
                float hk = (1.0 - smoothstep(30.0, 900.0, rq));
                float crk_t = smoothstep(SB_CRACK, 9.6, _e6);
                vec3 frost_1 = (vec3(0.85, 0.9, 1.0) * ((amb_16 * 1.4) + (sunc_16 * 0.22)));
                vec3 _e2070 = glass;
                glass = mix(_e2070, frost_1, (((((0.5 * (1.0 - smoothstep(14.0, 52.0, rq))) * crk_t) + (((0.12 * exp((-(_e1822.d) / (2.0 + (5.0 * hk))))) * shift_t) * hk)) * far_k) * (1.0 - heal)));
                if (above_1) {
                    vec3 _e2097 = glass;
                    glass = (((_e2097 * vec3(0.42, 0.4, 0.52)) * mix(1.0, 0.75, far_k)) + vec3(0.012, 0.01, 0.022));
                }
                vec3 _e2112 = col_5;
                vo = _e2112;
                if (!(above_1)) {
                    if (hand_hides) {
                        float _e2118 = hd.t;
                        local_173 = (_e2118 > tp_2);
                    } else {
                        local_173 = false;
                    }
                    bool _e2121 = local_173;
                    if (_e2121) {
                        vec3 _e2123 = hd.c;
                        vo = _e2123;
                    } else {
                        float _e2124 = open;
                        vec3 _e2127 = sb_void(ro_23, rd_23, _e6, px_a_4, (_e2124 > 0.003), nk_3);
                        vo = _e2127;
                        vec3 _e2128 = vo;
                        float _e2133 = hd_flare(_e6);
                        vo = (_e2128 + ((vec3(0.12, 0.17, 0.36) * _e2133) * exp((-(rq) / 260.0))));
                        float _e2142 = hd.t;
                        if ((_e2142 > tp_2)) {
                            vec3 _e2144 = vo;
                            HdHit _e2145 = hd;
                            vec3 _e2146 = hd_over(_e2144, _e2145);
                            vo = _e2146;
                        }
                    }
                    float _e2147 = open;
                    if ((_e2147 > 0.02)) {
                        float tq_3 = ((567.0 - ro_23.y) / rd_23.y);
                        vec2 q2_4 = (ro_23.xz + (rd_23.xz * tq_3));
                        ivec2 _e2159 = sb_cell(q2_4);
                        if ((_e2159.y > -9)) {
                            vec2 _e2165 = sb_open(_e2159, _e6);
                            local_174 = (_e2165.x < 0.5);
                        } else {
                            local_174 = false;
                        }
                        bool _e2170 = local_174;
                        if (_e2170) {
                            vec3 wall_2 = ((vec3(0.6, 0.76, 0.95) * ((amb_16 * 1.3) + (sunc_16 * 0.25))) + (vec3(0.15, 0.2, 0.3) * pow(clamp((1.0 - rd_23.y), 0.0, 1.0), 3.0)));
                            vec3 _e2193 = vo;
                            vo = mix(_e2193, wall_2, (1.0 - heal));
                        }
                    }
                }
                vec3 _e2197 = glass;
                vec3 _e2198 = vo;
                float _e2199 = open;
                sky_c = mix(_e2197, _e2198, _e2199);
                if ((_e1822.d < 100000000.0)) {
                    float age_3 = _e1822.age;
                    float fade_c = (1.0 - smoothstep(42.0, 47.5, _e6));
                    float wsc = mix(0.6, 1.6, ((hk * hk) * hk));
                    float gap = ((((0.1 + (0.45 * smoothstep(0.0, 4.0, age_3))) + (2.2 * tear_2)) * (1.0 + (0.8 * smoothstep(250.0, 30.0, rq)))) * _e1822.w);
                    float wv_2 = max(gap, (pxw_4 * 0.6));
                    float core_1 = (smoothstep(wv_2, (wv_2 * 0.4), _e1822.d) * min((gap / max((pxw_4 * 0.6), 0.001)), 1.0));
                    vec3 _e2250 = sky_c;
                    vec3 _e2251 = vo;
                    vec3 _e2254 = col_5;
                    float _e2260 = open;
                    sky_c = mix(_e2250, (above_1 ? (_e2254 * 0.9) : (_e2251 * 0.6)), ((((core_1 * fade_c) * far_c_1) * (1.0 - _e2260)) * (1.0 - both)));
                    vec2 side_3 = normalize(((q_41 - _e1822.cp) + vec2(0.0001, 0.0)));
                    float _e2288 = seed_v();
                    float _e2292 = fh21_((floor((_e1822.cp / vec2(9.0))) + vec2(_e2288, 1.7)));
                    float lit_6 = (0.35 + ((1.1 * clamp((0.5 + (0.9 * dot(side_3, tv))), 0.0, 1.0)) * (0.55 + (0.9 * _e2292))));
                    float ew0_ = (((0.6 * _e1822.w) + 0.2) * wsc);
                    float ew_1 = max(ew0_, (pxw_4 * 0.7));
                    float cover_3 = min((ew0_ / max((pxw_4 * 0.7), 0.001)), 1.0);
                    float eq = (max((_e1822.d - (gap * 0.5)), 0.0) / ew_1);
                    float _e2336 = open;
                    float edge_2 = (((exp((-(eq) * eq)) * (1.0 - (core_1 * 0.7))) * (0.35 + (0.65 * cover_3))) * (1.0 - max(_e2336, both)));
                    float _e2349 = hd_flare(_e6);
                    float fresh = ((1.0 + (1.6 * exp((-(age_3) * 7.0)))) + ((2.5 * _e2349) * exp((-(rq) / 1400.0))));
                    float lineb = ((((((0.45 + (0.35 * day_2)) * fresh) * (0.45 + (0.55 * _e1822.w))) * lit_6) * (1.0 + (0.4 * hk))) * nk_3);
                    vec3 _e2376 = sky_c;
                    sky_c = (_e2376 + (((((vec3(0.85, 0.92, 1.0) * edge_2) * lineb) * 0.8) * fade_c) * far_c_1));
                    vec2 glk = floor((_e1822.cp / vec2(11.0)));
                    float _e2393 = seed_v();
                    float _e2399 = fh21_((glk + vec2((_e2393 * 0.71), 9.3)));
                    float _e2404 = seed_v();
                    float _e2408 = fh21_((glk + vec2(3.7, _e2404)));
                    float glt = (((_e6 - SB_SPREAD) - 0.02) - (0.5 * _e2408));
                    float glint_1 = ((step(0.55, _e2399) * exp(((-(glt) * glt) / 0.0036))) * (1.0 + (2.0 * (_e2399 - 0.55))));
                    vec3 _e2427 = sky_c;
                    float _e2433 = open;
                    sky_c = (_e2427 + ((((((sunc_16 * edge_2) * glint_1) * 2.2) * far_c_1) * (1.0 - _e2433)) * mix(0.4, 1.0, nk_3)));
                    float chipb = ((smoothstep((((gap * 0.5) + _e1822.chip) + (pxw_4 * 0.5)), ((gap * 0.5) + (_e1822.chip * 0.3)), _e1822.d) * step(0.05, _e1822.chip)) * (1.0 - core_1));
                    vec3 _e2464 = sky_c;
                    float _e2478 = open;
                    sky_c = (_e2464 + (((((((vec3(0.9, 0.95, 1.0) * chipb) * (0.2 + (0.25 * day_2))) * lit_6) * fade_c) * far_c_1) * (1.0 - _e2478)) * nk_3));
                    vec2 gq = floor((q_41 / vec2(1.4)));
                    float _e2488 = seed_v();
                    float _e2494 = fh21_((gq + vec2((_e2488 * 0.37), 5.1)));
                    float gd = length((((q_41 / vec2(1.4)) - gq) - vec2(0.5)));
                    float spark = (((step((0.985 - (0.02 * hk)), _e2494) * smoothstep(0.3, 0.1, gd)) * exp((-(_e1822.d) / (2.0 + (3.0 * hk))))) * smoothstep(1.2, 0.4, pxw_4));
                    float tw_2 = (0.5 + (0.5 * sin(((_e6 * (9.0 + (14.0 * _e2494))) + (_e2494 * 60.0)))));
                    vec3 _e2538 = sky_c;
                    float _e2546 = open;
                    sky_c = (_e2538 + (((((((sunc_16 * spark) * tw_2) * tw_2) * 0.6) * shift_t) * fade_c) * (1.0 - _e2546)));
                    float glow_2 = ((((exp((-(_e1822.d) / max((pxw_4 * 3.0), 4.0))) * 0.05) * fresh) * _e1822.w) * nk_3);
                    vec3 _e2565 = sky_c;
                    float _e2573 = open;
                    sky_c = (_e2565 + ((((vec3(0.6, 0.75, 1.0) * glow_2) * fade_c) * far_c_1) * (1.0 - _e2573)));
                    if ((_e1822.w > 0.45)) {
                        float _e2590 = onb;
                        float rim_1 = (((exp((-(_e1822.d) / max((pxw_4 * 0.9), 1.4))) * open0_) * (1.0 - _e2590)) * (1.0 - heal));
                        vec3 _e2597 = sky_c;
                        sky_c = (_e2597 + ((((vec3(0.75, 0.86, 1.0) * rim_1) * (0.35 + (0.45 * day_2))) * far_c_1) * nk_3));
                    }
                    if ((heal > 0.0)) {
                        local_175 = (heal < 1.0);
                    } else {
                        local_175 = false;
                    }
                    bool _e2618 = local_175;
                    if (_e2618) {
                        local_176 = (open0_ > 0.5);
                    } else {
                        local_176 = false;
                    }
                    bool _e2624 = local_176;
                    if (_e2624) {
                        float _e2637 = onb;
                        float seam = (exp((-(abs((min(_e1822.d, 10000.0) - heal_d))) / max((pxw_4 * 1.5), 2.5))) * (1.0 - _e2637));
                        vec3 _e2641 = sky_c;
                        sky_c = (_e2641 + (((((vec3(0.8, 0.9, 1.0) * seam) * 0.55) * (1.0 - heal)) * far_c_1) * nk_3));
                    }
                }
                vec3 _e2655 = sky_c;
                sky_c = (_e2655 + (((vec3(0.9, 0.95, 1.0) * ((exp((-(_e1822.tip) / max((pxw_4 * 1.2), 1.5))) * 0.9) + (exp((-(_e1822.tip) / 30.0)) * 0.04))) * far_c_1) * mix(0.4, 1.0, nk_3)));
            }
            float fk = mix(0.5, 1.0, nk_3);
            float pre = (smoothstep(8.72, SB_CRACK, _e6) * step(_e6, SB_CRACK));
            float fl_5 = (exp((-(max(dc_1, 0.0)) * 3.2)) * step(0.0, dc_1));
            float pt_1 = exp((-(rq) / max((pxw_4 * 2.5), 5.0)));
            vec3 _e2710 = sky_c;
            sky_c = (_e2710 + ((vec3(1.0, 1.0, 1.05) * fk) * (((((pre * pre) * pre) * pt_1) * 4.0) + (fl_5 * (((pt_1 * 9.0) + ((exp((-(rq) / 70.0)) * 0.8) * exp((-(max(dc_1, 0.0)) * 2.0)))) + ((exp((-(rq) / 500.0)) * 0.35) * exp((-(max(dc_1, 0.0)) * 7.0))))))));
            vec3 _e2755 = sky_c;
            float _e2760 = ring;
            sky_c = (_e2755 + ((((vec3(0.8, 0.88, 1.0) * _e2760) * 0.2) * fk) * far_c_1));
            vec3 _e2767 = sky_c;
            col_5 = _e2767;
        }
    }
    if (have) {
        local_177 = (stage != 1u);
    } else {
        local_177 = false;
    }
    bool _e2773 = local_177;
    if (_e2773) {
        local_178 = _e171;
    } else {
        local_178 = false;
    }
    bool _e2777 = local_178;
    if (_e2777) {
        local_179 = (_e6 < 9.25);
    } else {
        local_179 = false;
    }
    bool _e2783 = local_179;
    if (_e2783) {
        vec3 _e2784 = col_5;
        vec2 _e2785 = uv_8;
        vec3 _e2786 = skyl_4;
        vec3 _e2787 = lf_sky(_e2784, _e2785, ro_23, rd_23, _e6, C_1, px_a_4, _e2786, sunc_16, amb_16, nk_3, day_2, L_12);
        col_5 = _e2787;
    }
    bool _e2788 = pane_hit;
    if (_e2788) {
        vec3 _e2789 = pane_c;
        col_5 = _e2789;
    }
    float _e2791 = hd.t;
    if ((_e2791 < 100000000.0)) {
        if ((rd_23.y > 0.0)) {
            local_180 = (ro_23.y < SB_H);
        } else {
            local_180 = false;
        }
        bool _e2808 = local_180;
        float tq_4 = (_e2808 ? ((SB_H - ro_23.y) / rd_23.y) : 1000000000.0);
        float _e2812 = hd.t;
        if ((_e2812 < tq_4)) {
            vec3 _e2814 = col_5;
            HdHit _e2815 = hd;
            vec3 _e2816 = hd_over(_e2814, _e2815);
            col_5 = _e2816;
        }
    }
    if (have) {
        local_181 = (stage != 1u);
    } else {
        local_181 = false;
    }
    bool _e2822 = local_181;
    if (_e2822) {
        bool _e2825 = pane_hit;
        if (!(_e2825)) {
            local_183 = !(_e171);
        } else {
            local_183 = true;
        }
        bool _e2831 = local_183;
        local_182 = _e2831;
    } else {
        local_182 = false;
    }
    bool _e2833 = local_182;
    if (_e2833) {
        float _e2834 = near_t;
        bool _e2835 = pane_hit;
        vec3 pw_2 = (ro_23 + (rd_23 * ((_e2835 ? _e2834 : scene_len_2) + 0.04)));
        float _e2842 = sb_w(0u);
        int n_23 = int(_e2842);
        bool loop_init_63 = true;
        while(true) {
            if (!loop_init_63) {
                int _e2988 = i_55;
                i_55 = (_e2988 + 1);
            }
            loop_init_63 = false;
            int _e2846 = i_55;
            if ((_e2846 < SB_NS)) {
            } else {
                break;
            }
            {
                int _e2849 = i_55;
                if ((_e2849 >= n_23)) {
                    break;
                }
                int _e2852 = i_55;
                uint b_53 = (SB_SH + (uint(_e2852) * SB_SW));
                float _e2859 = sb_w((b_53 + 13u));
                if ((_e6 < _e2859)) {
                    continue;
                }
                int _e2861 = i_55;
                SbPose _e2862 = sb_pose(_e2861, _e6);
                float _e2865 = sb_w((b_53 + 9u));
                vec3 _e2869 = sb_qinv(_e2862.q, (pw_2 - _e2862.c));
                if (!((abs((_e2869.y + (0.5 * _e2865))) > 1.7))) {
                    int _e2881 = i_55;
                    float _e2882 = sb_inset(_e2869.xz, _e2881);
                    local_184 = (_e2882 < 0.5);
                } else {
                    local_184 = true;
                }
                bool _e2886 = local_184;
                if (_e2886) {
                    continue;
                }
                float _e2890 = sb_w((b_53 + 10u));
                float _e2895 = sb_w((b_53 + 11u));
                int _e2897 = sb_sky((_e2869.x + _e2890), (_e2869.z + _e2895));
                vec3 cellb = floor(((pw_2 + vec3(0.5, 0.0, 0.5)) * 4.0));
                int _e2906 = i_55;
                float _e2912 = fh31_((cellb + vec3(3.1, 0.0, float(_e2906))));
                int _e2913 = i_55;
                float _e2919 = fh31_((cellb + vec3(7.7, 1.0, float(_e2913))));
                vec2 hj_1 = (vec2(_e2912, _e2919) - vec2(0.5));
                vec3 _e2929 = sb_qrot(_e2862.q, vec3(0.0, -1.0, 0.0));
                vec3 t1_10 = normalize((cross(_e2929, vec3(0.0, 0.0, 1.0)) + vec3(0.0001, 0.0, 0.0)));
                vec3 t2_1 = cross(_e2929, t1_10);
                vec3 nj = normalize((_e2929 + (((t1_10 * hj_1.x) + (t2_1 * hj_1.y)) * 0.17)));
                float rf_2 = max(dot(reflect(rd_23, nj), L_12), 0.0);
                float rs_6 = max(dot(reflect(rd_23, _e2929), L_12), 0.0);
                float fres_1 = (0.04 + (0.96 * pow((1.0 - abs(dot(_e2929, rd_23))), 5.0)));
                vec3 _e2969 = col_5;
                col_5 = (_e2969 + ((sunc_16 * ((pow(rf_2, 1400.0) * 5.0) + ((pow(rs_6, 60.0) * 0.14) * fres_1))) * ((_e2897 == 2) ? 0.3 : 1.0)));
                break;
            }
        }
    }
    if (have) {
        if ((stage == 2u)) {
            dust = up;
        } else {
            float _e2999 = dust_far;
            vec4 _e3005 = sb_dust(ro_23, rd_23, ((stage == 1u) ? scene_len_2 : _e2999), _e6, in_1.position.xy, sunc_16, amb_16, L_12);
            dust = _e3005;
            float _e3006 = dust_far;
            vec4 _e3012 = hd_dust(ro_23, rd_23, ((stage == 1u) ? scene_len_2 : _e3006), _e6, in_1.position.xy, sunc_16, amb_16, L_12);
            vec4 _e3013 = dust;
            float _e3016 = dust.w;
            float _e3021 = dust.w;
            dust = vec4((_e3013.xyz + (_e3016 * _e3012.xyz)), (_e3021 * _e3012.w));
        }
    }
    if ((stage == 1u)) {
        vec4 _e3027 = dust;
        return SbOut(_e3027, vec4(min(scene_len_2, 60000.0), 0.0, 0.0, 0.0));
    }
    vec3 _e3035 = col_5;
    float _e3037 = dust.w;
    vec4 _e3039 = dust;
    col_5 = ((_e3035 * _e3037) + _e3039.xyz);
    if (have) {
        local_185 = (_e6 < 8.65);
    } else {
        local_185 = false;
    }
    bool _e3047 = local_185;
    if (_e3047) {
        float _e3048 = dust_far;
        vec4 _e3051 = lf_dust(ro_23, rd_23, _e3048, _e6, in_1.position.xy, sunc_16, amb_16, L_12);
        vec3 _e3052 = col_5;
        col_5 = ((_e3052 * _e3051.w) + _e3051.xyz);
        float _e3057 = dust_far;
        vec4 _e3058 = lf_trail(ro_23, rd_23, _e3057, _e6, sunc_16, amb_16);
        vec3 _e3059 = col_5;
        col_5 = ((_e3059 * _e3058.w) + _e3058.xyz);
    }
    if (have) {
        float _e3064 = near_t;
        vec4 _e3065 = sb_shock(ro_23, rd_23, _e3064, _e6, sunc_16, amb_16);
        float _e3067 = dust.w;
        float hide_1 = sqrt(_e3067);
        vec3 _e3069 = col_5;
        col_5 = ((_e3069 * mix(1.0, _e3065.w, hide_1)) + (_e3065.xyz * hide_1));
        float _e3077 = near_t;
        vec4 _e3080 = hd_shock(ro_23, rd_23, _e3077, _e6, in_1.position.xy, hide_1, sunc_16, amb_16);
        vec3 _e3081 = col_5;
        col_5 = ((_e3081 * _e3080.w) + _e3080.xyz);
    }
    if (have) {
        local_186 = (_e6 > SB_COLLAPSE);
    } else {
        local_186 = false;
    }
    bool _e3091 = local_186;
    if (_e3091) {
        vec3 _e3092 = col_5;
        float _e3093 = near_t;
        vec3 _e3094 = sb_glitter_light(ro_23, rd_23, _e3093, _e6, px_a_4, sunc_16, amb_16);
        float _e3096 = near_t;
        vec3 _e3097 = sb_spray_light(ro_23, rd_23, _e3096, _e6, px_a_4, sunc_16, amb_16);
        col_5 = ((_e3092 + _e3094) + _e3097);
    }
    if (have) {
        float _e3100 = sb_w(0u);
        int n_24 = int(_e3100);
        bool loop_init_64 = true;
        while(true) {
            if (!loop_init_64) {
                int _e3182 = i_56;
                i_56 = (_e3182 + 1);
            }
            loop_init_64 = false;
            int _e3106 = i_56;
            if ((_e3106 <= SB_NS)) {
            } else {
                break;
            }
            {
                int _e3109 = i_56;
                SbImpact _e3110 = sb_impact(_e3109, n_24);
                float a_53 = (_e6 - _e3110.hit);
                if (_e3110.ok) {
                    local_187 = (a_53 > 0.0);
                } else {
                    local_187 = false;
                }
                bool _e3119 = local_187;
                if (_e3119) {
                    local_188 = (a_53 < 1.5);
                } else {
                    local_188 = false;
                }
                bool _e3125 = local_188;
                if (_e3125) {
                    vec3 foot_5 = _e3110.foot;
                    float dist_1 = length((foot_5 - ro_23));
                    float _e3129 = flash;
                    flash = (_e3129 + ((exp((-(a_53) * 5.0)) * 0.5) / (1.0 + (dist_1 / 400.0))));
                    vec3 fp_1 = ((foot_5 + vec3(0.0, 6.0, 0.0)) - ro_23);
                    float ang_13 = acos(clamp(dot(normalize(fp_1), rd_23), -1.0, 1.0));
                    vec3 _e3154 = col_5;
                    col_5 = (_e3154 + ((vec3(1.0, 0.98, 0.95) * exp((-(a_53) * 14.0))) * ((exp((-(ang_13) / ((px_a_4 * 5.0) + 0.0015))) * 2.5) + (exp((-(ang_13) / 0.03)) * 0.25))));
                }
            }
        }
        vec3 _e3185 = col_5;
        float _e3186 = flash;
        float _e3196 = flash;
        col_5 = ((_e3185 * (1.0 + (_e3186 * 0.6))) + ((vec3(0.8, 0.85, 0.95) * _e3196) * 0.25));
        float snap_1 = ((exp((-(max((_e6 - SB_CRACK), 0.0)) * 11.0)) * step(SB_CRACK, _e6)) * mix(0.3, 0.55, nk_3));
        vec3 _e3216 = col_5;
        col_5 = ((_e3216 * (1.0 + snap_1)) + (((vec3(0.85, 0.9, 1.0) * snap_1) * 0.35) * mix(0.2, 1.0, nk_3)));
        float dim_2 = (smoothstep(SB_COLLAPSE, 15.03, _e6) * (1.0 - smoothstep(SB_HEAL, SB_HEALED, _e6)));
        float seen_by = (smoothstep(19.449999, 19.85, _e6) * (1.0 - smoothstep(21.15, 26.15, _e6)));
        vec3 _e3250 = col_5;
        vec3 _e3251 = col_5;
        col_5 = mix(_e3250, (_e3251 * vec3(0.86, 0.88, 0.95)), (dim_2 * 0.55));
        vec3 _e3260 = col_5;
        col_5 = (_e3260 * (1.0 - (0.16 * seen_by)));
    }
    vec3 _e3266 = col_5;
    vec3 _e3274 = hd_lens(_e3266, ro_23, _e6, in_1.position.xy, ((sunc_16 * 0.45) + (amb_16 * 0.9)));
    col_5 = _e3274;
    vec3 _e3275 = col_5;
    col_5 = mix(_e191, _e3275, fade_all);
    vec3 _e3277 = col_5;
    vec3 _e3281 = linear_to_srgb(max(_e3277, vec3(0.0)));
    return SbOut(vec4(_e3281, 1.0), vec4(0.0));
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    SbOut _e10 = skybreak(in_, 0u, vec4(0.0, 0.0, 0.0, 1.0), vec2(1000000000.0, 1.0));
    _fs2p_location0 = _e10.c;
    return;
}

