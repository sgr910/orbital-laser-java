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
struct VcS {
    float t;
    float a;
    float c;
    float H;
    float Hb;
    float Rt;
    float Rb;
    float Hd;
    float dRb;
    float Ru;
    float dRu;
    float hu;
    float rf;
    float rfm;
    float dRf;
    float ftop;
    float cov;
    float thin;
    float px;
    float fine;
};
struct VcB {
    float d;
    float dc;
    float du;
    float df;
    float e;
    float land;
    float rho;
    float ang;
};
struct VcFlash {
    vec3 p;
    float k;
    float ring;
    float id;
    float a;
    uint n;
    uint kind;
};
struct VcFlashes {
    VcFlash f[3];
};
struct VcBomb {
    vec3 p0_;
    vec3 v;
    float t0_;
    float tl;
};
struct VcLight {
    vec3 L;
    vec3 sunc;
    vec3 skyl;
    vec3 amb;
    vec3 haze;
    float day;
    float warm;
    float sun_up;
    uint seed;
    float night;
};
struct VcMarch {
    vec3 c;
    float tr;
    float t;
};
struct VcSh {
    float t;
    vec3 n;
    int m;
};
struct VmS {
    bool on;
    bool fire;
    bool fly;
    float t;
    float eh;
    float H;
    float Hb;
    vec4 hk;
    float sl;
    float cw;
    float cd;
    float open;
    float ylo;
    float yhi;
    float front;
};
struct VcOut {
    vec4 c;
    vec4 e;
};
struct VmHit {
    vec3 c;
    float t;
    float id;
};
struct VmSh {
    float t;
    vec3 n;
    uint i;
    uint face;
    vec3 lp;
};
struct VmPl {
    float t;
    vec3 n;
    vec2 rest;
    uint kind;
    uint i;
    float dep;
    float y;
    float vis;
    bool lodged;
};
struct VmC {
    vec3 top;
    vec3 under;
    uint w2_;
};
struct VmRock {
    bool on;
    uint hs;
    float t;
    vec3 e;
    float size;
    float h;
};
struct VmAir {
    float steam;
    float dust;
    float up;
    float crack;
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
const float VC_LEN = 88.0;
const float VC_HIT = 4.5;
const float VC_CRACK = 6.0;
const float VC_ERUPT = 18.0;
const float VC_LIGHT = 26.0;
const float VC_DARK = 36.0;
const float VC_COLLAPSE = 50.0;
const float VC_LIFT = 66.0;
const float VC_RED = 80.0;
const float VC_RING = 280.0;
const float VC_SPREAD = 28.0;
const float VC_P = 6.0;
const float VC_HU = 1500.0;
const float VC_V = 343.0;
const float VC_DM = 190.0;
const float VC_DUST = 8.0;
const float VC_ST = 1.35;
const float VC_ST_AIR = 2.5;
const float VC_HOLD = 0.3;
const uint VC_BOMB = 16u;
const uint VC_BW = 8u;
const float VC_G = 28.0;
const uint VC_HF = 1024u;
const mat3x3 VC_R1_ = mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222));
const mat3x3 VC_R2_ = mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971));
const mat3x3 VC_R3_ = mat3x3(vec3(-0.9891, -0.1223, 0.0816), vec3(0.0968, -0.9594, -0.2651), vec3(0.1107, -0.2543, 0.9608));
const float VC_BOLTS_AHEAD = 0.5;
const float VC_BOLTS_ASIDE = 0.13;
const float VC_CHANNELS = 0.76;
const float VC_LEAD = 0.075;
const float VC_FL_END = 0.39;
const float VC_BEAM_R = 13.0;
const float VC_CHAN_W = 4.0;
const float VC_KINK_LEN = 260.0;
const float VC_THRU = 0.55;
const float VC_FOOT_R2_ = 6000.0;
const float VC_IGN = 1.3;
const float VC_ARRIVE = 3.4;
const float VC_AIM = 3.3;
const float VC_LOCK = 4.0;
const float VC_OFF = 7.1;
const float VC_BURN = 8.6;
const float VC_SAT_END = 12.0;
const float VC_HR = 14.0;
const vec4 VC_SAT_TAB[41] = vec4[41](vec4(400.0, -220.0, 70.0, -50.0), vec4(407.0, -225.0, 70.0, -50.0), vec4(414.0, -230.0, 70.0, -50.0), vec4(421.0, -235.0, 70.0, -50.0), vec4(428.0, -240.0, 70.0, -50.0), vec4(435.0, -245.0, 70.0, -50.0), vec4(438.0, -246.0, -10.0, 30.0), vec4(433.0, -239.0, -90.0, 110.0), vec4(420.0, -228.0, -170.0, 110.0), vec4(403.0, -217.0, -170.0, 110.0), vec4(386.0, -206.0, -170.0, 110.0), vec4(369.0, -195.0, -170.0, 110.0), vec4(352.0, -184.0, -170.0, 110.0), vec4(335.0, -173.0, -170.0, 110.0), vec4(319.0, -162.0, -141.0, 115.0), vec4(307.0, -150.0, -119.0, 125.0), vec4(295.0, -138.0, -117.0, 121.0), vec4(281.0, -123.0, -159.0, 162.0), vec4(263.0, -105.0, -204.0, 202.0), vec4(242.0, -84.0, -220.0, 215.0), vec4(220.0, -63.0, -213.0, 209.0), vec4(199.0, -43.0, -197.0, 196.0), vec4(180.0, -24.0, -181.0, 186.0), vec4(163.0, -6.0, -164.0, 162.0), vec4(149.0, 7.0, -129.0, 98.0), vec4(138.0, 12.0, -81.0, 10.0), vec4(132.0, 8.0, -40.0, -82.0), vec4(129.0, -4.0, -22.0, -162.0), vec4(126.0, -23.0, -34.0, -210.0), vec4(121.0, -43.0, -69.0, -196.0), vec4(112.0, -58.0, -117.0, -111.0), vec4(97.0, -63.0, -170.0, 21.0), vec4(79.0, -55.0, -203.0, 130.0), vec4(58.0, -40.0, -212.0, 180.0), vec4(39.0, -25.0, -168.0, 110.0), vec4(24.0, -17.0, -124.0, 61.0), vec4(14.0, -12.0, -79.0, 31.0), vec4(8.0, -9.0, -57.0, 26.0), vec4(3.0, -7.0, -36.0, 25.0), vec4(0.0, -4.0, -18.0, 19.0), vec4(-1.0, -3.0, 0.0, 0.0));
const float VC_WING_OUT = 3.2;
const float VC_WING_IN = 7.5;
const float VC_PH = 760.0;
const float VC_PT = 8.0;
const float VM_HALF = 480.0;
const float VM_STEP = 4.0;
const uint VM_W0_ = 73728u;
const uint VM_GW = 241u;
const float VM_ERUPT = 18.0;
const uint VM_W2_ = 189890u;
const uint VM_PLATE = 69036u;
const uint VM_PW = 16u;
const uint VM_COLS = 58081u;
const uint VM_BASE = 65536u;
const float VM_GONE = 19.0;
const float VM_FIREOUT = 19.5;
const float VM_FLYEND = 38.0;
const float VL_END = 86.0;
const float VM_SWELL = 7.0;
const float VM_HUSH = 17.0;
const float VM_H = 285.0;
const float VM_TH = 2.5;
const float VM_BRK = 18.7;
const float VM_TSIZE = 64.0;
const int VM_TN = 15;
const uint VM_TILE = 65552u;
const uint VM_SHARDS = 56u;
const uint VM_SHARD = 66048u;
const uint VM_SW = 26u;
const float VM_G = 34.0;
const uint VM_FLY = 95u;
const uint VL_N = 10u;
const uint VL_BASE = 72636u;
const uint VL_W = 16u;
const uint VL_MAP = 72536u;
const uint VM_FLT = 71736u;
const float VL_FADE = 0.45;
const float VL_SEEN = 470.0;
const float VL_EASE = 3.5;
const uint VM_SLAB = 72136u;
const uint VM_W1_ = 131809u;
const float VM_RAD = 400.0;
const float VM_CHUNKEND = 32.5;
const float VM_FLAT = 0.6;
const float VM_CN = 60.0;
const uint VM_BOULDS = 40u;
const uint VM_BOULD = 68336u;
const uint VM_BW = 16u;
const uint VM_FOUNTS = 44u;
const uint VM_FOUNT = 67736u;
const float VM_GF = 20.0;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform sampler2D _group_0_binding_5_fs;

float vc_hf_n = 0.0;

float vc_hf_r = 0.0;

VcS vs = VcS(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

vec2 vc_px = vec2(0.0);

vec4 vc_lw = vec4(0.0);

vec4 vc_cq = vec4(0.0);

vec4 vc_cb = vec4(0.0);

vec4 vc_cw = vec4(0.0);

float vc_cy = 0.0;

float vc_cs = 0.0;

vec2 vc_lsy = vec2(0.0);

vec4 vc_tk = vec4(0.0);

vec2 vc_tx = vec2(0.0);

float vc_cm = 0.0;

VmS vm = VmS(false, false, false, 0.0, 0.0, 0.0, 0.0, vec4(0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

bool vm_none = false;

float vm_got = -2.0;

bool vm_lkd = false;

VmSh vm_lsh = VmSh(0.0, vec3(0.0), 0u, 0u, vec3(0.0));

uvec4 vm_only = uvec4(0u);

VmPl vm_lpl = VmPl(0.0, vec3(0.0), vec2(0.0), 0u, 0u, 0.0, 0.0, 0.0, false);

vec3 vm_plc = vec3(0.0);

float vm_plk = 0.0;

bool vm_rocky = true;

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_word(ivec2 q) {
    vec4 _e3 = texelFetch(_group_0_binding_5_fs, q, 0);
    uvec4 c_39 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_39.x | (c_39.y << 8u)) | (c_39.z << 16u)) | (c_39.w << 24u));
}

uint md_len() {
    uvec2 d_11 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    uint _e11 = md_word(ivec2((int(d_11.x) - 1), (int(d_11.y) - 1)));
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
    float n_11 = _group_0_binding_4_fs.view_params.x;
    float f_3 = _group_0_binding_4_fs.view_params.y;
    return ((n_11 * f_3) / ((depth_1 * (f_3 - n_11)) + n_11));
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
    int i_32 = int((_e5 + 0.5));
    if ((i_32 <= 0)) {
        return c_3;
    }
    switch(i_32) {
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
    vec2 i_33 = floor(p_2);
    vec2 f_4 = fract(p_2);
    vec2 u_9 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = hash21_(i_33);
    float _e15 = hash21_((i_33 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_33 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_33 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e20, _e25, u_9.x), u_9.y);
}

float fbm(vec2 p_3) {
    vec2 o_21 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_21);
    vec2 q2_ = ((q1_ * 2.03) + o_21);
    vec2 q3_ = ((q2_ * 2.03) + o_21);
    vec2 q4_ = ((q3_ * 2.03) + o_21);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_34 = floor(p_4);
    vec3 f_5 = fract(p_4);
    vec3 u_10 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = hash31_(i_34);
    float _e16 = hash31_((i_34 + vec3(1.0, 0.0, 0.0)));
    float a_28 = mix(_e10, _e16, u_10.x);
    float _e24 = hash31_((i_34 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_34 + vec3(1.0, 1.0, 0.0)));
    float b_22 = mix(_e24, _e30, u_10.x);
    float _e38 = hash31_((i_34 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_34 + vec3(1.0, 0.0, 1.0)));
    float c_40 = mix(_e38, _e44, u_10.x);
    float _e52 = hash31_((i_34 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_34 + vec3(1.0, 1.0, 1.0)));
    float d_12 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_28, b_22, u_10.y), mix(c_40, d_12, u_10.y), u_10.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_27 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_11 = ((q_27 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_27);
    float _e22 = vnoise3_(r_11);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_18 = ((x * 747796405u) + 2891336453u);
    uint w_7 = (((s_18 >> ((s_18 >> 28u) + 4u)) ^ s_18) * 277803737u);
    return ((w_7 >> 22u) ^ w_7);
}

float fh21_(vec2 p_6) {
    uvec2 q_28 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_28.y);
    uint _e8 = pcg((q_28.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_29 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_29.z);
    uint _e9 = pcg((q_29.y ^ _e7));
    uint _e11 = pcg((q_29.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_35 = floor(p_8);
    vec2 f_6 = fract(p_8);
    vec2 u_11 = ((f_6 * f_6) * (vec2(3.0) - (2.0 * f_6)));
    float _e10 = fh21_(i_35);
    float _e15 = fh21_((i_35 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_35 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_35 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_11.x), mix(_e22, _e27, u_11.x), u_11.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_36 = floor(p_10);
    vec3 f_7 = fract(p_10);
    vec3 u_12 = ((f_7 * f_7) * (vec3(3.0) - (2.0 * f_7)));
    float _e10 = fh31_(i_36);
    float _e16 = fh31_((i_36 + vec3(1.0, 0.0, 0.0)));
    float a_29 = mix(_e10, _e16, u_12.x);
    float _e24 = fh31_((i_36 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_36 + vec3(1.0, 1.0, 0.0)));
    float b_23 = mix(_e24, _e30, u_12.x);
    float _e38 = fh31_((i_36 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_36 + vec3(1.0, 0.0, 1.0)));
    float c_41 = mix(_e38, _e44, u_12.x);
    float _e52 = fh31_((i_36 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_36 + vec3(1.0, 1.0, 1.0)));
    float d_13 = mix(_e52, _e58, u_12.x);
    return mix(mix(a_29, b_23, u_12.y), mix(c_41, d_13, u_12.y), u_12.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_10 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_10));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_10));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_10));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_10));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_11 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_11));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_11));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_11));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_12 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_12));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_12));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_12));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_12));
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
    float c_42 = cos(_e0);
    float s_19 = sin(_e0);
    return vec4(c_42, s_19, -(s_19), c_42);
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
    float amp_1 = (len * 0.2);
    float _e10 = vnoise(vec2(((u * 4.0) + seed), tq));
    float n1_ = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_ = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp_1) + ((n2_ * amp_1) * 0.38)) + ((n3_ * amp_1) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_4 = max(length(ab), 0.0001);
    vec2 dir_2 = (ab / vec2(len_4));
    vec2 nrm = vec2(-(dir_2.y), dir_2.x);
    vec2 ap = (p_13 - a_1);
    float u_13 = clamp((dot(ap, dir_2) / len_4), 0.0, 1.0);
    float _e23 = bolt_disp(len_4, u_13, seed_1, tq_1);
    float off = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_2) - (u_13 * len_4));
    float d_14 = length(vec2(off, along));
    float w_8 = (wid * (1.0 - (0.75 * u_13)));
    float core_1 = exp(-(pow((d_14 / w_8), 2.0)));
    float g_1 = (1.0 / (1.0 + pow((d_14 / (w_8 * 3.0)), 2.0)));
    return vec3(core_1, (g_1 * g_1), u_13);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_14 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_15 = length((p_14 - (a_2 + (ab_1 * u_14))));
    float ww = (w * (1.0 - (0.65 * u_14)));
    return vec2(exp(-(pow((d_15 / ww), 2.0))), (1.0 / (1.0 + pow((d_15 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_30 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_16 = ((r * cos(a_30)) - (R * 0.5));
    return (exp(-(pow((d_16 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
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
    vec3 q_30 = (d_2 * 140.0);
    vec3 f_8 = (fract(q_30) - vec3(0.5));
    float _e11 = fh31_((floor(q_30) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_8, f_8)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_13 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_13));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_13));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_13));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_13));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_43 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_43, _e14, (sky_env * 0.94));
    }
    return c_43;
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
    float c_44 = cos(ang_1);
    float s_20 = sin(ang_1);
    return (((v_3 * c_44) + (cross(a_3, v_3) * s_20)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_44)));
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
    float z_1 = sqrt(clamp((1.0 - (rs / max(r_3, 0.001))), 0.0, 1.0));
    return vec3(pow(z_1, 0.7), pow(z_1, 1.6), pow(z_1, 2.6));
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
    vec3 ta_2 = ((vec3(-1.0) - ro_l) * inv);
    vec3 tb_2 = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta_2, tb_2);
    vec3 thi = max(ta_2, tb_2);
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
    float s_21 = (min(ft, BH_END) - _e24);
    if ((s_21 <= 0.0)) {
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
    float ub = (s_21 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_15 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_15);
    float th_2 = (_e31 - (((3.0 + (3.0 * _e37)) * u_15) * u_15));
    float lift = smoothstep(0.0, 0.45, u_15);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th_2), 0.0, sin(th_2)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_15));
    vec3 dp = (H_1 + (((E1_ * cos(th_2)) + (E2_ * sin(th_2))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_21);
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
        vec3 tdir = ((E1_ * sin(th_2)) - (E2_ * cos(th_2)));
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
    float b_24 = length((H_2 - (rd_1 * tc)));
    float t0_1 = max((tc - infl), 0.0);
    if ((b_24 < infl)) {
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
                float r_12 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_12);
                if ((r_12 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_12 > 12.5)) {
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
                float dt_1 = clamp(((r_12 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev_1 = pp;
                float r2_1 = (r_12 * r_12);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_1 * r2_1) * r_12))) * dt_1)));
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
                        float rot = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_31 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_31 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_8));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_2 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_2) * 0.95) * hot);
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
        float w_9 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_9));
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
            vec2 uvb = mix(uv2_, _e311.xy, w_9);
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
                local_17 = (w_9 < 0.01);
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
        L.w = w_9;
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
    vec3 i_37 = floor(p_15);
    vec3 f_9 = (p_15 - i_37);
    vec3 u_16 = (((f_9 * f_9) * f_9) * ((f_9 * ((f_9 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_37);
    float n000_ = dot(_e15, f_9);
    vec3 _e22 = grad3_((i_37 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_9 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_37 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_9 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_37 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_9 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_37 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_9 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_37 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_9 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_37 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_9 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_37 + vec3(1.0, 1.0, 1.0)));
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
    vec2 i_38 = floor(p_17);
    vec2 f_10 = (p_17 - i_38);
    vec2 u_17 = (((f_10 * f_10) * f_10) * ((f_10 * ((f_10 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_38);
    float a_31 = dot(_e15, f_10);
    vec2 _e21 = grad2_((i_38 + vec2(1.0, 0.0)));
    float b_25 = dot(_e21, (f_10 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_38 + vec2(0.0, 1.0)));
    float c_45 = dot(_e31, (f_10 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_38 + vec2(1.0, 1.0)));
    float d_17 = dot(_e41, (f_10 - vec2(1.0, 1.0)));
    return ((mix(mix(a_31, b_25, u_17.x), mix(c_45, d_17, u_17.x), u_17.y) * 0.9) + 0.5);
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
    uint i_39 = uint(fi_4);
    uint s_22 = uint(seed_11);
    float _e5 = mh(i_39, s_22, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_39, s_22, 6u);
        uint c_46 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_46, s_22, 1u);
        float ca_5 = (_e18 * TAU);
        float _e23 = mh(c_46, s_22, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_39, s_22, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_39, s_22, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca_5), sin(ca_5)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_46, s_22, 3u);
        float _e54 = mh(i_39, s_22, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_39, s_22, 1u);
    float a_32 = (_e60 * TAU);
    float _e65 = mh(i_39, s_22, 2u);
    float r_13 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_39, s_22, 3u);
    return vec3((cos(a_32) * r_13), (sin(a_32) * r_13), (2.5 + (9.5 * _e75)));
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
    float t_17 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_17) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_17) - (a_5 + (ab_2 * _e37)))), t_17, _e42);
}

float vc_gc(uint hx, uint hy, uint hz, vec3 f) {
    uint _e6 = pcg(((hx ^ hy) ^ hz));
    vec3 g_3 = ((vec3(float((_e6 >> 21u)), float(((_e6 >> 10u) & 2047u)), float((_e6 & 1023u))) * vec3(0.0009770396, 0.0009770396, 0.0019550342)) - vec3(1.0));
    return dot(g_3, f);
}

float vc_gn3_(vec3 p_19) {
    vec3 i_40 = floor(p_19);
    vec3 f_11 = (p_19 - i_40);
    vec3 u_18 = (((f_11 * f_11) * f_11) * ((f_11 * ((f_11 * 6.0) - vec3(15.0))) + vec3(10.0)));
    uvec3 c_47 = uvec3(ivec3(i_40));
    uint x0_1 = (c_47.x * 73856093u);
    uint x1_1 = (x0_1 + 73856093u);
    uint y0_1 = (c_47.y * 19349663u);
    uint y1_ = (y0_1 + 19349663u);
    uint z0_ = (c_47.z * 83492791u);
    uint z1_ = (z0_ + 83492791u);
    vec3 e_2 = vec3(1.0, 0.0, 0.0);
    float _e36 = vc_gc(x0_1, y0_1, z0_, f_11);
    float _e39 = vc_gc(x1_1, y0_1, z0_, (f_11 - e_2.xyy));
    float _e42 = vc_gc(x0_1, y1_, z0_, (f_11 - e_2.yxy));
    float _e45 = vc_gc(x1_1, y1_, z0_, (f_11 - e_2.xxy));
    float _e48 = vc_gc(x0_1, y0_1, z1_, (f_11 - e_2.yyx));
    float _e51 = vc_gc(x1_1, y0_1, z1_, (f_11 - e_2.xyx));
    float _e54 = vc_gc(x0_1, y1_, z1_, (f_11 - e_2.yxx));
    float _e57 = vc_gc(x1_1, y1_, z1_, (f_11 - e_2.xxx));
    float a_33 = mix(mix(_e36, _e39, u_18.x), mix(_e42, _e45, u_18.x), u_18.y);
    float b_26 = mix(mix(_e48, _e51, u_18.x), mix(_e54, _e57, u_18.x), u_18.y);
    return ((mix(a_33, b_26, u_18.z) * 0.75) + 0.5);
}

float vc_w(uint i_8) {
    uint _e1 = md_len();
    if ((i_8 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_8);
    return uintBitsToFloat(_e4);
}

void vc_land_set() {
    bool local_18 = false;
    float _e2 = vc_w(VC_HF);
    vc_hf_n = _e2;
    float _e5 = vc_w(1025u);
    vc_hf_r = _e5;
    float _e7 = vc_hf_n;
    uint n_12 = uint((_e7 + 0.5));
    float _e12 = vc_hf_n;
    if (!((_e12 < 2.0))) {
        uint _e18 = md_len();
        local_18 = (_e18 < (1032u + (n_12 * n_12)));
    } else {
        local_18 = true;
    }
    bool _e24 = local_18;
    if (_e24) {
        vc_hf_n = 0.0;
        return;
    } else {
        return;
    }
}

float vc_land(vec2 q_3) {
    float nf = vc_hf_n;
    if ((nf < 2.0)) {
        return 0.0;
    }
    uint n_13 = uint((nf + 0.5));
    float R_2 = vc_hf_r;
    float step_ = ((2.0 * R_2) / (nf - 1.0));
    vec2 fc = clamp(((q_3 + vec2(R_2)) / vec2(step_)), vec2(0.0), vec2((nf - 1.001)));
    uvec2 i0_ = uvec2(floor(fc));
    vec2 t_18 = (fc - floor(fc));
    uint base = ((1032u + (i0_.y * n_13)) + i0_.x);
    uint _e36 = md_at(base);
    uint _e42 = md_at((base + 1u));
    uint _e47 = md_at((base + n_13));
    uint _e54 = md_at(((base + n_13) + 1u));
    vec4 h_14 = vec4(float((_e36 & 65535u)), float((_e42 & 65535u)), float((_e47 & 65535u)), float((_e54 & 65535u)));
    return ((mix(mix(h_14.x, h_14.y, t_18.x), mix(h_14.z, h_14.w, t_18.x), t_18.y) / 8.0) - 512.0);
}

float vc_front(float c_11) {
    return ((VC_RING + (25.0 * c_11)) + (490.0 * (1.0 - exp((-(c_11) / 14.0)))));
}

float vc_rr(float hy_1) {
    return (VC_RING - (155.0 * smoothstep(0.0, 190.0, hy_1)));
}

float vc_ww(float hy_2) {
    return (((76.0 + (0.52 * min(hy_2, 190.0))) + (0.13 * clamp((hy_2 - 190.0), 0.0, 330.0))) + (0.24 * max((hy_2 - 520.0), 0.0)));
}

void vc_set_state(float time_1) {
    VcS s_2 = VcS(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    s_2.t = time_1;
    s_2.a = (time_1 - VC_ERUPT);
    s_2.c = (time_1 - VC_COLLAPSE);
    float _e10 = s_2.a;
    float a_34 = max(_e10, 0.0);
    s_2.Rb = ((300.0 + (400.0 * (1.0 - exp((-(a_34) / 2.8))))) * (1.0 - (0.1 * smoothstep(10.0, 28.0, a_34))));
    s_2.dRb = (143.0 * exp((-(a_34) / 2.8)));
    s_2.Hd = (130.0 + (270.0 * (1.0 - exp((-(a_34) / 3.0)))));
    float _e52 = s_2.Hd;
    s_2.H = (_e52 + (1560.0 * (1.0 - exp((-(max((a_34 - 4.0), 0.0)) / 7.5)))));
    float _e68 = s_2.H;
    s_2.Rt = (470.0 + (0.2 * min(_e68, 1500.0)));
    float _e77 = s_2.H;
    float _e79 = s_2.c;
    float _e85 = s_2.c;
    float _e91 = s_2.c;
    s_2.Hb = ((_e77 - ((13.0 * max(_e79, 0.0)) * max(_e85, 0.0))) - (8.0 * max(_e91, 0.0)));
    float u_19 = max((time_1 - VC_SPREAD), 0.0);
    s_2.Ru = ((620.0 * smoothstep(0.0, 3.0, u_19)) + (130.0 * pow(u_19, 1.28)));
    s_2.dRu = (166.0 * pow(max(u_19, 0.01), 0.28));
    s_2.hu = (VC_HU - (420.0 * (1.0 - smoothstep(27.0, 35.0, time_1))));
    float _e131 = s_2.c;
    float _e134 = vc_front(max(_e131, 0.0));
    s_2.rf = _e134;
    float _e137 = s_2.c;
    s_2.dRf = (25.0 + (35.0 * exp((-(max(_e137, 0.0)) / 14.0))));
    float _e150 = s_2.rf;
    s_2.rfm = (_e150 + 230.0);
    s_2.ftop = (340.0 + (760.0 * smoothstep(62.0, 78.0, time_1)));
    s_2.thin = pow(smoothstep(VC_RED, 87.4, time_1), 1.3);
    float _e172 = s_2.thin;
    s_2.cov = (smoothstep(2.0, 16.0, u_19) * (1.0 - _e172));
    float _e180 = _group_0_binding_4_fs.view_params.w;
    float _e184 = _group_0_binding_4_fs.resolution.y;
    s_2.px = (_e180 / _e184);
    s_2.fine = 1.0;
    VcS _e189 = s_2;
    vs = _e189;
    vc_land_set();
    return;
}

float vc_smax(float a_6, float b_4, float k_3) {
    float h_15 = (max((k_3 - abs((a_6 - b_4))), 0.0) / k_3);
    return (max(a_6, b_4) + (((h_15 * h_15) * k_3) * 0.25));
}

float vc_smin(float a_7, float b_5, float k_4) {
    float h_16 = (max((k_4 - abs((a_7 - b_5))), 0.0) / k_4);
    return (min(a_7, b_5) - (((h_16 * h_16) * k_4) * 0.25));
}

float vc_steam(float hy_3, float rho, float ang_4) {
    float W = 0.0;
    float _e5 = vs.t;
    float st = clamp(((_e5 - VC_CRACK) / 12.0), 0.0, 1.0);
    float Hs = (12.0 + (50.0 * st));
    W = (2.0 + (7.0 * st));
    float jets = (smoothstep(0.0, 34.0, hy_3) * (1.0 - smoothstep(60.0, 240.0, hy_3)));
    if ((jets > 0.0)) {
        float sc_1 = (0.5 + (0.5 * cos((((13.0 * ang_4) + (2.0 * sin(((3.0 * ang_4) + 0.7)))) + (hy_3 * 0.004)))));
        float _e49 = W;
        W = (_e49 * mix(1.0, (0.72 + ((0.5 * sc_1) * sc_1)), jets));
    }
    float _e61 = W;
    float _e65 = vc_smax((abs((rho - VC_RING)) - _e61), (hy_3 - Hs), 34.0);
    return (_e65 * 0.82);
}

float vc_col(vec3 q_4, float rho_1, float ang_5, float land) {
    float hy_4 = 0.0;
    float d_3 = 0.0;
    bool local_19 = false;
    float top_1 = 0.0;
    float _e6 = vs.t;
    if ((_e6 < VC_CRACK)) {
        return 100000.0;
    }
    hy_4 = q_4.y;
    float _e12 = hy_4;
    if ((_e12 < 700.0)) {
        float _e15 = hy_4;
        float _e16 = hy_4;
        hy_4 = (_e15 - (land * (1.0 - smoothstep(120.0, 700.0, _e16))));
    }
    float _e26 = vs.a;
    if ((_e26 < 0.0)) {
        float _e29 = hy_4;
        float _e30 = vc_steam(_e29, rho_1, ang_5);
        return _e30;
    }
    float _e33 = vs.c;
    float c_48 = max(_e33, 0.0);
    float br = (((0.12 * sin(((2.0 * ang_5) + 1.0))) + (0.09 * sin(((5.0 * ang_5) + 0.4)))) + (0.05 * sin(((11.0 * ang_5) + 2.1))));
    float _e61 = vs.Rb;
    float Rb = (_e61 * (1.0 + br));
    float tall = (((0.34 * sin(((3.0 * ang_5) + 2.0))) + (0.24 * sin(((7.0 * ang_5) + 0.6)))) + (0.16 * sin(((13.0 * ang_5) + 4.0))));
    float _e90 = vs.Hd;
    float _e101 = vs.a;
    float Hd = ((_e90 * (1.0 - (0.96 * smoothstep(3.0, 15.0, c_48)))) * (1.0 + (tall * (1.0 - smoothstep(6.0, 16.0, _e101)))));
    float _e112 = hy_4;
    vec2 e_3 = vec2((rho_1 / Rb), (_e112 / Hd));
    float k0_ = length(e_3);
    float _e118 = hy_4;
    float k1_ = max(length(vec2((rho_1 / (Rb * Rb)), (_e118 / (Hd * Hd)))), 1e-5);
    d_3 = max(((k0_ * (k0_ - 1.0)) / k1_), ((rho_1 - Rb) * 0.8));
    if ((c_48 < 9.0)) {
        float sr = (1.22 * Rb);
        float _e140 = vs.Hd;
        float sh = (0.36 * _e140);
        float _e144 = hy_4;
        vec2 es = vec2((rho_1 / sr), (_e144 / sh));
        float s0_1 = length(es);
        float _e150 = hy_4;
        float s1_1 = max(length(vec2((rho_1 / (sr * sr)), (_e150 / (sh * sh)))), 1e-5);
        float _e157 = d_3;
        float _e173 = vc_smin(_e157, (max(((s0_1 * (s0_1 - 1.0)) / s1_1), ((rho_1 - sr) * 0.8)) + (300.0 * smoothstep(2.0, 9.0, c_48))), 130.0);
        d_3 = _e173;
    }
    float H_3 = vs.H;
    float _e179 = vs.Hd;
    if ((H_3 > (_e179 + 15.0))) {
        float _e187 = vs.Hb;
        local_19 = (_e187 > 0.0);
    } else {
        local_19 = false;
    }
    bool _e191 = local_19;
    if (_e191) {
        float _e194 = hy_4;
        float _e205 = hy_4;
        float lobe = ((0.17 * sin((((3.0 * ang_5) + (_e194 * 0.0016)) + 1.0))) + (0.11 * sin((((5.0 * ang_5) - (_e205 * 0.0021)) + 2.2))));
        float _e215 = hy_4;
        float Rs0_ = ((540.0 + ((200.0 * smoothstep(820.0, 1500.0, _e215)) * smoothstep(1000.0, 1500.0, H_3))) * (1.0 + lobe));
        float _e230 = hy_4;
        float _e233 = vs.Rt;
        float _e240 = vs.Rt;
        float hd = ((_e230 - (H_3 - (0.72 * _e233))) / (0.62 * _e240));
        float _e246 = vs.a;
        float gw = (0.3 + (0.7 * smoothstep(4.0, 10.0, _e246)));
        float _e256 = vs.Rt;
        float Rs = (((Rs0_ + (((0.2 * _e256) * exp((-(hd) * hd))) * (1.0 - smoothstep(1200.0, 1600.0, H_3)))) * (1.0 - (0.3 * smoothstep(0.0, 11.0, c_48)))) * gw);
        float _e281 = vs.Rt;
        float Rd = (_e281 * gw);
        float dome = ((0.5 * Rd) * min(((rho_1 * rho_1) / (Rd * Rd)), 1.6));
        float _e291 = hy_4;
        float _e294 = vs.Hb;
        top_1 = (_e291 - (min(H_3, (_e294 + 60.0)) - dome));
        if ((c_48 > 0.0)) {
            float _e303 = top_1;
            float _e304 = hy_4;
            float _e307 = vs.Hb;
            float _e310 = vc_smax(_e303, (_e304 - _e307), 60.0);
            top_1 = _e310;
        }
        float _e311 = d_3;
        float _e315 = top_1;
        float _e317 = vc_smax(((rho_1 - Rs) * 0.85), _e315, 90.0);
        float _e319 = vc_smin(_e311, _e317, 260.0);
        d_3 = _e319;
    }
    float _e320 = d_3;
    return _e320;
}

float vc_ripple(float r_4) {
    float _e3 = vs.t;
    float f_12 = ((_e3 - VC_SPREAD) - 2.0);
    if ((f_12 <= 0.0)) {
        return 0.0;
    }
    float R_3 = (290.0 * f_12);
    float ph_2 = ((R_3 - r_4) / 210.0);
    return ((((26.0 * sin((ph_2 * TAU))) * smoothstep(-0.2, 1.0, ph_2)) * exp((-(max(ph_2, 0.0)) / 4.5))) * smoothstep(300.0, 900.0, r_4));
}

float vc_umb(vec3 q_5, float r0_3) {
    float _e4 = vs.Ru;
    if ((_e4 < 10.0)) {
        return 100000.0;
    }
    float hy_6 = q_5.y;
    float cs = (q_5.x / max(r0_3, 1.0));
    float sn = (q_5.z / max(r0_3, 1.0));
    float r_14 = (r0_3 * (((1.0 + (0.11 * ((((4.0 * cs) * cs) * cs) - (3.0 * cs)))) + (0.075 * ((2.0 * sn) * cs))) + ((0.05 * (1.0 - ((2.0 * sn) * sn))) * cs)));
    float _e46 = vs.Ru;
    float e_4 = clamp(((_e46 - r_14) / 520.0), 0.0, 1.0);
    float prof = sqrt((e_4 * (2.0 - e_4)));
    float core_2 = exp(((-(r_14) * r_14) / 1440000.0));
    float _e62 = vs.Ru;
    float nose = exp(-(pow((((_e62 - r_14) - 300.0) / 280.0), 2.0)));
    float _e74 = vs.Ru;
    float g_4 = clamp((_e74 / 1300.0), 0.0, 1.0);
    float th_3 = ((((210.0 + (240.0 * core_2)) + (120.0 * nose)) * prof) * g_4);
    float _e89 = vs.hu;
    float hm = (_e89 + (30.0 * (1.0 - prof)));
    float bot = ((hm - (0.9 * th_3)) - ((230.0 * exp(((-(r_14) * r_14) / 640000.0))) * g_4));
    float _e107 = vc_ripple(r_14);
    float tp = (((hm + (2.2 * _e107)) + (0.9 * th_3)) + ((140.0 * core_2) * g_4));
    float _e121 = vc_smax((hy_6 - tp), (bot - hy_6), 60.0);
    float _e126 = vs.Ru;
    float _e131 = vc_smax((_e121 * 0.8), ((r_14 - _e126) * 0.8), 120.0);
    return _e131;
}

float vc_n1_(float x_6, uint per, uint k_5) {
    float i_41 = floor(x_6);
    float f_13 = (x_6 - i_41);
    float u_20 = ((f_13 * f_13) * (3.0 - (2.0 * f_13)));
    uint n_14 = (uint(int(i_41)) % per);
    uint _e15 = pcg((n_14 ^ k_5));
    float a_35 = (float((_e15 & 65535u)) / 65535.0);
    uint _e25 = pcg((((n_14 + 1u) % per) ^ k_5));
    float b_27 = (float((_e25 & 65535u)) / 65535.0);
    return mix(a_35, b_27, u_20);
}

float vc_lobes(float ang_6, float rho_2) {
    float u_21 = (((((ang_6 + 3.1415927) + (0.00022 * rho_2)) + (0.2 * sin((rho_2 * 0.0031)))) / TAU) + 1.0);
    float _e21 = vc_n1_((u_21 * 9.0), 9u, 113u);
    float _e28 = vc_n1_((u_21 * 23.0), 23u, 114u);
    float _e36 = vc_n1_((u_21 * 61.0), 61u, 115u);
    float n_15 = (((0.6 * _e21) + (0.28 * _e28)) + (0.12 * _e36));
    float _e44 = vc_n1_((u_21 * 17.0), 17u, 116u);
    return ((n_15 - 0.5) - (0.3 * (1.0 - smoothstep(0.0, 0.16, abs((_e44 - 0.5))))));
}

vec2 vc_flow(vec3 q_6, float rho_3, float ang_7, float land_1) {
    float top_2 = 0.0;
    float c_49 = vs.c;
    if ((c_49 <= 0.0)) {
        return vec2(100000.0, -100000.0);
    }
    float _e12 = vc_lobes(ang_7, rho_3);
    float _e15 = vs.rf;
    float _e19 = vs.rf;
    float e_5 = (((_e15 - rho_3) - (min(((4.0 * (_e19 - VC_RING)) + 30.0), 520.0) * _e12)) - (2.6 * max(land_1, 0.0)));
    float h_17 = (q_6.y - land_1);
    float ep = max(e_5, 0.0);
    float nose_1 = ((235.0 * (1.0 - exp((-(ep) / 75.0)))) * smoothstep(0.0, 2.0, c_49));
    top_2 = (nose_1 + (0.1 * min(ep, 700.0)));
    float _e61 = vs.t;
    float lift_1 = smoothstep(58.0, VC_RED, _e61);
    if ((lift_1 > 0.0)) {
        float _e70 = gnoise2_(vec2((ang_7 * 3.3), (rho_3 / 600.0)));
        float _e71 = top_2;
        top_2 = (_e71 + (((560.0 * lift_1) * smoothstep(120.0, 620.0, ep)) * smoothstep(0.34, 0.74, (_e70 + (0.5 * _e12)))));
    }
    float _e86 = top_2;
    float _e94 = vc_smax(((h_17 - _e86) * 0.75), (-(e_5) * 0.85), 70.0);
    return vec2(_e94, e_5);
}

VcB vc_base(vec3 q_7) {
    VcB b_6 = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool local_20 = false;
    bool local_21 = false;
    bool local_22 = false;
    float rho_5 = length(q_7.xz);
    b_6.rho = rho_5;
    b_6.ang = atan(q_7.z, q_7.x);
    float _e11 = vs.c;
    if ((_e11 > 0.0)) {
        float _e19 = vs.ftop;
        local_20 = (q_7.y < (_e19 + VC_DM));
    } else {
        local_20 = false;
    }
    bool _e24 = local_20;
    if (_e24) {
        float _e29 = vs.rfm;
        local_21 = (rho_5 < (_e29 + VC_DM));
    } else {
        local_21 = false;
    }
    bool fl_2 = local_21;
    b_6.land = 0.0;
    if (!(fl_2)) {
        local_22 = (q_7.y < 700.0);
    } else {
        local_22 = true;
    }
    bool _e44 = local_22;
    if (_e44) {
        float _e47 = vc_land(q_7.xz);
        b_6.land = _e47;
    }
    float _e50 = b_6.ang;
    float _e52 = b_6.land;
    float _e53 = vc_col(q_7, rho_5, _e50, _e52);
    b_6.dc = _e53;
    float _e55 = vc_umb(q_7, rho_5);
    b_6.du = _e55;
    b_6.df = 100000.0;
    b_6.e = -100000.0;
    if (fl_2) {
        float _e61 = b_6.ang;
        float _e63 = b_6.land;
        vec2 _e64 = vc_flow(q_7, rho_5, _e61, _e63);
        b_6.df = _e64.x;
        b_6.e = _e64.y;
    } else {
        b_6.land = 0.0;
    }
    float _e73 = b_6.dc;
    float _e75 = b_6.du;
    float _e77 = vc_smin(_e73, _e75, 120.0);
    float _e79 = b_6.df;
    float _e81 = vc_smin(_e77, _e79, 60.0);
    b_6.d = _e81;
    VcB _e82 = b_6;
    return _e82;
}

float vc_dist(vec3 q_8) {
    VcB _e1 = vc_base(q_8);
    return _e1.d;
}

float vc_skip(vec3 q_9, vec3 rd_3, inout VcB b_7) {
    float s_3 = 0.0;
    float su = 1000000.0;
    float sf = 1000000.0;
    float _e5 = b_7.dc;
    s_3 = (_e5 - 200.0);
    float _e10 = vs.Ru;
    if ((_e10 > 10.0)) {
        float _e15 = vs.hu;
        float lo_4 = ((_e15 - 720.0) - 200.0);
        float _e21 = vs.hu;
        float hi_3 = ((_e21 + 680.0) + 200.0);
        if ((q_9.y < lo_4)) {
            su = ((rd_3.y > 0.0001) ? ((lo_4 - q_9.y) / rd_3.y) : 1000000.0);
        } else {
            if ((q_9.y > hi_3)) {
                su = ((rd_3.y < -0.0001) ? ((q_9.y - hi_3) / -(rd_3.y)) : 1000000.0);
            } else {
                float _e51 = b_7.du;
                su = (_e51 - 200.0);
            }
        }
        float _e53 = s_3;
        float _e54 = su;
        s_3 = min(_e53, _e54);
    }
    float _e58 = vs.c;
    if ((_e58 > 0.0)) {
        float _e63 = vs.ftop;
        float hi_4 = (_e63 + 200.0);
        if ((q_9.y > hi_4)) {
            sf = ((rd_3.y < -0.0001) ? ((q_9.y - hi_4) / -(rd_3.y)) : 1000000.0);
        } else {
            float _e80 = b_7.rho;
            float _e83 = vs.rfm;
            float _e87 = b_7.df;
            sf = max(((_e80 - _e83) - 200.0), (_e87 - 200.0));
        }
        float _e90 = s_3;
        float _e91 = sf;
        s_3 = min(_e90, _e91);
    }
    float _e93 = s_3;
    return _e93;
}

float vc_dome(vec3 p_20) {
    float hmax = 0.0;
    uint c_12 = 0u;
    vec3 b_28 = floor((p_20 - vec3(0.5)));
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            uint _e83 = c_12;
            c_12 = (_e83 + 1u);
        }
        loop_init_2 = false;
        uint _e9 = c_12;
        if ((_e9 < 8u)) {
        } else {
            break;
        }
        {
            uint _e12 = c_12;
            uint _e16 = c_12;
            uint _e22 = c_12;
            vec3 o_22 = vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u)));
            vec3 cell = (b_28 + o_22);
            uvec3 q_32 = uvec3(ivec3(cell));
            uint _e35 = pcg((q_32.z + 81u));
            uint _e37 = pcg((q_32.y ^ _e35));
            uint _e39 = pcg((q_32.x ^ _e37));
            vec3 jit_1 = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz_1 = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_6 = ((cell + jit_1) - p_20);
            float _e71 = hmax;
            hmax = max(_e71, (sz_1 * sqrt(clamp((1.0 - ((dot(e_6, e_6) * 1.7) / (sz_1 * sz_1))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec4 vc_vel(vec3 q_10, float rho_4, float wc, float wu, float wf) {
    float vr = 0.0;
    float vy = 0.0;
    float gr = 0.0;
    float uy = 0.0;
    float ur = 0.0;
    float hy_7 = q_10.y;
    float r_15 = max(rho_4, 1.0);
    if ((wc > 0.0)) {
        uy = (10.0 + (66.0 * (1.0 - smoothstep(900.0, 1750.0, hy_7))));
        float _e28 = vs.H;
        float _e37 = vs.Hd;
        float _e46 = vs.a;
        float hh = max(clamp(((hy_7 - (_e28 - 460.0)) / 460.0), 0.0, 1.0), (clamp(((hy_7 - (_e37 - 460.0)) / 460.0), 0.0, 1.0) * (1.0 - smoothstep(4.0, 14.0, _e46))));
        float _e58 = vs.Rt;
        ur = ((52.0 * hh) * smoothstep(0.0, (0.8 * _e58), r_15));
        float _e67 = vs.Rb;
        float _e73 = vs.Hd;
        vec2 uv_7 = vec2((r_15 - (0.72 * _e67)), (hy_7 - (0.5 * _e73)));
        float _e80 = vs.Hd;
        float rr = (0.9 * _e80);
        float wr = exp((-(dot(uv_7, uv_7)) / (rr * rr)));
        float _e88 = ur;
        ur = mix(_e88, (0.13 * uv_7.y), wr);
        float _e93 = uy;
        uy = mix(_e93, (-0.13 * uv_7.x), wr);
        float _e100 = vs.c;
        if ((_e100 > 0.0)) {
            float _e105 = vs.c;
            float fall = smoothstep(0.0, 3.0, _e105);
            float _e109 = uy;
            float _e112 = vs.c;
            uy = mix(_e109, (-30.0 - (16.0 * _e112)), (fall * smoothstep(0.0, 200.0, hy_7)));
            float _e122 = ur;
            ur = (_e122 + ((40.0 * fall) * (1.0 - smoothstep(0.0, 300.0, hy_7))));
        }
        float _e132 = vr;
        float _e133 = ur;
        vr = (_e132 + (wc * _e133));
        float _e136 = vy;
        float _e137 = uy;
        vy = (_e136 + (wc * _e137));
        float _e140 = gr;
        float _e143 = vs.dRb;
        float _e146 = vs.Rb;
        float _e153 = vs.Hd;
        float _e158 = vs.Hd;
        gr = (_e140 + ((wc * min((_e143 / _e146), 0.075)) * (1.0 - smoothstep((0.8 * _e153), (1.4 * _e158), hy_7))));
    }
    if ((wu > 0.0)) {
        float _e168 = gr;
        float _e171 = vs.dRu;
        float _e174 = vs.Ru;
        gr = (_e168 + (wu * min((_e171 / max(_e174, 300.0)), 0.075)));
    }
    if ((wf > 0.0)) {
        float _e184 = vr;
        float _e187 = vs.dRf;
        vr = (_e184 + (wf * _e187));
        float _e190 = vy;
        vy = (_e190 + (wf * 14.0));
    }
    float _e196 = vr;
    float _e198 = vy;
    float _e201 = vr;
    float _e203 = gr;
    return vec4(((q_10.x / r_15) * _e196), _e198, ((q_10.z / r_15) * _e201), _e203);
}

vec3 vc_fine(vec3 q_11, float rest, float foot) {
    vec3 o_1 = vec3(0.0, 1.0, 0.5);
    float g3_ = (clamp(((120.0 - rest) / 40.0), 0.0, 1.0) * clamp(((28.0 - foot) / 12.0), 0.0, 1.0));
    if ((g3_ <= 0.0)) {
        vec3 _e21 = o_1;
        return _e21;
    }
    float gain_1 = vc_lw.w;
    float _e29 = vc_lsy.x;
    float _e35 = vs.t;
    float _e40 = vc_lsy.y;
    vec4 _e47 = vc_lw;
    vec3 qf = ((vec3(q_11.x, (q_11.y * _e29), q_11.z) - vec3(0.0, ((16.0 * _e35) * _e40), 0.0)) + (_e47.xyz * 0.5));
    float _e61 = vc_gn3_((VC_R3_ * ((qf * 0.022727273) + vec3(1.7, 0.0, -2.1))));
    float bl3_ = sqrt(((((2.0 * _e61) - 1.0) * ((2.0 * _e61) - 1.0)) + 0.012));
    o_1.x = ((g3_ * (6.0 + (26.0 * gain_1))) * ((0.9 * (_e61 - 0.5)) + (1.1 * (bl3_ - 0.3))));
    float g4_ = (clamp(((90.0 - rest) / 30.0), 0.0, 1.0) * clamp(((11.0 - foot) / 5.0), 0.0, 1.0));
    if ((g4_ > 0.0)) {
        float _e112 = vc_gn3_((VC_R1_ * ((qf * 0.05263158) + vec3(-4.7, 2.0, 0.3))));
        float bl4_ = sqrt(((((2.0 * _e112) - 1.0) * ((2.0 * _e112) - 1.0)) + 0.012));
        float _e127 = o_1.x;
        o_1.x = (_e127 + ((g4_ * 22.0) * (bl4_ - 0.3)));
        float g5_ = (clamp(((70.0 - rest) / 25.0), 0.0, 1.0) * clamp(((4.5 - foot) / 2.0), 0.0, 1.0));
        if ((g5_ > 0.0)) {
            float _e153 = vs.t;
            float _e160 = vc_gn3_(((VC_R2_ * (qf * 0.14285715)) + vec3(0.3, 0.0, (0.25 * _e153))));
            float _e163 = o_1.x;
            o_1.x = (_e163 + ((g5_ * 9.0) * (_e160 - 0.5)));
            o_1.z = mix(0.5, _e160, g5_);
        }
    }
    vec3 _e173 = o_1;
    return _e173;
}

vec4 vc_lump(vec3 q_12, inout VcB b_8, float d1_, float foot_1, bool fine) {
    float out_ = 0.0;
    float top_3 = 0.0;
    vec3 warp = vec3(0.0);
    float gain = 0.0;
    float sy = 0.0;
    bool local_23 = false;
    float w2_ = 0.5;
    float b1_ = 0.0;
    float b2_ = 0.0;
    float ws = 0.0;
    int k_6 = 0;
    bool local_24 = false;
    float fray = 0.5;
    float dc_1 = b_8.dc;
    float du = b_8.du;
    float df = b_8.df;
    float wc0_ = clamp((1.0 + ((min(du, df) - dc_1) / 70.0)), 0.0, 1.0);
    float wu0_ = clamp((1.0 + ((min(dc_1, df) - du) / 70.0)), 0.0, 1.0);
    float wf0_ = clamp((1.0 + ((min(dc_1, du) - df) / 70.0)), 0.0, 1.0);
    float sum_2 = max(((wc0_ + wu0_) + wf0_), 0.001);
    float wc_1 = (wc0_ / sum_2);
    float wu_1 = (wu0_ / sum_2);
    float wf_1 = (wf0_ / sum_2);
    vec4 _e40 = vc_cq;
    vec3 dq = (q_12 - _e40.xyz);
    float _e49 = vc_cs;
    float hold = ((4.0 + (0.6 * foot_1)) + (VC_HOLD * _e49));
    vec4 _e57 = vc_cw;
    warp = _e57.xyz;
    float _e62 = vc_cw.w;
    gain = _e62;
    float _e65 = vc_cy;
    sy = _e65;
    if (fine) {
        local_23 = (dot(dq, dq) < (hold * hold));
    } else {
        local_23 = false;
    }
    bool _e73 = local_23;
    if (_e73) {
        float _e76 = vc_cb.x;
        out_ = _e76;
        float _e79 = vc_cb.y;
        top_3 = _e79;
    } else {
        float rho_6 = b_8.rho;
        vec4 _e82 = vc_vel(q_12, rho_6, wc_1, wu_1, wf_1);
        float _e86 = b_8.e;
        float _e94 = vs.a;
        gain = ((wc_1 + ((0.62 * wf_1) * smoothstep(-110.0, 10.0, _e86))) * mix(0.13, 1.0, smoothstep(0.0, 0.5, _e94)));
        sy = (1.0 + (0.28 * wf_1));
        if ((wu_1 > 0.0)) {
            float _e110 = vs.Ru;
            float nose_2 = exp((-(max((_e110 - rho_6), 0.0)) / 520.0));
            float under = (1.0 - smoothstep(1240.0, 1460.0, q_12.y));
            float core_3 = exp(((-(rho_6) * rho_6) / 3240000.0));
            float _e129 = gain;
            gain = (_e129 + (wu_1 * (((0.3 + (0.4 * core_3)) + (0.55 * nose_2)) + (0.85 * under))));
            float _e142 = sy;
            sy = (_e142 + (wu_1 * mix(0.8, 0.25, under)));
        }
        float _e150 = sy;
        vec3 q0_ = vec3(q_12.x, (q_12.y * _e150), q_12.z);
        float _e158 = vc_gn3_(((VC_R2_ * q0_) * 0.0021276595));
        if (fine) {
            float _e167 = vs.t;
            float _e174 = vc_gn3_((((VC_R3_ * q0_) * 0.0055555557) + vec3(4.0, 0.0, (0.06 * _e167))));
            w2_ = _e174;
        }
        float _e177 = w2_;
        float _e180 = w2_;
        warp = (vec3((_e158 - 0.5), (_e177 - 0.5), (_e180 - _e158)) * 170.0);
        float _e187 = vs.t;
        float ph_3 = fract((_e187 / VC_P));
        float wA = (1.0 - abs(((2.0 * ph_3) - 1.0)));
        int kd = ((wA >= 0.5) ? 0 : 1);
        k_6 = (fine ? 0 : kd);
        bool loop_init_3 = true;
        while(true) {
            if (!loop_init_3) {
                int _e302 = k_6;
                k_6 = (_e302 + 1);
            }
            loop_init_3 = false;
            int _e212 = k_6;
            if ((_e212 < (fine ? 2 : (kd + 1)))) {
            } else {
                break;
            }
            {
                int _e220 = k_6;
                float wk = ((_e220 == 0) ? wA : (1.0 - wA));
                int _e224 = k_6;
                float tk = (fract((ph_3 + (0.5 * float(_e224)))) * VC_P);
                float _e234 = vs.t;
                int _e237 = k_6;
                float cy = floor(((_e234 / VC_P) + (0.5 * float(_e237))));
                float st_1 = (1.0 - exp((-(_e82.w) * tk)));
                float _e255 = sy;
                vec3 _e265 = warp;
                vec3 qk = ((q0_ - vec3(((_e82.x * tk) + (q_12.x * st_1)), ((_e82.y * _e255) * tk), ((_e82.z * tk) + (q_12.z * st_1)))) + _e265);
                int _e271 = k_6;
                vec3 o_23 = vec3((3.1 + (7.3 * cy)), (2.9 * float(_e271)), (7.7 - (4.1 * cy)));
                float _e280 = b1_;
                float _e286 = vc_dome((VC_R1_ * ((qk * 0.0032258064) + o_23)));
                b1_ = (_e280 + (wk * _e286));
                if (fine) {
                    float _e289 = b2_;
                    float _e297 = vc_dome((VC_R2_ * ((qk * 0.008196721) + (o_23 * 1.7))));
                    b2_ = (_e289 + (wk * _e297));
                }
                float _e300 = ws;
                ws = (_e300 + wk);
            }
        }
        float _e305 = b1_;
        float _e306 = ws;
        b1_ = (_e305 / max(_e306, 0.001));
        float _e310 = b2_;
        float _e311 = ws;
        b2_ = (fine ? (_e310 / max(_e311, 0.001)) : 0.62);
        if (fine) {
            float sp_1 = (1.0 / sqrt(((wA * wA) + ((1.0 - wA) * (1.0 - wA)))));
            float _e327 = b1_;
            b1_ = (0.62 + ((_e327 - 0.62) * sp_1));
            float _e333 = b2_;
            b2_ = (0.62 + ((_e333 - 0.62) * sp_1));
        }
        float _e339 = gain;
        float _e340 = b1_;
        float _e345 = b2_;
        out_ = (_e339 * (((165.0 * (_e340 - 0.56)) + (74.0 * (_e345 - 0.56))) + (70.0 * (_e158 - 0.5))));
        if ((wu_1 > 0.0)) {
            float _e361 = out_;
            local_24 = (_e361 < 0.0);
        } else {
            local_24 = false;
        }
        bool _e365 = local_24;
        if (_e365) {
            float _e366 = out_;
            out_ = (_e366 * (1.0 - (0.72 * wu_1)));
        }
        float _e372 = b1_;
        float _e375 = b2_;
        top_3 = clamp((0.1 + ((0.9 * _e372) * (0.45 + (0.55 * _e375)))), 0.0, 1.0);
        if (fine) {
            vc_cq = vec4(q_12, 1.0);
            float _e388 = out_;
            float _e389 = top_3;
            vc_cb = vec4(_e388, _e389, 0.0, 0.0);
            vec3 _e394 = warp;
            float _e395 = gain;
            vc_cw = vec4(_e394, _e395);
            float _e398 = sy;
            vc_cy = _e398;
        }
    }
    vec3 _e402 = warp;
    float _e403 = gain;
    vc_lw = vec4(_e402, _e403);
    float _e406 = sy;
    vc_lsy = vec2(_e406, wc_1);
    if (fine) {
        float _e408 = out_;
        vec3 _e410 = vc_fine(q_12, (d1_ - _e408), foot_1);
        float _e411 = out_;
        out_ = (_e411 + _e410.x);
        float _e414 = top_3;
        top_3 = (_e414 * _e410.y);
        fray = _e410.z;
    }
    float _e418 = out_;
    float _e419 = top_3;
    float _e420 = fray;
    return vec4(_e418, _e419, 0.0, _e420);
}

vec4 vc_sdf(vec3 q_13, inout VcB b_9, float foot_2, bool fine_1) {
    float _e5 = b_9.d;
    vec4 _e6 = vc_lump(q_13, b_9, _e5, foot_2, fine_1);
    float bp = max(_e6.x, 0.0);
    float bump = ((_e6.x - bp) + (bp / sqrt(sqrt((1.0 + pow((bp / VC_DM), 4.0))))));
    float _e23 = b_9.d;
    float d_18 = (_e23 - bump);
    if (fine_1) {
        vc_cs = min(abs(d_18), 120.0);
    }
    return vec4(d_18, _e6.y, _e6.z, _e6.w);
}

float vc_sun_t(vec3 q_14, vec3 L_1) {
    bool local_25 = false;
    float _e4 = vs.cov;
    if (!((_e4 <= 0.0))) {
        local_25 = (L_1.y < 0.01);
    } else {
        local_25 = true;
    }
    bool _e14 = local_25;
    if (_e14) {
        return 1.0;
    }
    float up_1 = (1380.0 - q_14.y);
    if ((up_1 < 0.0)) {
        return 1.0;
    }
    vec2 h_18 = (q_14.xz + (L_1.xz * (up_1 / L_1.y)));
    float r_16 = length(h_18);
    float _e31 = vs.cov;
    float _e34 = vs.Ru;
    float _e39 = vs.Ru;
    return (1.0 - ((_e31 * (1.0 - smoothstep((_e34 - 700.0), (_e39 - 100.0), r_16))) * smoothstep(0.0, 160.0, up_1)));
}

float vc_sky_t(vec3 q_15) {
    float _e3 = vs.cov;
    if ((_e3 <= 0.0)) {
        return 1.0;
    }
    float d_19 = max((VC_HU - q_15.y), 60.0);
    float r_17 = length(q_15.xz);
    float _e16 = vs.Ru;
    float l_20 = max((_e16 - r_17), 0.0);
    float _e22 = vs.cov;
    return (1.0 - ((_e22 * (1.0 - (d_19 / sqrt(((d_19 * d_19) + (l_20 * l_20)))))) * 0.97));
}

vec3 vc_dim(vec3 c_13, vec3 q_16, vec3 L_2, float sun_up) {
    float _e4 = vc_sun_t(q_16, L_2);
    float st_2 = mix(1.0, _e4, sun_up);
    float _e7 = vc_sky_t(q_16);
    float lit_1 = (((0.72 * st_2) + 0.28) * (0.05 + (0.95 * pow(_e7, 1.3))));
    float mx = max(c_13.x, max(c_13.y, c_13.z));
    float sat = ((mx - min(c_13.x, min(c_13.y, c_13.z))) / max(mx, 0.001));
    float glow_1 = (smoothstep(0.45, 0.95, mx) * (0.06 + (0.94 * sat)));
    float k_24 = mix(lit_1, 1.0, glow_1);
    float g_5 = dot(c_13, vec3(0.2126, 0.7152, 0.0722));
    float _e56 = vs.cov;
    return (mix(c_13, (vec3(g_5) * vec3(1.12, 0.92, 0.74)), ((0.9 * _e56) * (1.0 - glow_1))) * k_24);
}

float vc_strokes(float a_8, uint n_2) {
    float s_4 = 0.0;
    float ts = 0.0;
    uint k_7 = 0u;
    uint count = (1u + (n_2 % 4u));
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            uint _e58 = k_7;
            k_7 = (_e58 + 1u);
        }
        loop_init_4 = false;
        uint _e12 = k_7;
        if ((_e12 <= count)) {
        } else {
            break;
        }
        {
            uint _e16 = k_7;
            uint _e18 = pcg(((n_2 * 13u) + _e16));
            float h_19 = (float((_e18 & 1023u)) / 1023.0);
            float _e24 = ts;
            uint _e29 = k_7;
            ts = (_e24 + ((_e29 == 0u) ? 0.0 : (0.04 + (0.09 * h_19))));
            float _e35 = s_4;
            uint _e40 = k_7;
            float _e45 = ts;
            float _e54 = ts;
            s_4 = (_e35 + ((((_e40 == 0u) ? 1.0 : (0.5 + (0.4 * h_19))) * exp((-(max((a_8 - _e45), 0.0)) / 0.04))) * step(_e54, a_8)));
        }
    }
    float _e61 = s_4;
    return ((_e61 + (0.08 * exp((-(a_8) / 0.25)))) * (1.0 - smoothstep(0.3, VC_FL_END, a_8)));
}

float vc_flick(float a_9, uint n_3, uint k_8) {
    uint _e14 = pcg((((n_3 * 31u) + (k_8 * 7u)) + uint((max(a_9, 0.0) * 30.0))));
    return (float((_e14 & 1023u)) / 1023.0);
}

float vc_beam_k(float a_10, uint n_4) {
    float _e12 = vc_flick(a_10, n_4, 1u);
    return ((smoothstep(0.05, VC_LEAD, a_10) * (1.0 - smoothstep(0.19, 0.27, a_10))) * (0.88 + (0.12 * _e12)));
}

float vc_lead_k(float a_11, uint n_5) {
    if ((a_11 < VC_LEAD)) {
        float _e5 = vc_flick(a_11, n_5, 2u);
        return (0.55 + (0.45 * _e5));
    }
    float r0_5 = (0.28 + ((0.03 * float((n_5 & 7u))) / 7.0));
    float r1_1 = (0.335 + ((0.03 * float(((n_5 >> 3u) & 7u))) / 7.0));
    return (0.8 * ((step(r0_5, a_11) * step(a_11, (r0_5 + 0.034))) + ((0.7 * step(r1_1, a_11)) * step(a_11, (r1_1 + 0.018)))));
}

float vc_bolt_stroke(float a_12, uint n_6) {
    float _e2 = vc_beam_k(a_12, n_6);
    float _e3 = vc_lead_k(a_12, n_6);
    return ((max(_e2, (0.6 * _e3)) + (0.12 * exp((-(a_12) / 0.15)))) * (1.0 - smoothstep(0.34, VC_FL_END, a_12)));
}

vec2 vc_me() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].x;
    vec2 _e5 = anchor_xz();
    float _e12 = _group_0_binding_4_fs.mod_params[3].z;
    vec2 _e13 = anchor_xz();
    return vec2((_e4 - _e5.x), (_e12 - _e13.y));
}

VcFlash vc_flash(int i_9, uint seed_16) {
    VcFlash o_2 = VcFlash(vec3(0.0), 0.0, 0.0, 0.0, 0.0, 0u, 0u);
    bool local_26 = false;
    float t_19 = vs.t;
    float sl = (floor((t_19 / 0.13)) - float(i_9));
    uint slot_1 = uint(max(sl, 0.0));
    o_2.id = sl;
    float t0_2 = (sl * 0.13);
    float age_2 = (t_19 - t0_2);
    float _e18 = mh(slot_1, seed_16, 2305u);
    float on_1 = (smoothstep(24.0, 34.0, t0_2) * (1.0 - smoothstep(60.0, VC_RED, t0_2)));
    if ((_e18 > ((0.62 * on_1) + ((0.03 * step(VC_LIGHT, t0_2)) * on_1)))) {
        VcFlash _e37 = o_2;
        return _e37;
    }
    float _e40 = mh(slot_1, seed_16, 2306u);
    float th_4 = (TAU * _e40);
    float _e43 = mh(slot_1, seed_16, 2307u);
    bool ring_1 = (_e43 < smoothstep(32.0, 40.0, t0_2));
    if (ring_1) {
        float _e49 = mh(slot_1, seed_16, 2308u);
        float n_16 = floor((_e49 * 3.0));
        float _e59 = vs.Ru;
        float R_4 = ((0.3 + (0.28 * n_16)) * min(_e59, 5200.0));
        o_2.p = vec3((cos(th_4) * R_4), 1410.0, (sin(th_4) * R_4));
        o_2.ring = 1.0;
    } else {
        float _e73 = mh(slot_1, seed_16, 2309u);
        float hy_8 = (380.0 + (1100.0 * _e73));
        float _e78 = vc_rr(hy_8);
        float _e79 = vc_ww(hy_8);
        float _e82 = mh(slot_1, seed_16, 2310u);
        float R_5 = ((_e78 + _e79) * (0.75 + (0.2 * _e82)));
        float _e93 = vs.Hb;
        o_2.p = vec3((cos(th_4) * R_5), min(hy_8, max(_e93, 60.0)), (sin(th_4) * R_5));
    }
    vec2 _e100 = vc_me();
    vec2 way = normalize((-(_e100) + vec2(0.001, 0.0)));
    vec3 _e108 = o_2.p;
    float ahead = dot(normalize((_e108.xz - _e100)), way);
    vec3 _e114 = o_2.p;
    vec3 _e118 = o_2.p;
    float _e129 = o_2.p.x;
    float _e134 = o_2.p.z;
    float hidden = (smoothstep(0.35, 0.8, (dot(_e114.xz, way) / max(length(_e118.xz), 1.0))) * (1.0 - smoothstep(700.0, 1100.0, abs(((_e129 * way.y) - (_e134 * way.x))))));
    float _e146 = mh(slot_1, seed_16, 2337u);
    bool bolt = (_e146 < mix(VC_BOLTS_ASIDE, VC_BOLTS_AHEAD, (smoothstep(0.45, 0.75, ahead) * (1.0 - hidden))));
    o_2.kind = (bolt ? 1u : ((_e146 < VC_CHANNELS) ? 2u : 0u));
    o_2.a = age_2;
    float _e168 = mh(slot_1, seed_16, 2311u);
    o_2.n = uint((_e168 * 65535.0));
    uint _e173 = o_2.n;
    float _e174 = vc_strokes(age_2, _e173);
    uint _e176 = o_2.n;
    float _e177 = vc_bolt_stroke(age_2, _e176);
    float br_1 = (bolt ? _e177 : _e174);
    if (!(bolt)) {
        float _e183 = mh(slot_1, seed_16, 2338u);
        local_26 = (_e183 < 0.34);
    } else {
        local_26 = false;
    }
    bool _e187 = local_26;
    float faint = (_e187 ? 0.3 : 1.0);
    float _e198 = mh(slot_1, seed_16, 2312u);
    o_2.k = (((br_1 * (bolt ? 0.6 : 1.0)) * faint) * (0.5 + (0.8 * _e198)));
    VcFlash _e204 = o_2;
    return _e204;
}

VcFlashes vc_flashes(uint seed_17) {
    VcFlashes o_3 = VcFlashes(VcFlash[3](VcFlash(vec3(0.0), 0.0, 0.0, 0.0, 0.0, 0u, 0u), VcFlash(vec3(0.0), 0.0, 0.0, 0.0, 0.0, 0u, 0u), VcFlash(vec3(0.0), 0.0, 0.0, 0.0, 0.0, 0u, 0u)));
    VcFlash _e5 = vc_flash(0, seed_17);
    o_3.f[0] = _e5;
    VcFlash _e9 = vc_flash(1, seed_17);
    o_3.f[1] = _e9;
    VcFlash _e13 = vc_flash(2, seed_17);
    o_3.f[2] = _e13;
    VcFlashes _e14 = o_3;
    return _e14;
}

VcBomb vc_bomb(uint i_10) {
    VcBomb o_4 = VcBomb(vec3(0.0), vec3(0.0), 0.0, 0.0);
    uint b_29 = (VC_BOMB + (VC_BW * i_10));
    float _e7 = vc_w(b_29);
    o_4.t0_ = _e7;
    float _e11 = vc_w((b_29 + 1u));
    float _e14 = vc_w((b_29 + 2u));
    float _e17 = vc_w((b_29 + 3u));
    o_4.p0_ = vec3(_e11, _e14, _e17);
    float _e22 = vc_w((b_29 + 4u));
    float _e25 = vc_w((b_29 + 5u));
    float _e28 = vc_w((b_29 + 6u));
    o_4.v = vec3(_e22, _e25, _e28);
    float _e33 = vc_w((b_29 + 7u));
    o_4.tl = _e33;
    VcBomb _e34 = o_4;
    return _e34;
}

vec3 vc_bomb_at(VcBomb b_10, float t_1) {
    float s_23 = (t_1 - b_10.t0_);
    return ((b_10.p0_ + (b_10.v * s_23)) - vec3(0.0, ((14.0 * s_23) * s_23), 0.0));
}

vec3 vc_rope_at(VcBomb b_11, float ph, float s_5) {
    float _e5 = vs.t;
    float age_3 = max((_e5 - s_5), 0.0);
    float g_6 = (1.0 - exp((-(age_3) / 2.6)));
    vec3 w_10 = vec3((sin(((s_5 * 1.1) + ph)) + (0.5 * sin(((s_5 * 2.7) + (ph * 1.7))))), (0.6 * sin(((s_5 * 1.7) + (ph * 2.3)))), (cos(((s_5 * 1.3) + (ph * 0.7))) + (0.5 * sin(((s_5 * 3.1) + ph)))));
    vec3 _e50 = vc_bomb_at(b_11, s_5);
    return ((_e50 + (w_10 * (9.0 * g_6))) + vec3(0.0, (1.5 * age_3), 0.0));
}

vec2 vc_tube(vec3 X, vec3 ax_2, vec3 rd_4, vec3 L_3, float w_3, float age, float sz) {
    vec3 r_18 = (X - ax_2);
    float _e13 = vs.t;
    float _e18 = vs.t;
    float _e24 = vc_gn3_(((X * (1.0 / sz)) + vec3(0.0, (-0.08 * _e13), (0.06 * _e18))));
    float _e32 = vs.t;
    float _e39 = vc_gn3_((((VC_R1_ * X) * (3.0 / sz)) + vec3((0.16 * _e32), 3.0, 0.0)));
    float x_9 = (length(r_18) / w_3);
    float xe = ((x_9 + (0.85 * (0.26 - abs(((2.0 * _e24) - 1.0))))) + (0.38 * (_e39 - 0.5)));
    float cov_1 = (1.0 - smoothstep(0.35, 1.0, xe));
    vec3 n_17 = normalize((((r_18 / vec3(w_3)) + (-(rd_4) * sqrt(max((1.0 - (x_9 * x_9)), 0.05)))) + (0.8 * vec3((_e24 - 0.5), (_e39 - 0.5), (_e24 - _e39)))));
    return vec2(cov_1, clamp((0.5 + (0.5 * dot(n_17, L_3))), 0.0, 1.0));
}

float vc_ctr(float t_2) {
    float r_5 = 0.0;
    vec4 k_25 = vc_tk;
    r_5 = mix(1.0, 0.9, clamp((((t_2 - k_25.x) / 24.0) + 1.0), 0.0, 1.0));
    float _e14 = r_5;
    r_5 = mix(_e14, 0.6, clamp(((t_2 - k_25.x) / max((k_25.y - k_25.x), 1.0)), 0.0, 1.0));
    float _e26 = r_5;
    r_5 = mix(_e26, 0.3, clamp(((t_2 - k_25.y) / max((k_25.z - k_25.y), 1.0)), 0.0, 1.0));
    float _e38 = r_5;
    r_5 = mix(_e38, 0.1, clamp(((t_2 - k_25.z) / max((k_25.w - k_25.z), 1.0)), 0.0, 1.0));
    float _e50 = r_5;
    r_5 = mix(_e50, 0.0, clamp(((t_2 - k_25.w) / 16.0), 0.0, 1.0));
    float _e58 = r_5;
    float _e68 = vc_tx.x;
    float _e74 = vc_tx.y;
    return max((1.0 - ((1.0 - clamp(((_e58 - 0.051) / 0.949), 0.0, 1.0)) * _e68)), _e74);
}

void vc_lay(inout vec3 c_14, inout float tr, inout float tm, float al, vec3 sc, float t_3) {
    float _e6 = vc_ctr(t_3);
    vec3 _e7 = c_14;
    float _e8 = tr;
    c_14 = (_e7 + (((_e8 * al) * _e6) * sc));
    float _e13 = tr;
    tr = (_e13 * (1.0 - al));
    float _e19 = vc_cm;
    float _e22 = vc_tx.y;
    float _e26 = vc_tx.y;
    vc_cm = (_e19 * (1.0 - (al * clamp(((_e6 - _e22) / max((1.0 - _e26), 0.001)), 0.0, 1.0))));
    if ((_e6 > 0.5)) {
        float _e39 = tm;
        tm = min(_e39, t_3);
        return;
    } else {
        return;
    }
}

vec3 pl_ray_seg(vec3 rd_5, vec3 a_13, vec3 b_12, float lo, float hi) {
    vec3 ab_3 = (b_12 - a_13);
    float ab2_ = max(dot(ab_3, ab_3), 1e-6);
    float bv = dot(rd_5, ab_3);
    float den_2 = max((ab2_ - (bv * bv)), 1e-6);
    float u_22 = clamp((((dot(rd_5, a_13) * bv) - dot(a_13, ab_3)) / den_2), lo, hi);
    vec3 c_50 = (a_13 + (ab_3 * u_22));
    float t_20 = dot(c_50, rd_5);
    return vec3(length((c_50 - (rd_5 * t_20))), t_20, u_22);
}

vec4 vc_bombs_smoke(vec3 C, vec3 rd_6, float tmax, VcLight l_1, vec3 amb0_, inout float tm_1) {
    vec3 c_15 = vec3(0.0);
    float tr_1 = 1.0;
    bool local_27 = false;
    uint i_11 = 0u;
    float sb = 0.0;
    float db = 0.0;
    int k_9 = 0;
    int k_10 = 0;
    bool local_28 = false;
    bool local_29 = false;
    bool local_30 = false;
    bool local_31 = false;
    float _e7 = vc_w(1u);
    uint n_18 = uint(_e7);
    float time_4 = vs.t;
    if (!((time_4 < 19.0))) {
        local_27 = (time_4 > 64.0);
    } else {
        local_27 = true;
    }
    bool _e25 = local_27;
    if (_e25) {
        vec3 _e26 = c_15;
        float _e27 = tr_1;
        return vec4(_e26, _e27);
    }
    vec3 brown = vec3(0.13, 0.095, 0.07);
    float _e46 = vs.cov;
    vec3 amb = mix(amb0_, (vec3(dot(amb0_, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.3, 0.8, 0.5)), _e46);
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            uint _e434 = i_11;
            i_11 = (_e434 + 1u);
        }
        loop_init_5 = false;
        uint _e50 = i_11;
        if ((_e50 < n_18)) {
        } else {
            break;
        }
        {
            uint _e52 = i_11;
            VcBomb _e53 = vc_bomb(_e52);
            if ((_e53.t0_ >= time_4)) {
                break;
            }
            float late = (time_4 - _e53.tl);
            if ((late > 16.0)) {
                continue;
            }
            uint _e60 = i_11;
            float ph_4 = (float(_e60) * 2.399);
            uint _e64 = i_11;
            float _e67 = mh(_e64, 7u, 53u);
            float size = (0.7 + (0.6 * _e67));
            float te = min(time_4, _e53.tl);
            float ts_1 = max((_e53.t0_ + 0.2), (te - 10.0));
            float T_3 = (te - ts_1);
            if ((T_3 > 0.0)) {
                vec3 _e83 = vc_bomb_at(_e53, ts_1);
                vec3 a_36 = (_e83 + C);
                vec3 _e85 = vc_bomb_at(_e53, te);
                vec3 e_7 = (_e85 + C);
                float sag = ((3.5 * T_3) * T_3);
                vec3 _e92 = pl_ray_seg(rd_6, a_36, e_7, 0.0, 1.0);
                float wmax = (34.0 * size);
                float _e102 = vs.px;
                if ((_e92.x < (((sag + wmax) + 14.0) + ((_e92.y * _e102) * 3.0)))) {
                    sb = ts_1;
                    db = 1000000000000.0;
                    k_9 = 0;
                    bool loop_init_6 = true;
                    while(true) {
                        if (!loop_init_6) {
                            int _e132 = k_9;
                            k_9 = (_e132 + 1);
                        }
                        loop_init_6 = false;
                        int _e113 = k_9;
                        if ((_e113 <= 8)) {
                        } else {
                            break;
                        }
                        {
                            int _e116 = k_9;
                            float s_24 = (ts_1 + ((T_3 * float(_e116)) / 8.0));
                            vec3 _e122 = vc_rope_at(_e53, ph_4, s_24);
                            vec3 pk = (_e122 + C);
                            float tk_1 = max(dot(pk, rd_6), 0.0);
                            vec3 dk = (pk - (rd_6 * tk_1));
                            float d2_ = dot(dk, dk);
                            float _e130 = db;
                            if ((d2_ < _e130)) {
                                db = d2_;
                                sb = s_24;
                            }
                        }
                    }
                    k_10 = 0;
                    bool loop_init_7 = true;
                    while(true) {
                        if (!loop_init_7) {
                            int _e167 = k_10;
                            k_10 = (_e167 + 1);
                        }
                        loop_init_7 = false;
                        int _e137 = k_10;
                        if ((_e137 < 3)) {
                        } else {
                            break;
                        }
                        {
                            float _e140 = sb;
                            vec3 _e141 = vc_rope_at(_e53, ph_4, _e140);
                            vec3 pk_1 = (_e141 + C);
                            float _e145 = sb;
                            vec3 dp_1 = (_e53.v - vec3(0.0, (VC_G * (_e145 - _e53.t0_)), 0.0));
                            vec3 pp_1 = (pk_1 - (rd_6 * dot(pk_1, rd_6)));
                            vec3 dd = (dp_1 - (rd_6 * dot(dp_1, rd_6)));
                            float _e159 = sb;
                            sb = clamp((_e159 - (dot(pp_1, dd) / max(dot(dd, dd), 1.0))), ts_1, te);
                        }
                    }
                    float _e170 = sb;
                    vec3 _e171 = vc_rope_at(_e53, ph_4, _e170);
                    vec3 P_1 = (_e171 + C);
                    float tc_1 = dot(P_1, rd_6);
                    float _e174 = sb;
                    float age_4 = (time_4 - _e174);
                    float w_11 = (size * (5.0 + (6.2 * sqrt(age_4))));
                    float _e184 = vs.px;
                    float wv = max(w_11, ((tc_1 * _e184) * 1.5));
                    if ((tc_1 > 2.0)) {
                        local_28 = (tc_1 < (tmax + wv));
                    } else {
                        local_28 = false;
                    }
                    bool _e196 = local_28;
                    if (_e196) {
                        local_29 = (length((P_1 - (rd_6 * tc_1))) < (1.9 * wv));
                    } else {
                        local_29 = false;
                    }
                    bool _e206 = local_29;
                    if (_e206) {
                        vec3 q_33 = ((rd_6 * tc_1) - C);
                        vec2 _e213 = vc_tube(q_33, (P_1 - C), rd_6, l_1.L, wv, age_4, (26.0 * size));
                        float al_2 = (((((smoothstep(30.0, 240.0, tc_1) * clamp((((tmax - tc_1) + wv) / wv), 0.0, 1.0)) * _e213.x) * clamp(((0.9 * exp((-(age_4) / 5.5))) * (w_11 / wv)), 0.0, 1.0)) * (1.0 - (smoothstep(((te - ts_1) - 0.5), (te - ts_1), age_4) * smoothstep(9.0, 10.0, age_4)))) * smoothstep(0.0, 0.5, (age_4 + 0.2)));
                        if ((al_2 > 0.003)) {
                            float hot_1 = (exp((-(age_4) / 0.22)) * _e213.x);
                            float _e262 = vc_sun_t(q_33, l_1.L);
                            vec3 sun = ((((l_1.sunc * _e262) * _e213.y) * _e213.y) * 1.1);
                            vec3 sc_2 = ((brown * ((amb * (0.5 + (0.6 * _e213.y))) + sun)) + (((vec3(1.3, 0.34, 0.05) * hot_1) * hot_1) * hot_1));
                            vc_lay(c_15, tr_1, tm_1, al_2, sc_2, tc_1);
                        }
                    }
                }
            }
            if ((late > 0.0)) {
                vec3 _e289 = vc_bomb_at(_e53, _e53.tl);
                vec3 P_2 = (_e289 + C);
                float Hp = ((size * 150.0) * (1.0 - exp((-(late) / 2.6))));
                vec3 _e306 = pl_ray_seg(rd_6, P_2, (P_2 + vec3(0.0, Hp, 0.0)), 0.0, 1.0);
                float w_12 = ((size * (5.0 + (15.0 * sqrt(late)))) * (0.45 + (0.75 * _e306.z)));
                float _e322 = vs.px;
                float wv_1 = max(w_12, ((_e306.y * _e322) * 1.5));
                if ((_e306.y > 2.0)) {
                    local_30 = (_e306.x < (1.9 * wv_1));
                } else {
                    local_30 = false;
                }
                bool _e337 = local_30;
                if (_e337) {
                    local_31 = (_e306.y < (tmax + (2.0 * wv_1)));
                } else {
                    local_31 = false;
                }
                bool _e346 = local_31;
                if (_e346) {
                    vec3 q_34 = ((rd_6 * _e306.y) - C);
                    vec3 ax_4 = ((P_2 + vec3(0.0, (Hp * _e306.z), 0.0)) - C);
                    vec2 _e360 = vc_tube(q_34, ax_4, rd_6, l_1.L, wv_1, late, (34.0 * size));
                    float al_3 = (((clamp((((tmax - _e306.y) + (2.0 * wv_1)) / (2.0 * wv_1)), 0.0, 1.0) * _e360.x) * clamp(((1.1 * exp((-(late) / 5.0))) * (w_12 / wv_1)), 0.0, 1.0)) * (1.0 - ((0.5 * _e306.z) * (1.0 - exp((-(late) / 2.0))))));
                    if ((al_3 > 0.003)) {
                        float _e399 = vc_sun_t(q_34, l_1.L);
                        vec3 sun_1 = ((((l_1.sunc * _e399) * _e360.y) * _e360.y) * 0.5);
                        vec3 sc_3 = ((vec3(0.036, 0.032, 0.03) * ((amb * (0.4 + (0.6 * _e360.y))) + sun_1)) + ((vec3(0.9, 0.2, 0.03) * exp((-(late) / 0.35))) * (1.0 - _e306.z)));
                        vc_lay(c_15, tr_1, tm_1, al_3, sc_3, _e306.y);
                    }
                }
            }
        }
    }
    vec3 _e437 = c_15;
    float _e438 = tr_1;
    return vec4(_e437, _e438);
}

vec3 vc_bombs_heads(vec3 C_1, vec3 rd_7, float tmax_1, float ct, float ca) {
    vec3 c_16 = vec3(0.0);
    bool local_32 = false;
    uint i_12 = 0u;
    bool local_33 = false;
    float land_2 = 0.0;
    float _e6 = vc_w(1u);
    uint n_19 = uint(_e6);
    float time_5 = vs.t;
    if (!((time_5 < 19.0))) {
        local_32 = (time_5 > 52.0);
    } else {
        local_32 = true;
    }
    bool _e22 = local_32;
    if (_e22) {
        vec3 _e23 = c_16;
        return _e23;
    }
    float _e27 = _group_0_binding_4_fs.resolution.y;
    float _e31 = _group_0_binding_4_fs.view_params.w;
    float focal = (_e27 / (2.0 * tan((_e31 * 0.5))));
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            uint _e191 = i_12;
            i_12 = (_e191 + 1u);
        }
        loop_init_8 = false;
        uint _e40 = i_12;
        if ((_e40 < n_19)) {
        } else {
            break;
        }
        {
            uint _e42 = i_12;
            VcBomb _e43 = vc_bomb(_e42);
            if ((_e43.t0_ >= time_5)) {
                break;
            }
            if ((time_5 > (_e43.tl + 0.5))) {
                continue;
            }
            float te_1 = min(time_5, _e43.tl);
            vec3 _e52 = vc_bomb_at(_e43, te_1);
            vec3 p_27 = (_e52 + C_1);
            float t_21 = dot(p_27, rd_7);
            if (!((t_21 < 0.0))) {
                local_33 = (t_21 > (tmax_1 + 8.0));
            } else {
                local_33 = true;
            }
            bool _e64 = local_33;
            if (_e64) {
                continue;
            }
            vec3 _e67 = vc_bomb_at(_e43, (te_1 - 0.02));
            vec3 s_25 = (_e67 + C_1);
            vec3 _e71 = pl_ray_seg(rd_7, s_25, p_27, 0.0, 1.0);
            float ppx = ((_e71.x * focal) / max(t_21, 1.0));
            uint _e77 = i_12;
            float _e80 = mh(_e77, 3u, 49u);
            float sz_2 = (((1.0 + (1.6 * _e80)) * focal) / max(t_21, 1.0));
            float rpx = clamp(sz_2, 0.9, 3.2);
            float occ = (smoothstep((ct + 10.0), (ct + 50.0), t_21) * (1.0 - ca));
            float hr = max((4.0 * rpx), ((22.0 * focal) / max(t_21, 1.0)));
            if ((ppx > ((occ > 0.0) ? (5.0 * hr) : ((14.0 * rpx) + 4.0)))) {
                continue;
            }
            float cool = clamp(((time_5 - _e43.t0_) / 12.0), 0.0, 1.0);
            vec3 hc_1 = mix(vec3(3.2, 1.6, 0.4), vec3(2.0, 0.46, 0.08), cool);
            float core_4 = ((clamp(((rpx + 0.6) - ppx), 0.0, 1.0) * min((sz_2 / rpx), 1.0)) + 0.0);
            float glow_2 = (0.08 / (1.0 + pow((ppx / (rpx * 3.0)), 2.0)));
            land_2 = 1.0;
            if ((time_5 > _e43.tl)) {
                land_2 = (2.0 * (1.0 - ((time_5 - _e43.tl) / 0.5)));
            }
            vec3 _e163 = c_16;
            float _e188 = land_2;
            c_16 = (_e163 + ((hc_1 * ((((core_4 * 1.6) + glow_2) * (1.0 - occ)) + (((occ * 0.1) * exp((-(max((t_21 - ct), 0.0)) / 150.0))) / (1.0 + pow((ppx / hr), 2.0))))) * _e188));
        }
    }
    vec3 _e194 = c_16;
    return _e194;
}

vec4 vc_spray(vec3 C_2, vec3 rd_8, float tmax_2, uint seed_18) {
    vec3 c_17 = vec3(0.0);
    float tr_2 = 1.0;
    uint i_13 = 0u;
    bool local_34 = false;
    bool local_35 = false;
    float _e12 = _group_0_binding_4_fs.resolution.y;
    float _e16 = _group_0_binding_4_fs.view_params.w;
    float focal_1 = (_e12 / (2.0 * tan((_e16 * 0.5))));
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            uint _e181 = i_13;
            i_13 = (_e181 + 1u);
        }
        loop_init_9 = false;
        uint _e25 = i_13;
        if ((_e25 < 56u)) {
        } else {
            break;
        }
        {
            uint _e28 = i_13;
            float _e30 = mh(_e28, seed_18, 2369u);
            float t0_3 = (0.8 + (6.5 * _e30));
            float _e37 = vs.a;
            float s_26 = (_e37 - t0_3);
            if (!((s_26 <= 0.0))) {
                local_34 = (s_26 > 13.0);
            } else {
                local_34 = true;
            }
            bool _e47 = local_34;
            if (_e47) {
                continue;
            }
            uint _e49 = i_13;
            float _e51 = mh(_e49, seed_18, 2370u);
            float th_5 = (TAU * _e51);
            uint _e53 = i_13;
            float _e55 = mh(_e53, seed_18, 2371u);
            float el = (0.12 + (1.15 * _e55));
            vec3 dir_3 = vec3((cos(th_5) * cos(el)), sin(el), (sin(th_5) * cos(el)));
            uint _e68 = i_13;
            float _e70 = mh(_e68, seed_18, 2372u);
            vec3 v_9 = (dir_3 * (150.0 + (210.0 * _e70)));
            vec3 p0_1 = (dir_3 * vec3(320.0, 160.0, 320.0));
            float e_8 = exp((-(s_26) / 4.0));
            vec3 p_28 = ((p0_1 + ((v_9 * 4.0) * (1.0 - e_8))) - vec3(0.0, ((14.0 * s_26) * s_26), 0.0));
            if ((p_28.y < 0.0)) {
                continue;
            }
            vec3 vn = ((v_9 * e_8) - vec3(0.0, (VC_G * s_26), 0.0));
            vec3 a_37 = (p_28 + C_2);
            vec3 b_30 = (a_37 - (vn * 0.05));
            vec3 _e114 = pl_ray_seg(rd_8, a_37, b_30, 0.0, 1.0);
            if (!((_e114.y <= 1.0))) {
                local_35 = (_e114.y > (tmax_2 + 30.0));
            } else {
                local_35 = true;
            }
            bool _e126 = local_35;
            if (_e126) {
                continue;
            }
            float px_5 = ((_e114.x * focal_1) / _e114.y);
            uint _e131 = i_13;
            float _e133 = mh(_e131, seed_18, 2373u);
            float rpx_1 = clamp((((2.0 + (3.0 * _e133)) * focal_1) / _e114.y), 0.8, 6.0);
            if ((px_5 > (3.0 * rpx_1))) {
                continue;
            }
            float core_5 = clamp((1.0 - (px_5 / rpx_1)), 0.0, 1.0);
            float hot_2 = exp((-(s_26) / 3.0));
            vec3 _e155 = c_17;
            float _e156 = tr_2;
            c_17 = (_e155 + ((_e156 * core_5) * (vec3(0.03, 0.022, 0.018) + (((vec3(1.5, 0.42, 0.06) * hot_2) * hot_2) * (1.0 - (_e114.z * 0.8))))));
            float _e177 = tr_2;
            tr_2 = (_e177 * (1.0 - core_5));
        }
    }
    vec3 _e184 = c_17;
    float _e185 = tr_2;
    return vec4(_e184, _e185);
}

vec3 vc_flash_way(VcFlash f_1, uint seed_19) {
    vec2 foot_3 = vec2(0.0);
    uint sid = uint(f_1.id);
    float _e6 = mh(sid, seed_19, 2321u);
    float th_6 = (TAU * _e6);
    float _e9 = mh(sid, seed_19, 2322u);
    float _e16 = mh(sid, seed_19, 2323u);
    float out_2 = (atan(f_1.p.z, f_1.p.x) + (1.1 * (_e16 - 0.5)));
    if ((f_1.kind == 1u)) {
        foot_3 = (f_1.p.xz + (vec2(cos(th_6), sin(th_6)) * (120.0 + (320.0 * _e9))));
        if ((f_1.ring < 0.5)) {
            float _e45 = vs.Rb;
            float _e48 = vs.rf;
            foot_3 = ((vec2(cos(out_2), sin(out_2)) * max(max(_e45, _e48), length(f_1.p.xz))) * (1.45 + (0.6 * _e9)));
        }
        vec2 _e60 = vc_me();
        if ((length((f_1.p.xz - _e60)) < 1500.0)) {
            vec2 w_13 = normalize((-(_e60) + vec2(0.001, 0.0)));
            vec2 across = vec2(-(w_13.y), w_13.x);
            float _e98 = mh(sid, seed_19, 2324u);
            foot_3 = ((_e60 + (w_13 * clamp(((dot((f_1.p.xz - _e60), w_13) - 60.0) - (140.0 * _e9)), 190.0, 560.0))) + (across * ((0.8 * dot((f_1.p.xz - _e60), across)) + (300.0 * (_e98 - 0.5)))));
        }
        float _e107 = foot_3.x;
        vec2 _e108 = foot_3;
        float _e109 = vc_land(_e108);
        float _e111 = foot_3.y;
        return (vec3(_e107, _e109, _e111) - f_1.p);
    }
    if ((f_1.ring > 0.5)) {
        return vec3((cos(th_6) * 720.0), (-40.0 - (50.0 * _e9)), (sin(th_6) * 720.0));
    }
    return vec3((cos(out_2) * 320.0), (-200.0 - (280.0 * _e9)), (sin(out_2) * 320.0));
}

float vc_lin(float x_7, float s_6) {
    float i_42 = floor(x_7);
    float _e4 = fh21_(vec2(i_42, s_6));
    float _e8 = fh21_(vec2((i_42 + 1.0), s_6));
    return ((mix(_e4, _e8, (x_7 - i_42)) * 2.0) - 1.0);
}

vec2 vc_kink(float u_6, float s_7, float fq) {
    float v_10 = (u_6 * fq);
    float _e6 = vc_lin((v_10 * 4.0), s_7);
    float _e13 = vc_lin((v_10 * 11.0), (s_7 + 1.7));
    float big = ((0.11 * _e6) + (0.05 * _e13));
    float _e21 = vc_lin((v_10 * 29.0), (s_7 + 3.1));
    float _e29 = vc_lin((v_10 * 70.0), (s_7 + 5.3));
    return (vec2(((big + (0.024 * _e21)) + (0.011 * _e29)), big) / vec2(sqrt(fq)));
}

vec3 vc_channel(vec2 px_2, vec2 sa, vec2 sb_1, float s_8, float w_4, bool pin, float fq_1, float jag) {
    vec2 ab_4 = (sb_1 - sa);
    float L_5 = max(length(ab_4), 1.0);
    vec2 dir_4 = (ab_4 / vec2(L_5));
    vec2 nrm_1 = vec2(-(dir_4.y), dir_4.x);
    vec2 ap_1 = (px_2 - sa);
    float u_23 = clamp((dot(ap_1, dir_4) / L_5), 0.0, 1.0);
    float env = ((pin ? (sqrt(max((1.0 - u_23), 0.0)) * 1.15) : 1.0) * smoothstep(0.0, 0.04, u_23));
    vec2 _e37 = vc_kink(u_23, s_8, fq_1);
    vec2 k0_1 = ((_e37 * env) * jag);
    vec2 _e42 = vc_kink((u_23 + 0.002), s_8, fq_1);
    float k1_1 = ((_e42.x * env) * jag);
    float slope = ((k1_1 - k0_1.x) / 0.002);
    float along_1 = (dot(ap_1, dir_4) - (u_23 * L_5));
    float off_1 = ((dot(ap_1, nrm_1) - (k0_1.x * L_5)) / sqrt((1.0 + (slope * slope))));
    float d_20 = length(vec2(off_1, along_1));
    float dg = length(vec2((dot(ap_1, nrm_1) - (k0_1.y * L_5)), along_1));
    float g_7 = (1.0 / (1.0 + pow((dg / (w_4 * 9.0)), 2.0)));
    return vec3(exp(-(pow((d_20 / w_4), 2.0))), (g_7 * g_7), u_23);
}

float vc_seen(float dm, float near, float ct_1, float ca_1) {
    if ((near < (dm - 3.0))) {
        return 0.0;
    }
    if ((dm <= ct_1)) {
        return 1.0;
    }
    return max(ca_1, (VC_THRU * (1.0 - smoothstep(100.0, 900.0, (dm - ct_1)))));
}

float vc_clip_w(vec3 p_21) {
    mat4x4 _e3 = _group_0_binding_4_fs.projection;
    mat4x4 _e6 = _group_0_binding_4_fs.view;
    return (_e3 * (_e6 * vec4(p_21, 1.0))).w;
}

vec3 vc_near_end(vec3 a_14, vec3 b_13) {
    bool local_36 = false;
    float _e2 = vc_clip_w(a_14);
    float _e3 = vc_clip_w(b_13);
    if (!((_e2 >= 1.0))) {
        local_36 = (_e3 <= _e2);
    } else {
        local_36 = true;
    }
    bool _e11 = local_36;
    if (_e11) {
        return a_14;
    }
    return mix(a_14, b_13, ((1.0 - _e2) / (_e3 - _e2)));
}

vec2 vc_bolt(vec2 px_3, vec3 a_15, vec3 b_14, float seed_20, float near_1, float ct_2, float ca_2) {
    bool local_37 = false;
    float core = 0.0;
    float glow = 0.0;
    int k_11 = 0;
    vec3 _e7 = project_rel(a_15);
    vec3 _e8 = project_rel(b_14);
    if (!((_e7.z < 0.0))) {
        local_37 = (_e8.z < 0.0);
    } else {
        local_37 = true;
    }
    bool _e19 = local_37;
    if (_e19) {
        return vec2(0.0);
    }
    vec4 _e24 = _group_0_binding_4_fs.resolution;
    vec2 res = _e24.xy;
    vec2 sa_1 = (_e7.xy * res);
    vec2 sb_2 = (_e8.xy * res);
    vec2 ab_5 = (sb_2 - sa_1);
    float L_6 = max(length(ab_5), 1.0);
    float la = length(a_15);
    float lb_4 = length(b_14);
    float _e40 = _group_0_binding_4_fs.view_params.w;
    float focal_2 = (res.y / (2.0 * tan((_e40 * 0.5))));
    float w_14 = clamp(((VC_CHAN_W * focal_2) / (0.5 * (la + lb_4))), 1.2, 4.0);
    float u0_ = clamp((dot((px_3 - sa_1), ab_5) / (L_6 * L_6)), 0.0, 1.0);
    if ((length((px_3 - (sa_1 + (ab_5 * u0_)))) > ((0.5 * L_6) + (40.0 * w_14)))) {
        return vec2(0.0);
    }
    float fq_2 = max((length((a_15 - b_14)) / VC_KINK_LEN), 1.0);
    if ((length((px_3 - (sa_1 + (ab_5 * u0_)))) < ((0.2 * L_6) + (40.0 * w_14)))) {
        vec3 _e95 = vc_channel(px_3, sa_1, sb_2, seed_20, w_14, true, fq_2, 1.35);
        float _e98 = vc_seen(mix(la, lb_4, _e95.z), near_1, ct_2, ca_2);
        core = ((_e95.x * _e98) * _e98);
        glow = (_e95.y * _e98);
    }
    vec2 dir_5 = (ab_5 / vec2(L_6));
    vec2 nrm_2 = vec2(-(dir_5.y), dir_5.x);
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            int _e225 = k_11;
            k_11 = (_e225 + 1);
        }
        loop_init_10 = false;
        int _e112 = k_11;
        if ((_e112 < 3)) {
        } else {
            break;
        }
        {
            int _e115 = k_11;
            float fk_1 = float(_e115);
            float u_24 = (0.15 + (0.55 * fract(((seed_20 * 0.618) + (fk_1 * 0.377)))));
            vec2 _e129 = vc_kink(u_24, seed_20, fq_2);
            vec2 root_1 = ((sa_1 + (ab_5 * u_24)) + (((((nrm_2 * _e129.x) * sqrt((1.0 - u_24))) * 1.15) * 1.35) * L_6));
            float side = ((fract(((seed_20 * 0.71) + (fk_1 * 0.53))) > 0.5) ? 1.0 : -1.0);
            vec2 bdir = normalize((dir_5 + ((nrm_2 * side) * (0.55 + (0.6 * fract(((seed_20 * 1.3) + (fk_1 * 0.7))))))));
            float lf = (L_6 * (0.16 + (0.26 * fract(((seed_20 * 0.9) + (fk_1 * 0.77))))));
            vec2 end = (root_1 + (bdir * lf));
            float uf = clamp((dot((px_3 - root_1), bdir) / lf), 0.0, 1.0);
            if ((length(((px_3 - root_1) - (bdir * uf))) > ((0.22 * lf) + ((40.0 * w_14) * 0.6)))) {
                continue;
            }
            vec3 _e205 = vc_channel(px_3, root_1, end, ((seed_20 + 7.0) + (fk_1 * 3.3)), (w_14 * 0.6), false, fq_2, 1.6);
            float _e207 = vc_seen(mix(la, lb_4, u_24), near_1, ct_2, ca_2);
            float fs = (_e207 * pow((1.0 - _e205.z), 1.6));
            float _e214 = core;
            core = (_e214 + ((_e205.x * fs) * fs));
            float _e219 = glow;
            glow = (_e219 + ((_e205.y * fs) * 0.7));
        }
    }
    float _e228 = core;
    float _e229 = glow;
    return vec2(_e228, _e229);
}

vec2 vc_beam(vec2 px_4, vec3 a_16, vec3 b_15, float seed_21, float ue, float near_2, float ct_3, float ca_3) {
    bool local_38 = false;
    bool local_39 = false;
    vec3 _e8 = project_rel(a_16);
    vec3 _e9 = project_rel(b_15);
    if (!((_e8.z < 0.0))) {
        local_38 = (_e9.z < 0.0);
    } else {
        local_38 = true;
    }
    bool _e20 = local_38;
    if (!(_e20)) {
        local_39 = (ue <= 0.01);
    } else {
        local_39 = true;
    }
    bool _e27 = local_39;
    if (_e27) {
        return vec2(0.0);
    }
    vec4 _e32 = _group_0_binding_4_fs.resolution;
    vec2 res_1 = _e32.xy;
    vec2 sa_2 = (_e8.xy * res_1);
    vec2 sb_3 = (_e9.xy * res_1);
    vec2 ab_6 = (sb_3 - sa_2);
    float L_7 = max(length(ab_6), 1.0);
    vec2 dir_6 = (ab_6 / vec2(L_7));
    vec2 nrm_3 = vec2(-(dir_6.y), dir_6.x);
    float la_1 = length(a_16);
    float lb_5 = length(b_15);
    float _e54 = _group_0_binding_4_fs.view_params.w;
    float focal_3 = (res_1.y / (2.0 * tan((_e54 * 0.5))));
    vec2 ap_2 = (px_4 - sa_2);
    float u_25 = clamp((dot(ap_2, dir_6) / L_7), 0.0, 1.0);
    float dm_1 = mix(la_1, lb_5, u_25);
    float wc_2 = max(((VC_BEAM_R * focal_3) / max(dm_1, 1.0)), 1.4);
    float off0_ = dot(ap_2, nrm_3);
    if ((abs(off0_) > ((0.12 * L_7) + (14.0 * wc_2)))) {
        return vec2(0.0);
    }
    float _e87 = vc_lin((u_25 * 3.0), seed_21);
    float _e94 = vc_lin((u_25 * 8.0), (seed_21 + 1.7));
    float wave = ((((0.03 * _e87) + (0.015 * _e94)) * L_7) * smoothstep(0.0, 0.05, u_25));
    float along_2 = (dot(ap_2, dir_6) - (u_25 * L_7));
    float d_21 = length(vec2((off0_ - wave), along_2));
    float taper = (sqrt(clamp(((ue - u_25) / 0.18), 0.0, 1.0)) * smoothstep(0.0, 0.03, u_25));
    float r_19 = (wc_2 * taper);
    float _e119 = vc_seen(dm_1, near_2, ct_3, ca_3);
    float seen = (_e119 * step(u_25, ue));
    float core_6 = (exp(-(pow((d_21 / max((r_19 * 0.7), 0.6)), 2.0))) * step(0.001, taper));
    float halo = ((1.0 / (1.0 + pow((d_21 / max((r_19 * 2.2), 1.0)), 2.0))) * taper);
    return (vec2((core_6 * seen), (halo * halo)) * seen);
}

vec3 vc_bolts(VcFlashes fl, vec3 C_3, uint seed_22, float near_3, float ct_4, float ca_4, vec2 pxy) {
    vec3 c_18 = vec3(0.0);
    int i_14 = 0;
    vec3 root = vec3(0.0);
    bool local_40 = false;
    vec3 tip = vec3(0.0);
    float lk = 0.0;
    float shape = 0.0;
    bool local_41 = false;
    bool local_42 = false;
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e216 = i_14;
            i_14 = (_e216 + 1);
        }
        loop_init_11 = false;
        int _e12 = i_14;
        if ((_e12 < 3)) {
        } else {
            break;
        }
        {
            int _e16 = i_14;
            VcFlash f_14 = fl.f[_e16];
            if ((f_14.kind == 0u)) {
                continue;
            }
            vec3 _e21 = vc_flash_way(f_14, seed_22);
            root = f_14.p;
            if ((f_14.kind == 2u)) {
                local_40 = (f_14.ring > 0.5);
            } else {
                local_40 = false;
            }
            bool _e33 = local_40;
            if (_e33) {
                float r_20 = length(f_14.p.xz);
                root.y = (((VC_HU - (0.9 * (210.0 + (240.0 * exp(((-(r_20) * r_20) / 1440000.0)))))) - (230.0 * exp(((-(r_20) * r_20) / 640000.0)))) - 30.0);
            }
            float a_38 = f_14.a;
            uint n_20 = f_14.n;
            uint _e66 = pcg((uint(f_14.id) ^ seed_22));
            float s0_2 = (float((_e66 & 1023u)) * 0.37);
            vec3 _e72 = root;
            tip = ((C_3 + _e72) + _e21);
            float _e76 = vc_lead_k(a_38, n_20);
            lk = _e76;
            shape = float(uint((a_38 * 30.0)));
            if ((f_14.kind == 2u)) {
                float _e86 = lk;
                float _e87 = vc_beam_k(a_38, n_20);
                lk = max(_e86, _e87);
                float _e89 = shape;
                if (!((a_38 < VC_LEAD))) {
                    local_41 = (a_38 > 0.27);
                } else {
                    local_41 = true;
                }
                bool _e98 = local_41;
                shape = (_e98 ? _e89 : 0.0);
            } else {
                if ((a_38 > VC_LEAD)) {
                    local_42 = ((n_20 & 16u) != 0u);
                } else {
                    local_42 = false;
                }
                bool _e110 = local_42;
                if (_e110) {
                    float _e112 = root.z;
                    float _e115 = root.x;
                    vec3 side_1 = (normalize(vec3(-(_e112), 0.0, _e115)) * (((n_20 & 32u) != 0u) ? 1.0 : -1.0));
                    vec3 _e127 = root;
                    tip = (((C_3 + _e127) + (side_1 * (340.0 + ((260.0 * float(((n_20 >> 6u) & 7u))) / 7.0)))) - vec3(0.0, 120.0, 0.0));
                }
            }
            vec3 _e147 = root;
            vec3 _e149 = tip;
            vec3 _e150 = vc_near_end((C_3 + _e147), _e149);
            float _e151 = lk;
            if ((_e151 > 0.0)) {
                vec3 _e154 = tip;
                float _e155 = shape;
                vec2 _e159 = vc_bolt(pxy, _e150, _e154, (s0_2 + (_e155 * 5.3)), near_3, ct_4, ca_4);
                vec3 _e160 = c_18;
                float _e178 = lk;
                c_18 = (_e160 + ((((vec3(1.0, 0.98, 1.0) * _e159.x) * 2.4) + ((vec3(0.62, 0.6, 1.0) * _e159.y) * 0.6)) * _e178));
            }
            if ((f_14.kind == 1u)) {
                float _e184 = vc_beam_k(a_38, n_20);
                if ((_e184 > 0.0)) {
                    float ue_1 = (1.0 - smoothstep(0.17, 0.27, a_38));
                    vec3 _e192 = root;
                    vec2 _e195 = vc_beam(pxy, _e150, ((C_3 + _e192) + _e21), s0_2, ue_1, near_3, ct_4, ca_4);
                    vec3 _e196 = c_18;
                    c_18 = (_e196 + ((((vec3(1.0, 0.98, 1.0) * _e195.x) * 3.0) + ((vec3(0.66, 0.64, 1.0) * _e195.y) * 1.1)) * _e184));
                }
            }
        }
    }
    vec3 _e219 = c_18;
    return _e219;
}

float vc_flash_land(VcFlashes fl_1, vec3 q_17, uint seed_23) {
    float e = 0.0;
    int i_15 = 0;
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e39 = i_15;
            i_15 = (_e39 + 1);
        }
        loop_init_12 = false;
        int _e7 = i_15;
        if ((_e7 < 3)) {
        } else {
            break;
        }
        {
            int _e11 = i_15;
            VcFlash f_15 = fl_1.f[_e11];
            if ((f_15.kind == 1u)) {
                float _e18 = vc_beam_k(f_15.a, f_15.n);
                float _e21 = vc_lead_k(f_15.a, f_15.n);
                float k_26 = (_e18 + (0.4 * _e21));
                vec3 _e27 = vc_flash_way(f_15, seed_23);
                vec3 d_22 = ((q_17 - f_15.p) - _e27);
                float _e29 = e;
                e = (_e29 + ((2.4 * k_26) / (1.0 + (dot(d_22, d_22) / VC_FOOT_R2_))));
            }
        }
    }
    float _e42 = e;
    return _e42;
}

float vc_specks(vec3 rd_9, vec3 cq, vec3 vel, float near_4, float time_2, float thin, float wpx0_) {
    float sum = 0.0;
    int k_12 = 0;
    vec2 last = vec2(0.0);
    int n_7 = 0;
    float spd = length(vel);
    vec3 w_15 = (vel / vec3(max(spd, 0.001)));
    vec3 e1_1 = normalize(cross(w_15, ((abs(w_15.x) < 0.9) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))));
    vec3 e2_1 = cross(w_15, e1_1);
    vec2 c2_ = vec2(dot(cq, e1_1), dot(cq, e2_1));
    vec2 r2_2 = vec2(dot(rd_9, e1_1), dot(rd_9, e2_1));
    float rr_1 = dot(r2_2, r2_2);
    float rw = dot(rd_9, w_15);
    float aw0_ = dot(cq, w_15);
    float _e40 = _group_0_binding_4_fs.resolution.y;
    float _e44 = _group_0_binding_4_fs.view_params.w;
    float focal_4 = (_e40 / (2.0 * tan((_e44 * 0.5))));
    bool loop_init_13 = true;
    while(true) {
        if (!loop_init_13) {
            int _e221 = k_12;
            k_12 = (_e221 + 1);
        }
        loop_init_13 = false;
        int _e55 = k_12;
        if ((_e55 < 3)) {
        } else {
            break;
        }
        {
            int _e58 = k_12;
            float fk_2 = float(_e58);
            float cell_1 = (1.1 * pow(2.2, fk_2));
            float ta_3 = (2.0 * pow(2.2, fk_2));
            float tb_3 = min((ta_3 * 2.2), near_4);
            if ((ta_3 >= tb_3)) {
                break;
            }
            vec2 pa = (c2_ + (r2_2 * ta_3));
            vec2 pb = (c2_ + (r2_2 * tb_3));
            last = vec2(1000000000.0);
            n_7 = 0;
            bool loop_init_14 = true;
            while(true) {
                if (!loop_init_14) {
                    int _e218 = n_7;
                    n_7 = (_e218 + 1);
                }
                loop_init_14 = false;
                int _e81 = n_7;
                if ((_e81 < 4)) {
                } else {
                    break;
                }
                {
                    int _e84 = n_7;
                    vec2 g_8 = floor((mix(pa, pb, ((float(_e84) + 0.5) / 4.0)) / vec2(cell_1)));
                    vec2 _e94 = last;
                    if (all(equal(g_8, _e94))) {
                        continue;
                    }
                    last = g_8;
                    int _e107 = k_12;
                    uint _e112 = pcg(((uint(int(g_8.y)) * 2246822507u) ^ (uint(_e107) * 668265263u)));
                    uint _e114 = pcg(((uint(int(g_8.x)) * 2654435761u) ^ _e112));
                    if (((float((_e114 & 65535u)) / 65535.0) > thin)) {
                        continue;
                    }
                    uint _e121 = pcg(_e114);
                    vec2 p_29 = (((g_8 + vec2(0.15)) + ((0.7 * vec2(float((_e121 & 65535u)), float((_e121 >> 16u)))) / vec2(65535.0))) * cell_1);
                    float ts_2 = clamp(((rr_1 > 1e-6) ? (dot((p_29 - c2_), r2_2) / rr_1) : (0.5 * (ta_3 + tb_3))), ta_3, tb_3);
                    float d_23 = length(((c2_ + (r2_2 * ts_2)) - p_29));
                    float px_6 = ((d_23 * focal_4) / ts_2);
                    float wpx = (wpx0_ / (1.0 + (0.4 * fk_2)));
                    if ((px_6 > (3.0 * wpx))) {
                        continue;
                    }
                    uint _e165 = pcg((_e121 ^ 81u));
                    float period = (cell_1 * (2.5 + ((3.5 * float((_e165 & 255u))) / 255.0)));
                    float len_5 = (cell_1 * 0.09);
                    float x0_2 = ((((aw0_ + (rw * ts_2)) - (spd * time_2)) / period) + (float((_e165 >> 24u)) / 255.0));
                    float fx = (fract(x0_2) / (len_5 / period));
                    float on_2 = (step(fx, 1.0) * (0.15 + ((0.85 * fx) * fx)));
                    float _e200 = sum;
                    sum = (_e200 + ((on_2 * exp(((-(px_6) * px_6) / (wpx * wpx)))) * (0.3 + ((0.9 * float((_e121 & 255u))) / 255.0))));
                }
            }
        }
    }
    float _e224 = sum;
    return _e224;
}

vec3 vc_fire_c(float T) {
    vec3 a_39 = mix(vec3(0.0), vec3(0.5, 0.05, 0.008), clamp((T * 3.2), 0.0, 1.0));
    vec3 b_31 = mix(a_39, vec3(1.25, 0.3, 0.035), clamp(((T * 3.0) - 0.8), 0.0, 1.0));
    return mix(b_31, vec3(3.0, 1.75, 0.5), clamp(((T * 2.2) - 1.05), 0.0, 1.0));
}

vec2 vc_heat(vec3 q_18, float hy_5, float top_4) {
    bool local_43 = false;
    float zone = 0.0;
    float a_40 = vs.a;
    if (!((a_40 <= 0.0))) {
        float _e13 = vs.c;
        local_43 = (_e13 > 14.0);
    } else {
        local_43 = true;
    }
    bool _e17 = local_43;
    if (_e17) {
        return vec2(0.0);
    }
    float old = smoothstep(10.0, 24.0, a_40);
    float _e25 = vs.Hd;
    float _e30 = vs.H;
    float hf = (mix((0.62 * _e25), (0.5 * min(_e30, 1500.0)), smoothstep(5.0, 15.0, a_40)) * mix(1.0, 0.2, old));
    float _e52 = vs.c;
    zone = ((1.0 - smoothstep((0.45 * hf), (1.2 * hf), hy_5)) * (1.0 - smoothstep(4.0, 14.0, _e52)));
    if ((a_40 > 10.0)) {
        float _e62 = zone;
        zone = (_e62 * (1.0 - (smoothstep(10.0, 16.0, a_40) * smoothstep(VC_RING, 660.0, length(q_18.xz)))));
    }
    float _e75 = zone;
    if ((_e75 <= 0.0)) {
        return vec2(0.0);
    }
    float _e82 = vs.t;
    vec3 qf_1 = (q_18 - vec3(0.0, (44.0 * _e82), 0.0));
    float _e95 = vs.t;
    float _e102 = vc_gn3_((((VC_R1_ * qf_1) * 0.004347826) + vec3(0.0, 0.0, (0.14 * _e95))));
    float _e109 = vs.t;
    float _e116 = vc_gn3_((((VC_R2_ * qf_1) * 0.011904762) + vec3(1.7, (0.21 * _e109), 0.0)));
    float _e127 = vs.t;
    float _e132 = vs.t;
    float _e138 = vc_gn3_(((vec3(q_18.x, (0.5 * q_18.y), q_18.z) * 0.0017857143) + vec3(0.0, (-0.05 * _e127), (0.19 * _e132))));
    float n_21 = (((0.6 * _e102) + (0.4 * _e116)) + (0.42 * (_e138 - 0.5)));
    float cool_1 = smoothstep(1.5, 11.0, a_40);
    float thr = mix(0.5, 0.565, cool_1);
    float _e158 = zone;
    float T_4 = (smoothstep(thr, (thr + 0.1), n_21) * _e158);
    float _e168 = vs.t;
    float _e176 = vc_gn3_((VC_R3_ * ((q_18 * vec3(0.03846154, 0.01724138, 0.03846154)) - vec3(0.0, (2.0 * _e168), 0.0))));
    float tongues = clamp(((0.2 + (2.1 * ((0.7 * _e176) + (0.3 * _e116)))) - 0.45), 0.0, 1.0);
    float cr_1 = (1.0 - top_4);
    float skin = mix(mix((0.3 + ((1.1 * cr_1) * cr_1)), (0.2 + ((1.3 * cr_1) * cr_1)), cool_1), ((1.5 * cr_1) * cr_1), old);
    float hot_3 = ((0.8 - (0.16 * cool_1)) * (0.5 + (0.75 * _e102)));
    float far_1 = (1.0 - (0.7 * smoothstep(14.0, 28.0, a_40)));
    float _e247 = zone;
    float _e249 = zone;
    return vec2((1.2 * pow(((clamp((T_4 * skin), 0.0, 1.0) * hot_3) * tongues), (1.35 + (0.7 * old)))), (((((mix(0.5, 1.0, cool_1) * smoothstep(0.46, 0.74, ((0.7 * _e102) + (0.5 * (_e138 - 0.2))))) * _e247) * mix(1.0, _e249, cool_1)) * far_1) * (0.45 + (0.9 * tongues))));
}

vec3 vc_band(vec3 rd_10) {
    float e_9 = clamp((rd_10.y * 3.2), 0.0, 1.0);
    return mix(vec3(0.46, 0.195, 0.08), vec3(0.16, 0.056, 0.03), smoothstep(0.0, 1.0, e_9));
}

vec3 vc_haze(vec3 rd_11, VcLight l_2) {
    float lum = dot(l_2.skyl, vec3(0.2126, 0.7152, 0.0722));
    vec3 _e10 = vc_band(rd_11);
    float _e14 = vs.cov;
    return mix(l_2.haze, (vec3(lum) * _e10), smoothstep(0.1, 0.7, _e14));
}

VcMarch vc_march(vec3 C_4, vec3 rd_12, float tmax_3, float j, VcLight l_3, VcFlashes fls) {
    VcMarch o_5 = VcMarch(vec3(0.0), 0.0, 0.0);
    float t_4 = 0.0;
    float tsun = 1.0;
    float ao = 1.0;
    float rim = 0.0;
    float below = 0.0;
    bool inband = false;
    float face = 1.0;
    uint hs_1 = 0u;
    float wmid = 0.0;
    float tmid = 0.0;
    VcFlash glw = VcFlash(vec3(0.0), 0.0, 0.0, 0.0, 0.0, 0u, 0u);
    int i_16 = 0;
    vec3 lq = vec3(0.0);
    VcB lb = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    vec4 lsd = vec4(0.0);
    float lfoot = 0.0;
    int leg = 0;
    bool look = false;
    bool local_44 = false;
    VcB b_16 = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float ext = 0.0;
    float wb = 0.0;
    float torn = 0.0;
    float den = 0.0;
    vec4 sd = vec4(0.0);
    vec3 alb = vec3(0.0);
    vec3 c_19 = vec3(0.0);
    vec3 fire = vec3(0.0);
    bool local_45 = false;
    bool local_46 = false;
    float lg = 0.0;
    VcB b_17 = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    VcB fb1_ = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    VcB fb2_ = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool local_47 = false;
    bool local_48 = false;
    float s3_ = 0.0;
    float s4_ = 0.0;
    bool local_49 = false;
    VcB db_1 = VcB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    o_5.c = vec3(0.0);
    o_5.tr = 1.0;
    o_5.t = 1000000000.0;
    vc_tk = vec4(1000000000.0);
    vc_tx = vec2(1.0);
    vc_cm = 1.0;
    float t_end = min(tmax_3, 32000.0);
    float time_6 = vs.t;
    if ((time_6 < 18.9)) {
        VcMarch _e29 = o_5;
        return _e29;
    }
    vc_cq = vec4(10000000.0);
    vc_cs = 0.0;
    float _e51 = vc_px.x;
    float _e55 = vc_px.y;
    uint _e69 = pcg(((uint(_e51) ^ (uint(_e55) << 13u)) ^ (uint((fract((time_6 * 7.0)) * 1024.0)) << 3u)));
    hs_1 = _e69;
    glw = fls.f[0];
    float _e82 = glw.k;
    if ((fls.f[1].k > _e82)) {
        glw = fls.f[1];
    }
    float _e90 = glw.k;
    if ((fls.f[2].k > _e90)) {
        glw = fls.f[2];
    }
    VcFlash _e94 = glw;
    vec3 _e96 = vc_flash_way(_e94, l_3.seed);
    float gw2_ = max(dot(_e96, _e96), 1.0);
    float ph_5 = (0.75 + ((0.45 + (1.3 * l_3.warm)) * pow(clamp(dot(rd_12, l_3.L), 0.0, 1.0), 5.0)));
    bool loop_init_15 = true;
    while(true) {
        if (!loop_init_15) {
            int _e1309 = leg;
            leg = (_e1309 + 1);
        }
        loop_init_15 = false;
        int _e126 = leg;
        if ((_e126 < 2)) {
        } else {
            break;
        }
        {
            look = false;
            bool loop_init_16 = true;
            while(true) {
                if (!loop_init_16) {
                    int _e1088 = i_16;
                    i_16 = (_e1088 + 1);
                }
                loop_init_16 = false;
                int _e131 = i_16;
                if ((_e131 < 132)) {
                } else {
                    break;
                }
                {
                    float _e134 = t_4;
                    if (!((_e134 > t_end))) {
                        float _e140 = o_5.tr;
                        local_44 = (_e140 < 0.05);
                    } else {
                        local_44 = true;
                    }
                    bool _e144 = local_44;
                    if (_e144) {
                        break;
                    }
                    float _e145 = t_4;
                    vec3 p_30 = (rd_12 * _e145);
                    vec3 q_35 = (p_30 - C_4);
                    VcB _e148 = vc_base(q_35);
                    b_16 = _e148;
                    float _e150 = t_4;
                    float _e153 = vs.px;
                    float _e157 = vs.fine;
                    float foot_4 = ((_e150 * _e153) * _e157);
                    float _e160 = b_16.d;
                    if ((_e160 > 202.0)) {
                        float _e163 = vc_skip(q_35, rd_12, b_16);
                        inband = false;
                        if ((_e163 > 20.0)) {
                            float _e167 = t_4;
                            t_4 = (_e167 + (_e163 * 0.97));
                            if ((_e163 > 100000.0)) {
                                break;
                            }
                            continue;
                        }
                        float _e173 = t_4;
                        float _e175 = b_16.d;
                        t_4 = (_e173 + max(((_e175 - VC_DM) * 0.6), 8.0));
                        inband = false;
                        continue;
                    }
                    uint _e184 = hs_1;
                    int _e185 = i_16;
                    uint _e188 = pcg((_e184 + uint(_e185)));
                    hs_1 = _e188;
                    uint _e189 = hs_1;
                    float jt = (float((_e189 & 65535u)) / 65535.0);
                    bool _e195 = inband;
                    if (!(_e195)) {
                        inband = true;
                        float _e198 = t_4;
                        float _e199 = t_4;
                        t_4 = (_e198 + (jt * max(4.0, (_e199 * 0.0034))));
                        continue;
                    }
                    float _e207 = t_4;
                    float _e220 = vs.thin;
                    float st_3 = (((VC_ST * max(4.0, (_e207 * 0.0034))) * (0.7 + (0.6 * jt))) * (1.0 + (3.0 * _e220)));
                    float _e227 = b_16.d;
                    if ((_e227 > 50.0)) {
                        vec4 _e231 = vc_sdf(q_35, b_16, foot_4, false);
                        float sc_4 = _e231.x;
                        if ((sc_4 > 80.0)) {
                            float _e235 = t_4;
                            t_4 = (_e235 + (0.5 * (sc_4 - 50.0)));
                            continue;
                        }
                    }
                    float _e243 = vs.a;
                    float _e250 = b_16.dc;
                    float _e252 = b_16.df;
                    float _e254 = b_16.du;
                    float steam = ((1.0 - smoothstep(-0.6, 0.0, _e243)) * step(_e250, min(_e252, _e254)));
                    ext = 0.15;
                    wb = 0.0;
                    torn = 1.0;
                    float _e265 = b_16.df;
                    if ((_e265 < 40.0)) {
                        float _e270 = b_16.rho;
                        vec2 dir_7 = (q_35.xz / vec2(max(_e270, 1.0)));
                        float _e277 = b_16.land;
                        float hb = (q_35.y - _e277);
                        float _e283 = vs.rf;
                        float _e297 = vs.rf;
                        vec3 qb = vec3((q_35.x - ((dir_7.x * _e283) * 1.6)), ((hb * 1.25) - (26.0 * time_6)), (q_35.z - ((dir_7.y * _e297) * 1.6)));
                        float _e311 = vc_gn3_(((qb * 0.006666667) + vec3(0.0, 0.0, (0.11 * time_6))));
                        float _e318 = vc_gn3_(((VC_R2_ * qb) * 0.01724138));
                        float bank = ((0.62 * _e311) + (0.38 * _e318));
                        float _e323 = b_16.e;
                        wb = smoothstep(40.0, 200.0, _e323);
                        float _e331 = b_16.e;
                        float lf_1 = (smoothstep(58.0, 72.0, time_6) * smoothstep(150.0, 520.0, _e331));
                        float base_1 = (lf_1 * (250.0 + (340.0 * (bank - 0.5))));
                        float lifted = (lf_1 * smoothstep(180.0, 420.0, hb));
                        float _e348 = b_16.e;
                        float th_7 = mix(mix(0.36, 0.56, smoothstep(40.0, 560.0, _e348)), 0.36, lifted);
                        float _e361 = wb;
                        float _e373 = wb;
                        torn = (smoothstep((base_1 - 40.0), (base_1 + 110.0), (hb + (150.0 * (1.0 - _e361)))) * mix(1.0, smoothstep((th_7 - 0.08), (th_7 + 0.2), bank), _e373));
                        float _e377 = wb;
                        ext = mix(0.15, 0.05, _e377);
                        float _e381 = torn;
                        if ((_e381 <= 0.0)) {
                            float _e384 = t_4;
                            t_4 = (_e384 + max((st_3 * VC_ST_AIR), 14.0));
                            continue;
                        }
                    }
                    den = 0.0;
                    float _e393 = b_16.d;
                    sd = vec4(_e393, 0.5, 8.0, 0.5);
                    float _e400 = b_16.d;
                    if ((_e400 < -198.0)) {
                        den = 1.0;
                    } else {
                        vec4 _e405 = vc_sdf(q_35, b_16, foot_4, true);
                        sd = _e405;
                        float _e407 = sd.y;
                        float _e419 = vs.thin;
                        float edge_1 = ((mix(36.0, 9.0, clamp((_e407 * 1.25), 0.0, 1.0)) + (foot_4 * 1.6)) + (160.0 * _e419));
                        float _e424 = sd.x;
                        float ramp = clamp((-(_e424) / edge_1), 0.0, 1.0);
                        float _e429 = sd.w;
                        den = (ramp * mix(clamp((0.22 + (1.5 * _e429)), 0.0, 1.0), 1.0, ramp));
                    }
                    float _e438 = den;
                    float _e439 = torn;
                    den = (_e438 * _e439);
                    if ((steam > 0.0)) {
                        float _e443 = ext;
                        ext = mix(_e443, 0.016, steam);
                    }
                    float _e446 = den;
                    if ((_e446 > 0.0001)) {
                        float hy_9 = q_35.y;
                        float _e451 = vc_land(q_35.xz);
                        float hyl = (hy_9 - ((hy_9 < 600.0) ? _e451 : 0.0));
                        int _e457 = leg;
                        if ((_e457 == 0)) {
                            look = true;
                            lq = q_35;
                            VcB _e461 = b_16;
                            lb = _e461;
                            vec4 _e462 = sd;
                            lsd = _e462;
                            lfoot = foot_4;
                            break;
                        }
                        float _e464 = b_16.du;
                        float _e466 = b_16.df;
                        float _e469 = b_16.dc;
                        float wc_3 = clamp((1.0 + ((min(_e464, _e466) - _e469) / 70.0)), 0.0, 1.0);
                        float _e477 = b_16.dc;
                        float _e479 = b_16.du;
                        float _e482 = b_16.df;
                        float wf_2 = clamp((1.0 + ((min(_e477, _e479) - _e482) / 70.0)), 0.0, 1.0);
                        float _e490 = b_16.dc;
                        float _e492 = b_16.df;
                        float _e495 = b_16.du;
                        float wu_2 = (clamp((1.0 + ((min(_e490, _e492) - _e495) / 70.0)), 0.0, 1.0) * smoothstep(29.0, 34.0, time_6));
                        float _e514 = vc_gn3_(((q_35 * 0.002631579) + vec3(3.0, (-0.03 * time_6), 1.0)));
                        alb = mix(vec3(0.075, 0.066, 0.06), vec3(0.2, 0.172, 0.15), smoothstep(0.3, 0.72, _e514));
                        float _e530 = vs.H;
                        float _e537 = vs.H;
                        float _e543 = vs.a;
                        float _e551 = sd.y;
                        float crown = ((smoothstep(((0.55 * _e530) - 40.0), (0.92 * _e537), hy_9) * (1.0 - smoothstep(9.0, 23.0, _e543))) * smoothstep(0.34, 0.6, (_e514 + (0.3 * _e551))));
                        vec3 _e559 = alb;
                        float _e566 = vs.a;
                        alb = mix(_e559, vec3(0.5, 0.48, 0.46), (crown * step(0.0, _e566)));
                        vec3 _e571 = alb;
                        alb = mix(_e571, (mix(vec3(0.115, 0.1, 0.09), vec3(0.25, 0.225, 0.2), smoothstep(1460.0, 1680.0, hy_9)) * (0.8 + (0.4 * _e514))), wu_2);
                        vec3 _e590 = alb;
                        alb = mix(_e590, (vec3(0.115, 0.1, 0.092) * (0.72 + (0.56 * _e514))), wf_2);
                        vec3 _e601 = alb;
                        alb = mix(_e601, vec3(0.75, 0.74, 0.72), steam);
                        vec3 _e607 = alb;
                        float _e610 = vs.H;
                        float _e615 = vs.H;
                        alb = (_e607 * mix(1.0, 0.42, ((wc_3 * (1.0 - smoothstep((0.35 * _e610), (0.8 * _e615), hy_9))) * (1.0 - crown))));
                        float _e629 = vc_sky_t(q_35);
                        float sk_l = dot(l_3.skyl, vec3(0.2126, 0.7152, 0.0722));
                        float _e648 = vs.cov;
                        vec3 skyg = mix(mix(l_3.skyl, vec3(sk_l), 0.7), (vec3(sk_l) * vec3(1.0, 0.72, 0.52)), _e648);
                        vec3 _e650 = alb;
                        float _e651 = ao;
                        float _e664 = tsun;
                        float _e674 = rim;
                        float _e678 = vs.cov;
                        float _e683 = b_16.rho;
                        float _e688 = vs.Ru;
                        float _e695 = face;
                        float _e698 = sd.y;
                        c_19 = (_e650 * (((skyg * (0.06 + (0.66 * _e651))) * (0.03 + ((0.97 * _e629) * _e629))) + ((((l_3.sunc * ((1.5 * _e664) * ph_5)) + (((((vec3(0.9, 0.55, 0.32) * sk_l) * _e674) * _e678) * 0.8) * clamp((0.25 + ((1.2 * _e683) / _e688)), 0.0, 1.0))) * _e695) * mix(0.78, 1.12, _e698))));
                        float _e708 = vs.a;
                        float on_3 = smoothstep(0.0, 0.4, _e708);
                        float _e713 = sd.y;
                        vec2 _e714 = vc_heat(q_35, hyl, _e713);
                        fire = vec3(0.0);
                        if ((_e714.x > 0.0)) {
                            vec3 _e722 = vc_fire_c(_e714.x);
                            fire = (_e722 * on_3);
                            vec3 _e724 = c_19;
                            c_19 = (_e724 * (1.0 - clamp((_e714.x * 2.5), 0.0, 1.0)));
                        }
                        vec3 _e732 = alb;
                        vec3 ash = min(_e732, vec3(0.13));
                        float _e737 = sd.y;
                        float cr_2 = (1.0 - _e737);
                        vec3 _e740 = c_19;
                        c_19 = (_e740 * (1.0 - ((0.62 * _e714.y) * on_3)));
                        vec3 _e748 = fire;
                        fire = (_e748 + ((((ash * vec3(2.5, 0.95, 0.15)) * _e714.y) * (0.3 + (0.7 * cr_2))) * on_3));
                        float fb_1 = ((1.0 - smoothstep(VC_COLLAPSE, 56.0, time_6)) * on_3);
                        vec3 _e769 = fire;
                        float _e775 = below;
                        float _e777 = below;
                        fire = (_e769 + ((((((ash * vec3(1.5, 0.42, 0.07)) * _e775) * _e777) * (0.3 + (0.7 * cr_2))) * exp((-(max(hyl, 0.0)) / 300.0))) * fb_1));
                        float _e795 = vs.a;
                        if ((_e795 > 10.0)) {
                            local_45 = (time_6 < VC_LIFT);
                        } else {
                            local_45 = false;
                        }
                        bool _e803 = local_45;
                        if (_e803) {
                            vec3 _e804 = fire;
                            float _e820 = b_16.rho;
                            float _e827 = vs.a;
                            fire = (_e804 + ((((((ash * vec3(4.0, 1.0, 0.16)) * exp((-(max(hyl, 0.0)) / 130.0))) * (1.0 - smoothstep(VC_RING, 800.0, _e820))) * smoothstep(10.0, 18.0, _e827)) * (1.0 - smoothstep(VC_COLLAPSE, VC_LIFT, time_6))) * (0.4 + (0.6 * cr_2))));
                        }
                        float _e845 = b_16.e;
                        if ((_e845 > -60.0)) {
                            float _e849 = b_16.land;
                            float h_20 = (hy_9 - _e849);
                            vec3 _e851 = fire;
                            float _e857 = wb;
                            fire = (_e851 + ((((ash * vec3(1.5, 0.36, 0.09)) * _e857) * (0.03 + exp((-(max(h_20, 0.0)) / 70.0)))) * (1.0 - smoothstep(VC_LIFT, VC_RED, time_6))));
                            float _e876 = sd.y;
                            float _e880 = sd.y;
                            float crease = ((1.0 - _e876) * (1.0 - _e880));
                            float _e891 = b_16.rho;
                            float _e899 = b_16.e;
                            float _e907 = t_4;
                            float ember = (((exp((-(max(h_20, 0.0)) / 26.0)) * (1.0 - smoothstep(380.0, 1400.0, _e891))) * exp((-(max(_e899, 0.0)) / 170.0))) * smoothstep(40.0, 200.0, _e907));
                            vec3 _e912 = fire;
                            fire = (_e912 + ((((vec3(1.0, 0.2, 0.03) * ember) * crease) * 1.6) * wf_2));
                        }
                        if ((wu_2 > 0.0)) {
                            local_46 = (hy_9 < VC_HU);
                        } else {
                            local_46 = false;
                        }
                        bool _e930 = local_46;
                        if (_e930) {
                            float _e932 = b_16.rho;
                            float _e938 = sd.y;
                            float _e942 = sd.y;
                            float glw_1 = ((exp((-(_e932) / 1100.0)) * (0.15 + ((0.85 * _e938) * _e942))) * (1.0 - smoothstep(52.0, VC_LIFT, time_6)));
                            vec3 _e953 = fire;
                            float _e961 = vs.a;
                            fire = (_e953 + (((vec3(0.2, 0.045, 0.01) * glw_1) * smoothstep(0.0, 6.0, _e961)) * wu_2));
                        }
                        vec3 _e968 = c_19;
                        vec3 _e969 = fire;
                        c_19 = (_e968 + _e969);
                        lg = 0.0;
                        float _e974 = glw.k;
                        if ((_e974 > 0.02)) {
                            vec3 _e978 = glw.p;
                            vec3 _e981 = glw.p;
                            vec3 dd_1 = ((q_35 - _e978) - (_e96 * clamp((dot((q_35 - _e981), _e96) / gw2_), 0.0, 1.0)));
                            float _e989 = glw.k;
                            lg = (_e989 / (1.0 + (dot(dd_1, dd_1) / 115600.0)));
                        }
                        vec3 _e996 = c_19;
                        vec3 _e997 = alb;
                        float _e1011 = lg;
                        c_19 = (_e996 + (((((min(_e997, vec3(0.2)) * 3.4) + vec3(0.012)) * vec3(0.72, 0.72, 1.0)) * _e1011) * 2.4));
                        float _e1016 = den;
                        float _e1018 = ext;
                        float al_4 = (1.0 - exp(((-(_e1016) * _e1018) * st_3)));
                        vec3 _e1026 = o_5.c;
                        float _e1028 = o_5.tr;
                        vec3 _e1030 = c_19;
                        o_5.c = (_e1026 + ((_e1028 * al_4) * _e1030));
                        float _e1033 = tmid;
                        float _e1035 = o_5.tr;
                        float _e1037 = t_4;
                        tmid = (_e1033 + ((_e1035 * al_4) * _e1037));
                        float _e1040 = wmid;
                        float _e1042 = o_5.tr;
                        wmid = (_e1040 + (_e1042 * al_4));
                        float _e1047 = o_5.tr;
                        o_5.tr = (_e1047 * (1.0 - al_4));
                        vec4 _e1053 = vc_tk;
                        float _e1056 = t_4;
                        float _e1059 = o_5.tr;
                        vc_tk = min(_e1053, mix(vec4(1000000000.0), vec4(_e1056), lessThan(vec4(_e1059), vec4(0.9, 0.6, 0.3, 0.1))));
                    }
                    float _e1069 = t_4;
                    float _e1071 = sd.x;
                    int _e1074 = i_16;
                    float _e1083 = sd.x;
                    t_4 = (_e1069 + ((_e1083 > 0.0) ? max((0.65 * _e1071), (st_3 * (0.5 + (0.03 * float(_e1074))))) : st_3));
                }
            }
            bool _e1091 = look;
            if (!(_e1091)) {
                break;
            }
            {
                vec3 q_36 = lq;
                VcB _e1094 = lb;
                b_17 = _e1094;
                vec4 sd_3 = lsd;
                float foot_5 = lfoot;
                float hy_10 = q_36.y;
                float _e1100 = vc_land(q_36.xz);
                float hyl_1 = (hy_10 - ((hy_10 < 600.0) ? _e1100 : 0.0));
                float _e1107 = vc_sun_t(q_36, l_3.L);
                float _e1110 = b_17.rho;
                vec3 Lr = normalize(vec3(q_36.x, (-0.4 * _e1110), q_36.z));
                vec3 Lf = normalize(mix(Lr, l_3.L, smoothstep(0.15, 0.75, _e1107)));
                vec3 f1q = (q_36 + (Lf * 24.0));
                VcB _e1125 = vc_base(f1q);
                fb1_ = _e1125;
                vec4 _e1129 = vc_sdf(f1q, fb1_, 40.0, false);
                float f1_ = _e1129.x;
                vec3 f2q = (q_36 + (Lf * 78.0));
                VcB _e1134 = vc_base(f2q);
                fb2_ = _e1134;
                vec4 _e1138 = vc_sdf(f2q, fb2_, 40.0, false);
                float f2_ = _e1138.x;
                float o1_ = clamp((0.5 - (f1_ / 40.0)), 0.0, 1.0);
                float o2_ = clamp((0.5 - (f2_ / 74.0)), 0.0, 1.0);
                float _e1151 = b_17.du;
                float _e1153 = b_17.dc;
                float _e1155 = b_17.df;
                if ((_e1151 < min(_e1153, _e1155))) {
                    local_47 = (hy_10 < VC_HU);
                } else {
                    local_47 = false;
                }
                bool _e1163 = local_47;
                if (_e1163) {
                    local_48 = (_e1107 < 0.3);
                } else {
                    local_48 = false;
                }
                bool under_1 = local_48;
                s3_ = 0.0;
                s4_ = 0.0;
                if (!(under_1)) {
                    float _e1178 = vc_dist((q_36 + (Lf * 240.0)));
                    s3_ = clamp(((10.0 - _e1178) / 120.0), 0.0, 1.0);
                    float _e1187 = vc_dist((q_36 + (Lf * 560.0)));
                    s4_ = clamp(((10.0 - _e1187) / 260.0), 0.0, 1.0);
                }
                float _e1198 = s3_;
                float _e1202 = s4_;
                float tau_2 = ((((1.35 * o1_) + (1.9 * o2_)) + (2.2 * _e1198)) + (2.6 * _e1202));
                float lit_2 = exp(-(tau_2));
                face = 1.0;
                if ((foot_5 < 24.0)) {
                    float rs_3 = (sd_3.x + 40.0);
                    vec3 _e1217 = vc_fine((q_36 + (Lf * 11.0)), rs_3, foot_5);
                    vec3 _e1219 = vc_fine(q_36, rs_3, foot_5);
                    face = (0.7 + (0.62 * clamp((0.5 - ((_e1217.x - _e1219.x) / 40.0)), 0.0, 1.0)));
                }
                tsun = ((lit_2 * _e1107) * (1.0 - (0.5 * l_3.warm)));
                rim = (lit_2 * (1.0 - smoothstep(0.15, 0.75, _e1107)));
                float _e1249 = vc_dist((q_36 + vec3(0.0, 190.0, 0.0)));
                float occ_1 = (under_1 ? 1.0 : clamp(((10.0 - _e1249) / 150.0), 0.0, 1.0));
                float deep = clamp((-(sd_3.x) / 90.0), 0.0, 1.0);
                ao = (((0.4 + ((0.6 * sd_3.y) * sd_3.y)) * (1.0 - (0.72 * occ_1))) * (1.0 - (0.6 * deep)));
                below = 0.0;
                if ((hyl_1 < 700.0)) {
                    local_49 = (time_6 < 56.0);
                } else {
                    local_49 = false;
                }
                bool _e1287 = local_49;
                if (_e1287) {
                    vec3 dq_1 = (q_36 - vec3(0.0, 46.0, 0.0));
                    VcB _e1293 = vc_base(dq_1);
                    db_1 = _e1293;
                    vec4 _e1297 = vc_sdf(dq_1, db_1, 40.0, false);
                    vec4 _e1301 = vc_sdf(q_36, b_17, 40.0, false);
                    below = clamp((((_e1297.x - _e1301.x) + 6.0) / 64.0), 0.0, 1.0);
                }
            }
        }
    }
    float _e1312 = t_4;
    vec3 qe_1 = ((rd_12 * _e1312) - C_4);
    float _e1317 = vs.Ru;
    if ((_e1317 > 10.0)) {
        int _e1322 = i_16;
        local_50 = (_e1322 >= 132);
    } else {
        local_50 = false;
    }
    bool _e1326 = local_50;
    if (_e1326) {
        float _e1330 = o_5.tr;
        local_51 = (_e1330 > 0.05);
    } else {
        local_51 = false;
    }
    bool _e1334 = local_51;
    if (_e1334) {
        local_52 = (rd_12.y > 0.0);
    } else {
        local_52 = false;
    }
    bool _e1341 = local_52;
    if (_e1341) {
        local_53 = (qe_1.y < 1310.0);
    } else {
        local_53 = false;
    }
    bool _e1348 = local_53;
    if (_e1348) {
        float _e1349 = t_4;
        float th_8 = (_e1349 + ((1310.0 - qe_1.y) / rd_12.y));
        float _e1357 = o_5.tr;
        float _e1360 = vs.Ru;
        float _e1365 = vs.Ru;
        float k_27 = ((_e1357 * (1.0 - smoothstep((0.75 * _e1360), _e1365, length(((rd_12 * th_8) - C_4).xz)))) * (1.0 - smoothstep((0.7 * t_end), t_end, th_8)));
        vec3 _e1382 = o_5.c;
        vec3 _e1383 = vc_haze(rd_12, l_3);
        o_5.c = (_e1382 + ((k_27 * _e1383) * 0.75));
        float _e1388 = tmid;
        tmid = (_e1388 + (k_27 * th_8));
        float _e1391 = wmid;
        wmid = (_e1391 + k_27);
        float _e1395 = o_5.tr;
        o_5.tr = (_e1395 - k_27);
    }
    float _e1399 = o_5.tr;
    o_5.tr = clamp(((_e1399 - 0.051) / 0.949), 0.0, 1.0);
    float _e1407 = vs.thin;
    if ((_e1407 > 0.0)) {
        float _e1413 = o_5.tr;
        local_54 = (_e1413 < 0.999);
    } else {
        local_54 = false;
    }
    bool _e1417 = local_54;
    if (_e1417) {
        float _e1426 = vc_gn3_(((rd_12 * 2.3) + vec3(0.0, 0.0, (time_6 * 0.03))));
        float _e1437 = vc_gn3_((((VC_R1_ * rd_12) * 6.1) + vec3((time_6 * 0.05))));
        float g_9 = ((0.6 * _e1426) + (0.4 * _e1437));
        float _e1443 = vs.thin;
        float x_10 = (1.0 - smoothstep(0.0, 1.0, (((_e1443 * 1.2) + (0.55 * (g_9 - 0.5))) - 0.1)));
        vec3 _e1460 = o_5.c;
        float _e1466 = o_5.tr;
        float _e1478 = vs.thin;
        o_5.c = (mix(_e1460, ((vec3(0.1, 0.04, 0.026) * (1.0 - _e1466)) * (0.2 + (0.8 * l_3.sun_up))), (0.75 * _e1478)) * x_10);
        float _e1485 = o_5.tr;
        o_5.tr = (1.0 - ((1.0 - _e1485) * x_10));
        vc_tx.x = x_10;
    }
    float _e1496 = o_5.tr;
    vc_tx.y = _e1496;
    float _e1498 = o_5.tr;
    if ((_e1498 < 0.999)) {
        float _e1501 = tmid;
        float _e1502 = wmid;
        float dist = (_e1501 / max(_e1502, 0.0001));
        float _e1507 = o_5.tr;
        if ((_e1507 < 0.6)) {
            o_5.t = dist;
        }
        float _e1518 = vs.cov;
        float ap_3 = (1.0 - exp((-(max((dist - 1600.0), 0.0)) / mix(9000.0, 1900.0, _e1518))));
        vec3 _e1528 = o_5.c;
        vec3 _e1529 = vc_haze(rd_12, l_3);
        float _e1531 = o_5.tr;
        float _e1537 = vs.cov;
        o_5.c = mix(_e1528, (_e1529 * (1.0 - _e1531)), (ap_3 * mix(0.8, 1.0, _e1537)));
    }
    VcMarch _e1543 = o_5;
    return _e1543;
}

vec3 vc_dust(vec3 C_5, vec3 rd_13, float tend, vec3 col0_, VcLight l_4) {
    float ta = 0.0;
    float tb = 0.0;
    bool local_55 = false;
    vec3 col = vec3(0.0);
    int i_17 = 0;
    float a_41 = vs.a;
    float Rs_1 = (VC_RING + (VC_V * a_41));
    float w_16 = (46.0 + (0.2 * (Rs_1 - VC_RING)));
    float h_21 = ((18.0 + (14.0 * a_41)) * (1.0 - smoothstep(4.0, VC_DUST, a_41)));
    vec2 o_24 = -(C_5.xz);
    vec2 d_24 = rd_13.xz;
    float aa = max(dot(d_24, d_24), 1e-6);
    float bq = (dot(o_24, d_24) / aa);
    float oo = dot(o_24, o_24);
    float disc = ((bq * bq) - ((oo - (Rs_1 * Rs_1)) / aa));
    if ((disc <= 0.0)) {
        return col0_;
    }
    float ry = ((abs(rd_13.y) > 0.0001) ? rd_13.y : 0.0001);
    float y0_2 = -(C_5.y);
    float t_a = ((-14.0 - y0_2) / ry);
    float t_b = (((h_21 + 26.0) - y0_2) / ry);
    float lo_5 = max(min(t_a, t_b), 0.0);
    float hi_5 = min(max(t_a, t_b), tend);
    float sq = sqrt(disc);
    float Ri = max((Rs_1 - (2.6 * w_16)), 1.0);
    float di = ((bq * bq) - ((oo - (Ri * Ri)) / aa));
    float si = sqrt(max(di, 0.0));
    ta = max(lo_5, (-(bq) - sq));
    tb = min(hi_5, ((di > 0.0) ? (-(bq) - si) : (-(bq) + sq)));
    float _e92 = tb;
    float _e93 = ta;
    if ((_e92 <= _e93)) {
        local_55 = (di > 0.0);
    } else {
        local_55 = false;
    }
    bool _e100 = local_55;
    if (_e100) {
        ta = max(lo_5, (-(bq) + si));
        tb = min(hi_5, (-(bq) + sq));
    }
    float _e107 = tb;
    float _e108 = ta;
    if ((_e107 <= _e108)) {
        return col0_;
    }
    float _e112 = vc_px.x;
    float _e116 = vc_px.y;
    uint _e121 = pcg((uint(_e112) ^ (uint(_e116) << 13u)));
    float jt_1 = (float((_e121 & 1023u)) / 1023.0);
    float _e127 = tb;
    float _e128 = ta;
    float ds = ((_e127 - _e128) / 3.0);
    float lum_1 = dot(l_4.skyl, vec3(0.2126, 0.7152, 0.0722));
    vec3 tan_ = (vec3(0.62, 0.55, 0.46) * ((0.62 * lum_1) + (0.5 * dot(l_4.sunc, vec3(0.33)))));
    col = col0_;
    bool loop_init_17 = true;
    while(true) {
        if (!loop_init_17) {
            int _e246 = i_17;
            i_17 = (_e246 + 1);
        }
        loop_init_17 = false;
        int _e155 = i_17;
        if ((_e155 < 3)) {
        } else {
            break;
        }
        {
            float _e158 = ta;
            int _e159 = i_17;
            vec3 p_31 = ((rd_13 * (_e158 + ((float(_e159) + jt_1) * ds))) - C_5);
            float _e168 = vc_land(p_31.xz);
            float v_11 = ((p_31.y - _e168) / h_21);
            float u_26 = ((Rs_1 - length(p_31.xz)) / w_16);
            float _e186 = vc_gn3_((vec3(p_31.x, ((p_31.y * 2.0) - (40.0 * a_41)), p_31.z) * 0.010526316));
            float _e191 = vc_gn3_(((VC_R1_ * p_31) * 0.0029411765));
            float den_3 = ((((exp((-(u_26) * 1.1)) * smoothstep(0.0, 0.2, u_26)) * step(-0.2, v_11)) * (1.0 - smoothstep(0.25, 1.0, (v_11 + (0.5 * (_e186 - 0.5)))))) * smoothstep(0.34, 0.68, ((0.5 * _e186) + (0.5 * _e191))));
            vec3 _e223 = col;
            col = mix(_e223, tan_, (((1.0 - exp(((-(den_3) * ds) * 0.0055))) * (1.0 - (smoothstep(4.0, VC_DUST, a_41) * 0.6))) * smoothstep(60.0, 420.0, length((p_31 + C_5)))));
        }
    }
    vec3 _e249 = col;
    return _e249;
}

vec3 vc_shells(vec3 C_6, vec3 rd_14, float tend_1, vec3 col0_1, VcLight l_5) {
    vec3 col_1 = vec3(0.0);
    int k_13 = 0;
    bool local_56 = false;
    float th = 0.0;
    bool local_57 = false;
    col_1 = col0_1;
    vec3 o_25 = vec3(-(C_6.x), (-(C_6.y) * 1.16), -(C_6.z));
    vec3 d_25 = vec3(rd_14.x, (rd_14.y * 1.16), rd_14.z);
    float aa_1 = dot(d_25, d_25);
    float tca = (-(dot(o_25, d_25)) / aa_1);
    vec3 pc_1 = (o_25 + (d_25 * tca));
    float b2_2 = dot(pc_1, pc_1);
    float b_32 = sqrt(b2_2);
    float lum_2 = dot(l_5.skyl, vec3(0.2126, 0.7152, 0.0722));
    vec3 veil = (vec3(0.9, 0.89, 0.87) * ((0.55 * lum_2) + (0.55 * dot(l_5.sunc, vec3(0.33)))));
    bool loop_init_18 = true;
    while(true) {
        if (!loop_init_18) {
            int _e196 = k_13;
            k_13 = (_e196 + 1);
        }
        loop_init_18 = false;
        int _e50 = k_13;
        if ((_e50 < 3)) {
        } else {
            break;
        }
        {
            int _e53 = k_13;
            float born = (0.25 + (0.8 * float(_e53)));
            float _e61 = vs.a;
            float s_27 = (_e61 - born);
            if (!((s_27 <= 0.0))) {
                local_56 = (s_27 > 5.5);
            } else {
                local_56 = true;
            }
            bool _e71 = local_56;
            if (_e71) {
                continue;
            }
            float R_6 = (VC_RING + (VC_V * s_27));
            float w_17 = (12.0 + (0.03 * R_6));
            float in2_ = ((R_6 * R_6) - b2_2);
            float hc_2 = sqrt((max(in2_, 0.0) / aa_1));
            th = (tca - hc_2);
            float _e88 = th;
            if ((_e88 <= 0.0)) {
                th = (tca + hc_2);
            }
            float _e92 = th;
            if (!((_e92 <= 0.0))) {
                float _e98 = th;
                local_57 = (_e98 > tend_1);
            } else {
                local_57 = true;
            }
            bool _e101 = local_57;
            if (_e101) {
                continue;
            }
            float _e102 = th;
            vec3 p_32 = (o_25 + (d_25 * _e102));
            vec3 dir_8 = (p_32 / vec3(max(length(p_32), 1.0)));
            int _e114 = k_13;
            float _e121 = vc_gn3_(((dir_8 * 5.0) + vec3(0.0, (0.14 * s_27), (1.7 * float(_e114)))));
            float _e132 = vc_gn3_((((VC_R1_ * dir_8) * 15.0) + vec3(0.0, 0.0, (0.3 * s_27))));
            float x_11 = ((b_32 - (R_6 * (1.0 + (0.05 * (_e121 - 0.5))))) / w_17);
            float past = exp(-(pow(max(x_11, 0.0), 2.0)));
            float along_3 = (sqrt((R_6 / (2.0 * w_17))) / sqrt((1.0 + max(-(x_11), 0.0))));
            float patch_ = smoothstep(0.4, 0.76, ((0.68 * _e121) + (0.32 * _e132)));
            int _e176 = k_13;
            float life = ((smoothstep(0.1, 0.7, s_27) * (1.0 - smoothstep(1.8, 5.5, s_27))) * (1.0 - (0.34 * float(_e176))));
            float al_5 = clamp((((((0.075 * along_3) * past) * patch_) * life) * smoothstep(0.03, 0.3, dir_8.y)), 0.0, 1.0);
            vec3 _e194 = col_1;
            col_1 = mix(_e194, veil, al_5);
        }
    }
    vec3 _e199 = col_1;
    return _e199;
}

vec2 vc_sat_dir() {
    float _e1 = vc_w(2u);
    float _e3 = vc_w(3u);
    vec2 d_26 = vec2(_e1, _e3);
    if ((dot(d_26, d_26) < 0.5)) {
        vec2 _e8 = vc_me();
        return normalize((_e8 + vec2(0.001, 0.0)));
    }
    return d_26;
}

vec3 vc_sat0_() {
    vec2 _e0 = vc_sat_dir();
    float _e11 = vs.t;
    vec2 s_28 = ((-1600.0 * _e0) + ((vec2(-(_e0.y), _e0.x) * 16.0) * (_e11 - VC_HIT)));
    return vec3(s_28.x, 7000.0, s_28.y);
}

vec3 vc_sat_go() {
    float t_22 = vs.t;
    vec2 _e3 = vc_sat_dir();
    float x_12 = clamp(((t_22 - VC_IGN) / 2.1000001), 0.0, 1.0);
    float x3_ = ((x_12 * x_12) * x_12);
    float r_21 = ((((((max((VC_IGN - t_22), 0.0) / 2.1000001) + 0.64285713) - x_12) + ((0.5 * x3_) * x_12)) - (((x3_ * x3_) * x_12) / 7.0)) / 1.2619047);
    float q_37 = (max((t_22 - 3.05), 0.0) / 0.35);
    float g_10 = ((2000.0 * pow(max((t_22 - VC_BURN), 0.0), 2.5)) - (((40.0 * q_37) * q_37) * exp((2.0 - (2.0 * q_37)))));
    return ((vec3(((-1000.0 * _e3.y) + (1500.0 * _e3.x)), 1900.0, ((1000.0 * _e3.x) + (1500.0 * _e3.y))) * r_21) + vec3(0.0, g_10, 0.0));
}

float vc_sat_thr(float t_5) {
    float x_13 = clamp(((t_5 - VC_IGN) / 2.1000001), 0.0, 1.0);
    return ((smoothstep(VC_IGN, 1.5, t_5) * (0.3 + (((2.15 * x_13) * x_13) * (1.0 - ((x_13 * x_13) * x_13))))) * (1.0 - smoothstep(3.15, VC_ARRIVE, t_5)));
}

vec4 vc_sat_att(float t_6) {
    float u_27 = (clamp(t_6, 0.0, 3.999) * 10.0);
    uint i_43 = uint(u_27);
    float f_16 = (u_27 - float(i_43));
    vec4 a_42 = (VC_SAT_TAB[i_43] * 0.001);
    vec4 b_33 = (VC_SAT_TAB[(i_43 + 1u)] * 0.001);
    vec2 p_33 = (((a_42.xy * (1.0 + ((f_16 * f_16) * ((2.0 * f_16) - 3.0)))) + (((b_33.xy * f_16) * f_16) * (3.0 - (2.0 * f_16)))) + (((0.1 * f_16) * (1.0 - f_16)) * (((1.0 - f_16) * a_42.zw) - (f_16 * b_33.zw))));
    return vec4(p_33, (((b_33.zw - a_42.zw) * 10.0) * step(t_6, VC_LOCK)));
}

float vc_sat_wing(float sd_1) {
    float lag_3 = (0.08 * (sd_1 + 1.0));
    float _e7 = vs.t;
    float o_26 = clamp((((_e7 - VC_WING_OUT) - lag_3) / 0.9), 0.0, 1.0);
    float _e16 = vs.t;
    float i_44 = clamp((((_e16 - VC_WING_IN) - lag_3) / 0.8), 0.0, 1.0);
    return ((1.0 - pow((1.0 - o_26), 3.0)) * (1.0 - ((i_44 * i_44) * (3.0 - (2.0 * i_44)))));
}

mat3x3 vc_sat_m(vec3 S, vec2 p_22) {
    vec2 _e2 = vc_sat_dir();
    vec3 a_43 = normalize(-(S));
    vec3 k0_2 = normalize(cross(a_43, vec3(-(_e2.y), 0.0, _e2.x)));
    vec3 w_18 = normalize(((a_43 + (cross(k0_2, a_43) * tan(p_22.x))) + (k0_2 * tan(p_22.y))));
    vec3 k_28 = normalize((k0_2 - (w_18 * dot(k0_2, w_18))));
    return mat3x3(k_28, cross(w_18, k_28), w_18);
}

float vc_sat_k(vec3 P) {
    return clamp((length(P) / 2700.0), 1.0, 3.4);
}

vec2 vc_spot() {
    float _e4 = vs.t;
    float w_19 = pow((1.0 - smoothstep(VC_AIM, VC_LOCK, _e4)), 1.5);
    float t_23 = vs.t;
    return ((vec2((sin(((t_23 * 3.1) + 0.4)) + (0.6 * sin((t_23 * 7.3)))), (cos(((t_23 * 2.7) + 1.3)) + (0.5 * sin(((t_23 * 6.1) + 2.0))))) * 26.0) * w_19);
}

float vc_hole_r() {
    float _e5 = vs.t;
    return (VC_HR * pow(smoothstep(VC_HIT, 6.1, _e5), 0.6));
}

vec4 vc_box(vec3 o_6, vec3 d_4, vec3 h) {
    bool local_58 = false;
    vec3 iv = (vec3(1.0) / mix(d_4, vec3(1e-6), lessThan(abs(d_4), vec3(1e-6))));
    vec3 t0_4 = ((-(h) - o_6) * iv);
    vec3 t1_1 = ((h - o_6) * iv);
    vec3 tn_2 = min(t0_4, t1_1);
    vec3 tf_2 = max(t0_4, t1_1);
    float a_44 = max(max(tn_2.x, tn_2.y), tn_2.z);
    if (!((a_44 > min(min(tf_2.x, tf_2.y), tf_2.z)))) {
        local_58 = (a_44 < 0.0);
    } else {
        local_58 = true;
    }
    bool _e37 = local_58;
    if (_e37) {
        return vec4(-1.0);
    }
    return vec4(a_44, ((-(sign(d_4)) * step(tn_2.yzx, tn_2)) * step(tn_2.zxy, tn_2)));
}

void vc_sb(inout VcSh h_1, vec3 o_7, vec3 d_5, float z, vec3 s_9, int m_1) {
    bool local_59 = false;
    vec4 _e10 = vc_box((o_7 - vec3(0.0, 0.0, z)), d_5, s_9);
    if ((_e10.x > 0.0)) {
        float _e18 = h_1.t;
        local_59 = (_e10.x < _e18);
    } else {
        local_59 = false;
    }
    bool _e21 = local_59;
    if (_e21) {
        h_1 = VcSh(_e10.x, _e10.yzw, m_1);
        return;
    } else {
        return;
    }
}

VcSh vc_sat_hit(vec3 o_8, vec3 d_6, vec3 Ns) {
    VcSh h_2 = VcSh(1000000000.0, vec3(0.0), -1);
    int j_1 = 0;
    int i_18 = 0;
    float sd_2 = -1.0;
    bool local_60 = false;
    bool local_61 = false;
    bool local_62 = false;
    bool local_63 = false;
    vc_sb(h_2, o_8, d_6, -46.0, vec3(24.0, 24.0, 24.0), 0);
    vc_sb(h_2, o_8, d_6, -74.0, vec3(10.0, 10.0, 5.0), 2);
    bool loop_init_19 = true;
    while(true) {
        if (!loop_init_19) {
            int _e49 = j_1;
            j_1 = (_e49 + 1);
        }
        loop_init_19 = false;
        int _e23 = j_1;
        if ((_e23 < 4)) {
        } else {
            break;
        }
        {
            int _e26 = j_1;
            int _e30 = j_1;
            vec2 q_38 = ((vec2(float((_e26 & 1)), float((_e30 >> 1u))) * 2.0) - vec2(1.0));
            vc_sb(h_2, (o_8 - vec3((q_38 * 25.0), 0.0)), d_6, -68.0, vec3(3.0), 2);
        }
    }
    vc_sb(h_2, o_8, d_6, -52.0, vec3(18.0, 90.0, 1.0), 9);
    vc_sb(h_2, o_8, d_6, -16.0, vec3(32.0, 32.0, 6.0), 0);
    vc_sb(h_2, o_8, d_6, -16.0, vec3(175.0, 2.5, 2.5), 1);
    vc_sb(h_2, o_8, d_6, 42.0, vec3(13.0, 9.0, 47.0), 2);
    vc_sb(h_2, o_8, d_6, 42.0, vec3(9.0, 13.0, 47.0), 2);
    vc_sb(h_2, o_8, d_6, 90.0, vec3(17.0, 17.0, 6.0), 4);
    bool loop_init_20 = true;
    while(true) {
        if (!loop_init_20) {
            int _e139 = i_18;
            i_18 = (_e139 + 1);
        }
        loop_init_20 = false;
        int _e90 = i_18;
        if ((_e90 < 4)) {
        } else {
            break;
        }
        {
            int _e93 = i_18;
            int _e99 = i_18;
            int _e108 = i_18;
            vc_sb(h_2, o_8, d_6, (6.0 + (18.0 * float(_e93))), vec3(vec2((26.0 - (2.0 * float(_e99)))), 3.0), (5 + _e108));
            int _e117 = i_18;
            int _e123 = i_18;
            vec2 q_39 = ((((_e117 & 1) == 0) ? vec2(20.0, 0.0) : vec2(0.0, 20.0)) * ((_e123 > 1) ? -1.0 : 1.0));
            vc_sb(h_2, (o_8 - vec3(q_39, 0.0)), d_6, 108.0, vec3(3.5, 3.5, 12.0), 2);
        }
    }
    vec3 b_34 = cross(Ns, vec3(1.0, 0.0, 0.0));
    vec3 ow = (o_8 + vec3(0.0, 0.0, 16.0));
    vec3 lo_6 = vec3(ow.x, dot(ow, b_34), dot(ow, Ns));
    vec3 ld_1 = vec3(d_6.x, dot(d_6, b_34), dot(d_6, Ns));
    bool loop_init_21 = true;
    while(true) {
        if (!loop_init_21) {
            float _e271 = sd_2;
            sd_2 = (_e271 + 2.0);
        }
        loop_init_21 = false;
        float _e162 = sd_2;
        if ((_e162 < 2.0)) {
        } else {
            break;
        }
        {
            float _e165 = sd_2;
            float _e166 = vc_sat_wing(_e165);
            float L_8 = (139.0 * _e166);
            float _e169 = sd_2;
            float c_51 = (_e169 * (36.0 + (0.5 * L_8)));
            vec4 _e186 = vc_box((lo_6 - vec3(c_51, 0.0, 0.0)), ld_1, vec3(((0.5 * L_8) + 0.01), 30.0, 0.7));
            float x_14 = (abs((lo_6.x + (ld_1.x * _e186.x))) - 36.0);
            if ((L_8 > 0.5)) {
                local_60 = (_e186.x > 0.0);
            } else {
                local_60 = false;
            }
            bool _e203 = local_60;
            if (_e203) {
                float _e208 = h_2.t;
                local_61 = (_e186.x < _e208);
            } else {
                local_61 = false;
            }
            bool _e211 = local_61;
            if (_e211) {
                local_62 = (fract((x_14 / 46.33)) < 0.92);
            } else {
                local_62 = false;
            }
            bool _e220 = local_62;
            if (_e220) {
                h_2 = VcSh(_e186.x, ((vec3(_e186.y, 0.0, 0.0) + (b_34 * _e186.z)) + (Ns * _e186.w)), 3);
            }
            float _e234 = sd_2;
            vec4 _e246 = vc_box((lo_6 - vec3((_e234 * (38.0 + L_8)), 0.0, 0.0)), ld_1, vec3(3.2, 32.0, 3.2));
            if ((_e246.x > 0.0)) {
                float _e254 = h_2.t;
                local_63 = (_e246.x < _e254);
            } else {
                local_63 = false;
            }
            bool _e257 = local_63;
            if (_e257) {
                h_2 = VcSh(_e246.x, ((vec3(_e246.y, 0.0, 0.0) + (b_34 * _e246.z)) + (Ns * _e246.w)), 1);
            }
        }
    }
    VcSh _e274 = h_2;
    return _e274;
}

vec3 vc_jet(vec2 uv_3, vec3 A, vec3 D, float L_4, float w_5, float k_14, vec3 col_2) {
    bool local_64 = false;
    bool local_65 = false;
    vec4 _e9 = _group_0_binding_4_fs.resolution;
    vec2 res_2 = _e9.xy;
    vec3 _e11 = project_rel(A);
    vec3 _e14 = project_rel((A + (D * L_4)));
    if (!((k_14 <= 0.0))) {
        local_64 = (_e11.z <= 0.0);
    } else {
        local_64 = true;
    }
    bool _e24 = local_64;
    if (!(_e24)) {
        local_65 = (_e14.z <= 0.0);
    } else {
        local_65 = true;
    }
    bool _e32 = local_65;
    if (_e32) {
        return vec3(0.0);
    }
    vec2 a_45 = (_e11.xy * res_2);
    vec2 ab_7 = ((_e14.xy * res_2) - a_45);
    vec2 ap_4 = ((uv_3 * res_2) - a_45);
    float f_17 = clamp((dot(ap_4, ab_7) / max(dot(ab_7, ab_7), 0.0001)), 0.0, 1.0);
    float e_10 = length((ap_4 - (ab_7 * f_17)));
    float _e54 = vs.px;
    float wp = (max((w_5 / (length(A) * _e54)), 0.8) * (1.0 + (2.5 * f_17)));
    float side_2 = clamp((length(ab_7) / (10.0 * wp)), 0.0, 1.0);
    return (((col_2 * k_14) * pow((1.0 - f_17), 1.6)) * ((0.9 / (1.0 + ((e_10 * e_10) / (wp * wp)))) + ((0.15 + (0.45 * side_2)) / (1.0 + (dot(ap_4, ap_4) / ((6.0 * wp) * wp))))));
}

vec2 vc_feed(float s_10) {
    float on_4 = (smoothstep(4.7, 5.1, s_10) * 0.2);
    float c_52 = smoothstep(7.0, 7.45, s_10);
    float _e14 = vc_gn3_(vec3((s_10 * 0.9), 1.7, 4.2));
    float p_34 = (0.1 + (0.6 * smoothstep(0.3, 0.72, _e14)));
    return (vec2(max(on_4, (c_52 * mix(p_34, 1.0, exp(((VC_OFF - max(s_10, VC_OFF)) / 0.7))))), max(on_4, (c_52 * 0.55))) * (1.0 - smoothstep(14.0, 17.5, s_10)));
}

mat2x3 vc_path(float a_17) {
    float e_11 = (VC_PH * exp((-(a_17) / VC_PT)));
    float g_11 = exp((-(a_17) / 1.8));
    vec3 w_20 = vec3(32.3, 0.0, 10.5);
    return mat2x3(((w_20 * ((a_17 - 1.8) + (1.8 * g_11))) + vec3(0.0, (VC_PH - e_11), 0.0)), ((w_20 * (1.0 - g_11)) + vec3(0.0, (e_11 / VC_PT), 0.0)));
}

float vm_w(uint i_19) {
    uint _e1 = md_at(i_19);
    return uintBitsToFloat(_e1);
}

float vm_gone(uint w2_1) {
    float _e9 = vm_w(((VM_PLATE + ((w2_1 & 255u) * VM_PW)) + 8u));
    float _e12 = vm.t;
    return step(_e9, _e12);
}

vec3 vm_fetch(vec2 rest_1) {
    vec4 hole = vec4(0.0);
    vec2 g_12 = clamp(((rest_1 + vec2(480.0)) / vec2(4.0)), vec2(0.0), vec2(239.999));
    vec2 c_53 = floor(g_12);
    vec2 f_18 = (g_12 - c_53);
    uint b_35 = ((VM_W0_ + (uint(c_53.y) * VM_GW)) + uint(c_53.x));
    uint _e23 = md_at(b_35);
    uint _e26 = md_at((b_35 + 1u));
    uint _e29 = md_at((b_35 + VM_GW));
    uint _e34 = md_at(((b_35 + VM_GW) + 1u));
    vec4 land_3 = ((vec4(float((_e23 & 2047u)), float((_e26 & 2047u)), float((_e29 & 2047u)), float((_e34 & 2047u))) * 0.5) - vec4(512.0));
    vec4 p_35 = ((vec4(float(((_e23 >> 11u) & 2047u)), float(((_e26 >> 11u) & 2047u)), float(((_e29 >> 11u) & 2047u)), float(((_e34 >> 11u) & 2047u))) * 0.0007816317) - vec4(0.25));
    float _e86 = vm.hk[((_e23 >> 29u) & 3u)];
    float _e94 = vm.hk[((_e26 >> 29u) & 3u)];
    float _e102 = vm.hk[((_e29 >> 29u) & 3u)];
    float _e110 = vm.hk[((_e34 >> 29u) & 3u)];
    vec4 lf_2 = (p_35 * vec4(_e86, _e94, _e102, _e110));
    vec4 dv = (vec4(float(((_e23 >> 22u) & 127u)), float(((_e26 >> 22u) & 127u)), float(((_e29 >> 22u) & 127u)), float(((_e34 >> 22u) & 127u))) * 0.25);
    float _e141 = vm.t;
    if ((_e141 > VM_ERUPT)) {
        uint o_27 = ((b_35 - VM_W0_) + VM_W2_);
        uint _e148 = md_at(o_27);
        float _e149 = vm_gone(_e148);
        uint _e152 = md_at((o_27 + 1u));
        float _e153 = vm_gone(_e152);
        uint _e156 = md_at((o_27 + VM_GW));
        float _e157 = vm_gone(_e156);
        uint _e162 = md_at(((o_27 + VM_GW) + 1u));
        float _e163 = vm_gone(_e162);
        hole = vec4(_e149, _e153, _e157, _e163);
    }
    vec4 m_4 = vec4(((1.0 - f_18.x) * (1.0 - f_18.y)), (f_18.x * (1.0 - f_18.y)), ((1.0 - f_18.x) * f_18.y), (f_18.x * f_18.y));
    vec4 _e187 = hole;
    vec4 _e192 = hole;
    return vec3(dot(land_3, m_4), dot(((lf_2 * (vec4(1.0) - _e187)) - (60.0 * _e192)), m_4), dot(dv, m_4));
}

vec2 vm_rest(vec2 q_19) {
    float w_21 = max((1.0 - (dot(q_19, q_19) / 205209.0)), 0.0);
    float _e10 = vm.sl;
    return (q_19 * (1.0 - ((_e10 * w_21) * w_21)));
}

float vm_cutv(float d_7, float w_6) {
    return (1.0 - smoothstep((0.15 * w_6), w_6, d_7));
}

float vm_crack_w(float r2_) {
    float _e3 = vm.cw;
    return (_e3 * (1.0 - (0.72 * clamp((r2_ / 193600.0), 0.0, 1.0))));
}

float vm_height(vec2 q_20) {
    vec2 _e1 = vm_rest(q_20);
    vec3 _e2 = vm_fetch(_e1);
    float r2_3 = dot(q_20, q_20);
    if ((_e2.y < -1.0)) {
        return (_e2.x + _e2.y);
    }
    float _e15 = vm.cd;
    float _e18 = vm_crack_w(r2_3);
    float _e19 = vm_cutv(_e2.z, _e18);
    float cut = (min((0.6 * _e2.y), _e15) * _e19);
    float sink_1 = (3.0 + (10.0 * (1.0 - smoothstep(0.4, 8.0, _e2.y))));
    return (((_e2.x + _e2.y) - cut) - sink_1);
}

vec3 vc_plume(vec3 c0_, vec3 C_7, vec3 rd_15, float len_1, float tr_3, VcLight l_6, float fire_1, float jit) {
    bool local_66 = false;
    float s_11 = 0.0;
    vec3 acc_1 = vec3(0.0);
    float T_1 = 1.0;
    int i_20 = 0;
    float a_18 = 0.0;
    int k_15 = 0;
    bool local_67 = false;
    float b1_1 = 0.0;
    float b2_1 = 0.0;
    int p_23 = 0;
    float t_24 = vs.t;
    float age_5 = ((t_24 - VC_HIT) - 0.2);
    float fade = (tr_3 * (1.0 - smoothstep(17.5, 18.6, t_24)));
    if (!((age_5 <= 0.0))) {
        local_66 = (fade <= 0.0);
    } else {
        local_66 = true;
    }
    bool _e29 = local_66;
    if (_e29) {
        return c0_;
    }
    float _e32 = vm_height(vec2(0.0));
    bool _e35 = vm.on;
    vec3 B = (C_7 + vec3(0.0, (_e35 ? _e32 : 0.0), 0.0));
    mat2x3 _e42 = vc_path(age_5);
    vec3 H_4 = _e42[0];
    float rm = ((40.0 + (0.55 * H_4.y)) + (20.0 * age_5));
    vec3 inv_1 = (vec3(1.0) / mix(rd_15, vec3(1e-5), lessThan(abs(rd_15), vec3(1e-5))));
    vec3 t0_5 = (((B + min(H_4, vec3(0.0))) - vec3(rm, 4.0, rm)) * inv_1);
    vec3 t1_2 = (((B + max(H_4, vec3(0.0))) + vec3(rm)) * inv_1);
    vec3 tn_3 = min(t0_5, t1_2);
    vec3 tf_3 = max(t0_5, t1_2);
    float ta_4 = max(max(tn_3.x, max(tn_3.y, tn_3.z)), 0.0);
    float tb_4 = min(min(tf_3.x, min(tf_3.y, tf_3.z)), len_1);
    if ((ta_4 >= tb_4)) {
        return c0_;
    }
    float hg = ((((1.2 * fire_1) + 0.45) - (0.3 * smoothstep(VC_OFF, 12.1, t_24))) + (0.35 * smoothstep(VC_CRACK, VC_ERUPT, t_24)));
    s_11 = ta_4;
    bool loop_init_22 = true;
    while(true) {
        if (!loop_init_22) {
            int _e542 = i_20;
            i_20 = (_e542 + 1);
        }
        loop_init_22 = false;
        int _e117 = i_20;
        if ((_e117 < 24)) {
        } else {
            break;
        }
        {
            float _e120 = s_11;
            if ((_e120 > tb_4)) {
                break;
            }
            float _e122 = s_11;
            vec3 q_40 = ((rd_15 * _e122) - B);
            a_18 = clamp((-8.0 * log(max((1.0 - (q_40.y / VC_PH)), 0.01))), 0.0, age_5);
            k_15 = 0;
            bool loop_init_23 = true;
            while(true) {
                if (!loop_init_23) {
                    int _e157 = k_15;
                    k_15 = (_e157 + 1);
                }
                loop_init_23 = false;
                int _e140 = k_15;
                if ((_e140 < 3)) {
                } else {
                    break;
                }
                {
                    float _e143 = a_18;
                    mat2x3 _e144 = vc_path(_e143);
                    float _e145 = a_18;
                    a_18 = clamp((_e145 + (dot((q_40 - _e144[0]), _e144[1]) / dot(_e144[1], _e144[1]))), 0.0, age_5);
                }
            }
            float _e160 = a_18;
            mat2x3 _e161 = vc_path(_e160);
            float sp_2 = length(_e161[1]);
            float _e164 = a_18;
            float s0_3 = (t_24 - _e164);
            float _e168 = a_18;
            vec3 d_27 = ((q_40 - _e161[0]) - (_e168 * vec3((2.5 * sin((s0_3 * 0.7))), (1.5 * sin(((s0_3 * 0.9) + 2.0))), (2.5 * sin(((s0_3 * 0.6) + 4.0))))));
            float _e197 = a_18;
            float rb = ((12.0 + (0.2 * _e161[0].y)) + (5.2 * _e197));
            float rho_7 = length(d_27);
            float ds_1 = clamp((0.3 * rb), 2.0, 40.0);
            if ((rho_7 > (2.7 * rb))) {
                float _e210 = s_11;
                s_11 = ((_e210 + max(((0.8 * rho_7) - (2.1 * rb)), (0.2 * rb))) + (jit * ds_1));
                continue;
            }
            float _e222 = s_11;
            int _e223 = i_20;
            s_11 = (_e222 + (ds_1 * (1.0 + ((_e223 == 0) ? jit : 0.0))));
            float sr_1 = (s0_3 + (min(((0.9 * rb) / sp_2), 1.6) * max((1.0 - ((rho_7 * rho_7) / ((2.2 * rb) * rb))), 0.0)));
            vec2 _e248 = vc_feed(sr_1);
            float _e251 = a_18;
            float f_19 = mix(_e248.x, _e248.y, (1.0 - exp((-(_e251) / 5.0))));
            float w_22 = max(((sr_1 - VC_OFF) + 0.3), 0.0);
            float _e275 = a_18;
            float rr_2 = ((rb * (0.3 + (0.8 * sqrt(f_19)))) * (1.0 + ((0.3 * w_22) * exp(((1.0 - w_22) - (_e275 / 6.0))))));
            if (!((f_19 < 0.01))) {
                local_67 = (rho_7 > (1.75 * rr_2));
            } else {
                local_67 = true;
            }
            bool _e293 = local_67;
            if (_e293) {
                continue;
            }
            b1_1 = 0.0;
            b2_1 = 0.0;
            p_23 = 0;
            bool loop_init_24 = true;
            while(true) {
                if (!loop_init_24) {
                    int _e360 = p_23;
                    p_23 = (_e360 + 1);
                }
                loop_init_24 = false;
                int _e300 = p_23;
                if ((_e300 < 2)) {
                } else {
                    break;
                }
                {
                    int _e305 = p_23;
                    float ph_6 = ((t_24 / 1.6) + (0.5 * float(_e305)));
                    float wp_1 = (1.0 - abs(((2.0 * fract(ph_6)) - 1.0)));
                    float _e325 = a_18;
                    vec3 c_54 = (((d_27 * (1.3 / rb)) + (vec3(3.2, 3.4, 1.05) * log((1.0 + (max((_e325 - (fract(ph_6) * 1.6)), 0.0) / 2.1))))) + (vec3(17.0, 5.0, 9.0) * floor(ph_6)));
                    float _e346 = b1_1;
                    float _e349 = vc_dome((VC_R1_ * c_54));
                    b1_1 = (_e346 + (wp_1 * _e349));
                    float _e352 = b2_1;
                    float _e357 = vc_dome(((VC_R2_ * c_54) * 2.6));
                    b2_1 = (_e352 + (wp_1 * _e357));
                }
            }
            float _e363 = a_18;
            float fl_3 = exp((-(_e363) / (4.0 + (4.0 * f_19))));
            float th_9 = (0.55 - (0.55 * fl_3));
            float k_29 = ((((0.35 + (0.65 * f_19)) * (0.5 + (0.5 * fl_3))) * smoothstep(0.05, 0.35, fl_3)) * mix(0.45, 1.0, smoothstep(7.0, 7.6, sr_1)));
            float _e406 = b1_1;
            float _e410 = b2_1;
            float _e417 = b2_1;
            float den_4 = ((smoothstep(th_9, (((th_9 + 0.65) - (0.15 * fl_3)) - (0.3 * f_19)), (((0.525 - (rho_7 / rr_2)) + (0.7 * _e406)) + (0.25 * _e410))) * k_29) * smoothstep(20.0, 50.0, (q_40.y + (30.0 * _e417))));
            if ((den_4 < 0.003)) {
                continue;
            }
            float al_6 = (1.0 - exp(((-(den_4) * ds_1) * 0.5)));
            float bb = dot(d_27, l_6.L);
            float ks = (mix(0.25, 1.0, smoothstep(7.0, 7.6, (sr_1 - (((dot(l_6.L, _e161[1]) * 1.6) * rb) / (sp_2 * sp_2))))) * (0.5 + (0.5 * fl_3)));
            float sun_2 = exp(((-0.05 * ks) * max((sqrt(max((((bb * bb) - dot(d_27, d_27)) + ((2.56 * rb) * rb)), 0.0)) - bb), 0.0)));
            float _e473 = b1_1;
            float _e478 = b1_1;
            float _e481 = b2_1;
            float cr_3 = clamp(((0.3 + (0.3 * _e473)) + ((0.3 * _e478) * _e481)), 0.0, 1.0);
            vec3 col_8 = ((mix(vec3(0.5, 0.48, 0.46), vec3(0.9), smoothstep(10.0, 140.0, q_40.y)) * ((l_6.skyl * (0.4 + (0.45 * cr_3))) + (((l_6.sunc * l_6.sun_up) * (0.13 + (0.77 * sun_2))) * cr_3))) + (((vec3(2.4, 0.6, 0.12) * hg) * exp((-(q_40.y) / 60.0))) * (0.8 - (0.5 * sun_2))));
            vec3 _e530 = acc_1;
            float _e531 = T_1;
            acc_1 = (_e530 + ((_e531 * al_6) * col_8));
            float _e535 = T_1;
            T_1 = (_e535 * (1.0 - al_6));
            float _e539 = T_1;
            if ((_e539 < 0.02)) {
                break;
            }
        }
    }
    float _e545 = T_1;
    vec3 _e549 = acc_1;
    return ((c0_ * mix(1.0, _e545, fade)) + (_e549 * fade));
}

vec3 vc_open_land(vec3 c0_1, vec3 q_21, vec3 rd_16, vec3 o_9) {
    vec3 c_20 = vec3(0.0);
    bool local_68 = false;
    bool local_69 = false;
    vec2 rq = vec2(0.0);
    float T_2 = 0.0;
    float t_25 = vs.t;
    c_20 = c0_1;
    if (!((t_25 < VC_AIM))) {
        local_68 = (t_25 > 18.5);
    } else {
        local_68 = true;
    }
    bool _e16 = local_68;
    if (!(_e16)) {
        local_69 = (abs(q_21.y) > 600.0);
    } else {
        local_69 = true;
    }
    bool _e25 = local_69;
    if (_e25) {
        vec3 _e26 = c_20;
        return _e26;
    }
    if ((t_25 < VC_HIT)) {
        vec2 _e30 = vc_spot();
        float e_12 = length((q_21.xz - _e30));
        float on_5 = smoothstep(3.3999999, 3.5, t_25);
        if ((e_12 > 13.0)) {
            vec3 _e38 = c_20;
            return (_e38 + ((((c0_1 * vec3(1.0, 0.1, 0.05)) * 1.2) * on_5) / vec3((1.0 + ((e_12 * e_12) / 30.0)))));
        }
        float lk_1 = smoothstep(3.9, 4.15, t_25);
        float ring_2 = mix(11.0, 5.5, lk_1);
        float ang_8 = (atan(q_21.z, q_21.x) + (t_25 * mix(1.5, 0.0, lk_1)));
        float ticks = ((step(0.7, fract((((ang_8 * 4.0) / TAU) + 0.35))) * (1.0 - lk_1)) + lk_1);
        float blink = mix(1.0, (0.6 + (0.4 * step(0.5, fract((t_25 * 7.0))))), lk_1);
        vec3 red = vec3(1.6, 0.08, 0.04);
        vec3 _e97 = c_20;
        c_20 = mix(_e97, red, ((1.0 - smoothstep(1.4, 2.2, e_12)) * on_5));
        vec3 _e105 = c_20;
        c_20 = mix(_e105, red, ((((1.0 - smoothstep(0.35, 0.8, abs((e_12 - ring_2)))) * ticks) * on_5) * blink));
        vec3 _e117 = c_20;
        c_20 = (_e117 + ((((c0_1 * vec3(1.0, 0.1, 0.05)) * 1.2) * on_5) / vec3((1.0 + ((e_12 * e_12) / 30.0)))));
        vec3 _e134 = c_20;
        return _e134;
    }
    rq = q_21.xz;
    bool _e139 = vm.on;
    if (_e139) {
        vec2 _e140 = rq;
        vec2 _e141 = vm_rest(_e140);
        rq = _e141;
    }
    vec2 _e142 = rq;
    float r_22 = length(_e142);
    float _e144 = vc_hole_r();
    float fire_2 = (smoothstep(VC_HIT, 4.55, t_25) * (1.0 - smoothstep(VC_OFF, 7.2, t_25)));
    float cool_2 = smoothstep(VC_OFF, 12.1, t_25);
    float wake = smoothstep(VC_CRACK, VC_ERUPT, t_25);
    float lr = max((r_22 - _e144), 0.0);
    vec3 _e163 = c_20;
    c_20 = (_e163 + ((c0_1 * vec3(2.2, 0.75, 0.2)) * (((fire_2 * 1.1) / (1.0 + ((lr * lr) / 900.0))) + (((0.5 - (0.35 * cool_2)) + wake) / (1.0 + ((lr * lr) / (((_e144 * _e144) * 1.5) + 1.0)))))));
    vec3 _e195 = c_20;
    c_20 = (_e195 * (1.0 - ((0.8 * (1.0 - smoothstep(_e144, ((2.6 * _e144) + 6.0), r_22))) * smoothstep(VC_HIT, 6.0, t_25))));
    if ((r_22 > ((1.5 * _e144) + 5.0))) {
        vec3 _e217 = c_20;
        return _e217;
    }
    if ((r_22 < _e144)) {
        float Rw = ((_e144 * length(q_21.xz)) / max(r_22, 0.001));
        float b_36 = dot(o_9.xz, rd_16.xz);
        float a2_ = max(dot(rd_16.xz, rd_16.xz), 1e-6);
        float s2_ = ((-(b_36) + sqrt(max(((b_36 * b_36) - (a2_ * (dot(o_9.xz, o_9.xz) - (Rw * Rw)))), 0.0))) / a2_);
        float dep = max((q_21.y - (o_9.y + (rd_16.y * s2_))), 0.0);
        float D_1 = (6.0 + (150.0 * smoothstep(VC_HIT, VC_OFF, t_25)));
        vec2 wx = (o_9.xz + (rd_16.xz * s2_));
        float _e279 = vc_gn3_(vec3((atan(wx.y, wx.x) * 5.0), ((min(dep, D_1) * 0.06) - (t_25 * 0.5)), 2.0));
        T_2 = (((0.32 + (0.9 * clamp((dep / (14.0 + (40.0 * cool_2))), 0.0, 1.0))) - ((0.3 * cool_2) * (1.0 - smoothstep(0.0, 6.0, dep)))) * (0.85 + (0.35 * _e279)));
        float _e305 = T_2;
        T_2 = mix(_e305, 1.35, step(D_1, dep));
        float _e309 = T_2;
        T_2 = (((_e309 * (1.0 - (0.15 * cool_2))) + (0.25 * wake)) + (0.25 * fire_2));
        float _e321 = T_2;
        vec3 _e322 = vc_fire_c(_e321);
        float _e327 = T_2;
        c_20 = (_e322 + ((vec3(5.0, 4.2, 3.0) * clamp((_e327 - 1.05), 0.0, 1.0)) * 1.5));
    } else {
        vec2 _e339 = rq;
        float _e344 = vc_gn3_(vec3((_e339 * 0.3), 7.0));
        float lip = (1.0 - smoothstep(_e144, ((1.5 * _e144) + 3.0), (r_22 + (1.5 * _e344))));
        vec2 _e351 = rq;
        float _e357 = vc_gn3_(vec3((_e351 * 0.35), (t_25 * 0.2)));
        float vein = (1.0 - smoothstep(0.0, 0.08, abs((_e357 - 0.5))));
        float T_5 = ((lip * mix(0.95, ((0.55 * vein) + 0.12), cool_2)) * (0.75 + (0.3 * _e357)));
        vec3 _e378 = c_20;
        c_20 = mix(_e378, vec3(0.04, 0.035, 0.03), (lip * smoothstep(5.0, 9.1, t_25)));
        vec3 _e388 = c_20;
        vec3 _e393 = vc_fire_c((T_5 + ((0.3 * wake) * lip)));
        c_20 = (_e388 + _e393);
    }
    vec3 _e395 = c_20;
    return _e395;
}

vec3 vc_opening(vec3 c0_2, vec3 C_8, vec3 rd_17, float len_2, float tr_4, vec2 uv_4, VcLight l_7, bool sky_1) {
    vec3 c_21 = vec3(0.0);
    bool local_70 = false;
    bool local_71 = false;
    vec3 acc_2 = vec3(0.0);
    float cov = 0.0;
    int i_21 = 0;
    vec3 alb_1 = vec3(0.0);
    float sp = 0.0;
    float pw = 0.0;
    vec3 nn = vec3(0.0);
    vec3 em = vec3(0.0);
    bool local_72 = false;
    bool local_73 = false;
    float s_12 = -1.0;
    bool local_74 = false;
    bool local_75 = false;
    int j_2 = 0;
    bool local_76 = false;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    float t_26 = vs.t;
    c_21 = c0_2;
    if ((t_26 > 19.0)) {
        vec3 _e14 = c_21;
        return _e14;
    }
    float _e15 = intensity_v();
    vec4 _e18 = _group_0_binding_4_fs.resolution;
    vec2 res_3 = _e18.xy;
    float fire_3 = (smoothstep(VC_HIT, 4.55, t_26) * (1.0 - smoothstep(VC_OFF, 7.18, t_26)));
    vec3 _e29 = c_21;
    float _e31 = hash21_((uv_4 * res_3));
    vec3 _e32 = vc_plume(_e29, C_8, rd_17, len_2, tr_4, l_7, fire_3, _e31);
    c_21 = _e32;
    if ((t_26 > VC_SAT_END)) {
        vec3 _e35 = c_21;
        return _e35;
    }
    vec3 _e36 = vc_sat0_();
    vec3 _e37 = vc_sat_go();
    vec3 S_1 = (_e36 + _e37);
    vec4 _e39 = vc_sat_att(t_26);
    mat3x3 _e41 = vc_sat_m(S_1, _e39.xy);
    vec3 P_3 = (S_1 + C_8);
    vec3 _e43 = vc_sat_go();
    float _e45 = vc_sat_k((P_3 - _e43));
    vec3 E = (P_3 + ((_e41[2] * 96.0) * _e45));
    float hz_1 = (1.0 - exp(-(pow((length(P_3) / 30000.0), 2.0))));
    float show = (smoothstep(0.0, 0.3, t_26) * (1.0 - smoothstep(11.3, VC_SAT_END, t_26)));
    float charge = (smoothstep(4.1, VC_HIT, t_26) * (1.0 - smoothstep(VC_HIT, 4.6, t_26)));
    vec3 lens = (mix((vec3(1.5, 0.05, 0.03) * smoothstep(3.1, VC_AIM, t_26)), vec3(8.0, 6.0, 4.0), max(charge, fire_3)) * (1.0 - smoothstep(VC_OFF, 7.7, t_26)));
    float tp_1 = dot(P_3, rd_17);
    if ((tp_1 > 0.0)) {
        local_70 = (length((P_3 - (rd_17 * tp_1))) < (190.0 * _e45));
    } else {
        local_70 = false;
    }
    bool _e110 = local_70;
    if (_e110) {
        local_71 = (tp_1 < len_2);
    } else {
        local_71 = false;
    }
    bool _e115 = local_71;
    if (_e115) {
        vec3 tu = normalize(cross(rd_17, vec3(0.0, 1.0, 0.0)));
        vec3 tv = cross(tu, rd_17);
        vec3 Lo = (l_7.L * _e41);
        vec3 Ns_1 = normalize(vec3(0.0, Lo.y, (Lo.z - 0.001)));
        vec3 o_28 = ((-(P_3) * _e41) / vec3(_e45));
        bool loop_init_25 = true;
        while(true) {
            if (!loop_init_25) {
                int _e551 = i_21;
                i_21 = (_e551 + 1);
            }
            loop_init_25 = false;
            int _e143 = i_21;
            if ((_e143 < 4)) {
            } else {
                break;
            }
            {
                int _e146 = i_21;
                int _e150 = i_21;
                vec2 off_2 = ((vec2(float((_e146 & 1)), float((_e150 >> 1u))) - vec2(0.5)) * 0.5);
                float _e167 = vs.px;
                vec3 d_28 = (normalize((rd_17 + (((tu * off_2.x) + (tv * off_2.y)) * _e167))) * _e41);
                VcSh _e172 = vc_sat_hit(o_28, d_28, Ns_1);
                if ((_e172.m < 0)) {
                    continue;
                }
                vec3 p_36 = (o_28 + (d_28 * _e172.t));
                vec3 n_22 = _e172.n;
                vec3 cell_2 = (floor((p_36 * 0.25)) + vec3((float(_e172.m) * 9.1)));
                float _e189 = hash31_(cell_2);
                float _e193 = hash31_((floor(p_36) * 1.37));
                alb_1 = (vec3(0.1, 0.1, 0.115) * (0.8 + (0.4 * _e189)));
                sp = 0.8;
                pw = 50.0;
                nn = n_22;
                em = vec3(0.0);
                if ((_e172.m == 0)) {
                    alb_1 = ((vec3(0.9, 0.62, 0.2) * (0.7 + (0.3 * _e189))) * (0.85 + (0.3 * _e193)));
                    float _e232 = hash31_((cell_2 + vec3(3.1)));
                    float _e236 = hash31_((cell_2 + vec3(7.7)));
                    nn = normalize((n_22 + (0.4 * (vec3(_e189, _e232, _e236) - vec3(0.5)))));
                    sp = 2.0;
                    pw = 24.0;
                } else {
                    if ((_e172.m == 1)) {
                        alb_1 = ((vec3(0.78, 0.78, 0.8) * (0.85 + (0.15 * _e189))) * (0.92 + (0.08 * _e193)));
                        sp = 0.3;
                        pw = 12.0;
                    } else {
                        if ((_e172.m == 3)) {
                            if ((dot(n_22, Lo) > 0.0)) {
                                float g_13 = max(step(0.86, fract((p_36.x * 0.25))), step(0.86, fract((dot(p_36, cross(Ns_1, vec3(1.0, 0.0, 0.0))) * 0.25))));
                                alb_1 = mix((vec3(0.025, 0.05, 0.15) * (0.8 + (0.4 * _e189))), vec3(0.5, 0.52, 0.55), g_13);
                                sp = 3.0;
                                pw = 90.0;
                            } else {
                                alb_1 = (vec3(0.13, 0.13, 0.14) * (0.8 + (0.4 * step(0.75, fract((p_36.x * 0.125))))));
                                sp = 0.2;
                            }
                        } else {
                            if ((_e172.m == 4)) {
                                float e_13 = max(max(abs(p_36.x), abs(p_36.y)), (0.75 * (abs(p_36.x) + abs(p_36.y))));
                                em = ((lens * (1.0 - smoothstep(7.0, 8.5, e_13))) * step(0.5, n_22.z));
                            } else {
                                if ((_e172.m == 9)) {
                                    alb_1 = (vec3(0.86, 0.86, 0.88) * (0.7 + (0.3 * step(0.3, fract((p_36.y * 0.25))))));
                                    sp = 0.5;
                                    pw = 20.0;
                                } else {
                                    if ((_e172.m >= 5)) {
                                        float j_6 = float((_e172.m - 5));
                                        alb_1 = (vec3(0.5, 0.27, 0.13) * (0.8 + (0.4 * _e189)));
                                        sp = 1.2;
                                        pw = 40.0;
                                        float on_6 = max(smoothstep((j_6 * 0.22), ((j_6 * 0.22) + 0.25), charge), (fire_3 * (0.85 + (0.15 * sin(((t_26 * 40.0) - (j_6 * 2.0)))))));
                                        vec3 _e430 = vc_fire_c((0.75 * exp((-((t_26 - VC_OFF)) / 1.4))));
                                        vec3 g_14 = (((vec3(6.0, 4.2, 2.8) * on_6) + ((vec3(0.6, 0.03, 0.02) * smoothstep(VC_AIM, 3.6, t_26)) * step(t_26, VC_HIT))) + (_e430 * step(VC_OFF, t_26)));
                                        em = (g_14 * mix(0.12, 1.0, max((step(abs(((p_36.z - 6.0) - (18.0 * j_6))), 1.0) * step(abs(n_22.z), 0.5)), (step((24.7 - (2.0 * j_6)), max(abs(p_36.x), abs(p_36.y))) * step(0.5, n_22.z)))));
                                    }
                                }
                            }
                        }
                    }
                }
                if ((_e172.m == 2)) {
                    local_72 = (p_36.z > 95.0);
                } else {
                    local_72 = false;
                }
                bool _e477 = local_72;
                if (_e477) {
                    vec3 _e478 = em;
                    em = (_e478 + ((lens * 0.25) * clamp(-(dot(n_22.xy, normalize(p_36.xy))), 0.0, 1.0)));
                }
                if ((dot(n_22, Lo) > 0.0)) {
                    VcSh _e497 = vc_sat_hit((p_36 + (n_22 * 0.05)), Lo, Ns_1);
                    local_73 = (_e497.m < 0);
                } else {
                    local_73 = false;
                }
                bool _e502 = local_73;
                float lit_3 = (_e502 ? 1.0 : 0.0);
                vec3 amb_1 = (l_7.skyl * mix(vec3(0.13, 0.14, 0.11), vec3(0.34), (0.5 + (0.5 * (_e41 * n_22).y))));
                vec3 _e521 = acc_2;
                vec3 _e522 = alb_1;
                vec3 _e524 = nn;
                float _e534 = sp;
                vec3 _e537 = nn;
                float _e542 = pw;
                vec3 _e546 = em;
                acc_2 = (((_e521 + (_e522 * (amb_1 + ((l_7.sunc * max(dot(_e524, Lo), 0.0)) * lit_3)))) + (((l_7.sunc * _e534) * lit_3) * pow(max(dot(reflect(d_28, _e537), Lo), 0.0), _e542))) + _e546);
                float _e548 = cov;
                cov = (_e548 + 0.25);
            }
        }
        float _e554 = cov;
        if ((_e554 > 0.0)) {
            vec3 _e557 = c_21;
            vec3 _e558 = acc_2;
            float _e559 = cov;
            vec3 _e564 = c_21;
            float _e566 = cov;
            c_21 = mix(_e557, mix((_e558 / vec3((_e559 * 4.0))), _e564, hz_1), (_e566 * show));
        }
    }
    vec3 _e569 = project_rel(E);
    if ((_e569.z > 0.0)) {
        vec2 dd_2 = ((uv_4 - _e569.xy) * res_3);
        float r2_4 = dot(dd_2, dd_2);
        bool loop_init_26 = true;
        while(true) {
            if (!loop_init_26) {
                float _e631 = s_12;
                s_12 = (_e631 + 2.0);
            }
            loop_init_26 = false;
            float _e579 = s_12;
            if ((_e579 < 2.0)) {
            } else {
                break;
            }
            {
                float _e586 = s_12;
                vec3 _e589 = project_rel((P_3 + (((_e41[0] * 175.0) * _e45) * _e586)));
                float dn = dot(((uv_4 - _e589.xy) * res_3), ((uv_4 - _e589.xy) * res_3));
                float _e599 = s_12;
                float bl = step(0.75, fract(((t_26 * 1.1) + (0.5 * _e599))));
                vec3 _e606 = c_21;
                float _e615 = s_12;
                c_21 = (_e606 + ((((((_e615 < 0.0) ? vec3(2.0, 0.1, 0.05) : vec3(0.1, 2.0, 0.3)) * bl) * show) * (1.0 - hz_1)) / vec3((1.0 + (dn / 1.5)))));
            }
        }
        float glw_2 = exp(-(pow(((t_26 - 0.45) / 0.14), 2.0)));
        float star_1 = ((1.0 / (1.0 + (r2_4 / 3.0))) + ((0.3 * (exp((-(abs(dd_2.x)) / 1.0)) + exp((-(abs(dd_2.y)) / 1.0)))) * exp((-(sqrt(r2_4)) / 22.0))));
        vec3 _e670 = c_21;
        c_21 = (_e670 + (((vec3(2.0, 1.9, 1.7) * glw_2) * star_1) * show));
        float _e679 = vc_sat_thr(t_26);
        float go = smoothstep(VC_BURN, 8.900001, t_26);
        float kj = ((_e679 * (1.0 + (1.5 * exp(((VC_IGN - t_26) * 6.0))))) + ((go * (1.0 + (2.0 * exp((-((t_26 - VC_BURN)) * 5.0))))) * (1.0 - (0.6 * hz_1))));
        vec2 u_28 = vec2(_e39.w, -(_e39.z));
        if (!((_e679 > 0.2))) {
            local_74 = (t_26 > 3.8);
        } else {
            local_74 = true;
        }
        bool _e726 = local_74;
        if (!(_e726)) {
            local_75 = (length(u_28) < 0.07);
        } else {
            local_75 = true;
        }
        bool _e734 = local_75;
        float rcs = (_e734 ? 0.0 : clamp((length(u_28) / 0.6), 0.0, 1.0));
        vec3 ud = ((_e41[0] * u_28.x) + (_e41[1] * u_28.y));
        bool loop_init_27 = true;
        while(true) {
            if (!loop_init_27) {
                int _e865 = j_2;
                j_2 = (_e865 + 1);
            }
            loop_init_27 = false;
            int _e746 = j_2;
            if ((_e746 < 4)) {
            } else {
                break;
            }
            {
                int _e749 = j_2;
                int _e753 = j_2;
                vec2 q_41 = ((vec2(float((_e749 & 1)), float((_e753 >> 1u))) * 2.0) - vec2(1.0));
                if ((kj > 0.0)) {
                    vec3 dn_1 = normalize(((_e41[2] + (0.12 * ((_e41[0] * q_41.x) + (_e41[1] * q_41.y)))) - ((0.25 * step(0.2, _e679)) * ud)));
                    vec3 _e783 = c_21;
                    vec3 _e809 = vc_jet(uv_4, (P_3 + ((_e41 * vec3((q_41 * 30.0), -10.0)) * _e45)), dn_1, (((30.0 + (190.0 * _e679)) + (260.0 * go)) * _e45), ((2.5 + (3.0 * go)) * _e45), (kj * show), vec3(1.3, 1.6, 2.4));
                    c_21 = (_e783 + _e809);
                }
                float ph_7 = (fract((t_26 * 10.0)) / (0.45 + (0.3 * rcs)));
                float k2_ = (((rcs * clamp(((dot(q_41, u_28) / (length(u_28) + 0.0001)) + 0.2), 0.0, 1.0)) * sqrt(clamp((1.0 - ph_7), 0.0, 1.0))) * show);
                if ((k2_ > 0.0)) {
                    vec3 _e836 = c_21;
                    vec3 _e863 = vc_jet(uv_4, (P_3 + ((_e41 * vec3((q_41 * 25.0), -68.0)) * _e45)), normalize((normalize(ud) - (0.25 * _e41[2]))), ((22.0 + (30.0 * rcs)) * _e45), (2.6 * _e45), (1.4 * k2_), vec3(1.25, 1.25, 1.3));
                    c_21 = (_e836 + _e863);
                }
            }
        }
        float em_1 = ((charge * 1.2) + (fire_3 * (1.6 + (0.4 * sin((t_26 * 47.0))))));
        float flare = (((1.0 / (1.0 + (r2_4 / (5.0 + (18.0 * fire_3))))) + (0.04 / (1.0 + (r2_4 / 700.0)))) + ((0.25 * exp((-(abs(dd_2.y)) / 1.5))) * exp((-(abs(dd_2.x)) / (25.0 + (35.0 * fire_3))))));
        vec3 _e914 = c_21;
        c_21 = (_e914 + (((vec3(3.0, 2.1, 1.3) * em_1) * flare) * _e15));
    }
    vec2 _e923 = vc_spot();
    float _e925 = vc_land(_e923);
    vec3 G = (C_8 + vec3(_e923.x, _e925, _e923.y));
    if ((t_26 > VC_AIM)) {
        local_76 = (t_26 < VC_HIT);
    } else {
        local_76 = false;
    }
    bool _e936 = local_76;
    if (_e936) {
        vec3 B_1 = mix(E, G, smoothstep(VC_AIM, 3.48, t_26));
        vec3 _e943 = pl_ray_seg(rd_17, E, B_1, 0.0, 1.0);
        float _e947 = vs.px;
        float pw_2 = (_e943.y * _e947);
        float wv_2 = max(1.1, (0.55 * pw_2));
        if ((_e943.y < (len_2 + 2.0))) {
            local_77 = (_e943.x < (wv_2 + pw_2));
        } else {
            local_77 = false;
        }
        bool _e963 = local_77;
        if (_e963) {
            vec3 side_3 = normalize((((rd_17 * _e943.y) - mix(E, B_1, _e943.z)) + vec3(0.0001)));
            float shade = ((0.25 + ((0.9 * max(dot(side_3, l_7.L), 0.0)) * l_7.sun_up)) + 0.35);
            float cv = (clamp((((wv_2 - _e943.x) / pw_2) + 0.5), 0.0, 1.0) * max((1.1 / wv_2), 0.9));
            vec3 _e996 = c_21;
            c_21 = mix(_e996, (vec3(0.85, 0.035, 0.02) * shade), (cv * tr_4));
        }
    }
    if ((fire_3 > 0.0)) {
        float head_1 = smoothstep(VC_HIT, 4.6, t_26);
        vec3 _e1012 = pl_ray_seg(rd_17, E, mix(E, C_8, head_1), 0.0, 1.0);
        float _e1016 = vs.px;
        float pw_3 = (_e1012.y * _e1016);
        if ((_e1012.y < (len_2 + 1.0))) {
            float f_20 = (0.8 + ((0.35 * sin(((t_26 * 31.0) - (_e1012.z * 40.0)))) * sin(((t_26 * 13.0) + (_e1012.z * 17.0)))));
            float r0_6 = (2.8 * (1.0 + (0.5 * exp((-((t_26 - VC_HIT)) * 4.0)))));
            float rc = max(r0_6, (0.45 * pw_3));
            float core_7 = (exp(-(pow((_e1012.x / rc), 2.0))) * min((r0_6 / rc), 1.0));
            float sheath = (exp(-(pow((_e1012.x / (rc * 2.6)), 2.0))) * min((r0_6 / rc), 1.0));
            float halo_1 = (1.0 / (1.0 + pow((_e1012.x / 30.0), 2.0)));
            vec3 _e1087 = c_21;
            c_21 = (_e1087 + (((((vec3(6.0, 4.9, 3.4) * core_7) + ((vec3(3.0, 0.85, 0.13) * sheath) * f_20)) + ((vec3(0.8, 0.22, 0.04) * halo_1) * 0.15)) * fire_3) * _e15));
        }
    }
    vec3 _e1111 = project_rel(C_8);
    if ((_e1111.z > 0.0)) {
        local_78 = (t_26 > VC_HIT);
    } else {
        local_78 = false;
    }
    bool _e1120 = local_78;
    if (_e1120) {
        local_79 = (t_26 < 13.1);
    } else {
        local_79 = false;
    }
    bool _e1126 = local_79;
    if (_e1126) {
        vec2 dd_3 = ((uv_4 - _e1111.xy) * vec2((res_3.x / res_3.y), 1.0));
        float r2_5 = dot(dd_3, dd_3);
        float hot_4 = ((fire_3 * (1.0 + (0.2 * sin((t_26 * 29.0))))) + (0.06 * (1.0 - smoothstep(VC_OFF, 13.1, t_26))));
        vec3 _e1152 = c_21;
        c_21 = (_e1152 + (((vec3(2.2, 0.9, 0.3) * hot_4) * (((0.5 / (1.0 + (r2_5 * 3000.0))) + (0.07 / (1.0 + (r2_5 * 160.0)))) + (((0.35 * exp((-(abs(dd_3.y)) * 300.0))) * exp((-(abs(dd_3.x)) * 10.0))) * fire_3))) * _e15));
    }
    vec3 _e1191 = c_21;
    return _e1191;
}

StageIn vc_jolt(StageIn in_) {
    float amp = 0.0;
    bool local_80 = false;
    bool local_81 = false;
    StageIn o_10 = StageIn(vec4(0.0), vec2(0.0));
    vc_px = in_.position.xy;
    float _e4 = now();
    vec2 _e5 = anchor_xz();
    float _e7 = block_y();
    vec2 _e10 = anchor_xz();
    vec3 tgt_1 = vec3(_e5.x, (_e7 + 1.0), _e10.y);
    float _e17 = _group_0_binding_4_fs.mod_params[3].x;
    float _e22 = _group_0_binding_4_fs.mod_params[3].y;
    float _e27 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me = vec3(_e17, _e22, _e27);
    float dist_1 = length((me - tgt_1));
    float g_15 = clamp((1.7 / (1.0 + (dist_1 / 700.0))), 0.2, 1.0);
    float tr_11 = (smoothstep(VC_HIT, 17.0, _e4) * (1.0 - smoothstep(16.95, 17.25, _e4)));
    amp = (((0.0024 * g_15) * tr_11) * tr_11);
    float s_29 = ((_e4 - VC_ERUPT) - (dist_1 / VC_V));
    if ((s_29 > 0.0)) {
        local_80 = (s_29 < 8.0);
    } else {
        local_80 = false;
    }
    bool _e66 = local_80;
    if (_e66) {
        float _e67 = amp;
        amp = ((_e67 + ((0.012 * g_15) * exp((-(s_29) / 0.5)))) + ((0.004 * g_15) * exp((-(s_29) / 2.8))));
    }
    float _e84 = amp;
    if (!((_e84 <= 1e-5))) {
        float _e90 = intensity_v();
        local_81 = (_e90 <= 0.0);
    } else {
        local_81 = true;
    }
    bool _e94 = local_81;
    if (_e94) {
        return in_;
    }
    vec2 sh_1 = vec2((((0.55 * sin(((_e4 * 37.0) + 0.3))) + (0.3 * sin(((_e4 * 59.0) + 1.9)))) + (0.15 * sin((_e4 * 83.0)))), (((0.55 * cos(((_e4 * 33.0) + 2.2))) + (0.3 * sin(((_e4 * 61.0) + 0.7)))) + (0.15 * cos((_e4 * 79.0)))));
    vec4 _e140 = _group_0_binding_4_fs.resolution;
    vec2 res_4 = _e140.xy;
    float asp = (res_4.x / res_4.y);
    float _e145 = amp;
    float zoom = (1.0 + (2.2 * _e145));
    float _e159 = amp;
    vec2 q_42 = ((((in_.uv - vec2(0.5)) * vec2(asp, 1.0)) / vec2(zoom)) + (sh_1 * _e159));
    o_10 = in_;
    o_10.uv = clamp(((q_42 / vec2(asp, 1.0)) + vec2(0.5)), vec2(0.0), vec2(1.0));
    vec2 _e177 = o_10.uv;
    o_10.position = vec4((_e177 * res_4), in_.position.zw);
    StageIn _e182 = o_10;
    return _e182;
}

float vm_hgt(float t_7, float ph_1) {
    float s_30 = clamp((t_7 - VM_SWELL), 0.0, 10.0);
    float a_46 = ((TAU * ((0.42 * s_30) + ((0.03 * s_30) * s_30))) + ph_1);
    float da = (TAU * (0.42 + (0.06 * s_30)));
    float st_4 = ((s_30 - ((0.8 * sin(a_46)) / da)) + ((0.8 * sin(ph_1)) / 2.6389377));
    float u_29 = clamp((st_4 / 10.0), 0.0, 1.0);
    float u2_ = (u_29 * u_29);
    float settle = (1.0 - (0.012 * smoothstep(VM_HUSH, 17.6, t_7)));
    float heave = (1.0 + (0.09 * smoothstep(17.97, 18.07, t_7)));
    return ((((VM_H * (((0.62 * u_29) + (0.08 * u2_)) + ((0.3 * u2_) * u2_))) * smoothstep(0.0, 0.8, s_30)) * settle) * heave);
}

float vm_eh(float t_8) {
    return (VM_TH * (1.0 - exp((-(max((t_8 - VM_BRK), 0.0)) / VM_TH))));
}

void vm_set(float time_3) {
    VmS s_13 = VmS(false, false, false, 0.0, 0.0, 0.0, 0.0, vec4(0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    bool local_82 = false;
    bool local_83 = false;
    bool local_84 = false;
    bool local_85 = false;
    bool local_86 = false;
    bool local_87 = false;
    bool local_88 = false;
    bool local_89 = false;
    bool local_90 = false;
    bool local_91 = false;
    bool local_92 = false;
    bool local_93 = false;
    s_13.t = time_3;
    uint _e3 = md_len();
    if ((_e3 > 247970u)) {
        uint _e9 = md_at(VM_BASE);
        local_82 = (_e9 != 0u);
    } else {
        local_82 = false;
    }
    bool got = local_82;
    if (got) {
        local_83 = (time_3 > 5.9);
    } else {
        local_83 = false;
    }
    bool _e20 = local_83;
    if (_e20) {
        local_84 = (time_3 < VM_GONE);
    } else {
        local_84 = false;
    }
    bool _e26 = local_84;
    s_13.on = _e26;
    if (got) {
        local_85 = (time_3 > VM_ERUPT);
    } else {
        local_85 = false;
    }
    bool _e33 = local_85;
    if (_e33) {
        local_86 = (time_3 < VM_FIREOUT);
    } else {
        local_86 = false;
    }
    bool _e39 = local_86;
    s_13.fire = _e39;
    if (got) {
        local_87 = (time_3 > VM_ERUPT);
    } else {
        local_87 = false;
    }
    bool _e46 = local_87;
    if (_e46) {
        if (!((time_3 < VM_FLYEND))) {
            if ((time_3 < VL_END)) {
                uint _e59 = md_at(65541u);
                local_90 = (_e59 != 0u);
            } else {
                local_90 = false;
            }
            bool _e63 = local_90;
            local_89 = _e63;
        } else {
            local_89 = true;
        }
        bool _e65 = local_89;
        local_88 = _e65;
    } else {
        local_88 = false;
    }
    bool _e67 = local_88;
    s_13.fly = _e67;
    bool _e69 = s_13.on;
    if (!(_e69)) {
        bool _e74 = s_13.fire;
        local_91 = _e74;
    } else {
        local_91 = true;
    }
    bool _e76 = local_91;
    if (!(_e76)) {
        bool _e81 = s_13.fly;
        local_92 = _e81;
    } else {
        local_92 = true;
    }
    bool _e83 = local_92;
    if (_e83) {
        float _e86 = vm_w(65537u);
        s_13.ylo = (_e86 - 12.0);
    }
    bool _e90 = s_13.on;
    if (!(_e90)) {
        bool _e95 = s_13.fly;
        local_93 = _e95;
    } else {
        local_93 = true;
    }
    bool _e97 = local_93;
    if (_e97) {
        float _e100 = vm_hgt(time_3, 0.0);
        s_13.H = _e100;
        float _e104 = vm_hgt(VM_GONE, 0.0);
        s_13.Hb = _e104;
        float _e106 = vm_eh(time_3);
        s_13.eh = _e106;
    }
    bool _e108 = s_13.on;
    if (_e108) {
        float _e111 = s_13.H;
        float _e113 = vm_hgt(time_3, 1.7);
        float _e115 = vm_hgt(time_3, 3.3);
        float _e117 = vm_hgt(time_3, 4.9);
        s_13.hk = vec4(_e111, _e113, _e115, _e117);
        float _e121 = s_13.H;
        s_13.sl = ((0.075 * _e121) / VM_H);
        s_13.open = smoothstep(9.5, 17.0, time_3);
        float _e132 = s_13.open;
        float _e136 = s_13.open;
        s_13.cw = (1.0 + ((12.0 * _e132) * _e136));
        float _e142 = s_13.open;
        s_13.cd = (4.0 + (75.0 * _e142));
        float _e149 = vm_w(65538u);
        float _e151 = s_13.H;
        s_13.yhi = (_e149 + (1.45 * _e151));
        s_13.front = (200.0 * max((time_3 - VC_CRACK), 0.0));
    }
    VmS _e163 = s_13;
    vm = _e163;
    return;
}

float vm_tile_top(ivec2 i_22) {
    uint b_37 = (VM_TILE + (2u * uint(((i_22.y * VM_TN) + i_22.x))));
    float _e11 = vm_w(b_37);
    float _e14 = vm_w((b_37 + 1u));
    float _e19 = vm.H;
    return (_e11 + ((max(_e14, 0.0) * _e19) * 1.12));
}

float vm_trace(vec3 o_11, vec3 rd_18, float t0_, float t1_, float ds0_, bool seeded) {
    bool local_94 = false;
    float ta_1 = 0.0;
    float t_9 = 0.0;
    bool above = true;
    int left = 220;
    bool first = false;
    int it = 0;
    float s_14 = 0.0;
    float prev = 0.0;
    bool local_95 = false;
    bool local_96 = false;
    float a_19 = 0.0;
    float b_18 = 0.0;
    int j_3 = 0;
    bool local_97 = false;
    if (!((abs(rd_18.x) < 1e-5))) {
        local_94 = (abs(rd_18.z) < 1e-5);
    } else {
        local_94 = true;
    }
    bool _e21 = local_94;
    vec3 rs_4 = (_e21 ? (rd_18 + vec3(1e-5)) : rd_18);
    vec3 inv_2 = (vec3(1.0) / rs_4);
    float _e29 = vm.ylo;
    vec3 lo_7 = ((vec3(-480.0, _e29, -480.0) - o_11) * inv_2);
    float _e37 = vm.yhi;
    vec3 hi_6 = ((vec3(479.9, _e37, 479.9) - o_11) * inv_2);
    vec3 tn_4 = min(lo_7, hi_6);
    vec3 tf_4 = max(lo_7, hi_6);
    ta_1 = max(max(tn_4.x, max(tn_4.y, tn_4.z)), t0_);
    float tb_5 = min(min(tf_4.x, min(tf_4.y, tf_4.z)), t1_);
    float _e57 = ta_1;
    if ((_e57 >= tb_5)) {
        return -1.0;
    }
    float _e60 = ta_1;
    t_9 = _e60;
    first = seeded;
    bool loop_init_28 = true;
    while(true) {
        if (!loop_init_28) {
            int _e217 = it;
            it = (_e217 + 1);
        }
        loop_init_28 = false;
        int _e69 = it;
        if ((_e69 < 40)) {
        } else {
            break;
        }
        {
            float _e72 = t_9;
            vec3 p_37 = (o_11 + (rd_18 * _e72));
            ivec2 ic = min(max(ivec2(floor(((p_37.xz + vec2(480.0)) / vec2(64.0)))), ivec2(0)), ivec2(14));
            vec2 b0_2 = ((vec2(ic) * VM_TSIZE) - vec2(480.0));
            float ex = ((((rs_4.x > 0.0) ? (b0_2.x + VM_TSIZE) : b0_2.x) - o_11.x) * inv_2.x);
            float ez = ((((rs_4.z > 0.0) ? (b0_2.y + VM_TSIZE) : b0_2.y) - o_11.z) * inv_2.z);
            float te_2 = min((min(ex, ez) + 0.02), tb_5);
            float _e123 = vm_tile_top(ic);
            float y1_1 = (o_11.y + (rd_18.y * te_2));
            if ((min(p_37.y, y1_1) < _e123)) {
                float _e131 = t_9;
                s_14 = _e131;
                float _e133 = t_9;
                prev = _e133;
                while(true) {
                    float _e135 = s_14;
                    vec3 q_43 = (o_11 + (rd_18 * _e135));
                    float _e140 = vm_height(q_43.xz);
                    float gap = (q_43.y - _e140);
                    int _e142 = left;
                    left = (_e142 - 1);
                    if ((gap < 0.0)) {
                        bool _e149 = above;
                        if (!(_e149)) {
                            bool _e153 = first;
                            local_96 = _e153;
                        } else {
                            local_96 = true;
                        }
                        bool _e155 = local_96;
                        local_95 = _e155;
                    } else {
                        local_95 = false;
                    }
                    bool _e157 = local_95;
                    if (_e157) {
                        bool _e158 = first;
                        if (_e158) {
                            float _e159 = s_14;
                            return _e159;
                        }
                        float _e160 = prev;
                        a_19 = _e160;
                        float _e162 = s_14;
                        b_18 = _e162;
                        j_3 = 0;
                        bool loop_init_29 = true;
                        while(true) {
                            if (!loop_init_29) {
                                int _e182 = j_3;
                                j_3 = (_e182 + 1);
                            }
                            loop_init_29 = false;
                            int _e166 = j_3;
                            if ((_e166 < 4)) {
                            } else {
                                break;
                            }
                            {
                                float _e169 = a_19;
                                float _e170 = b_18;
                                float m_5 = (0.5 * (_e169 + _e170));
                                vec3 qm = (o_11 + (rd_18 * m_5));
                                float _e178 = vm_height(qm.xz);
                                if (((qm.y - _e178) < 0.0)) {
                                    b_18 = m_5;
                                } else {
                                    a_19 = m_5;
                                }
                            }
                        }
                        float _e185 = b_18;
                        return _e185;
                    }
                    above = (gap >= 0.0);
                    first = false;
                    float _e189 = s_14;
                    prev = _e189;
                    float _e190 = s_14;
                    float _e191 = s_14;
                    s_14 = (_e190 + max((ds0_ + (_e191 * 0.0016)), (0.4 * gap)));
                    float _e199 = s_14;
                    if (!((_e199 >= te_2))) {
                        int _e204 = left;
                        local_97 = (_e204 <= 0);
                    } else {
                        local_97 = true;
                    }
                    bool _e208 = local_97;
                    if (_e208) {
                        break;
                    }
                }
                int _e209 = left;
                if ((_e209 <= 0)) {
                    return -1.0;
                }
            } else {
                above = true;
                first = false;
            }
            t_9 = te_2;
            float _e215 = t_9;
            if ((_e215 >= tb_5)) {
                break;
            }
        }
    }
    return -1.0;
}

vec3 vm_clear(vec3 c_22, vec3 o_12, float keep) {
    bool local_98 = false;
    vec3 e_14 = (c_22 - o_12);
    float d_29 = length(e_14);
    if (!((d_29 >= keep))) {
        local_98 = (d_29 < 0.01);
    } else {
        local_98 = true;
    }
    bool _e12 = local_98;
    if (_e12) {
        return c_22;
    }
    return (o_12 + ((e_14 * keep) / vec3(d_29)));
}

vec3 vm_flown(vec3 p0_, vec3 v_6, float tr_5, float tau_1, float g, float t_10, float eh) {
    vec3 c_23 = vec3(0.0);
    float s_31 = max((t_10 - VM_BRK), 0.0);
    float a_47 = ((t_10 - tr_5) - s_31);
    float vy_1 = (v_6.y - (VM_G * a_47));
    c_23 = ((p0_ + (vec3(v_6.x, (v_6.y - (17.0 * a_47)), v_6.z) * a_47)) + vec3((v_6.x * eh), 0.0, (v_6.z * eh)));
    if ((s_31 > 0.0)) {
        float vt = (g * tau_1);
        float _e39 = c_23.y;
        c_23.y = ((_e39 + (((vy_1 + vt) * tau_1) * (1.0 - exp((-(s_31) / tau_1))))) - (vt * s_31));
    }
    vec3 _e51 = c_23;
    return _e51;
}

vec3 vm_rot(vec3 v_7, vec3 ax_3, float c_24, float s_15) {
    return (((v_7 * c_24) + (cross(ax_3, v_7) * s_15)) + ((ax_3 * dot(ax_3, v_7)) * (1.0 - c_24)));
}

VmSh vm_shards(vec3 o_13, vec3 rd_19, float tmax_4) {
    VmSh r_6 = VmSh(0.0, vec3(0.0), 0u, 0u, vec3(0.0));
    float best = 0.0;
    uint i_23 = 0u;
    bool local_99 = false;
    bool local_100 = false;
    vec3 c_25 = vec3(0.0);
    bool local_101 = false;
    float tn = 0.0;
    float tf = 0.0;
    vec3 nb = vec3(0.0);
    uint fb = 0u;
    uint f_2 = 0u;
    bool local_102 = false;
    bool local_103 = false;
    r_6.t = -1.0;
    best = tmax_4;
    bool loop_init_30 = true;
    while(true) {
        if (!loop_init_30) {
            uint _e445 = i_23;
            i_23 = (_e445 + 1u);
        }
        loop_init_30 = false;
        uint _e9 = i_23;
        if ((_e9 < VM_SHARDS)) {
        } else {
            break;
        }
        {
            uint _e14 = vm_only.w;
            if ((_e14 != 0u)) {
                uvec4 _e20 = vm_only;
                uint _e21 = i_23;
                local_99 = all(notEqual(_e20, uvec4((_e21 + 101u))));
            } else {
                local_99 = false;
            }
            bool _e28 = local_99;
            if (_e28) {
                continue;
            }
            uint _e30 = i_23;
            uint b_38 = (VM_SHARD + (_e30 * VM_SW));
            float _e36 = vm_w((b_38 + 4u));
            float _e39 = vm.t;
            if ((_e36 >= _e39)) {
                break;
            }
            float _e43 = vm.t;
            float fl_4 = max(((min(_e43, VM_BRK) - VM_ERUPT) - 0.06), 0.0);
            if ((fl_4 > 0.0)) {
                float _e54 = vm_w(b_38);
                float _e57 = vm_w((b_38 + 1u));
                float _e61 = vm.eh;
                vec2 pl0_ = ((vec2(_e54, _e57) * (1.0 + (0.5 * (fl_4 + _e61)))) - o_13.xz);
                float cr_4 = ((pl0_.x * rd_19.z) - (pl0_.y * rd_19.x));
                float _e79 = vm_w((b_38 + 25u));
                float _e82 = vm_w((b_38 + 5u));
                float rm_1 = (_e79 + (0.5 * _e82));
                if (((cr_4 * cr_4) > (((rm_1 * rm_1) * dot(rd_19.xz, rd_19.xz)) + 1.0))) {
                    local_100 = (dot(pl0_, pl0_) > ((rm_1 + 90.0) * (rm_1 + 90.0)));
                } else {
                    local_100 = false;
                }
                bool _e105 = local_100;
                if (_e105) {
                    continue;
                }
            }
            float _e108 = vm.t;
            float e_15 = clamp(((_e108 - _e36) / 2.2), 0.0, 1.0);
            float rise = (1.0 - (((1.0 - e_15) * (1.0 - e_15)) * (1.0 - e_15)));
            float _e125 = vm_w((b_38 + 5u));
            float _e128 = vm_w((b_38 + 6u));
            float _e131 = vm_w((b_38 + 25u));
            float _e134 = vm_w((b_38 + 2u));
            float _e137 = vm_w((b_38 + 3u));
            float _e140 = vm.H;
            float y0_3 = ((((_e134 + (_e137 * _e140)) - 30.0) + ((_e125 + 30.0) * rise)) - _e125);
            float _e150 = vm_w(b_38);
            float _e153 = vm_w((b_38 + 1u));
            c_25 = vec3(_e150, y0_3, _e153);
            float _e158 = vm.t;
            float fly = max(((_e158 - VM_ERUPT) - 0.06), 0.0);
            if ((fly > 0.0)) {
                float up_2 = (230.0 + (150.0 * fract((_e36 * 7.3))));
                vec3 _e174 = c_25;
                float _e176 = c_25.x;
                float _e180 = c_25.z;
                float _e189 = vm.t;
                float _e192 = vm.eh;
                vec3 _e193 = vm_flown(_e174, vec3((_e176 * 0.5), up_2, (_e180 * 0.5)), 18.06, 2.4, 44.0, _e189, _e192);
                vec3 _e199 = vm_clear(_e193, o_13, ((_e131 + (0.5 * _e125)) + 80.0));
                c_25 = _e199;
                float _e201 = c_25.y;
                float _e208 = vm.ylo;
                if ((((_e201 + _e131) + (0.5 * _e125)) < _e208)) {
                    continue;
                }
            }
            vec3 _e210 = c_25;
            float _e213 = vm_w((b_38 + 7u));
            float _e219 = vm_w((b_38 + 8u));
            vec3 mid_1 = (_e210 + (vec3((_e213 * _e125), (0.5 * _e125), (_e219 * _e125)) * 0.5));
            vec3 oc = (mid_1 - o_13);
            float tc_2 = dot(oc, rd_19);
            float dd_4 = (dot(oc, oc) - (tc_2 * tc_2));
            if (!((dd_4 > (_e131 * _e131)))) {
                local_101 = ((tc_2 + _e131) < 0.0);
            } else {
                local_101 = true;
            }
            bool _e239 = local_101;
            if (_e239) {
                continue;
            }
            float _e242 = vm_w((b_38 + 7u));
            float _e245 = vm_w((b_38 + 8u));
            vec2 lean = vec2(_e242, _e245);
            vec3 tax = vec3(cos((_e36 * 13.0)), 0.0, sin((_e36 * 13.0)));
            float tang = ((-((0.55 + (0.5 * fract((_e36 * 3.1))))) * ((fract((_e36 * 5.7)) < 0.5) ? -1.0 : 1.0)) * fly);
            float tc0_ = cos(tang);
            float ts0_ = sin(tang);
            vec3 _e276 = vm_rot((o_13 - mid_1), tax, tc0_, ts0_);
            vec3 _e278 = c_25;
            vec3 oo_1 = ((_e276 + mid_1) - _e278);
            vec3 _e280 = vm_rot(rd_19, tax, tc0_, ts0_);
            vec3 ro_1 = vec3((oo_1.x - (lean.x * oo_1.y)), oo_1.y, (oo_1.z - (lean.y * oo_1.y)));
            vec3 dv_1 = vec3((_e280.x - (lean.x * _e280.y)), _e280.y, (_e280.z - (lean.y * _e280.y)));
            float _e307 = vm_w((b_38 + 11u));
            tn = -1000000000.0;
            tf = 1000000000.0;
            nb = vec3(0.0, 1.0, 0.0);
            fb = 0u;
            f_2 = 0u;
            bool loop_init_31 = true;
            while(true) {
                if (!loop_init_31) {
                    uint _e350 = f_2;
                    f_2 = (_e350 + 1u);
                }
                loop_init_31 = false;
                uint _e321 = f_2;
                if ((_e321 < 5u)) {
                } else {
                    break;
                }
                {
                    uint _e327 = f_2;
                    float _e330 = vm_w(((b_38 + 12u) + (2u * _e327)));
                    uint _e334 = f_2;
                    float _e337 = vm_w(((b_38 + 13u) + (2u * _e334)));
                    vec3 n_23 = vec3(_e330, _e307, _e337);
                    float den_5 = dot(n_23, dv_1);
                    float tt = ((_e128 - dot(n_23, ro_1)) / den_5);
                    if ((den_5 < 0.0)) {
                        float _e345 = tn;
                        if ((tt > _e345)) {
                            tn = tt;
                            nb = n_23;
                            uint _e347 = f_2;
                            fb = _e347;
                        }
                    } else {
                        float _e348 = tf;
                        tf = min(_e348, tt);
                    }
                }
            }
            float _e355 = vm_w((b_38 + 9u));
            float _e358 = vm_w((b_38 + 10u));
            vec3 tp_2 = vec3(_e355, 1.0, _e358);
            float den_6 = dot(tp_2, dv_1);
            float tt_1 = ((_e125 - dot(tp_2, ro_1)) / den_6);
            if ((den_6 < 0.0)) {
                float _e367 = tn;
                if ((tt_1 > _e367)) {
                    tn = tt_1;
                    nb = tp_2;
                    fb = 5u;
                }
            } else {
                float _e370 = tf;
                tf = min(_e370, tt_1);
            }
            float _e374 = vm_w((b_38 + 22u));
            float _e377 = vm_w((b_38 + 23u));
            vec3 fp = vec3(_e374, 1.0, _e377);
            float fden = dot(fp, dv_1);
            float _e383 = vm_w((b_38 + 24u));
            float ft_1 = ((-(_e383) - dot(fp, ro_1)) / fden);
            if ((fden > 0.0)) {
                float _e390 = tn;
                if ((ft_1 > _e390)) {
                    tn = ft_1;
                    nb = -(fp);
                    fb = 6u;
                }
            } else {
                float _e394 = tf;
                tf = min(_e394, ft_1);
            }
            float _e396 = tn;
            float _e397 = tf;
            if ((_e396 < _e397)) {
                float _e401 = tn;
                local_102 = (_e401 > 0.0);
            } else {
                local_102 = false;
            }
            bool _e405 = local_102;
            if (_e405) {
                float _e408 = tn;
                float _e409 = best;
                local_103 = (_e408 < _e409);
            } else {
                local_103 = false;
            }
            bool _e412 = local_103;
            if (_e412) {
                float _e413 = tn;
                best = _e413;
                float _e415 = tn;
                r_6.t = _e415;
                uint _e417 = i_23;
                r_6.i = _e417;
                uint _e419 = fb;
                r_6.face = _e419;
                float _e421 = tn;
                r_6.lp = (ro_1 + (dv_1 * _e421));
                float _e426 = nb.x;
                float _e428 = nb.y;
                float _e431 = nb.x;
                float _e436 = nb.z;
                float _e440 = nb.z;
                vec3 _e444 = vm_rot(normalize(vec3(_e426, ((_e428 - (lean.x * _e431)) - (lean.y * _e436)), _e440)), tax, tc0_, -(ts0_));
                r_6.n = _e444;
            }
        }
    }
    VmSh _e448 = r_6;
    return _e448;
}

float vl_u(uint lb_1, float t_11) {
    float _e4 = vm_w((lb_1 + 8u));
    return clamp(((t_11 - _e4) / VL_EASE), 0.0, 1.0);
}

vec3 vl_add(uint lb_2, float u_7) {
    float _e4 = vm_w((lb_2 + 4u));
    float _e7 = vm_w((lb_2 + 5u));
    float _e10 = vm_w((lb_2 + 6u));
    return ((vec3(_e4, _e7, _e10) * u_7) * u_7);
}

vec4 vl_slerp(vec4 a_20, vec4 b0_, float u_8) {
    float d_8 = 0.0;
    d_8 = dot(a_20, b0_);
    float _e6 = d_8;
    vec4 b_39 = ((_e6 < 0.0) ? -(b0_) : b0_);
    float _e10 = d_8;
    d_8 = abs(_e10);
    float _e12 = d_8;
    if ((_e12 > 0.9995)) {
        return normalize(mix(a_20, b_39, u_8));
    }
    float _e17 = d_8;
    float th_10 = acos(_e17);
    return (((a_20 * sin(((1.0 - u_8) * th_10))) + (b_39 * sin((u_8 * th_10)))) / vec4(sin(th_10)));
}

vec3 vl_rot(vec4 q_22, vec3 v_8) {
    return (v_8 + (2.0 * cross(q_22.xyz, (cross(q_22.xyz, v_8) + (q_22.w * v_8)))));
}

float vm_top(vec2 xz, uint i_24, float miss) {
    vec2 g_16 = clamp(((xz + vec2(480.0)) / vec2(4.0)), vec2(0.0), vec2(239.999));
    vec2 c_55 = floor(g_16);
    vec2 f_21 = (g_16 - c_55);
    uint b_40 = ((VM_W0_ + (uint(c_55.y) * VM_GW)) + uint(c_55.x));
    uint o_29 = ((b_40 - VM_W0_) + VM_W2_);
    uint _e29 = md_at(o_29);
    uint _e34 = md_at((o_29 + 1u));
    uint _e39 = md_at((o_29 + VM_GW));
    uint _e46 = md_at(((o_29 + VM_GW) + 1u));
    bvec4 own = equal(uvec4((_e29 & 255u), (_e34 & 255u), (_e39 & 255u), (_e46 & 255u)), uvec4(i_24));
    vec4 m_6 = mix(vec4(0.0), vec4(((1.0 - f_21.x) * (1.0 - f_21.y)), (f_21.x * (1.0 - f_21.y)), ((1.0 - f_21.x) * f_21.y), (f_21.x * f_21.y)), own);
    float k_30 = (((m_6.x + m_6.y) + m_6.z) + m_6.w);
    if ((k_30 < 0.0001)) {
        return miss;
    }
    uint _e85 = md_at(b_40);
    uint _e88 = md_at((b_40 + 1u));
    uint _e91 = md_at((b_40 + VM_GW));
    uint _e96 = md_at(((b_40 + VM_GW) + 1u));
    vec4 land_4 = ((vec4(float((_e85 & 2047u)), float((_e88 & 2047u)), float((_e91 & 2047u)), float((_e96 & 2047u))) * 0.5) - vec4(512.0));
    vec4 p_38 = ((vec4(float(((_e85 >> 11u) & 2047u)), float(((_e88 >> 11u) & 2047u)), float(((_e91 >> 11u) & 2047u)), float(((_e96 >> 11u) & 2047u))) * 0.0007816317) - vec4(0.25));
    float _e143 = vm.Hb;
    return (dot((land_4 + (p_38 * _e143)), m_6) / k_30);
}

float vl_thk(vec2 xz_1) {
    float a_48 = (sin(((xz_1.x * 0.083) + (1.3 * sin((xz_1.y * 0.047))))) * sin(((xz_1.y * 0.071) - 0.9)));
    float b_41 = (sin((((xz_1.x * 0.19) - (xz_1.y * 0.13)) + 0.7)) * sin(((xz_1.y * 0.17) + (xz_1.x * 0.05))));
    return ((0.82 + (0.13 * a_48)) + (0.05 * b_41));
}

bool vm_in_plate(vec3 lp_1, vec2 cxz, float y0_, uint i_25, float th0_, bool lodged) {
    bool local_104 = false;
    vec2 xz_2 = (lp_1.xz + cxz);
    if (any(greaterThan(abs(xz_2), vec2(477.0)))) {
        return false;
    }
    vec2 jit_2 = (vec2(sin(((xz_2.y * 0.43) + (xz_2.x * 0.11))), sin(((xz_2.x * 0.47) - (xz_2.y * 0.13)))) * 0.8);
    uvec2 gc = uvec2(clamp(((((xz_2 + vec2(480.0)) / vec2(4.0)) + vec2(0.5)) + jit_2), vec2(0.0), vec2(240.0)));
    uint _e56 = md_at(((VM_W2_ + (gc.y * VM_GW)) + gc.x));
    if (((_e56 & 255u) != i_25)) {
        return false;
    }
    float y = (lp_1.y + y0_);
    float _e64 = vm_top(xz_2, i_25, -1000000.0);
    float _e65 = vl_thk(xz_2);
    float th_11 = (lodged ? (th0_ * _e65) : th0_);
    if ((y <= _e64)) {
        local_104 = (y >= (_e64 - th_11));
    } else {
        local_104 = false;
    }
    bool _e74 = local_104;
    return _e74;
}

VmPl vm_plates(vec3 o_14, vec3 rd_20, float tmax_5) {
    VmPl r_7 = VmPl(0.0, vec3(0.0), vec2(0.0), 0u, 0u, 0.0, 0.0, 0.0, false);
    float best_1 = 0.0;
    uint n_8 = 0u;
    bool local_105 = false;
    bool local_106 = false;
    float vis = 0.0;
    bool sink = false;
    bool local_107 = false;
    bool local_108 = false;
    bool local_109 = false;
    bool local_110 = false;
    vec3 c_26 = vec3(0.0);
    float keep_1 = 0.0;
    float eu = 0.0;
    bool local_111 = false;
    bool local_112 = false;
    vec3 lo_1 = vec3(0.0);
    vec3 ld = vec3(0.0);
    vec4 qe = vec4(0.0);
    int k_16 = 0;
    float a0_ = 0.0;
    float b0_1 = 0.0;
    int q_23 = 0;
    vec3 nn_1 = vec3(0.0);
    r_7.t = -1.0;
    r_7.vis = 1.0;
    float _e10 = vm.t;
    if ((_e10 <= VM_ERUPT)) {
        VmPl _e13 = r_7;
        return _e13;
    }
    best_1 = tmax_5;
    float _e17 = vm.t;
    bool tail_1 = (_e17 > VM_FLYEND);
    uint count_1 = (tail_1 ? VL_N : VM_FLY);
    bool loop_init_32 = true;
    while(true) {
        if (!loop_init_32) {
            uint _e638 = n_8;
            n_8 = (_e638 + 1u);
        }
        loop_init_32 = false;
        uint _e25 = n_8;
        if ((_e25 < count_1)) {
        } else {
            break;
        }
        {
            uint _e27 = n_8;
            uint _e29 = n_8;
            float _e35 = vm_w(((VL_BASE + (_e29 * VL_W)) + 12u));
            uint i_45 = (tail_1 ? uint(_e35) : _e27);
            uint _e40 = vm_only.w;
            if ((_e40 != 0u)) {
                uvec4 _e46 = vm_only;
                local_105 = all(notEqual(_e46, uvec4((i_45 + 1u))));
            } else {
                local_105 = false;
            }
            bool _e53 = local_105;
            if (_e53) {
                continue;
            }
            uint _e56 = md_at((VL_MAP + i_45));
            if (tail_1) {
                local_106 = (_e56 == 0u);
            } else {
                local_106 = false;
            }
            bool _e62 = local_106;
            if (_e62) {
                continue;
            }
            uint lb_6 = (VL_BASE + ((_e56 - 1u) * VL_W));
            uint b_42 = (VM_PLATE + (i_45 * VM_PW));
            float _e75 = vm_w((b_42 + 8u));
            float _e78 = vm.t;
            float a_49 = (_e78 - _e75);
            uint fb_2 = (VM_FLT + (i_45 * 4u));
            float _e86 = vm_w((fb_2 + 3u));
            float _e89 = vm_w((fb_2 + 2u));
            vis = 1.0;
            sink = (_e56 == 0u);
            if ((_e56 != 0u)) {
                float _e99 = vm_w((lb_6 + 7u));
                sink = (_e99 < 0.0);
                if ((_e99 > 0.0)) {
                    float _e108 = vm.t;
                    local_107 = (_e108 > _e99);
                } else {
                    local_107 = false;
                }
                bool _e111 = local_107;
                if (_e111) {
                    float _e114 = vm_w((lb_6 + 9u));
                    float _e117 = vm_w((lb_6 + 10u));
                    float _e120 = vm_w((lb_6 + 11u));
                    vec3 e_16 = (vec3(_e114, _e117, _e120) - o_14);
                    float _e125 = vm.t;
                    vis = ((dot(e_16, e_16) > 220900.0) ? 1.0 : (1.0 - clamp(((_e125 - _e99) / VL_FADE), 0.0, 1.0)));
                }
                float _e137 = vis;
                float _e142 = vm.t;
                vis = (_e137 * (1.0 - smoothstep(82.0, VL_END, _e142)));
                float _e147 = vis;
                if ((_e147 <= 0.0)) {
                    continue;
                }
            }
            if (!((a_49 <= 0.0))) {
                bool _e155 = sink;
                if (_e155) {
                    float _e160 = vm.t;
                    local_109 = (_e160 > (_e89 + (_e86 * 0.012)));
                } else {
                    local_109 = false;
                }
                bool _e166 = local_109;
                local_108 = _e166;
            } else {
                local_108 = true;
            }
            bool _e168 = local_108;
            if (_e168) {
                continue;
            }
            float _e171 = vm_w((b_42 + 9u));
            float _e174 = vm_w((b_42 + 11u));
            vec2 vxz = vec2(_e171, _e174);
            float keep0_ = (_e86 + 140.0);
            if ((_e56 == 0u)) {
                float _e180 = vm_w(b_42);
                float _e183 = vm_w((b_42 + 1u));
                float _e190 = vm.eh;
                vec2 pl0_1 = ((vec2(_e180, _e183) + (vxz * (min(a_49, (VM_BRK - _e75)) + _e190))) - o_14.xz);
                float cr_5 = ((pl0_1.x * rd_20.z) - (pl0_1.y * rd_20.x));
                if (((cr_5 * cr_5) > ((((_e86 * _e86) * 1.1) * dot(rd_20.xz, rd_20.xz)) + 1.0))) {
                    local_110 = (dot(pl0_1, pl0_1) > (keep0_ * keep0_));
                } else {
                    local_110 = false;
                }
                bool _e220 = local_110;
                if (_e220) {
                    continue;
                }
            }
            float _e221 = vm_w(b_42);
            float _e224 = vm_w((b_42 + 2u));
            float _e227 = vm_w((b_42 + 3u));
            float _e230 = vm.Hb;
            float _e235 = vm_w((b_42 + 1u));
            vec3 rest_3 = vec3(_e221, (_e224 + (_e227 * _e230)), _e235);
            float _e239 = vm.t;
            float _e242 = vm.t;
            float te_3 = ((_e56 != 0u) ? min(_e242, _e89) : _e239);
            float _e250 = vm_w((b_42 + 10u));
            float _e253 = vm_w(fb_2);
            float _e256 = vm_w((fb_2 + 1u));
            float _e257 = vm_eh(te_3);
            vec3 _e258 = vm_flown(rest_3, vec3(vxz.x, _e250, vxz.y), _e75, _e253, _e256, te_3, _e257);
            c_26 = _e258;
            keep_1 = keep0_;
            eu = 0.0;
            if ((_e56 != 0u)) {
                float _e265 = vl_u(lb_6, te_3);
                eu = _e265;
                vec3 _e266 = c_26;
                float _e267 = eu;
                vec3 _e268 = vl_add(lb_6, _e267);
                c_26 = (_e266 + _e268);
                float _e270 = eu;
                float _e274 = eu;
                keep_1 = ((keep0_ * (1.0 - _e270)) * (1.0 - _e274));
                bool _e278 = sink;
                if (_e278) {
                    float _e283 = vm.t;
                    local_111 = (_e283 > _e89);
                } else {
                    local_111 = false;
                }
                bool _e286 = local_111;
                if (_e286) {
                    vec3 _e287 = c_26;
                    float _e290 = vm_w((lb_6 + 13u));
                    float _e295 = vm_w((lb_6 + 14u));
                    float _e304 = vm.t;
                    c_26 = (_e287 + ((vec3((0.35 * _e290), -1.0, (0.35 * _e295)) * 130.0) * (_e304 - _e89)));
                }
            }
            vec3 _e308 = c_26;
            float _e309 = keep_1;
            vec3 _e310 = vm_clear(_e308, o_14, _e309);
            c_26 = _e310;
            vec3 _e311 = c_26;
            vec3 oc_1 = (_e311 - o_14);
            float tc_3 = dot(oc_1, rd_20);
            float dd_5 = (dot(oc_1, oc_1) - (tc_3 * tc_3));
            if (!((dd_5 > ((_e86 * _e86) * 1.1)))) {
                local_112 = ((tc_3 + _e86) < 0.0);
            } else {
                local_112 = true;
            }
            bool _e328 = local_112;
            if (_e328) {
                continue;
            }
            float _e331 = vm_w((b_42 + 12u));
            float _e334 = vm_w((b_42 + 13u));
            vec3 ax_5 = vec3(_e331, 0.0, _e334);
            float _e339 = vm_w((b_42 + 14u));
            float ang_9 = (-(_e339) * a_49);
            float cs_1 = cos(ang_9);
            float sn_1 = sin(ang_9);
            vec3 _e344 = c_26;
            vec3 _e346 = vm_rot((o_14 - _e344), ax_5, cs_1, sn_1);
            lo_1 = _e346;
            vec3 _e348 = vm_rot(rd_20, ax_5, cs_1, sn_1);
            ld = _e348;
            qe = vec4(0.0, 0.0, 0.0, 1.0);
            if ((_e56 != 0u)) {
                float _e360 = vm_w((b_42 + 14u));
                float hf_1 = ((0.5 * _e360) * (te_3 - _e75));
                float _e369 = vm_w(lb_6);
                float _e372 = vm_w((lb_6 + 1u));
                float _e375 = vm_w((lb_6 + 2u));
                float _e378 = vm_w((lb_6 + 3u));
                float _e380 = eu;
                vec4 _e384 = vl_slerp(vec4((ax_5 * sin(hf_1)), cos(hf_1)), vec4(_e369, _e372, _e375, _e378), smoothstep(0.0, 1.0, _e380));
                qe = _e384;
                vec4 _e385 = qe;
                float _e389 = qe.w;
                vec4 inv_3 = vec4(-(_e385.xyz), _e389);
                vec3 _e391 = c_26;
                vec3 _e393 = vl_rot(inv_3, (o_14 - _e391));
                lo_1 = _e393;
                vec3 _e394 = vl_rot(inv_3, rd_20);
                ld = _e394;
            }
            uint sb_4 = (VM_SLAB + (i_45 * 4u));
            float _e399 = vm_w(sb_4);
            float _e403 = vm_w((sb_4 + 1u));
            vec3 n_24 = vec3(-(_e399), 1.0, -(_e403));
            vec3 _e407 = ld;
            float dn_2 = dot(n_24, _e407);
            if ((abs(dn_2) < 1e-5)) {
                continue;
            }
            float _e414 = vm_w((b_42 + 7u));
            float _e417 = vm_w((sb_4 + 2u));
            float lt = (_e417 - _e414);
            float _e421 = vm_w((sb_4 + 3u));
            vec3 _e422 = lo_1;
            float t0_6 = ((_e421 - dot(n_24, _e422)) / dn_2);
            vec3 _e426 = lo_1;
            float t1_3 = ((lt - dot(n_24, _e426)) / dn_2);
            float ch = sqrt(max((((_e86 * _e86) * 1.1) - dd_5), 0.0));
            float ta_5 = max(max(min(t0_6, t1_3), (tc_3 - ch)), 0.0);
            float _e445 = best_1;
            float tb_6 = min(min(max(t0_6, t1_3), (tc_3 + ch)), _e445);
            if ((ta_5 >= tb_6)) {
                continue;
            }
            float _e448 = vm_w(b_42);
            float _e451 = vm_w((b_42 + 1u));
            vec2 cxz_1 = vec2(_e448, _e451);
            float _e455 = vs.fine;
            float fine_2 = max(_e455, 1.0);
            float _e464 = _group_0_binding_4_fs.view_params.w;
            float _e469 = _group_0_binding_4_fs.resolution.y;
            int looks = (2 + int(min(((tb_6 - ta_5) / max((2.5 * fine_2), ((ta_5 * _e464) / _e469))), ((fine_2 < 1.5) ? 60.0 : 44.0))));
            float dtl = ((tb_6 - ta_5) / float(looks));
            k_16 = 0;
            bool loop_init_33 = true;
            while(true) {
                if (!loop_init_33) {
                    int _e635 = k_16;
                    k_16 = (_e635 + 1);
                }
                loop_init_33 = false;
                int _e487 = k_16;
                if ((_e487 < looks)) {
                } else {
                    break;
                }
                {
                    int _e489 = k_16;
                    float t_27 = (ta_5 + (dtl * (float(_e489) + 0.1)));
                    vec3 _e495 = lo_1;
                    vec3 _e496 = ld;
                    bool _e502 = vm_in_plate((_e495 + (_e496 * t_27)), cxz_1, rest_3.y, i_45, _e414, (_e56 != 0u));
                    if (!(_e502)) {
                        continue;
                    }
                    a0_ = (t_27 - dtl);
                    b0_1 = t_27;
                    if ((fine_2 > 1.5)) {
                        best_1 = t_27;
                        r_7.t = t_27;
                        r_7.i = i_45;
                        float _e512 = vis;
                        r_7.vis = _e512;
                        r_7.lodged = (_e56 != 0u);
                        break;
                    }
                    q_23 = 0;
                    bool loop_init_34 = true;
                    while(true) {
                        if (!loop_init_34) {
                            int _e534 = q_23;
                            q_23 = (_e534 + 1);
                        }
                        loop_init_34 = false;
                        int _e518 = q_23;
                        if ((_e518 < 4)) {
                        } else {
                            break;
                        }
                        {
                            float _e521 = a0_;
                            float _e522 = b0_1;
                            float m_7 = (0.5 * (_e521 + _e522));
                            vec3 _e526 = lo_1;
                            vec3 _e527 = ld;
                            bool _e533 = vm_in_plate((_e526 + (_e527 * m_7)), cxz_1, rest_3.y, i_45, _e414, (_e56 != 0u));
                            if (_e533) {
                                b0_1 = m_7;
                            } else {
                                a0_ = m_7;
                            }
                        }
                    }
                    vec3 _e537 = lo_1;
                    vec3 _e538 = ld;
                    float _e539 = b0_1;
                    vec3 lp_2 = (_e537 + (_e538 * _e539));
                    vec2 xz_3 = (lp_2.xz + cxz_1);
                    float _e545 = vm_top(xz_3, i_45, 0.0);
                    float dep_1 = (_e545 - (lp_2.y + rest_3.y));
                    float _e550 = b0_1;
                    best_1 = _e550;
                    float _e552 = b0_1;
                    r_7.t = _e552;
                    r_7.rest = xz_3;
                    r_7.kind = ((dep_1 < 3.4) ? 0u : 1u);
                    r_7.i = i_45;
                    float _e562 = vis;
                    r_7.vis = _e562;
                    r_7.lodged = (_e56 != 0u);
                    r_7.dep = clamp((dep_1 / _e414), 0.0, 1.0);
                    r_7.y = (lp_2.y + rest_3.y);
                    float _e574 = ld.x;
                    float _e577 = ld.z;
                    float _e588 = r_7.dep;
                    nn_1 = ((_e588 > 0.8) ? -(normalize(n_24)) : normalize((vec3(-(_e574), 0.0, -(_e577)) + vec3(0.0001))));
                    uint _e594 = r_7.kind;
                    if ((_e594 == 0u)) {
                        float _e601 = vm_top((xz_3 - vec2(4.0, 0.0)), i_45, _e545);
                        float _e605 = vm_top((xz_3 + vec2(4.0, 0.0)), i_45, _e545);
                        float _e613 = vm_top((xz_3 - vec2(0.0, 4.0)), i_45, _e545);
                        float _e617 = vm_top((xz_3 + vec2(0.0, 4.0)), i_45, _e545);
                        nn_1 = normalize(vec3(((_e601 - _e605) / (2.0 * 4.0)), 1.0, ((_e613 - _e617) / (2.0 * 4.0))));
                    }
                    vec3 _e626 = nn_1;
                    vec3 _e628 = vm_rot(_e626, ax_5, cs_1, -(sn_1));
                    vec4 _e629 = qe;
                    vec3 _e630 = nn_1;
                    vec3 _e631 = vl_rot(_e629, _e630);
                    r_7.n = ((_e56 != 0u) ? _e631 : _e628);
                    break;
                }
            }
        }
    }
    VmPl _e641 = r_7;
    return _e641;
}

void vm_look(vec3 o_15, vec3 rd_21, float lim) {
    bool _e4 = vm_lkd;
    if (_e4) {
        return;
    }
    vm_lkd = true;
    float _e9 = vm.t;
    if ((_e9 > VM_FLYEND)) {
        vm_lsh.t = -1.0;
    } else {
        VmSh _e16 = vm_shards(o_15, rd_21, lim);
        vm_lsh = _e16;
    }
    float _e20 = vm_lsh.t;
    float _e23 = vm_lsh.t;
    VmPl _e27 = vm_plates(o_15, rd_21, ((_e23 > 0.0) ? _e20 : lim));
    vm_lpl = _e27;
    return;
}

vec3 vm_565_(uint c_27) {
    return vec3((float(((c_27 >> 11u) & 31u)) / 31.0), (float(((c_27 >> 5u) & 63u)) / 63.0), (float((c_27 & 31u)) / 31.0));
}

VmC vm_cols(vec2 rest_2) {
    VmC o_16 = VmC(vec3(0.0), vec3(0.0), 0u);
    vec2 g_17 = clamp(((rest_2 + vec2(480.0)) / vec2(4.0)), vec2(0.0), vec2(239.999));
    vec2 c_56 = floor(g_17);
    vec2 f_22 = (g_17 - c_56);
    uint b_43 = ((uint(c_56.y) * VM_GW) + uint(c_56.x));
    uint _e23 = md_at((VM_W1_ + b_43));
    uint _e28 = md_at(((VM_W1_ + b_43) + 1u));
    uint _e33 = md_at(((VM_W1_ + b_43) + VM_GW));
    uint _e40 = md_at((((VM_W1_ + b_43) + VM_GW) + 1u));
    uint w_23[4] = uint[4](_e23, _e28, _e33, _e40);
    vec3 _e44 = vm_565_(w_23[0]);
    vec3 _e46 = vm_565_(w_23[1]);
    vec3 tx0_ = mix(_e44, _e46, f_22.x);
    vec3 _e50 = vm_565_(w_23[2]);
    vec3 _e52 = vm_565_(w_23[3]);
    vec3 tx1_ = mix(_e50, _e52, f_22.x);
    o_16.top = mix(tx0_, tx1_, f_22.y);
    vec3 _e62 = vm_565_((w_23[0] >> 16u));
    vec3 _e66 = vm_565_((w_23[1] >> 16u));
    vec3 _e72 = vm_565_((w_23[2] >> 16u));
    vec3 _e76 = vm_565_((w_23[3] >> 16u));
    o_16.under = mix(mix(_e62, _e66, f_22.x), mix(_e72, _e76, f_22.x), f_22.y);
    uvec2 n_25 = uvec2(floor((g_17 + vec2(0.5))));
    uint _e94 = md_at(((VM_W2_ + (n_25.y * VM_GW)) + n_25.x));
    o_16.w2_ = _e94;
    VmC _e95 = o_16;
    return _e95;
}

vec3 vm_lin(vec3 c_28) {
    return ((c_28 * c_28) * (vec3(0.2) + (0.8 * c_28)));
}

vec3 vm_firelit(vec3 p_24, vec3 n_9) {
    float _e6 = vm.ylo;
    vec3 f_23 = vec3(-(p_24.x), ((_e6 + 90.0) - p_24.y), -(p_24.z));
    float d2_1 = dot(f_23, f_23);
    float _e23 = vm.t;
    float k_31 = ((1.0 / (1.0 + (d2_1 / 270400.0))) * (1.0 - (0.75 * smoothstep(23.0, 34.0, _e23))));
    return ((vec3(1.7, 0.5, 0.08) * clamp((((dot(n_9, f_23) / sqrt(d2_1)) * 0.8) + 0.2), 0.0, 1.0)) * k_31);
}

vec3 vm_ramp(float h_3) {
    float u_30 = max(h_3, 0.0);
    return (((vec3(3.2, 0.5, 0.05) * u_30) * u_30) + ((vec3(7.0, 3.6, 0.7) * pow((clamp((u_30 - 0.6), 0.0, 1.0) / 0.4), 2.0)) * u_30));
}

vec3 vm_shade_plate(vec3 C_9, vec3 rd_22, VmPl h_4, VcLight l_8) {
    vec3 alb_2 = vec3(0.0);
    vec3 p_39 = ((rd_22 * h_4.t) - C_9);
    VmC _e8 = vm_cols(h_4.rest);
    float nl_1 = clamp(dot(h_4.n, l_8.L), 0.0, 1.0);
    float dl = (0.14 + (0.86 * l_8.day));
    float _e21 = gnoise2_((h_4.rest * 0.2));
    if ((h_4.kind == 0u)) {
        float slope_1 = (sqrt(max((1.0 - (h_4.n.y * h_4.n.y)), 0.0)) / max(h_4.n.y, 0.15));
        float _e47 = gnoise2_(((h_4.rest * 0.11) + vec2(3.1, 1.7)));
        float _e51 = gnoise2_((h_4.rest * 0.37));
        float tear = ((slope_1 + (0.7 * (_e47 - 0.5))) + (0.35 * (_e51 - 0.5)));
        float by = (h_4.y + (6.0 * _e47));
        vec3 rock_1 = mix(vec3(0.05, 0.047, 0.046), vec3(0.135, 0.122, 0.108), (0.5 + (0.3 * sin((by * 0.41)))));
        vec3 _e83 = vm_lin(_e8.top);
        vec3 _e85 = vm_lin(_e8.under);
        alb_2 = mix(_e83, (_e85 * 0.8), smoothstep(0.95, 1.25, tear));
        if ((((_e8.w2_ >> 24u) & 7u) == 2u)) {
            alb_2 = (vec3(0.05, 0.045, 0.04) * (0.7 + (0.8 * _e51)));
        }
        vec3 _e109 = alb_2;
        alb_2 = mix(_e109, rock_1, smoothstep(1.25, 1.75, tear));
        vec3 _e114 = alb_2;
        alb_2 = mix(_e114, vec3(0.105, 0.09, 0.08), (0.5 * (0.6 + (0.8 * _e51))));
        float d2_2 = (float(((_e8.w2_ >> 8u) & 255u)) / 8.0);
        float _e141 = vm_w(((VM_FLT + (h_4.i * 4u)) + 2u));
        float _e151 = vm_w(((VM_FLT + (h_4.i * 4u)) + 2u));
        float _e156 = vm.t;
        float burnt = (h_4.lodged ? (0.88 * (1.0 - smoothstep((_e141 - 7.0), (_e151 - 1.0), _e156))) : 0.88);
        vec3 _e165 = alb_2;
        float _e180 = vm.t;
        alb_2 = mix(_e165, (vec3(0.03, 0.026, 0.023) * (0.3 + (((3.0 * _e51) * _e51) * _e47))), (burnt * smoothstep(VM_GONE, 21.0, _e180)));
        vec3 _e185 = alb_2;
        vec3 _e192 = alb_2;
        vec3 _e194 = vm_firelit(p_39, h_4.n);
        return mix((((_e185 * dl) * (0.4 + (0.9 * nl_1))) + (_e192 * _e194)), vec3(0.012), (0.8 * (1.0 - smoothstep(0.3, 1.4, d2_2))));
    }
    float _e218 = gnoise2_(vec2((dot(h_4.rest, vec2(0.6, 0.8)) * 0.09), (h_4.dep * 2.2)));
    float _e226 = gnoise2_(((h_4.rest * 0.07) + vec2(1.0, 4.0)));
    float _e242 = gnoise2_(((h_4.rest * 0.019) + vec2(9.0, 2.0)));
    float vein_1 = ((1.0 - smoothstep(0.0, 0.07, abs((_e226 - 0.5)))) * smoothstep(0.36, 0.56, _e242));
    float _e258 = vm.t;
    float _e267 = vm.t;
    float hot_5 = ((smoothstep(0.62, 1.05, (h_4.dep + (0.7 * (_e218 - 0.5)))) * mix(1.0, vein_1, smoothstep(18.9, 19.6, _e258))) * exp((-(max((_e267 - VM_GONE), 0.0)) / 2.2)));
    float _e280 = gnoise2_((h_4.rest * 0.31));
    float _e288 = gnoise2_(((h_4.rest * 0.31) + vec2(5.2, 1.3)));
    vec3 nb_1 = normalize((h_4.n + (0.9 * (vec3(_e280, (0.5 * (_e280 + _e288)), _e288) - vec3(0.5)))));
    float _e308 = gnoise2_(((h_4.rest * 0.045) + vec2(2.0, 8.0)));
    vec3 raw0_ = mix(vec3(0.011, 0.0105, 0.011), vec3(0.068, 0.06, 0.053), ((_e218 * _e218) * (0.45 + _e308)));
    vec3 raw = (h_4.lodged ? mix(mix(vec3(0.16, 0.105, 0.07), vec3(0.12, 0.115, 0.11), smoothstep(0.1, 0.22, h_4.dep)), (raw0_ * 1.4), smoothstep(0.5, 0.8, (h_4.dep + (0.2 * (_e218 - 0.5))))) : raw0_);
    float fill = (0.2 + (0.32 * clamp((0.5 + (0.5 * nb_1.y)), 0.0, 1.0)));
    vec3 _e368 = vm_firelit(p_39, nb_1);
    vec3 _e374 = vm_ramp((0.6 * hot_5));
    return ((raw * (vec3((dl * (fill + ((1.05 * clamp(dot(nb_1, l_8.L), 0.0, 1.0)) * l_8.sun_up)))) + _e368)) + _e374);
}

float vm_heat(float r_8) {
    float u_31 = (r_8 / VM_RAD);
    float _e7 = vm.t;
    float _e17 = vm.t;
    float hush = ((1.0 - (0.45 * smoothstep(VM_HUSH, 17.5, _e7))) + (2.0 * smoothstep(17.95, 18.08, _e17)));
    float _e34 = vm.t;
    return ((smoothstep((10.0 + ((6.2 * u_31) * u_31)), (13.0 + ((6.0 * u_31) * u_31)), _e34) * (0.25 + (0.75 * smoothstep(1.05, 0.25, u_31)))) * hush);
}

vec3 vm_shade_shard(vec3 C_10, vec3 rd_23, VmSh h_5, VcLight l_9) {
    vec3 alb_3 = vec3(0.0);
    vec3 c_29 = vec3(0.0);
    vec3 p_40 = ((rd_23 * h_5.t) - C_10);
    uint b_44 = (VM_SHARD + (h_5.i * VM_SW));
    float _e14 = vm_height(p_40.xz);
    bool _e18 = vm.on;
    float up_3 = (_e18 ? (p_40.y - _e14) : 1000.0);
    float f_24 = float(h_5.face);
    float ac_1 = dot(h_5.lp.xz, vec2(0.7, -0.7));
    float _e39 = gnoise2_(vec2(((ac_1 * 0.9) + (f_24 * 7.0)), (h_5.lp.y * 0.05)));
    float _e50 = gnoise2_(vec2(((ac_1 * 0.13) + (f_24 * 7.0)), (h_5.lp.y * 0.014)));
    float _e54 = vs.px;
    float _e67 = gnoise2_(((h_5.lp.xz * 0.16) + vec2(f_24, 2.0)));
    float st_5 = ((h_5.face == 6u) ? _e67 : mix(_e39, _e50, smoothstep(0.7, 2.2, (h_5.t * _e54))));
    alb_3 = mix(vec3(0.018, 0.017, 0.019), vec3(0.095, 0.086, 0.08), (st_5 * st_5));
    if ((h_5.face == 5u)) {
        float _e86 = vm_w(b_44);
        float _e89 = vm_w((b_44 + 1u));
        VmC _e91 = vm_cols(vec2(_e86, _e89));
        vec3 _e93 = vm_lin(_e91.top);
        alb_3 = mix(_e93, vec3(0.07, 0.06, 0.05), 0.4);
    }
    vec3 _e100 = alb_3;
    float _e111 = vm.t;
    alb_3 = mix(_e100, (vec3(0.03, 0.026, 0.024) * (0.5 + st_5)), (0.85 * smoothstep(VM_GONE, 21.0, _e111)));
    float dl_1 = (0.14 + (0.86 * l_9.day));
    float nl_2 = clamp(dot(h_5.n, l_9.L), 0.0, 1.0);
    vec3 _e126 = alb_3;
    c_29 = (((_e126 * dl_1) * (0.42 + ((1.5 * nl_2) * l_9.sun_up))) * mix(vec3(1.0), (l_9.sunc * 0.75), (0.35 * l_9.sun_up)));
    float _e148 = vm_heat(length(p_40.xz));
    float heat = clamp((_e148 + 0.35), 0.0, 1.0);
    vec3 _e152 = c_29;
    vec3 _e153 = alb_3;
    c_29 = (_e152 + (((_e153 * vec3(9.0, 1.7, 0.2)) * exp((-(max(up_3, 0.0)) / 18.0))) * heat));
    vec3 _e168 = c_29;
    vec3 _e178 = vm_ramp(((0.55 * exp((-(max(up_3, 0.0)) / 7.0))) * heat));
    c_29 = (_e168 + _e178);
    if ((h_5.face == 6u)) {
        vec2 q_44 = (h_5.lp.xz + vec2((float(h_5.i) * 37.0), 9.0));
        float _e194 = gnoise2_((q_44 * 0.07));
        float _e205 = gnoise2_((q_44 * 0.03));
        float vein_2 = ((1.0 - smoothstep(0.0, 0.07, abs((_e194 - 0.5)))) * smoothstep(0.36, 0.56, _e205));
        vec3 _e210 = c_29;
        float _e216 = vm.t;
        float _e225 = vm.t;
        vec3 _e235 = vm_ramp(((0.6 * mix(smoothstep(0.3, 0.7, st_5), vein_2, smoothstep(18.9, 19.6, _e216))) * exp((-(max((_e225 - VM_GONE), 0.0)) / 2.2))));
        c_29 = (_e210 + _e235);
    }
    vec3 _e237 = c_29;
    vec3 _e238 = alb_3;
    vec3 _e240 = vm_firelit(p_40, h_5.n);
    return (_e237 + (_e238 * _e240));
}

vec3 vm_fire(float h_6) {
    float u_32 = clamp(h_6, 0.0, 1.0);
    return (mix(vec3(0.9, 0.12, 0.012), mix(vec3(5.5, 1.5, 0.16), vec3(12.0, 8.0, 3.4), smoothstep(0.55, 1.0, u_32)), smoothstep(0.1, 0.6, u_32)) * (0.4 + (0.6 * smoothstep(0.0, 0.3, h_6))));
}

vec3 vm_hair(vec3 c_30, float d_9, float r_9, float pw_1) {
    float _e7 = vm.t;
    float w_24 = (0.5 + (1.2 * smoothstep(VC_CRACK, 10.0, _e7)));
    float ww_1 = max(w_24, (pw_1 * 0.7));
    float _e19 = vm.front;
    float reach = clamp(((_e19 - (r_9 * 1.0)) / 30.0), 0.0, 1.0);
    float line = (((1.0 - smoothstep((0.35 * ww_1), ww_1, d_9)) * reach) * min((w_24 / ww_1), 1.0));
    float _e39 = vm.t;
    float hot_6 = (0.6 + (0.4 * smoothstep(VC_CRACK, 12.0, _e39)));
    return (mix(c_30, vec3(0.02, 0.016, 0.014), (line * 0.9)) + ((((vec3(0.9, 0.14, 0.02) * line) * line) * hot_6) * 0.3));
}

vec3 vm_shade(vec3 C_11, vec3 rd_24, float t_12, VcLight l_10, vec2 cam_uv) {
    vec3 rock = vec3(0.0);
    vec3 alb_4 = vec3(0.0);
    float shadow = 1.0;
    float s_16 = 12.0;
    int i_26 = 0;
    vec3 c_31 = vec3(0.0);
    bool local_113 = false;
    bool local_114 = false;
    bool local_115 = false;
    vec3 p_41 = ((rd_24 * t_12) - C_11);
    float r2_6 = dot(p_41.xz, p_41.xz);
    float r_23 = sqrt(r2_6);
    vec2 _e12 = vm_rest(p_41.xz);
    float rr_3 = length(_e12);
    vec3 _e14 = vm_fetch(_e12);
    VmC _e15 = vm_cols(_e12);
    float _e18 = vs.px;
    float pw_4 = (t_12 * _e18);
    if ((_e14.y < -1.0)) {
        float _e27 = vm.t;
        float _e33 = gnoise2_(((_e12 * 0.045) + vec2(0.0, (_e27 * 3.0))));
        float _e36 = gnoise2_((_e12 * 0.17));
        float hn = (_e33 + (0.5 * _e36));
        vec3 _e44 = vm_fire((0.15 + (0.58 * hn)));
        return _e44;
    }
    float e_17 = max(3.0, (pw_4 * 1.5));
    float hc_3 = (_e14.x + _e14.y);
    float _e56 = vm_height((p_41.xz + vec2(e_17, 0.0)));
    float _e61 = vm_height((p_41.xz - vec2(e_17, 0.0)));
    float gx = ((_e56 - _e61) / (2.0 * e_17));
    float _e70 = vm_height((p_41.xz + vec2(0.0, e_17)));
    float _e75 = vm_height((p_41.xz - vec2(0.0, e_17)));
    float gz = ((_e70 - _e75) / (2.0 * e_17));
    float slope_2 = length(vec2(gx, gz));
    float _e88 = gnoise2_(((_e12 * 0.11) + vec2(3.1, 1.7)));
    float _e91 = gnoise2_((_e12 * 0.37));
    float grain = (1.0 - smoothstep(0.5, 3.0, pw_4));
    float rough = ((0.16 + (0.5 * smoothstep(0.5, 1.4, slope_2))) * (0.5 + (0.5 * grain)));
    float _e120 = gnoise2_(((_e12 * 0.8) + vec2((p_41.y * 0.2), (-(p_41.y) * 0.1))));
    float b1_2 = (_e120 - 0.5);
    float _e132 = gnoise2_(((_e12.yx * 0.8) + vec2(9.0, (p_41.y * 0.2))));
    float b2_3 = (_e132 - 0.5);
    vec3 n_26 = normalize(vec3((-(gx) + (rough * b1_2)), 1.0, (-(gz) + (rough * b2_3))));
    float _e144 = vm_crack_w(r2_6);
    float _e146 = vm_cutv(_e14.z, _e144);
    float lifted_1 = smoothstep(1.0, 16.0, _e14.y);
    float depth_4 = max((hc_3 - p_41.y), 0.0);
    vec3 _e156 = vm_lin(_e15.top);
    vec3 _e158 = vm_lin(_e15.under);
    float plate = float((_e15.w2_ & 255u));
    vec2 dip = (vec2(sin((plate * 1.7)), cos((plate * 2.3))) * 0.22);
    float by_1 = ((p_41.y + dot(_e12, dip)) + (6.0 * _e88));
    float band = (((0.5 + (0.2 * sin(((by_1 * 0.41) + (3.0 * sin((by_1 * 0.09))))))) + (0.16 * sin((by_1 * 1.31)))) + (0.14 * (b1_2 + b2_3)));
    rock = mix(vec3(0.05, 0.047, 0.046), vec3(0.135, 0.122, 0.108), band);
    vec3 _e211 = rock;
    rock = mix(_e211, vec3(0.02, 0.019, 0.021), smoothstep(18.0, 70.0, depth_4));
    float _e222 = vm.H;
    float _e233 = vm.H;
    float gone = ((0.75 * smoothstep(0.1, 0.75, (_e222 / VM_H))) * smoothstep(0.1, 0.5, (_e14.y / max(_e233, 1.0))));
    float _e248 = gnoise2_(((_e12 * 0.03) + vec2(7.0, 2.0)));
    float tear_1 = (((((slope_2 + gone) + (0.8 * (_e248 - 0.5))) + (0.7 * (_e88 - 0.5))) + (0.35 * (_e91 - 0.5))) + (0.5 * _e146));
    float s1_2 = (smoothstep(0.95, 1.25, tear_1) * lifted_1);
    float s2_1 = (smoothstep(1.25, 1.75, tear_1) * lifted_1);
    alb_4 = mix(_e156, (_e158 * 0.8), s1_2);
    vec3 _e279 = alb_4;
    vec3 _e280 = rock;
    alb_4 = mix(_e279, _e280, s2_1);
    uint kind_1 = ((_e15.w2_ >> 24u) & 7u);
    if ((kind_1 == 2u)) {
        vec3 _e289 = alb_4;
        alb_4 = mix(_e289, (vec3(0.05, 0.045, 0.04) * (0.7 + (0.8 * _e91))), (smoothstep(0.1, 0.45, slope_2) * smoothstep(3.0, 16.0, _e14.y)));
    }
    vec3 _e308 = alb_4;
    float _e316 = vm.H;
    float _e324 = vm.H;
    alb_4 = mix(_e308, vec3(0.105, 0.09, 0.08), (((0.55 * smoothstep(70.0, VM_H, _e316)) * smoothstep(0.1, 0.6, (_e14.y / max(_e324, 1.0)))) * (0.6 + (0.8 * _e91))));
    if ((l_10.sun_up > 0.0)) {
        bool loop_init_35 = true;
        while(true) {
            if (!loop_init_35) {
                int _e377 = i_26;
                i_26 = (_e377 + 1);
            }
            loop_init_35 = false;
            int _e347 = i_26;
            if ((_e347 < 5)) {
            } else {
                break;
            }
            {
                float _e351 = s_16;
                vec3 q_45 = (p_41 + (l_10.L * _e351));
                float _e357 = vm.yhi;
                if ((q_45.y > _e357)) {
                    break;
                }
                float _e359 = shadow;
                float _e362 = vm_height(q_45.xz);
                float _e364 = s_16;
                shadow = min(_e359, clamp((0.5 + ((q_45.y - _e362) / ((0.22 * _e364) + 1.0))), 0.0, 1.0));
                float _e374 = s_16;
                s_16 = (_e374 * 2.0);
            }
        }
    }
    float _e385 = vm_height((p_41.xz + vec2(15.0, 0.0)));
    float _e390 = vm_height((p_41.xz - vec2(15.0, 0.0)));
    float _e396 = vm_height((p_41.xz + vec2(0.0, 15.0)));
    float _e402 = vm_height((p_41.xz - vec2(0.0, 15.0)));
    float cav = ((0.25 * (((_e385 + _e390) + _e396) + _e402)) - p_41.y);
    float ao_1 = (1.0 - (0.75 * smoothstep(0.0, 22.0, cav)));
    float dl_2 = (0.14 + (0.86 * l_10.day));
    float flat_lit = clamp(l_10.L.y, 0.0, 1.0);
    float nl_3 = clamp(dot(n_26, l_10.L), 0.0, 1.0);
    float _e431 = shadow;
    float lit_4 = ((((0.5 + ((((0.92 * (nl_3 - flat_lit)) + 0.5) * _e431) * l_10.sun_up)) + (0.5 * (1.0 - l_10.sun_up))) * ao_1) * mix(0.72, 1.0, n_26.y));
    vec3 _e449 = alb_4;
    c_31 = (((_e449 * lit_4) * dl_2) * mix(vec3(1.0), (l_10.sunc * 0.75), (0.35 * l_10.sun_up)));
    float same = (1.0 - smoothstep(5.0, 15.0, _e14.y));
    if ((same > 0.0)) {
        vec3 W_1 = (C_11 + vec3(_e12.x, _e14.x, _e12.y));
        vec3 _e476 = project_rel(W_1);
        if ((_e476.z > 0.0)) {
            local_113 = all(greaterThan(_e476.xy, vec2(0.001)));
        } else {
            local_113 = false;
        }
        bool _e488 = local_113;
        if (_e488) {
            local_114 = all(lessThan(_e476.xy, vec2(0.999)));
        } else {
            local_114 = false;
        }
        bool _e497 = local_114;
        if (_e497) {
            float _e499 = depth_at(_e476.xy);
            float lw = length(W_1);
            bool _e501 = is_sky(_e499);
            if (!(_e501)) {
                vec3 _e506 = world_offset(_e476.xy, _e499);
                local_115 = (abs((length(_e506) - lw)) < (3.0 + (0.012 * lw)));
            } else {
                local_115 = false;
            }
            bool _e516 = local_115;
            if (_e516) {
                vec4 _e521 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e476.xy), 0.0);
                vec3 _e523 = srgb_to_linear(_e521.xyz);
                vec3 _e524 = c_31;
                c_31 = mix(_e524, (_e523 * clamp((0.45 + lit_4), 0.0, 1.0)), same);
            }
        }
    }
    float _e530 = vm_heat(rr_3);
    if ((_e530 > 0.0)) {
        float _e535 = vm.cd;
        float dd_6 = clamp((depth_4 / (8.0 + (0.5 * _e535))), 0.0, 1.0);
        float _e544 = vm.t;
        float flick = (0.82 + (0.18 * sin((((_e544 * 7.0) + (plate * 2.0)) + (_e88 * 9.0)))));
        float cr_6 = ((_e146 * _e530) * flick);
        vec3 _e560 = c_31;
        float _e574 = vm.t;
        vec3 _e580 = vm_ramp(((((0.14 + (0.62 * dd_6)) + (0.2 * (_e91 - 0.5))) + (0.5 * smoothstep(17.95, 18.08, _e574))) * cr_6));
        c_31 = (_e560 + _e580);
        vec3 _e582 = c_31;
        vec3 _e583 = alb_4;
        c_31 = (_e582 + ((((min(_e583, vec3(0.2)) * vec3(1.6, 0.26, 0.04)) * _e530) * exp((-(max((_e14.z - _e144), 0.0)) / 2.4))) * (1.0 - _e146)));
    }
    vec3 _e606 = c_31;
    vec3 _e608 = vm_hair(_e606, _e14.z, rr_3, pw_4);
    c_31 = _e608;
    float d2_3 = (float(((_e15.w2_ >> 8u) & 255u)) / 8.0);
    if ((lifted_1 > 0.0)) {
        float _e621 = vm.open;
        float ww_2 = max((0.5 + (1.1 * _e621)), (pw_4 * 0.7));
        float _e637 = vm.t;
        float _e644 = vm.open;
        float brk = ((((1.0 - smoothstep((0.3 * ww_2), ww_2, d2_3)) * lifted_1) * smoothstep(9.0, 14.0, _e637)) * min(((0.5 + (1.1 * _e644)) / ww_2), 1.0));
        vec3 _e653 = c_31;
        c_31 = mix(_e653, vec3(0.012), (brk * 0.85));
        vec3 _e659 = c_31;
        float _e664 = vm.t;
        vec3 _e669 = vm_ramp(((0.62 * _e530) * smoothstep(13.0, 16.5, _e664)));
        c_31 = (_e659 + (_e669 * brk));
    }
    vec3 _e672 = c_31;
    return _e672;
}

VmHit vm_surface(vec3 C_12, vec3 rd_25, float scene_len_1, vec3 col_3, uint stage, VcLight l_11, vec2 uv_5, bool sky_2) {
    VmHit o_17 = VmHit(vec3(0.0), 0.0, 0.0);
    bool local_116 = false;
    bool local_117 = false;
    float t_13 = 0.0;
    bool local_118 = false;
    bool local_119 = false;
    bool local_120 = false;
    bool local_121 = false;
    bool local_122 = false;
    o_17.c = col_3;
    o_17.t = -1.0;
    bool _e14 = vm.on;
    if (!(_e14)) {
        bool _e20 = vm.fly;
        local_116 = !(_e20);
    } else {
        local_116 = false;
    }
    bool _e23 = local_116;
    if (!(_e23)) {
        bool _e28 = vm_none;
        local_117 = _e28;
    } else {
        local_117 = true;
    }
    bool _e30 = local_117;
    if (_e30) {
        VmHit _e31 = o_17;
        return _e31;
    }
    float _e33 = vm_got;
    t_13 = _e33;
    float _e35 = t_13;
    if ((_e35 < -1.5)) {
        bool _e42 = vm.on;
        local_118 = _e42;
    } else {
        local_118 = false;
    }
    bool _e44 = local_118;
    if (_e44) {
        float _e55 = vm_trace(-(C_12), rd_25, 0.0, (scene_len_1 + 2.0), ((stage == 1u) ? 3.0 : 1.5), false);
        t_13 = _e55;
    }
    float _e58 = t_13;
    float _e62 = t_13;
    float lim_1 = ((_e62 > 0.0) ? min(_e58, (scene_len_1 + 1.5)) : (scene_len_1 + 1.5));
    vm_look(-(C_12), rd_25, lim_1);
    VmSh sh_2 = vm_lsh;
    VmPl pl = vm_lpl;
    float ap_5 = (1.0 - exp((-(((pl.t > 0.0) ? pl.t : ((sh_2.t > 0.0) ? sh_2.t : lim_1))) / 14000.0)));
    if ((pl.t > 0.0)) {
        o_17.t = pl.t;
        o_17.id = float((pl.i + 1u));
        if ((stage != 1u)) {
            vec3 _e100 = vm_shade_plate(C_12, rd_25, pl, l_11);
            vec3 _e101 = vc_haze(rd_25, l_11);
            o_17.c = mix(col_3, mix(_e100, _e101, (0.3 * ap_5)), pl.vis);
            vec3 _e109 = o_17.c;
            vm_plc = _e109;
            float _e115 = vm.t;
            vm_plk = (1.0 - smoothstep(18.95, 19.1, _e115));
        }
        VmHit _e119 = o_17;
        return _e119;
    }
    if ((sh_2.t > 0.0)) {
        o_17.t = sh_2.t;
        o_17.id = float((sh_2.i + 101u));
        if ((stage != 1u)) {
            vec3 _e133 = vm_shade_shard(C_12, rd_25, sh_2, l_11);
            vec3 _e134 = vc_haze(rd_25, l_11);
            bool _e137 = vm.on;
            o_17.c = mix(_e133, _e134, ((_e137 ? 1.0 : 0.3) * ap_5));
        }
        VmHit _e143 = o_17;
        return _e143;
    }
    float _e144 = t_13;
    if ((_e144 > 0.0)) {
        float _e149 = t_13;
        local_119 = (_e149 < (scene_len_1 + 1.5));
    } else {
        local_119 = false;
    }
    bool _e154 = local_119;
    if (_e154) {
        float _e156 = t_13;
        o_17.t = _e156;
        if ((stage != 1u)) {
            float _e160 = t_13;
            vec3 _e161 = vm_shade(C_12, rd_25, _e160, l_11, uv_5);
            vec3 _e162 = vc_haze(rd_25, l_11);
            o_17.c = mix(_e161, _e162, ap_5);
        }
        VmHit _e164 = o_17;
        return _e164;
    }
    if ((stage != 1u)) {
        local_120 = !(sky_2);
    } else {
        local_120 = false;
    }
    bool _e171 = local_120;
    if (_e171) {
        bool _e176 = vm.on;
        local_121 = _e176;
    } else {
        local_121 = false;
    }
    bool _e178 = local_121;
    if (_e178) {
        vec3 p_42 = ((rd_25 * scene_len_1) - C_12);
        if (all(lessThan(abs(p_42.xz), vec2(477.0)))) {
            float _e192 = vm.ylo;
            local_122 = (abs((p_42.y - _e192)) < 400.0);
        } else {
            local_122 = false;
        }
        bool _e198 = local_122;
        if (_e198) {
            vec2 _e200 = vm_rest(p_42.xz);
            vec3 _e201 = vm_fetch(_e200);
            float _e208 = vs.px;
            vec3 _e210 = vm_hair(col_3, _e201.z, length(p_42.xz), (scene_len_1 * _e208));
            o_17.c = _e210;
        }
    }
    VmHit _e211 = o_17;
    return _e211;
}

float cross2_(vec2 a_21, vec2 b_19) {
    return ((a_21.x * b_19.y) - (a_21.y * b_19.x));
}

vec3 vm_seg(vec3 rd_26, vec3 a_22, vec3 b_20) {
    vec3 u_33 = (b_20 - a_22);
    float A_1 = dot(u_33, u_33);
    float B_2 = dot(u_33, rd_26);
    float D_2 = dot(u_33, -(a_22));
    float E_1 = dot(rd_26, -(a_22));
    float s_32 = clamp(((D_2 - (B_2 * E_1)) / max((A_1 - (B_2 * B_2)), 0.001)), 0.0, 1.0);
    float t_28 = ((s_32 * B_2) - E_1);
    vec3 e_18 = (((rd_26 * t_28) - a_22) - (u_33 * s_32));
    return vec3(dot(e_18, e_18), s_32, t_28);
}

void vl_burst(vec3 C_13, vec3 rd_27, float tmax_6, uint lb_3, float age_1, VcLight l_12, inout vec3 c_32, inout float tr_6, inout float tm_2) {
    bool local_123 = false;
    uint k_17 = 0u;
    uint k_18 = 0u;
    bool local_124 = false;
    float _e11 = vm_w((lb_3 + 9u));
    float _e14 = vm_w((lb_3 + 10u));
    float _e17 = vm_w((lb_3 + 11u));
    vec3 f_25 = vec3(_e11, _e14, _e17);
    float _e21 = vm_w((lb_3 + 15u));
    float reach_1 = ((1.5 * _e21) + 150.0);
    vec3 e0_ = (f_25 + C_13);
    float tc_4 = dot(e0_, rd_27);
    if (!(((dot(e0_, e0_) - (tc_4 * tc_4)) > (reach_1 * reach_1)))) {
        local_123 = ((tc_4 + reach_1) < 0.0);
    } else {
        local_123 = true;
    }
    bool _e40 = local_123;
    if (_e40) {
        return;
    }
    float _e43 = vm_w((lb_3 + 13u));
    float _e46 = vm_w((lb_3 + 14u));
    vec3 d_30 = vec3(_e43, 0.0, _e46);
    vec3 a_50 = vec3(-(d_30.z), 0.0, d_30.x);
    float seed_24 = float((lb_3 & 255u));
    float fade_1 = (1.0 - smoothstep(2.5, 9.5, age_1));
    float _e84 = vm.t;
    vec3 dust_1 = (((vec3(0.088, 0.072, 0.058) * (0.4 + (0.6 * l_12.day))) * mix(vec3(1.0), (l_12.sunc * 0.75), (0.3 * l_12.sun_up))) * (1.0 - (0.72 * smoothstep(34.0, 46.0, _e84))));
    bool loop_init_36 = true;
    while(true) {
        if (!loop_init_36) {
            uint _e295 = k_17;
            k_17 = (_e295 + 1u);
        }
        loop_init_36 = false;
        uint _e95 = k_17;
        if ((_e95 < 8u)) {
        } else {
            break;
        }
        {
            uint _e98 = k_17;
            float _e101 = hash21_(vec2(float(_e98), seed_24));
            uint _e102 = k_17;
            float _e109 = hash21_(vec2((float(_e102) + 0.5), (seed_24 + 3.0)));
            uint _e110 = k_17;
            float _e117 = hash21_(vec2((float(_e110) + 0.3), (seed_24 + 7.0)));
            float grow = (1.0 - exp((-(age_1) / (0.9 + (0.7 * _e109)))));
            uint _e127 = k_17;
            float side_4 = (((float(_e127) / 3.5) - 1.0) * ((0.55 * _e21) + (30.0 * grow)));
            vec3 P_4 = (((f_25 + (a_50 * side_4)) + (d_30 * ((((_e101 - 0.35) * 0.9) * _e21) * (0.3 + grow)))) + vec3(0.0, ((14.0 + ((95.0 * _e109) * _e109)) * grow), 0.0));
            float R_7 = ((((0.26 * _e21) + (34.0 * _e117)) * (0.3 + (0.9 * grow))) + (3.0 * age_1));
            vec3 oe_1 = ((-(C_13) - P_4) * vec3(1.0, 1.15, 1.0));
            vec3 de = (rd_27 * vec3(1.0, 1.15, 1.0));
            float A_2 = dot(de, de);
            float B_3 = dot(oe_1, de);
            float disc_1 = ((B_3 * B_3) - (A_2 * (dot(oe_1, oe_1) - (R_7 * R_7))));
            if ((disc_1 <= 0.0)) {
                continue;
            }
            float sq_1 = sqrt(disc_1);
            float t0_7 = max(((-(B_3) - sq_1) / A_2), 0.0);
            float t1_4 = min(((-(B_3) + sq_1) / A_2), tmax_6);
            if ((t1_4 <= t0_7)) {
                continue;
            }
            vec3 q_46 = ((rd_27 * (t0_7 + (0.3 * (t1_4 - t0_7)))) - C_13);
            float fq_3 = (3.4 / R_7);
            uint _e216 = k_17;
            float _e223 = gnoise3_(((q_46 * fq_3) + vec3(float(_e216), (-(age_1) * 0.35), seed_24)));
            uint _e232 = k_17;
            float _e236 = gnoise3_((((q_46 * fq_3) * 3.1) + vec3(seed_24, (-(age_1) * 0.6), float(_e232))));
            float n_27 = ((0.55 * _e223) + (0.45 * _e236));
            float al_7 = (((1.0 - exp(((-((t1_4 - t0_7)) / R_7) * 2.2))) * smoothstep(0.2, 0.78, ((((t1_4 - t0_7) / (2.0 * R_7)) * sqrt(A_2)) + (1.3 * (n_27 - 0.5))))) * fade_1);
            if ((al_7 < 0.004)) {
                continue;
            }
            float up_4 = clamp((((q_46.y - P_4.y) + R_7) / (1.6 * R_7)), 0.0, 1.0);
            vec3 _e292 = vm_firelit(q_46, vec3(0.0, -1.0, 0.0));
            vec3 sc_5 = (((dust_1 * (0.3 + (0.8 * up_4))) * (0.75 + (0.5 * n_27))) + (vec3(0.1, 0.08, 0.065) * _e292));
            vc_lay(c_32, tr_6, tm_2, al_7, sc_5, t0_7);
        }
    }
    if ((age_1 < 5.0)) {
        bool loop_init_37 = true;
        while(true) {
            if (!loop_init_37) {
                uint _e431 = k_18;
                k_18 = (_e431 + 1u);
            }
            loop_init_37 = false;
            uint _e302 = k_18;
            if ((_e302 < 14u)) {
            } else {
                break;
            }
            {
                uint _e305 = k_18;
                float _e310 = hash21_(vec2((float(_e305) + 9.0), seed_24));
                uint _e311 = k_18;
                float _e318 = hash21_(vec2((float(_e311) + 9.5), (seed_24 + 3.0)));
                uint _e319 = k_18;
                float _e326 = hash21_(vec2((float(_e319) + 9.3), (seed_24 + 7.0)));
                float ang_10 = (6.283 * _e310);
                vec3 v_12 = ((0.5 + _e318) * vec3(((55.0 * cos(ang_10)) + (35.0 * d_30.x)), 0.0, ((55.0 * sin(ang_10)) + (35.0 * d_30.z))));
                float vy_2 = (45.0 + (70.0 * _e326));
                vec3 P0_ = (f_25 + (a_50 * (((_e318 - 0.5) * 1.1) * _e21)));
                float s0_4 = max(((age_1 - 0.03) - (0.05 * _e318)), 0.0);
                float y1_2 = ((vy_2 * age_1) - ((17.0 * age_1) * age_1));
                if ((y1_2 < -2.0)) {
                    continue;
                }
                vec3 _e392 = vm_seg(rd_27, (((P0_ + (v_12 * age_1)) + vec3(0.0, y1_2, 0.0)) + C_13), (((P0_ + (v_12 * s0_4)) + vec3(0.0, ((vy_2 * s0_4) - ((17.0 * s0_4) * s0_4)), 0.0)) + C_13));
                float _e400 = vs.px;
                float w_25 = max((1.6 + (2.2 * _e310)), ((_e392.z * _e400) * 1.3));
                float al_8 = (exp((-(_e392.x) / (w_25 * w_25))) * min(((1.6 + (2.2 * _e310)) / w_25), 1.0));
                if ((al_8 > 0.01)) {
                    local_124 = (_e392.z < tmax_6);
                } else {
                    local_124 = false;
                }
                bool _e425 = local_124;
                if (_e425) {
                    vc_lay(c_32, tr_6, tm_2, al_8, vec3(0.012, 0.011, 0.01), _e392.z);
                }
            }
        }
        return;
    } else {
        return;
    }
}

vec2 vm_shell(float fk, float a_23) {
    vec2 o_18 = vec2(0.0);
    float vk = (90.0 + (50.0 * fk));
    float f_26 = min(a_23, 0.70000076);
    o_18 = vec2((300.0 + ((vk * f_26) * (1.0 + (0.4 * f_26)))), 0.0);
    float s_33 = (a_23 - 0.70000076);
    if ((s_33 > 0.0)) {
        float tk_2 = (2.2 - (0.14 * fk));
        float _e28 = o_18.x;
        o_18.x = (_e28 + (((vk * (1.0 + (0.8 * 0.70000076))) * tk_2) * (1.0 - exp((-(s_33) / tk_2)))));
        o_18.y = (88.0 * (s_33 - (1.6 * (1.0 - exp((-(s_33) / 1.6))))));
    }
    vec2 _e54 = o_18;
    return _e54;
}

VmRock vm_rock(vec3 dir_1, float R_1, uint k_19, float a_24, vec3 oe, vec3 rd_28) {
    VmRock o_19 = VmRock(false, 0u, 0.0, vec3(0.0), 0.0, 0.0);
    vec2 q_47 = (((dir_1.xz / vec2(((abs(dir_1.x) + dir_1.y) + abs(dir_1.z)))) * VM_CN) + vec2(60.0));
    vec2 cell_3 = floor(q_47);
    uint _e34 = pcg(((uint(cell_3.x) + (uint(cell_3.y) * 257u)) + (k_19 * 9973u)));
    o_19.hs = _e34;
    uint _e36 = o_19.hs;
    if (((float((_e36 & 255u)) / 255.0) > (0.05 + (0.15 * smoothstep(0.15, 0.55, a_24))))) {
        VmRock _e50 = o_19;
        return _e50;
    }
    uint _e52 = o_19.hs;
    uint _e65 = o_19.hs;
    vec2 cu = (cell_3 + vec2((0.2 + ((0.6 * float(((_e52 >> 8u) & 255u))) / 255.0)), (0.2 + ((0.6 * float(((_e65 >> 16u) & 255u))) / 255.0))));
    vec2 uv_8 = ((cu / vec2(60.0)) - vec2(1.0));
    float up_5 = ((1.0 - abs(uv_8.x)) - abs(uv_8.y));
    if ((up_5 < 0.02)) {
        VmRock _e94 = o_19;
        return _e94;
    }
    vec3 P_5 = (((normalize(vec3(uv_8.x, up_5, uv_8.y)) * R_1) - oe) * vec3(1.0, 0.6, 1.0));
    o_19.t = dot(P_5, rd_28);
    float _e110 = o_19.t;
    o_19.e = (P_5 - (rd_28 * _e110));
    uint _e115 = o_19.hs;
    o_19.h = (float((_e115 >> 24u)) / 255.0);
    float _e123 = o_19.h;
    o_19.size = ((1.0 + (9.0 * pow(_e123, 5.0))) * smoothstep(0.03, 0.2, a_24));
    o_19.on = true;
    VmRock _e136 = o_19;
    return _e136;
}

void vm_wakes(vec3 C_14, vec3 rd_29, float tmax_7, vec3 lit, inout vec3 c_33, inout float tr_7, inout float tm_3) {
    bool local_125 = false;
    uint k_20 = 1u;
    int h_7 = 0;
    bool local_126 = false;
    bool local_127 = false;
    bool local_128 = false;
    float _e9 = vm.t;
    float a_51 = (_e9 - VM_ERUPT);
    if (!((a_51 < 1.2))) {
        float _e19 = vm.t;
        local_125 = (_e19 > VM_CHUNKEND);
    } else {
        local_125 = true;
    }
    bool _e23 = local_125;
    if (_e23) {
        return;
    }
    vec3 de_1 = vec3(rd_29.x, (rd_29.y / VM_FLAT), rd_29.z);
    float A_3 = dot(de_1, de_1);
    float fade_2 = smoothstep(1.2, 1.7, a_51);
    bool loop_init_38 = true;
    while(true) {
        if (!loop_init_38) {
            uint _e216 = k_20;
            k_20 = (_e216 + 2u);
        }
        loop_init_38 = false;
        uint _e36 = k_20;
        if ((_e36 < 9u)) {
        } else {
            break;
        }
        {
            uint _e39 = k_20;
            vec2 _e41 = vm_shell(float(_e39), a_51);
            uint _e42 = k_20;
            vec2 _e46 = vm_shell(float(_e42), (a_51 - 0.55));
            float R_8 = (0.5 * (_e41.x + _e46.x));
            float _e58 = vm.ylo;
            vec3 oe_2 = vec3(-(C_14.x), (((-(C_14.y) - _e58) + (0.5 * (_e41.y + _e46.y))) / VM_FLAT), -(C_14.z));
            float Bq = dot(oe_2, de_1);
            float disc_2 = ((Bq * Bq) - (A_3 * (dot(oe_2, oe_2) - (R_8 * R_8))));
            if ((disc_2 <= 0.0)) {
                continue;
            }
            float sq_2 = sqrt(disc_2);
            h_7 = 0;
            bool loop_init_39 = true;
            while(true) {
                if (!loop_init_39) {
                    int _e213 = h_7;
                    h_7 = (_e213 + 1);
                }
                loop_init_39 = false;
                int _e83 = h_7;
                if ((_e83 < 2)) {
                } else {
                    break;
                }
                {
                    int _e87 = h_7;
                    float tc_5 = ((-(Bq) + (((float(_e87) * 2.0) - 1.0) * sq_2)) / A_3);
                    if (!((tc_5 <= 120.0))) {
                        local_126 = (tc_5 >= tmax_7);
                    } else {
                        local_126 = true;
                    }
                    bool _e103 = local_126;
                    if (_e103) {
                        continue;
                    }
                    vec3 dir_9 = ((oe_2 + (de_1 * tc_5)) / vec3(R_8));
                    if ((dir_9.y < 0.02)) {
                        continue;
                    }
                    uint _e111 = k_20;
                    VmRock _e112 = vm_rock(dir_9, R_8, _e111, a_51, oe_2, rd_29);
                    if (!(!(_e112.on))) {
                        local_127 = (_e112.h < 0.62);
                    } else {
                        local_127 = true;
                    }
                    bool _e122 = local_127;
                    if (_e122) {
                        continue;
                    }
                    vec3 P_6 = ((_e112.t * rd_29) + _e112.e);
                    vec3 hw = vec3(0.0, (0.5 * (_e46.y - _e41.y)), 0.0);
                    float rad = ((_e41.x - _e46.x) * 0.5);
                    vec3 along_4 = normalize(((P_6 + (oe_2 * vec3(1.0, 0.6, 1.0))) / vec3(1.0, 0.6, 1.0)));
                    vec3 _e168 = vm_seg(rd_29, ((P_6 + ((along_4 * rad) * vec3(1.0, 0.6, 1.0))) - hw), ((P_6 - ((along_4 * rad) * vec3(1.0, 0.6, 1.0))) + hw));
                    float _e175 = vs.px;
                    float w_26 = max((0.45 * _e112.size), ((_e168.z * _e175) * 1.5));
                    float al_9 = ((((0.5 * exp((-(_e168.x) / (w_26 * w_26)))) * ((0.45 * _e112.size) / w_26)) * (1.0 - (_e168.y * _e168.y))) * fade_2);
                    if ((al_9 > 0.01)) {
                        local_128 = (_e168.z < tmax_7);
                    } else {
                        local_128 = false;
                    }
                    bool _e206 = local_128;
                    if (_e206) {
                        vc_lay(c_33, tr_7, tm_3, al_9, (vec3(0.05, 0.04, 0.033) * lit), _e168.z);
                    }
                }
            }
        }
    }
    return;
}

vec4 vm_trails(vec3 C_15, vec3 rd_30, float tmax_8, VcLight l_13, inout float tm_4) {
    vec3 c_34 = vec3(0.0);
    float tr_8 = 1.0;
    bool local_129 = false;
    bool local_130 = false;
    uint i_27 = 0u;
    bool local_131 = false;
    bool local_132 = false;
    bool local_133 = false;
    bool local_134 = false;
    vec3 head = vec3(0.0);
    vec3 tail = vec3(0.0);
    bool local_135 = false;
    vec3 mid = vec3(0.0);
    bool local_136 = false;
    bool _e12 = vm.fly;
    if (!(!(_e12))) {
        float _e19 = vm.t;
        local_129 = (_e19 < 18.800001);
    } else {
        local_129 = true;
    }
    bool _e23 = local_129;
    if (!(_e23)) {
        float _e29 = vm.t;
        local_130 = (_e29 > 49.0);
    } else {
        local_130 = true;
    }
    bool _e33 = local_130;
    if (_e33) {
        vec3 _e34 = c_34;
        float _e35 = tr_8;
        return vec4(_e34, _e35);
    }
    float dl_3 = (0.14 + (0.86 * l_13.day));
    vec3 lit_5 = (((l_13.skyl * 0.75) * dl_3) + ((l_13.sunc * l_13.sun_up) * 0.3));
    bool loop_init_40 = true;
    while(true) {
        if (!loop_init_40) {
            uint _e555 = i_27;
            i_27 = (_e555 + 1u);
        }
        loop_init_40 = false;
        uint _e54 = i_27;
        if ((_e54 < VM_FLY)) {
        } else {
            break;
        }
        {
            uint _e58 = i_27;
            uint b_45 = (VM_PLATE + (_e58 * VM_PW));
            uint _e63 = i_27;
            uint fb_3 = (VM_FLT + (_e63 * 4u));
            float _e69 = vm_w((fb_3 + 2u));
            float _e72 = vm_w((b_45 + 6u));
            uint _e74 = i_27;
            uint _e76 = md_at((VL_MAP + _e74));
            uint lb_7 = (VL_BASE + ((_e76 - 1u) * VL_W));
            if (!((_e72 < 66.0))) {
                float _e90 = vm.t;
                local_131 = (_e90 > (_e69 + ((_e76 != 0u) ? 11.0 : 6.0)));
            } else {
                local_131 = true;
            }
            bool _e99 = local_131;
            if (_e99) {
                continue;
            }
            float _e102 = vm_w((b_45 + 8u));
            float _e105 = vm_w((b_45 + 9u));
            float _e108 = vm_w((b_45 + 11u));
            vec2 vxz_1 = vec2(_e105, _e108);
            float _e110 = vm_w(b_45);
            float _e113 = vm_w((b_45 + 1u));
            vec2 p0xz = vec2(_e110, _e113);
            float _e117 = vm.t;
            float t3_ = min(_e117, _e69);
            float _e122 = vm_eh(t3_);
            float _e129 = cross2_(((p0xz + (vxz_1 * ((min(t3_, VM_BRK) - _e102) + _e122))) + C_15.xz), rd_30.xz);
            float t4_ = max((t3_ - 3.6), VM_BRK);
            float _e136 = vm_eh(t4_);
            float _e143 = cross2_(((p0xz + (vxz_1 * ((VM_BRK - _e102) + _e136))) + C_15.xz), rd_30.xz);
            float cl = (((28.0 + ((_e76 != 0u) ? ((2.0 * _e72) + 260.0) : (1.5 * _e72))) * length(rd_30.xz)) + 1.0);
            if ((_e129 > cl)) {
                local_132 = (_e143 > cl);
            } else {
                local_132 = false;
            }
            bool _e165 = local_132;
            if (!(_e165)) {
                if ((_e129 < -(cl))) {
                    local_134 = (_e143 < -(cl));
                } else {
                    local_134 = false;
                }
                bool _e176 = local_134;
                local_133 = _e176;
            } else {
                local_133 = true;
            }
            bool _e178 = local_133;
            if (_e178) {
                continue;
            }
            float _e182 = vm_w((b_45 + 2u));
            float _e185 = vm_w((b_45 + 3u));
            float _e188 = vm.H;
            vec3 p0_2 = vec3(p0xz.x, (_e182 + (_e185 * _e188)), p0xz.y);
            float _e196 = vm_w((b_45 + 10u));
            vec3 v_13 = vec3(vxz_1.x, _e196, vxz_1.y);
            float _e199 = vm_w(fb_3);
            float _e202 = vm_w((fb_3 + 1u));
            float _e205 = vm.t;
            float te_4 = min(_e205, _e69);
            float _e207 = vm_eh(te_4);
            vec3 _e208 = vm_flown(p0_2, v_13, _e102, _e199, _e202, te_4, _e207);
            head = _e208;
            if ((_e76 != 0u)) {
                vec3 _e212 = head;
                float _e213 = vl_u(lb_7, te_4);
                vec3 _e214 = vl_add(lb_7, _e213);
                head = (_e212 + _e214);
            }
            float _e218 = vm.t;
            if ((_e218 < (_e69 + 4.0))) {
                float t2_ = max((te_4 - 3.6), VM_BRK);
                float _e226 = vm_eh(t2_);
                vec3 _e227 = vm_flown(p0_2, v_13, _e102, _e199, _e202, t2_, _e226);
                tail = _e227;
                if ((_e76 != 0u)) {
                    vec3 _e231 = tail;
                    float _e232 = vl_u(lb_7, t2_);
                    vec3 _e233 = vl_add(lb_7, _e232);
                    tail = (_e231 + _e233);
                }
                vec3 _e235 = head;
                vec3 _e237 = tail;
                vec3 _e239 = vm_seg(rd_30, (_e235 + C_15), (_e237 + C_15));
                vec3 _e240 = head;
                vec3 _e241 = tail;
                float span = length((_e240 - _e241));
                float wm = ((14.0 + (0.09 * _e72)) + (0.2 * span));
                if ((_e239.x < (wm * wm))) {
                    local_135 = (_e239.z > 4.0);
                } else {
                    local_135 = false;
                }
                bool _e260 = local_135;
                if (_e260) {
                    float t1_5 = mix(te_4, t2_, 0.4);
                    float _e263 = vm_eh(t1_5);
                    vec3 _e264 = vm_flown(p0_2, v_13, _e102, _e199, _e202, t1_5, _e263);
                    mid = _e264;
                    if ((_e76 != 0u)) {
                        vec3 _e268 = mid;
                        float _e269 = vl_u(lb_7, t1_5);
                        vec3 _e270 = vl_add(lb_7, _e269);
                        mid = (_e268 + _e270);
                    }
                    vec3 _e272 = head;
                    vec3 _e274 = mid;
                    vec3 _e276 = vm_seg(rd_30, (_e272 + C_15), (_e274 + C_15));
                    vec3 _e277 = mid;
                    vec3 _e279 = tail;
                    vec3 _e281 = vm_seg(rd_30, (_e277 + C_15), (_e279 + C_15));
                    vec4 gb = ((_e276.x < _e281.x) ? vec4(_e276, (0.4 * _e276.y)) : vec4(_e281, (0.4 + (0.6 * _e281.y))));
                    float _e301 = vm.t;
                    float age_6 = (((te_4 - t2_) * gb.w) + (_e301 - te_4));
                    float w_27 = ((2.5 + (0.05 * _e72)) + (1.7 * age_6));
                    float _e314 = vs.px;
                    float wv_3 = max(w_27, ((gb.z * _e314) * 1.4));
                    vec3 q_48 = ((rd_30 * gb.z) - C_15);
                    uint _e324 = i_27;
                    float _e328 = vm.t;
                    float _e334 = gnoise3_(((q_48 * 0.021) + vec3(0.0, float(_e324), (_e328 * 0.1))));
                    float _e359 = vm.t;
                    float al_10 = (((((0.6 * exp(((-(gb.x) / (wv_3 * wv_3)) * (1.4 - _e334)))) * (w_27 / wv_3)) * smoothstep(1.0, 0.72, (gb.w + (0.25 * (_e334 - 0.5))))) * (1.0 - smoothstep(0.0, 4.0, (_e359 - te_4)))) * smoothstep(0.1, 0.5, (te_4 - VM_BRK)));
                    if ((al_10 > 0.004)) {
                        local_136 = (gb.z < (tmax_8 + wv_3));
                    } else {
                        local_136 = false;
                    }
                    bool _e381 = local_136;
                    if (_e381) {
                        vec3 _e395 = vm_firelit(q_48, vec3(0.0, -1.0, 0.0));
                        vec3 sc_6 = ((vec3(0.06, 0.047, 0.038) * lit_5) + (vec3(0.1, 0.082, 0.07) * _e395));
                        vc_lay(c_34, tr_8, tm_4, al_10, sc_6, gb.z);
                    }
                }
            }
            float _e401 = vm.t;
            float age_7 = ((_e401 - _e69) + 0.3);
            if ((age_7 > 0.0)) {
                if ((_e76 != 0u)) {
                    vl_burst(C_15, rd_30, tmax_8, lb_7, age_7, l_13, c_34, tr_8, tm_4);
                    continue;
                }
                float Rd_1 = (_e72 * (0.3 + (0.62 * (1.0 - exp((-(age_7) / 1.2))))));
                vec3 _e421 = head;
                vec3 oe_3 = ((-(C_15) - _e421) * vec3(1.0, 1.7, 1.0));
                vec3 de_2 = (rd_30 * vec3(1.0, 1.7, 1.0));
                float A_4 = dot(de_2, de_2);
                float B_4 = dot(oe_3, de_2);
                float disc_3 = ((B_4 * B_4) - (A_4 * (dot(oe_3, oe_3) - (Rd_1 * Rd_1))));
                if ((disc_3 > 0.0)) {
                    float sq_3 = sqrt(disc_3);
                    float t0_8 = max(((-(B_4) - sq_3) / A_4), 0.0);
                    float t1_6 = min(((-(B_4) + sq_3) / A_4), tmax_8);
                    if ((t1_6 > t0_8)) {
                        vec3 q_49 = ((rd_30 * (t0_8 + (0.3 * (t1_6 - t0_8)))) - C_15);
                        uint _e465 = i_27;
                        float _e470 = gnoise3_(((q_49 * 0.026) + vec3(0.0, (-(age_7) * 0.5), float(_e465))));
                        uint _e475 = i_27;
                        float _e483 = gnoise3_(((q_49 * 0.08) + vec3(float(_e475), (-(age_7) * 0.9), 0.0)));
                        float n_28 = ((0.6 * _e470) + (0.4 * _e483));
                        float al_11 = (((1.0 - exp(((-((t1_6 - t0_8)) / Rd_1) * 1.7))) * smoothstep(0.3, 0.75, ((((t1_6 - t0_8) / (2.0 * Rd_1)) * sqrt(A_4)) + (1.4 * (n_28 - 0.5))))) * (1.0 - smoothstep(1.2, 5.5, age_7)));
                        float _e518 = head.y;
                        float up_6 = clamp(((q_49.y - _e518) / (0.6 * Rd_1)), 0.0, 1.0);
                        vec3 _e552 = vm_firelit(q_49, vec3(0.0, -1.0, 0.0));
                        vec3 sc_7 = (vec3(0.3, 0.255, 0.205) * ((((0.25 + (0.45 * up_6)) * (0.4 + (0.6 * l_13.day))) * mix(vec3(1.0), (l_13.sunc * 0.75), (0.3 * l_13.sun_up))) + _e552));
                        vc_lay(c_34, tr_8, tm_4, al_11, sc_7, t0_8);
                    }
                }
            }
        }
    }
    vm_wakes(C_15, rd_30, tmax_8, lit_5, c_34, tr_8, tm_4);
    vec3 _e558 = c_34;
    float _e559 = tr_8;
    return vec4(_e558, _e559);
}

float vm_fire_r(float a_25) {
    return ((a_25 > 0.0) ? min((80.0 + (760.0 * (1.0 - exp((-(a_25) / 0.55))))), 720.0) : 0.0);
}

float vm_lump(vec3 p_25) {
    float hmax_1 = 0.0;
    uint c_35 = 0u;
    vec3 b_46 = floor((p_25 - vec3(0.5)));
    bool loop_init_41 = true;
    while(true) {
        if (!loop_init_41) {
            uint _e70 = c_35;
            c_35 = (_e70 + 1u);
        }
        loop_init_41 = false;
        uint _e9 = c_35;
        if ((_e9 < 8u)) {
        } else {
            break;
        }
        {
            uint _e12 = c_35;
            uint _e16 = c_35;
            uint _e22 = c_35;
            vec3 o_30 = vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u)));
            vec3 cell_4 = (b_46 + o_30);
            uvec3 q_50 = uvec3(ivec3(cell_4));
            uint _e35 = pcg((q_50.z + 119u));
            uint _e37 = pcg((q_50.y ^ _e35));
            uint _e39 = pcg((q_50.x ^ _e37));
            vec3 jit_3 = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            vec3 e_19 = ((cell_4 + jit_3) - p_25);
            float _e61 = hmax_1;
            hmax_1 = max(_e61, sqrt(clamp((1.0 - (dot(e_19, e_19) * 1.7)), 0.0, 1.0)));
        }
    }
    float _e73 = hmax_1;
    return _e73;
}

vec4 vm_fireball(vec3 o_20, vec3 rd_31, float tend_2, float j_4, float a_26) {
    vec3 c_36 = vec3(0.0);
    float tr_9 = 1.0;
    float t_14 = 0.0;
    int i_28 = 0;
    float l_14 = 0.0;
    if ((a_26 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float _e12 = vm_fire_r(a_26);
    float _e17 = vm.t;
    float burn = smoothstep(18.95, 19.45, _e17);
    float _e21 = vm.ylo;
    float ng = (_e21 + 8.0);
    vec3 oe_4 = vec3(o_20.x, ((o_20.y - ng) / 0.56), o_20.z);
    vec3 de_3 = vec3(rd_31.x, (rd_31.y / 0.56), rd_31.z);
    float A_5 = dot(de_3, de_3);
    float Bq_1 = dot(oe_4, de_3);
    float Rb_1 = (_e12 * 1.2);
    float disc_4 = ((Bq_1 * Bq_1) - (A_5 * (dot(oe_4, oe_4) - (Rb_1 * Rb_1))));
    if ((disc_4 <= 0.0)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float sq_4 = sqrt(disc_4);
    float t0_9 = max(((-(Bq_1) - sq_4) / A_5), 0.0);
    float t1_7 = min(((-(Bq_1) + sq_4) / A_5), tend_2);
    if ((t0_9 >= t1_7)) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float dt_2 = ((t1_7 - t0_9) / 30.0);
    t_14 = (t0_9 + (dt_2 * j_4));
    float grow_1 = (1.0 / (0.35 + ((0.65 * _e12) / 680.0)));
    bool loop_init_42 = true;
    while(true) {
        if (!loop_init_42) {
            int _e226 = i_28;
            i_28 = (_e226 + 1);
        }
        loop_init_42 = false;
        int _e91 = i_28;
        if ((_e91 < 30)) {
        } else {
            break;
        }
        {
            float _e94 = t_14;
            vec3 q_51 = (o_20 + (rd_31 * _e94));
            float _e97 = t_14;
            t_14 = (_e97 + dt_2);
            float y_1 = (q_51.y - ng);
            if ((y_1 < -6.0)) {
                continue;
            }
            vec3 e_20 = vec3(q_51.x, (y_1 / 0.56), q_51.z);
            float rho_8 = (length(e_20) / _e12);
            if ((rho_8 > 1.2)) {
                continue;
            }
            vec3 wq = ((q_51 * grow_1) + vec3(0.0, (-(a_26) * 40.0), 0.0));
            float _e122 = gnoise3_((wq * 0.011));
            float _e131 = vm_lump(((wq + (60.0 * vec3((_e122 - 0.5)))) * 0.0121951215));
            l_14 = (0.22 * (_e131 - 0.55));
            if ((abs((rho_8 - 0.85)) < 0.45)) {
                float _e149 = vm_lump(((wq + vec3(9.0, 4.0, 1.0)) * 0.033333335));
                float _e150 = l_14;
                l_14 = (_e150 + (0.1 * (_e149 - 0.55)));
            }
            float _e158 = l_14;
            float f_27 = ((((1.0 - rho_8) + _e158) - ((1.2 * burn) * smoothstep(1.15, 0.6, (rho_8 + (0.35 * burn))))) - ((1.3 * burn) * (1.0 - _e131)));
            if ((f_27 <= 0.0)) {
                continue;
            }
            float al_12 = ((1.0 - exp(((-(clamp((f_27 * 7.0), 0.0, 1.0)) * dt_2) * 0.08))) * (1.0 - (burn * burn)));
            float crease_1 = (1.0 - _e131);
            float hot_7 = ((clamp((f_27 * 2.4), 0.0, 1.0) * (0.72 + (0.5 * crease_1))) + (0.1 * smoothstep(0.5, 0.0, a_26)));
            vec3 _e208 = c_36;
            float _e209 = tr_9;
            vec3 _e216 = vm_fire((hot_7 * (1.0 - (0.75 * burn))));
            c_36 = (_e208 + ((_e209 * al_12) * _e216));
            float _e219 = tr_9;
            tr_9 = (_e219 * (1.0 - al_12));
            float _e223 = tr_9;
            if ((_e223 < 0.02)) {
                break;
            }
        }
    }
    vec3 _e229 = c_36;
    float _e230 = tr_9;
    return vec4(_e229, _e230);
}

vec2 vm_under(vec2 q_24) {
    vec2 _e1 = vm_rest(q_24);
    vec2 g_18 = clamp((((_e1 + vec2(480.0)) / vec2(4.0)) + vec2(0.5)), vec2(0.0), vec2(240.0));
    uvec2 c_57 = uvec2(g_18);
    uint _e24 = md_at(((VM_W0_ + (c_57.y * VM_GW)) + c_57.x));
    float land_5 = ((float((_e24 & 2047u)) * 0.5) - 512.0);
    float p_43 = ((float(((_e24 >> 11u) & 2047u)) * 0.0007816317) - 0.25);
    float _e43 = vm.H;
    return vec2((land_5 + (p_43 * _e43)), (float(((_e24 >> 22u) & 127u)) * 0.25));
}

VmAir vm_field(vec3 q_25, float t_15) {
    VmAir a_27 = VmAir(0.0, 0.0, 0.0, 0.0);
    float r_24 = length(q_25.xz);
    if ((r_24 > 576.0)) {
        VmAir _e7 = a_27;
        return _e7;
    }
    float _e17 = gnoise3_(((q_25 * 0.016) + vec3(0.0, (-(t_15) * 0.5), 0.0)));
    float _e28 = gnoise3_(((q_25.zxy * 0.016) + vec3(3.7, (-(t_15) * 0.5), 1.1)));
    vec2 _e30 = vm_under(q_25.xz);
    float up_7 = (q_25.y - _e30.x);
    a_27.up = up_7;
    if ((up_7 < -8.0)) {
        VmAir _e37 = a_27;
        return _e37;
    }
    vec2 wob = (vec2((_e17 - 0.5), (_e28 - 0.5)) * (7.0 + (0.9 * max(up_7, 0.0))));
    vec2 _e52 = vm_under((q_25.xz + wob));
    a_27.crack = _e52.y;
    float _e57 = vm.front;
    float reach_2 = clamp(((_e57 - r_24) / 50.0), 0.0, 1.0);
    float _e70 = gnoise2_(((q_25.xz * 0.011) + vec2((t_15 * 0.05), 3.0)));
    float live = smoothstep(0.42, 0.68, _e70);
    vec2 pw_5 = (wob * 0.35);
    float _e84 = gnoise2_((((q_25.xz + pw_5) * 0.0078) + vec2(11.0, 4.0)));
    float pth = (0.63 - (0.00045 * max(up_7, 0.0)));
    float pl_1 = (smoothstep(pth, (pth + 0.05), _e84) * (1.0 - smoothstep(230.0, 420.0, (r_24 - (0.5 * max(up_7, 0.0))))));
    float _e109 = gnoise2_(((q_25.xz + pw_5) * 0.0031));
    float ph_8 = (((180.0 + (640.0 * _e109)) * smoothstep(6.5, 13.5, t_15)) + 20.0);
    float _e122 = vm.front;
    float jetk = exp((-(max((_e122 - r_24), 0.0)) / 300.0));
    float tall_1 = ((12.0 + (((12.0 + (46.0 * live)) * smoothstep(7.0, 15.0, t_15)) * (1.0 - (0.45 * smoothstep(11.0, 14.0, t_15))))) + (120.0 * jetk));
    float wd = (3.0 + (0.22 * max(up_7, 0.0)));
    a_27.steam = (max(((((1.0 - smoothstep((0.2 * wd), wd, _e52.y)) * exp((-(max(up_7, 0.0)) / tall_1))) * min(((0.2 + (0.8 * live)) + (1.3 * jetk)), 1.0)) * clamp((1.0 - (up_7 / 220.0)), 0.0, 1.0)), ((pl_1 * clamp((1.0 - (up_7 / ph_8)), 0.0, 1.0)) * clamp((1.0 + (up_7 / 8.0)), 0.0, 1.0))) * reach_2);
    float dt_3 = smoothstep(9.5, 15.0, t_15);
    if ((dt_3 > 0.0)) {
        float _e206 = vm.H;
        float k_32 = (_e206 / VM_H);
        float _e211 = vm_w(65539u);
        float _e213 = vm_w(65540u);
        float fc_1 = (dot(q_25.xz, vec2(_e211, _e213)) / max(r_24, 1.0));
        float fr = ((VM_RAD * (1.16 - ((0.32 * fc_1) * fc_1))) * (0.98 + (0.2 * smoothstep(12.0, 17.5, t_15))));
        float ring_3 = exp(-(pow(((r_24 - fr) / (30.0 + (44.0 * k_32))), 2.0)));
        float ht = (16.0 + (46.0 * k_32));
        float band_1 = (ring_3 * exp((-(max(up_7, 0.0)) / ht)));
        float _e262 = gnoise2_(((q_25.xz * 0.009) + vec2((-0.4 * t_15), 1.0)));
        float _e271 = gnoise2_(((q_25.xz * 0.023) + vec2(1.0, (0.3 * t_15))));
        a_27.dust = ((band_1 * dt_3) * smoothstep(0.08, 0.5, ((0.6 * _e262) + (0.4 * _e271))));
    }
    float _e285 = vm.t;
    float gone_1 = clamp((((_e285 - VM_ERUPT) * 600.0) - (r_24 * 1.0)), 0.0, 1.0);
    float clr = (1.0 - clamp((gone_1 / 200.0), 0.0, 1.0));
    float _e301 = a_27.steam;
    a_27.steam = (_e301 * clr);
    float _e305 = a_27.dust;
    a_27.dust = (_e305 * clr);
    VmAir _e307 = a_27;
    return _e307;
}

vec4 vm_air(vec3 C_16, vec3 rd_32, float tend_3, float j_5, VcLight l_15) {
    bool local_137 = false;
    bool local_138 = false;
    bool local_139 = false;
    bool local_140 = false;
    bool local_141 = false;
    vec3 c_37 = vec3(0.0);
    float tr_10 = 1.0;
    float t_16 = 0.0;
    int i_29 = 0;
    float n_10 = 0.0;
    vec3 col_4 = vec3(0.0);
    bool _e7 = vm.on;
    if (!(_e7)) {
        bool _e13 = vm.fire;
        local_137 = !(_e13);
    } else {
        local_137 = false;
    }
    bool _e16 = local_137;
    if (!(_e16)) {
        float _e22 = vm.t;
        local_138 = (_e22 < VC_CRACK);
    } else {
        local_138 = true;
    }
    bool _e26 = local_138;
    if (_e26) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    vec3 o_31 = -(C_16);
    float time_7 = vm.t;
    float fa = max((time_7 - VM_ERUPT), 0.0);
    vec4 _e40 = vm_fireball(o_31, rd_32, tend_3, j_5, fa);
    bool _e43 = vm.on;
    if (!(!(_e43))) {
        if ((fa > 0.3)) {
            local_140 = (_e40.w < 0.02);
        } else {
            local_140 = false;
        }
        bool _e56 = local_140;
        local_139 = _e56;
    } else {
        local_139 = true;
    }
    bool _e58 = local_139;
    if (_e58) {
        return _e40;
    }
    float _e61 = vm.yhi;
    float ytop = (_e61 + 560.0);
    if (!((abs(rd_32.x) < 1e-5))) {
        local_141 = (abs(rd_32.z) < 1e-5);
    } else {
        local_141 = true;
    }
    bool _e79 = local_141;
    vec3 rs_5 = (_e79 ? (rd_32 + vec3(1e-5)) : rd_32);
    vec3 inv_4 = (vec3(1.0) / rs_5);
    float _e88 = vm.ylo;
    vec3 lo_8 = ((vec3(-(576.0), _e88, -(576.0)) - o_31) * inv_4);
    vec3 hi_7 = ((vec3(576.0, ytop, 576.0) - o_31) * inv_4);
    vec3 tn_5 = min(lo_8, hi_7);
    vec3 tf_5 = max(lo_8, hi_7);
    float ta_6 = max(max(tn_5.x, max(tn_5.y, tn_5.z)), 0.0);
    float tb_7 = min(min(tf_5.x, min(tf_5.y, tf_5.z)), min(tend_3, 4000.0));
    if ((ta_6 >= tb_7)) {
        return _e40;
    }
    float dt_4 = ((tb_7 - ta_6) / 34.0);
    t_16 = (ta_6 + (dt_4 * j_5));
    float dl_4 = (0.14 + (0.86 * l_15.day));
    vec3 sunk = (l_15.sunc * l_15.sun_up);
    float ph_9 = (0.8 + (0.5 * pow(clamp(dot(rd_32, l_15.L), 0.0, 1.0), 4.0)));
    bool loop_init_43 = true;
    while(true) {
        if (!loop_init_43) {
            int _e327 = i_29;
            i_29 = (_e327 + 1);
        }
        loop_init_43 = false;
        int _e144 = i_29;
        if ((_e144 < 34)) {
        } else {
            break;
        }
        {
            float _e147 = t_16;
            vec3 q_52 = (o_31 + (rd_32 * _e147));
            float _e150 = t_16;
            t_16 = (_e150 + dt_4);
            VmAir _e152 = vm_field(q_52, time_7);
            float e_21 = (_e152.steam + _e152.dust);
            if ((e_21 < 0.004)) {
                continue;
            }
            vec3 fl_5 = vec3(0.0, (-(time_7) * 8.0), 0.0);
            float _e169 = gnoise3_(((q_52 * 0.02) + (fl_5 * 0.02)));
            float _e180 = gnoise3_((((q_52.zyx * 0.056) + (fl_5 * 0.056)) + vec3((_e169 * 1.4))));
            n_10 = ((0.62 * _e169) + (0.38 * _e180));
            if ((e_21 < 0.5)) {
                float _e189 = n_10;
                float _e195 = gnoise3_(((q_52 * 0.15) + (fl_5 * 0.15)));
                n_10 = (_e189 - (0.14 * (1.0 - _e195)));
            }
            float _e204 = n_10;
            float ds_2 = (clamp(((_e152.steam * 2.6) - ((1.0 - _e204) * 1.25)), 0.0, 1.0) * (1.0 - (0.5 * smoothstep(VM_HUSH, 17.8, time_7))));
            float _e222 = n_10;
            float dd_7 = clamp(((_e152.dust * 2.4) - ((1.0 - _e222) * 1.05)), 0.0, 1.0);
            float den_7 = (ds_2 + (dd_7 * 1.3));
            if ((den_7 < 0.003)) {
                continue;
            }
            float al_13 = (1.0 - exp(((-((ds_2 + ((0.6 * dd_7) * 1.3))) * dt_4) * 0.016)));
            float _e246 = n_10;
            float shade_1 = clamp((0.55 + (0.9 * (_e246 - 0.52))), 0.0, 1.0);
            vec3 alb_5 = mix(vec3(0.52, 0.43, 0.33), vec3(0.92, 0.91, 0.9), (ds_2 / max(den_7, 0.001)));
            col_4 = (alb_5 * (((l_15.skyl * (0.62 + (0.3 * shade_1))) * dl_4) + (((sunk * 0.6) * shade_1) * ph_9)));
            float _e282 = vm_heat(length(q_52.xz));
            vec3 _e283 = col_4;
            col_4 = ((_e283 * mix(1.0, 0.5, smoothstep(40.0, 420.0, _e152.up))) + (((vec3(1.1, 0.24, 0.035) * min(_e282, 1.0)) * exp((-(max(_e152.up, 0.0)) / 50.0))) * exp((-(_e152.crack) / 20.0))));
            vec3 _e314 = c_37;
            float _e315 = tr_10;
            vec3 _e317 = col_4;
            c_37 = (_e314 + ((_e315 * al_13) * _e317));
            float _e320 = tr_10;
            tr_10 = (_e320 * (1.0 - al_13));
            float _e324 = tr_10;
            if ((_e324 < 0.02)) {
                break;
            }
        }
    }
    vec3 _e330 = c_37;
    float _e332 = tr_10;
    float _e335 = tr_10;
    return vec4((_e330 + (_e40.xyz * _e332)), (_e335 * _e40.w));
}

float vm_chunk_near(vec3 C_17, vec3 rd_33, float tmax_9) {
    bool local_142 = false;
    bool local_143 = false;
    uint k_21 = 0u;
    int h_8 = 0;
    bool local_144 = false;
    bool local_145 = false;
    float _e5 = vm.t;
    float a_52 = (_e5 - VM_ERUPT);
    if (!((a_52 <= 0.0))) {
        float _e15 = vm.t;
        local_142 = (_e15 > VM_CHUNKEND);
    } else {
        local_142 = true;
    }
    bool _e19 = local_142;
    if (!(_e19)) {
        bool _e25 = vm.fly;
        local_143 = !(_e25);
    } else {
        local_143 = true;
    }
    bool _e28 = local_143;
    if (_e28) {
        return 0.0;
    }
    vec3 de_4 = vec3(rd_33.x, (rd_33.y / VM_FLAT), rd_33.z);
    float A_6 = dot(de_4, de_4);
    bool loop_init_44 = true;
    while(true) {
        if (!loop_init_44) {
            uint _e135 = k_21;
            k_21 = (_e135 + 1u);
        }
        loop_init_44 = false;
        uint _e39 = k_21;
        if ((_e39 < 9u)) {
        } else {
            break;
        }
        {
            uint _e42 = k_21;
            vec2 _e44 = vm_shell(float(_e42), a_52);
            float R_9 = _e44.x;
            float _e52 = vm.ylo;
            vec3 oe_5 = vec3(-(C_17.x), (((-(C_17.y) - _e52) + _e44.y) / VM_FLAT), -(C_17.z));
            float Bq_2 = dot(oe_5, de_4);
            float disc_5 = ((Bq_2 * Bq_2) - (A_6 * (dot(oe_5, oe_5) - (R_9 * R_9))));
            if ((disc_5 <= 0.0)) {
                continue;
            }
            float sq_5 = sqrt(disc_5);
            h_8 = 0;
            bool loop_init_45 = true;
            while(true) {
                if (!loop_init_45) {
                    int _e132 = h_8;
                    h_8 = (_e132 + 1);
                }
                loop_init_45 = false;
                int _e73 = h_8;
                if ((_e73 < 2)) {
                } else {
                    break;
                }
                {
                    int _e77 = h_8;
                    float tc_6 = ((-(Bq_2) + (((float(_e77) * 2.0) - 1.0) * sq_5)) / A_6);
                    if ((tc_6 <= 40.0)) {
                        continue;
                    }
                    vec3 dir_10 = ((oe_5 + (de_4 * tc_6)) / vec3(R_9));
                    if ((dir_10.y < 0.02)) {
                        continue;
                    }
                    uint _e95 = k_21;
                    VmRock _e96 = vm_rock(dir_10, R_9, _e95, a_52, oe_5, rd_33);
                    if (_e96.on) {
                        local_144 = (_e96.t < tmax_9);
                    } else {
                        local_144 = false;
                    }
                    bool _e103 = local_144;
                    if (_e103) {
                        float _e123 = vs.px;
                        local_145 = (dot(_e96.e, _e96.e) < pow((((1.1 * _e96.size) * min((_e96.t / 260.0), 1.0)) + ((2.5 * _e96.t) * _e123)), 2.0));
                    } else {
                        local_145 = false;
                    }
                    bool _e130 = local_145;
                    if (_e130) {
                        return 1.0;
                    }
                }
            }
        }
    }
    return 0.0;
}

vec3 vm_rock_at(uint b_21, float r_10, float r0_4, float r1_) {
    float u_34 = (3.0 * clamp(((r_10 - r0_4) / (r1_ - r0_4)), 0.0, 1.0));
    uint i0_1 = min(uint(u_34), 2u);
    float f_28 = (u_34 - float(i0_1));
    float _e20 = vm_w(((b_21 + 8u) + (2u * i0_1)));
    float _e26 = vm_w(((b_21 + 9u) + (2u * i0_1)));
    float _e29 = vm.H;
    float s0_5 = (_e20 + (_e26 * _e29));
    float _e37 = vm_w(((b_21 + 10u) + (2u * i0_1)));
    float _e43 = vm_w(((b_21 + 11u) + (2u * i0_1)));
    float _e46 = vm.H;
    float s1_3 = (_e37 + (_e43 * _e46));
    float _e49 = vm_w(b_21);
    float _e54 = vm_w((b_21 + 1u));
    return vec3((_e49 * r_10), mix(s0_5, s1_3, f_28), (_e54 * r_10));
}

vec3 vm_rocks(vec3 C_18, vec3 rd_34, float tmax_10, VcLight l_16, vec3 col_5) {
    vec3 c_38 = vec3(0.0);
    float best_2 = 0.0;
    float dust = 0.0;
    uint i_30 = 0u;
    int q_26 = 0;
    bool local_146 = false;
    bool local_147 = false;
    bool local_148 = false;
    c_38 = col_5;
    best_2 = tmax_10;
    bool loop_init_46 = true;
    while(true) {
        if (!loop_init_46) {
            uint _e284 = i_30;
            i_30 = (_e284 + 1u);
        }
        loop_init_46 = false;
        uint _e11 = i_30;
        if ((_e11 < VM_BOULDS)) {
        } else {
            break;
        }
        {
            uint _e15 = i_30;
            uint b_47 = (VM_BOULD + (_e15 * VM_BW));
            float _e21 = vm.t;
            float _e24 = vm_w((b_47 + 4u));
            float a_53 = (_e21 - _e24);
            if ((a_53 <= 0.0)) {
                continue;
            }
            float _e30 = vm_w((b_47 + 2u));
            float _e33 = vm_w((b_47 + 3u));
            float _e36 = vm_w((b_47 + 5u));
            float r_25 = (_e30 + (((0.5 * _e36) * a_53) * a_53));
            if ((r_25 > _e33)) {
                continue;
            }
            float _e45 = vm_w((b_47 + 6u));
            float _e52 = vm_w((b_47 + 7u));
            float hop = (((_e45 * 0.9) * abs(sin(((a_53 * 1.7) + _e52)))) * smoothstep(0.0, 1.0, a_53));
            float run = (r_25 - _e30);
            float _e64 = vm_w((b_47 + 5u));
            float tl = min(run, (40.0 + (2.4 * sqrt(((2.0 * _e64) * run)))));
            vec3 _e75 = vm_rock_at(b_47, (r_25 - tl), _e30, _e33);
            vec3 pa_1 = ((_e75 + vec3(0.0, (_e45 * 0.8), 0.0)) + C_18);
            vec3 _e86 = vm_rock_at(b_47, (r_25 - (0.5 * tl)), _e30, _e33);
            vec3 pm = ((_e86 + vec3(0.0, (_e45 * 0.7), 0.0)) + C_18);
            vec3 _e94 = vm_rock_at(b_47, r_25, _e30, _e33);
            vec3 pb_1 = ((_e94 + vec3(0.0, (_e45 * 0.6), 0.0)) + C_18);
            q_26 = 0;
            bool loop_init_47 = true;
            while(true) {
                if (!loop_init_47) {
                    int _e164 = q_26;
                    q_26 = (_e164 + 1);
                }
                loop_init_47 = false;
                int _e104 = q_26;
                if ((_e104 < 2)) {
                } else {
                    break;
                }
                {
                    int _e107 = q_26;
                    vec3 a0_1 = ((_e107 == 1) ? pm : pa_1);
                    int _e111 = q_26;
                    vec3 a1_ = ((_e111 == 1) ? pb_1 : pm);
                    vec3 _e115 = vm_seg(rd_34, a0_1, a1_);
                    if ((_e115.z > 0.0)) {
                        local_146 = (_e115.z < (tmax_10 + 20.0));
                    } else {
                        local_146 = false;
                    }
                    bool _e126 = local_146;
                    if (_e126) {
                        int _e127 = q_26;
                        float v_14 = ((float(_e127) + _e115.y) * 0.5);
                        float wd_1 = ((_e45 * mix(2.2, 0.8, v_14)) + (6.0 * (1.0 - v_14)));
                        float dn_3 = (((exp((-(_e115.x) / (wd_1 * wd_1))) * smoothstep(0.0, 0.3, v_14)) * 0.6) * min((a_53 * 1.2), 1.0));
                        float _e158 = dust;
                        float _e159 = dust;
                        dust = (_e158 + (dn_3 * (1.0 - _e159)));
                    }
                }
            }
            vec3 _e167 = vm_rock_at(b_47, r_25, _e30, _e33);
            vec3 P_7 = ((_e167 + vec3(0.0, (_e45 + hop), 0.0)) + C_18);
            float tc_7 = dot(P_7, rd_34);
            vec3 e_22 = (P_7 - (rd_34 * tc_7));
            float d2_4 = dot(e_22, e_22);
            vec2 sd_4 = vec2(dot(e_22, normalize(cross(rd_34, vec3(0.0, 1.0, 0.0)))), e_22.y);
            float _e195 = vm_w((b_47 + 7u));
            float ga = ((atan(sd_4.y, sd_4.x) + (a_53 * 1.1)) + _e195);
            float _e210 = vm_w((b_47 + 7u));
            float rr_4 = (_e45 * ((1.0 + (0.13 * sin(((ga * 2.0) + 0.7)))) + (0.08 * sin(((ga * 3.0) + _e210)))));
            if (!((tc_7 < 0.0))) {
                float _e222 = best_2;
                local_147 = (tc_7 > _e222);
            } else {
                local_147 = true;
            }
            bool _e225 = local_147;
            if (!(_e225)) {
                local_148 = (d2_4 > (rr_4 * rr_4));
            } else {
                local_148 = true;
            }
            bool _e232 = local_148;
            if (_e232) {
                continue;
            }
            float tq_2 = (tc_7 - sqrt(((rr_4 * rr_4) - d2_4)));
            vec3 q_53 = (((rd_34 * tq_2) - P_7) / vec3(rr_4));
            vec3 n_29 = normalize((q_53 + (0.3 * vec3(sin(((q_53.y * 3.0) + (a_53 * 1.4))), sin(((q_53.z * 4.0) + 1.0)), sin(((q_53.x * 3.0) + (a_53 * 1.1)))))));
            float dl_5 = (0.14 + (0.86 * l_16.day));
            c_38 = ((vec3(0.075, 0.066, 0.058) * dl_5) * (0.45 + (1.3 * clamp(dot(n_29, l_16.L), 0.0, 1.0))));
            best_2 = tc_7;
        }
    }
    vec3 dc_2 = ((vec3(0.3, 0.255, 0.205) * (0.4 + (0.6 * l_16.day))) * mix(vec3(1.0), (l_16.sunc * 0.75), (0.3 * l_16.sun_up)));
    vec3 _e307 = c_38;
    float _e308 = dust;
    return mix(_e307, dc_2, _e308);
}

vec4 vm_founts(vec3 C_19, vec3 rd_35, float tmax_11) {
    vec4 sum_1 = vec4(0.0);
    bool local_149 = false;
    uint i_31 = 0u;
    bool local_150 = false;
    bool local_151 = false;
    uint k_22 = 0u;
    bool local_152 = false;
    float _e8 = vm.t;
    if (!((_e8 < 10.0))) {
        float _e16 = vm.t;
        local_149 = (_e16 > 19.2);
    } else {
        local_149 = true;
    }
    bool _e20 = local_149;
    if (_e20) {
        vec4 _e21 = sum_1;
        return _e21;
    }
    bool loop_init_48 = true;
    while(true) {
        if (!loop_init_48) {
            uint _e369 = i_31;
            i_31 = (_e369 + 1u);
        }
        loop_init_48 = false;
        uint _e24 = i_31;
        if ((_e24 < VM_FOUNTS)) {
        } else {
            break;
        }
        {
            uint _e28 = i_31;
            uint b_48 = (VM_FOUNT + (_e28 * 8u));
            float _e34 = vm_w((b_48 + 4u));
            float _e37 = vm.t;
            if ((_e34 >= _e37)) {
                break;
            }
            float _e41 = vm.t;
            float a_54 = (_e41 - _e34);
            float _e45 = vm_w((b_48 + 5u));
            float _e48 = vm_w((b_48 + 6u));
            float vy_3 = sqrt((40.0 * _e48));
            float life_1 = ((2.0 * vy_3) / VM_GF);
            if ((a_54 > (_e45 + life_1))) {
                continue;
            }
            float _e58 = vm_w(b_48);
            float _e61 = vm_w((b_48 + 2u));
            float _e64 = vm_w((b_48 + 3u));
            float _e67 = vm.H;
            float _e72 = vm_w((b_48 + 1u));
            vec3 B_5 = vec3(_e58, (_e61 + (_e64 * _e67)), _e72);
            vec3 v_15 = (B_5 + C_19);
            float dist_2 = length(v_15.xz);
            vec2 n_30 = (v_15.xz / vec2(max(dist_2, 1.0)));
            float den_8 = dot(rd_35.xz, n_30);
            if ((den_8 < 0.02)) {
                continue;
            }
            float tp_3 = (dist_2 / den_8);
            if ((tp_3 > (tmax_11 + 6.0))) {
                continue;
            }
            vec3 P_8 = ((rd_35 * tp_3) - v_15);
            vec2 side_5 = vec2(-(n_30.y), n_30.x);
            float px_7 = dot(P_8.xz, side_5);
            float py = P_8.y;
            if (!((abs(px_7) > ((0.9 * _e48) + 6.0)))) {
                local_150 = (py < -6.0);
            } else {
                local_150 = true;
            }
            bool _e111 = local_150;
            if (!(_e111)) {
                local_151 = (py > (_e48 * 1.15));
            } else {
                local_151 = true;
            }
            bool _e119 = local_151;
            if (_e119) {
                continue;
            }
            float _e122 = vs.px;
            float pw_6 = (tp_3 * _e122);
            float _e126 = vm_w((b_48 + 7u));
            uint seed_25 = uint((_e126 * 100.0));
            float on_7 = (smoothstep(0.0, 0.12, a_54) * (1.0 - smoothstep((_e45 - 0.3), _e45, a_54)));
            float top_5 = ((_e48 * (0.8 + (0.2 * sin(((a_54 * 2.6) + float(seed_25)))))) * on_7);
            float hu = clamp((py / max(top_5, 1.0)), 0.0, 1.0);
            float wj = max((1.2 + ((0.022 * _e48) * (1.0 - (0.6 * hu)))), (pw_6 * 0.6));
            float _e174 = vm.t;
            float _e179 = gnoise2_(vec2(((px_7 * 0.11) + float(seed_25)), ((py * 0.045) - (_e174 * 2.4))));
            float jet = ((((exp(((-(px_7) * px_7) / (wj * wj))) * smoothstep(1.0, 0.55, hu)) * step(-2.0, py)) * on_7) * smoothstep((0.34 + (0.3 * hu)), (0.56 + (0.3 * hu)), (_e179 + (0.4 * (1.0 - hu)))));
            if ((jet > 0.0)) {
                vec3 jc = mix(vec3(0.6, 0.07, 0.01), mix(vec3(1.5, 0.28, 0.03), vec3(2.0, 0.62, 0.06), smoothstep(0.4, 0.05, hu)), smoothstep(0.92, 0.5, hu));
                vec4 _e230 = sum_1;
                float _e234 = sum_1.w;
                sum_1 = (_e230 + (vec4((jc * jet), jet) * (1.0 - _e234)));
            }
            k_22 = 0u;
            bool loop_init_49 = true;
            while(true) {
                if (!loop_init_49) {
                    uint _e366 = k_22;
                    k_22 = (_e366 + 1u);
                }
                loop_init_49 = false;
                uint _e241 = k_22;
                if ((_e241 < 26u)) {
                } else {
                    break;
                }
                {
                    uint _e244 = k_22;
                    float _e246 = mh(_e244, seed_25, 1905u);
                    float ta_7 = (_e45 * _e246);
                    float s_34 = (a_54 - ta_7);
                    uint _e249 = k_22;
                    float _e251 = mh(_e249, seed_25, 1906u);
                    float lf_3 = (life_1 * (0.55 + (0.45 * _e251)));
                    if (!((s_34 <= 0.0))) {
                        local_152 = (s_34 > lf_3);
                    } else {
                        local_152 = true;
                    }
                    bool _e264 = local_152;
                    if (_e264) {
                        continue;
                    }
                    uint _e265 = k_22;
                    float _e267 = mh(_e265, seed_25, 1907u);
                    float vk_1 = (vy_3 * (0.5 + (0.5 * _e267)));
                    uint _e273 = k_22;
                    float _e275 = mh(_e273, seed_25, 1908u);
                    float vs_1 = (((_e275 - 0.5) * 0.5) * vy_3);
                    float x_15 = (vs_1 * s_34);
                    float y_2 = ((vk_1 * s_34) - ((10.0 * s_34) * s_34));
                    float ex_1 = (vs_1 * 0.11);
                    float ey = ((vk_1 - (VM_GF * s_34)) * 0.11);
                    float qx = (px_7 - x_15);
                    float qy = (py - y_2);
                    float u_35 = clamp((((qx * ex_1) + (qy * ey)) / (((ex_1 * ex_1) + (ey * ey)) + 0.0001)), 0.0, 1.0);
                    float d_31 = length(vec2((qx - (ex_1 * u_35)), (qy - (ey * u_35))));
                    uint _e311 = k_22;
                    float _e313 = mh(_e311, seed_25, 1909u);
                    float w0_ = (0.8 + (1.2 * _e313));
                    float w_28 = max(w0_, (pw_6 * 0.7));
                    if ((d_31 < (2.5 * w_28))) {
                        float cool_3 = clamp((s_34 / lf_3), 0.0, 1.0);
                        float dr_1 = (exp(((-(d_31) * d_31) / (w_28 * w_28))) * min(((w0_ / w_28) * 1.5), 1.0));
                        vec3 dc_3 = mix(mix(vec3(1.7, 0.4, 0.04), vec3(0.65, 0.08, 0.01), smoothstep(0.0, 0.6, cool_3)), vec3(0.05, 0.02, 0.015), smoothstep(0.55, 1.0, cool_3));
                        vec4 _e357 = sum_1;
                        float _e361 = sum_1.w;
                        sum_1 = (_e357 + (vec4((dc_3 * dr_1), dr_1) * (1.0 - _e361)));
                    }
                }
            }
        }
    }
    vec4 _e372 = sum_1;
    return _e372;
}

vec4 vm_chunks(vec3 C_20, vec3 rd_36, float tmax_12, float cloud_t, float cloud_tr, VcLight l_17) {
    float best_3 = 0.0;
    vec4 out_1 = vec4(0.0);
    uint k_23 = 0u;
    int h_9 = 0;
    bool local_153 = false;
    bool local_154 = false;
    float _e8 = vm.t;
    float a_55 = (_e8 - VM_ERUPT);
    best_3 = ((cloud_tr < 0.03) ? min(tmax_12, cloud_t) : tmax_12);
    vec3 de_5 = vec3(rd_36.x, (rd_36.y / VM_FLAT), rd_36.z);
    float A_7 = dot(de_5, de_5);
    bool loop_init_50 = true;
    while(true) {
        if (!loop_init_50) {
            uint _e292 = k_23;
            k_23 = (_e292 + 1u);
        }
        loop_init_50 = false;
        uint _e28 = k_23;
        if ((_e28 < 9u)) {
        } else {
            break;
        }
        {
            uint _e31 = k_23;
            vec2 _e33 = vm_shell(float(_e31), a_55);
            float R_10 = _e33.x;
            float _e41 = vm.ylo;
            vec3 oe_6 = vec3(-(C_20.x), (((-(C_20.y) - _e41) + _e33.y) / VM_FLAT), -(C_20.z));
            float Bq_3 = dot(oe_6, de_5);
            float disc_6 = ((Bq_3 * Bq_3) - (A_7 * (dot(oe_6, oe_6) - (R_10 * R_10))));
            if ((disc_6 <= 0.0)) {
                continue;
            }
            float sq_6 = sqrt(disc_6);
            h_9 = 0;
            bool loop_init_51 = true;
            while(true) {
                if (!loop_init_51) {
                    int _e289 = h_9;
                    h_9 = (_e289 + 1);
                }
                loop_init_51 = false;
                int _e62 = h_9;
                if ((_e62 < 2)) {
                } else {
                    break;
                }
                {
                    int _e66 = h_9;
                    float tc_8 = ((-(Bq_3) + (((float(_e66) * 2.0) - 1.0) * sq_6)) / A_7);
                    if ((tc_8 <= 40.0)) {
                        continue;
                    }
                    vec3 dir_11 = ((oe_6 + (de_5 * tc_8)) / vec3(R_10));
                    if ((dir_11.y < 0.02)) {
                        continue;
                    }
                    uint _e84 = k_23;
                    VmRock _e85 = vm_rock(dir_11, R_10, _e84, a_55, oe_6, rd_36);
                    float t_29 = _e85.t;
                    if (!(!(_e85.on))) {
                        local_153 = (t_29 <= 60.0);
                    } else {
                        local_153 = true;
                    }
                    bool _e95 = local_153;
                    if (!(_e95)) {
                        float _e99 = best_3;
                        local_154 = (t_29 >= _e99);
                    } else {
                        local_154 = true;
                    }
                    bool _e102 = local_154;
                    if (_e102) {
                        continue;
                    }
                    float size_1 = (_e85.size * min((t_29 / 260.0), 1.0));
                    float _e111 = vs.px;
                    float pw_7 = (t_29 * _e111);
                    vec3 tu_1 = normalize(cross(rd_36, vec3(0.0, 1.0, 0.0)));
                    vec3 tv_1 = cross(tu_1, rd_36);
                    vec2 d2_5 = vec2(dot(_e85.e, tu_1), dot(_e85.e, tv_1));
                    float ang_11 = ((float((_e85.hs & 4095u)) * 0.0015) + (a_55 * (0.9 + (0.35 * float(((_e85.hs >> 12u) & 7u))))));
                    float ca_6 = cos(ang_11);
                    float sa_3 = sin(ang_11);
                    vec2 e_23 = (vec2(((ca_6 * d2_5.x) - (sa_3 * d2_5.y)), ((sa_3 * d2_5.x) + (ca_6 * d2_5.y))) * vec2(1.0, (0.75 + (0.6 * _e85.h))));
                    float dlen = max(max((abs(e_23.x) * 1.3), (abs(e_23.y) * 0.8)), ((abs(e_23.x) + abs(e_23.y)) * 0.86));
                    if ((dlen < (size_1 + pw_7))) {
                        float cover = (clamp((((size_1 + (0.5 * pw_7)) - dlen) / pw_7), 0.0, 1.0) * smoothstep(60.0, 110.0, t_29));
                        best_3 = t_29;
                        float fa_1 = ((((floor(((((atan(e_23.y, e_23.x) / TAU) + 0.5) * 5.0) + float((_e85.hs & 7u)))) + 0.5) * TAU) / 5.0) - ang_11);
                        vec3 n_31 = normalize((-(rd_36) + (((tu_1 * cos(fa_1)) + (tv_1 * sin(fa_1))) * ((dlen < (0.45 * size_1)) ? 0.3 : 1.3))));
                        float hot_8 = (exp((-(a_55) * 1.6)) * clamp((-0.1 - (e_23.y / size_1)), 0.0, 1.0));
                        vec3 alb_6 = (vec3(0.05, 0.044, 0.039) * (0.65 + (0.9 * _e85.h)));
                        float lit_6 = ((0.14 + (0.86 * l_17.day)) * ((0.16 + (0.3 * clamp((0.5 + (0.5 * n_31.y)), 0.0, 1.0))) + ((1.1 * clamp(dot(n_31, l_17.L), 0.0, 1.0)) * l_17.sun_up)));
                        vec3 _e277 = vm_firelit(((rd_36 * t_29) - C_20), n_31);
                        vec3 _e282 = vm_ramp((0.6 * hot_8));
                        out_1 = vec4((((alb_6 * lit_6) + (alb_6 * _e277)) + _e282), (cover * ((t_29 > cloud_t) ? cloud_tr : 1.0)));
                    }
                }
            }
        }
    }
    vec4 _e295 = out_1;
    return _e295;
}

vec3 vm_over(vec3 col0_2, vec3 C_21, vec3 rd_37, float len_3, float cloud_t_1, float cloud_tr_1, VcLight l_18) {
    bool local_155 = false;
    bool local_156 = false;
    bool local_157 = false;
    vec3 col_6 = vec3(0.0);
    bool local_158 = false;
    bool local_159 = false;
    float _e7 = now();
    if (!((_e7 < VC_CRACK))) {
        local_155 = (_e7 > VM_CHUNKEND);
    } else {
        local_155 = true;
    }
    bool _e16 = local_155;
    if (!(_e16)) {
        uint _e20 = md_len();
        local_156 = !((_e20 > 247970u));
    } else {
        local_156 = true;
    }
    bool _e25 = local_156;
    if (!(_e25)) {
        uint _e30 = md_at(VM_BASE);
        local_157 = (_e30 == 0u);
    } else {
        local_157 = true;
    }
    bool _e34 = local_157;
    if (_e34) {
        return col0_2;
    }
    vec3 _e36 = vm_plc;
    float _e38 = vm_plk;
    col_6 = mix(col0_2, _e36, (0.72 * _e38));
    bool _e45 = vm.on;
    if (_e45) {
        vec3 _e46 = col_6;
        vec3 _e47 = vm_rocks(C_21, rd_37, len_3, l_18, _e46);
        col_6 = _e47;
        vec4 _e48 = vm_founts(C_21, rd_37, len_3);
        vec3 _e49 = col_6;
        col_6 = ((_e49 * (1.0 - _e48.w)) + _e48.xyz);
    }
    if ((_e7 > VM_ERUPT)) {
        bool _e61 = vm_rocky;
        local_158 = _e61;
    } else {
        local_158 = false;
    }
    bool _e63 = local_158;
    if (_e63) {
        vec4 _e64 = vm_chunks(C_21, rd_37, len_3, cloud_t_1, cloud_tr_1, l_18);
        vec3 _e65 = col_6;
        col_6 = mix(_e65, _e64.xyz, _e64.w);
    }
    if ((_e7 > 18.5)) {
        local_159 = (_e7 < 19.3);
    } else {
        local_159 = false;
    }
    bool _e76 = local_159;
    if (_e76) {
        float u_36 = smoothstep(18.6, 18.97, _e7);
        float down = (1.0 - smoothstep(19.05, 19.24, _e7));
        vec3 P_9 = (C_21 + vec3(0.0, 170.0, 0.0));
        float cs_2 = dot(normalize(P_9), rd_37);
        float ang_12 = sqrt(max((2.0 * (1.0 - cs_2)), 0.0));
        float glow_3 = (exp((-(ang_12) / (0.05 + ((1.5 * u_36) * u_36)))) * smoothstep(0.0, 0.5, u_36));
        vec3 _e111 = col_6;
        col_6 = (_e111 + (((mix(vec3(2.6, 1.5, 0.6), vec3(2.6, 2.3, 1.9), u_36) * glow_3) * 1.6) * down));
        float w_29 = (((u_36 * u_36) * u_36) * u_36);
        vec3 _e129 = col_6;
        col_6 = mix(_e129, vec3(1.7), (clamp(w_29, 0.0, 1.0) * down));
    }
    vec3 _e135 = col_6;
    return _e135;
}

VcOut volcano(StageIn in_1, uint stage_1, vec4 up, float up_t) {
    vec2 uv_6 = vec2(0.0);
    float d_10 = 0.0;
    bool sky_3 = false;
    float scene_len_2 = 0.0;
    vec3 col_7 = vec3(0.0);
    vec4 hc = vec4(0.0, 0.0, 0.0, 1.0);
    vec3 skyl = vec3(0.0);
    float nsk = 1.0;
    int s_17 = 0;
    VcLight l_19 = VcLight(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0u, 0.0);
    bool local_160 = false;
    bool local_161 = false;
    bool local_162 = false;
    bool local_163 = false;
    bool local_164 = false;
    bool local_165 = false;
    float cloud_t_2 = 0.0;
    float tr_here = 0.0;
    float tb_1 = 1000000000.0;
    vec3 ac = vec3(0.0);
    bool local_166 = false;
    bool local_167 = false;
    float th_1 = 0.0;
    bool local_168 = false;
    bool local_169 = false;
    vec2 dirs = vec2(0.0);
    float dr2_ = 0.0;
    float dc = 0.0;
    bool local_170 = false;
    bool local_171 = false;
    float eye_e = -100000.0;
    bool local_172 = false;
    bool local_173 = false;
    bool local_174 = false;
    bool local_175 = false;
    bool local_176 = false;
    bool local_177 = false;
    bool local_178 = false;
    uv_6 = in_1.uv;
    float _e6 = now();
    vc_set_state(_e6);
    vs.fine = ((stage_1 == 1u) ? 2.0 : 1.0);
    vm_set(_e6);
    vec4 _e16 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e16.xyz;
    float _e18 = intensity_v();
    float _e19 = seed_v();
    uint seed_26 = uint(_e19);
    vec2 _e21 = anchor_xz();
    float _e23 = block_y();
    vec3 C_22 = (vec3(_e21.x, (_e23 + 1.0), _e21.y) - cam_1);
    vec4 _e31 = _group_0_binding_4_fs.sun;
    vec3 sun_3 = _e31.xyz;
    float day = clamp(((sun_3.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up_1 = smoothstep(-0.12, 0.06, sun_3.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun_3.y)) * smoothstep(-0.2, -0.02, sun_3.y));
    float moon = smoothstep(-0.02, -0.2, sun_3.y);
    vec3 L_9 = normalize((((sun_3.y > -0.04) ? sun_3 : -(sun_3)) + vec3(0.0, 0.03, 0.0)));
    if ((stage_1 == 1u)) {
        vec4 _e75 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e75.xy);
        ivec2 q_54 = (ivec2(floor(in_1.position.xy)) * 2);
        ivec2 q1_2 = min((q_54 + ivec2(1)), (full - ivec2(1)));
        vec4 _e93 = _group_0_binding_4_fs.resolution;
        vec2 rz = _e93.zw;
        float _e100 = depth_at(((vec2(q_54) + vec2(0.5)) * rz));
        float _e110 = depth_at(((vec2(float(q1_2.x), float(q_54.y)) + vec2(0.5)) * rz));
        float _e120 = depth_at(((vec2(float(q_54.x), float(q1_2.y)) + vec2(0.5)) * rz));
        float _e126 = depth_at(((vec2(q1_2) + vec2(0.5)) * rz));
        ivec2 hq = ivec2(floor(in_1.position.xy));
        d_10 = ((((hq.x + hq.y) & 1) == 0) ? max(max(_e100, _e110), max(_e120, _e126)) : min(min(_e100, _e110), min(_e120, _e126)));
        vec4 _e151 = _group_0_binding_4_fs.resolution;
        uv_6 = ((vec2(q_54) + vec2(1.0)) * _e151.zw);
    } else {
        vec2 _e154 = uv_6;
        float _e155 = depth_at(_e154);
        d_10 = _e155;
    }
    float _e156 = d_10;
    bool _e157 = is_sky(_e156);
    sky_3 = _e157;
    vec2 _e159 = uv_6;
    float _e160 = d_10;
    bool _e161 = sky_3;
    vec3 _e164 = world_offset(_e159, (_e161 ? 0.5 : _e160));
    bool _e166 = sky_3;
    scene_len_2 = (!(_e166) ? length(_e164) : 1000000000.0);
    vec2 _e171 = uv_6;
    vec3 _e173 = world_offset(_e171, RAY_DEPTH);
    vec3 rd_38 = normalize(_e173);
    vec2 _e177 = uv_6;
    vec4 _e179 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e177), 0.0);
    vec3 _e181 = srgb_to_linear(_e179.xyz);
    col_7 = _e181;
    float fade_3 = (1.0 - smoothstep(87.0, VC_LEN, _e6));
    vec4 _e196 = _group_0_binding_4_fs.sky_color;
    vec3 _e198 = srgb_to_linear(_e196.xyz);
    skyl = _e198;
    bool loop_init_52 = true;
    while(true) {
        if (!loop_init_52) {
            int _e228 = s_17;
            s_17 = (_e228 + 1);
        }
        loop_init_52 = false;
        int _e204 = s_17;
        if ((_e204 < 3)) {
        } else {
            break;
        }
        {
            int _e207 = s_17;
            vec2 su_1 = vec2((0.2 + (0.3 * float(_e207))), 0.04);
            float _e215 = depth_at(su_1);
            bool _e216 = is_sky(_e215);
            if (_e216) {
                vec3 _e217 = skyl;
                vec4 _e221 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su_1), 0.0);
                vec3 _e223 = srgb_to_linear(_e221.xyz);
                skyl = (_e217 + _e223);
                float _e225 = nsk;
                nsk = (_e225 + 1.0);
            }
        }
    }
    vec3 _e231 = skyl;
    float _e232 = nsk;
    skyl = (_e231 / vec3(_e232));
    vec3 sunc = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun_3.y)), warm) * sun_up_1) + (vec3(0.07, 0.09, 0.14) * moon));
    float _e261 = vc_sky_t(-(C_22));
    vec3 _e266 = skyl;
    vec3 _e270 = skyl;
    float _e285 = vs.cov;
    vec3 haze_c = (mix(mix(vec3(0.02, 0.025, 0.04), (_e266 * 1.05), day), ((vec3(dot(_e270, vec3(0.2126, 0.7152, 0.0722))) * vec3(0.5, 0.3, 0.18)) * day), (_e285 * (1.0 - _e261))) * (0.1 + (0.9 * _e261)));
    l_19.L = L_9;
    l_19.sunc = sunc;
    vec3 _e299 = skyl;
    l_19.skyl = max(_e299, vec3(0.03, 0.035, 0.05));
    l_19.haze = haze_c;
    l_19.day = day;
    l_19.warm = warm;
    l_19.sun_up = sun_up_1;
    l_19.seed = seed_26;
    float _e310 = scene_len_2;
    vec3 _e311 = col_7;
    VcLight _e312 = l_19;
    vec2 _e313 = uv_6;
    bool _e314 = sky_3;
    VmHit _e315 = vm_surface(C_22, rd_38, _e310, _e311, stage_1, _e312, _e313, _e314);
    col_7 = _e315.c;
    if ((_e315.t >= 0.0)) {
        scene_len_2 = _e315.t;
        sky_3 = false;
    }
    VcFlashes _e322 = vc_flashes(seed_26);
    if ((stage_1 != 1u)) {
        bool _e327 = sky_3;
        local_160 = !(_e327);
    } else {
        local_160 = false;
    }
    bool _e330 = local_160;
    if (_e330) {
        float _e331 = scene_len_2;
        vec3 qg = (((_e315.t >= 0.0) ? (rd_38 * _e331) : _e164) - C_22);
        vec3 _e338 = col_7;
        vec3 _e339 = vc_dim(_e338, qg, L_9, sun_up_1);
        col_7 = _e339;
        vec3 _e340 = col_7;
        float _e341 = vc_flash_land(_e322, qg, seed_26);
        col_7 = (_e340 * (1.0 + (1.6 * _e341)));
        vec3 _e347 = col_7;
        vec3 _e349 = vc_open_land(_e347, qg, rd_38, -(C_22));
        col_7 = _e349;
        float rg = length(qg.xz);
        float vent = smoothstep(VC_CRACK, VC_ERUPT, _e6);
        if ((_e6 > 18.9)) {
            local_161 = (abs(qg.y) < 200.0);
        } else {
            local_161 = false;
        }
        bool _e364 = local_161;
        if (_e364) {
            local_162 = (_e315.t < 0.0);
        } else {
            local_162 = false;
        }
        bool _e371 = local_162;
        if (_e371) {
            float dr_2 = abs((rg - VC_RING));
            float ang_13 = atan(qg.z, qg.x);
            float wob_1 = (((14.0 * sin(((ang_13 * 7.0) + 1.0))) + (9.0 * sin(((ang_13 * 19.0) + 3.0)))) + (6.0 * sin(((ang_13 * 43.0) + 0.5))));
            float cr_7 = abs(((rg + wob_1) - VC_RING));
            float w_30 = ((0.6 + ((5.0 * vent) * vent)) + (6.0 * smoothstep(VC_ERUPT, 20.0, _e6)));
            float line_1 = (1.0 - smoothstep((w_30 * 0.4), (w_30 * 1.4), cr_7));
            float glow2_ = exp((-(cr_7) / (10.0 + (40.0 * vent))));
            vec3 lava = vec3(3.0, 0.8, 0.12);
            vec3 _e434 = col_7;
            col_7 = (_e434 + ((((lava * line_1) * 2.2) * (1.0 - smoothstep(19.0, 23.0, _e6))) * _e18));
            vec3 _e446 = col_7;
            col_7 = (_e446 + (((((_e181 * vec3(1.5, 0.4, 0.08)) * glow2_) * vent) * (1.0 - smoothstep(VC_COLLAPSE, VC_LIFT, _e6))) * _e18));
            float lit_7 = (smoothstep(VC_ERUPT, 19.0, _e6) * (1.0 - (0.7 * smoothstep(VC_COLLAPSE, VC_LIFT, _e6))));
            vec3 _e473 = col_7;
            float _e481 = vs.Rb;
            col_7 = (_e473 + ((((_e181 * vec3(1.5, 0.42, 0.1)) * (0.9 * exp((-(max((rg - _e481), 0.0)) / 240.0)))) * lit_7) * _e18));
        }
    }
    if ((stage_1 != 1u)) {
        bool _e499 = sky_3;
        local_163 = !(_e499);
    } else {
        local_163 = false;
    }
    bool _e502 = local_163;
    if (_e502) {
        float _e507 = vs.cov;
        local_164 = (_e507 > 0.0);
    } else {
        local_164 = false;
    }
    bool _e511 = local_164;
    if (_e511) {
        vec3 _e513 = l_19.skyl;
        float lum_3 = dot(_e513, vec3(0.2126, 0.7152, 0.0722));
        vec3 _e519 = col_7;
        vec3 _e523 = vc_band(vec3(0.0));
        float _e525 = scene_len_2;
        float _e538 = vs.cov;
        col_7 = mix(_e519, (vec3(lum_3) * _e523), ((1.0 - exp((-(max((_e525 - 250.0), 0.0)) / 1500.0))) * smoothstep(0.1, 0.7, _e538)));
    }
    if ((stage_1 != 1u)) {
        bool _e548 = sky_3;
        local_165 = _e548;
    } else {
        local_165 = false;
    }
    bool _e550 = local_165;
    if (_e550) {
        float _e553 = vs.cov;
        float cv_1 = ((((_e553 * 0.3) + (0.7 * smoothstep(0.0, 8.0, (_e6 - 23.0)))) * smoothstep(30.0, 44.0, _e6)) * (1.0 - smoothstep(85.0, 87.8, _e6)));
        vec3 _e574 = col_7;
        float lum_4 = dot(_e574, vec3(0.2126, 0.7152, 0.0722));
        vec3 _e580 = col_7;
        vec3 _e582 = vc_band(rd_38);
        col_7 = mix(_e580, (vec3(lum_4) * _e582), cv_1);
    }
    if ((stage_1 == 2u)) {
        vec3 _e587 = col_7;
        col_7 = ((_e587 * up.w) + up.xyz);
    }
    cloud_t_2 = up_t;
    tr_here = ((stage_1 == 2u) ? up.w : 1.0);
    if ((stage_1 != 2u)) {
        float _e602 = scene_len_2;
        VcLight _e603 = l_19;
        VcMarch _e604 = vc_march(C_22, rd_38, _e602, 0.5, _e603, _e322);
        cloud_t_2 = _e604.t;
        float _e608 = scene_len_2;
        VcLight _e611 = l_19;
        vec3 _e613 = l_19.skyl;
        float _e615 = vc_sky_t(-(C_22));
        vec4 _e617 = vc_bombs_smoke(C_22, rd_38, min(_e608, 9000.0), _e611, (_e613 * _e615), tb_1);
        float _e618 = scene_len_2;
        VcLight _e621 = l_19;
        vec4 _e622 = vm_trails(C_22, rd_38, min(_e618, 9000.0), _e621, tb_1);
        vec4 sm = vec4((_e622.xyz + (_e617.xyz * _e622.w)), (_e617.w * _e622.w));
        float _e635 = vc_cm;
        ac = (sm.xyz + (_e604.c * _e635));
        float at0_ = (_e604.tr * sm.w);
        float _e642 = cloud_t_2;
        float _e643 = tb_1;
        cloud_t_2 = min(_e642, _e643);
        float _e645 = scene_len_2;
        VcLight _e648 = l_19;
        vec4 _e649 = vm_air(C_22, rd_38, min(_e645, 9000.0), 0.5, _e648);
        vec3 _e651 = ac;
        ac = (_e649.xyz + (_e651 * _e649.w));
        float at = (at0_ * _e649.w);
        tr_here = at;
        if ((stage_1 == 0u)) {
            vec3 _e659 = col_7;
            vec3 _e661 = ac;
            col_7 = ((_e659 * at) + _e661);
        } else {
            vec3 _e663 = ac;
            hc = vec4(_e663, at);
        }
    }
    if ((stage_1 == 1u)) {
        vec4 _e667 = hc;
        float _e668 = scene_len_2;
        float _e671 = cloud_t_2;
        float _e674 = scene_len_2;
        float _e675 = vm_chunk_near(C_22, rd_38, _e674);
        return VcOut(_e667, vec4(min(_e668, 60000.0), min(_e671, 1000000.0), _e675, _e315.id));
    }
    vec3 _e679 = col_7;
    float _e680 = scene_len_2;
    float _e681 = tr_here;
    vec2 _e682 = uv_6;
    VcLight _e683 = l_19;
    bool _e684 = sky_3;
    vec3 _e685 = vc_opening(_e679, C_22, rd_38, _e680, _e681, _e682, _e683, _e684);
    col_7 = _e685;
    float _e688 = vs.a;
    if ((_e688 > -0.02)) {
        float _e695 = vs.a;
        local_166 = (_e695 < 7.0);
    } else {
        local_166 = false;
    }
    bool _e699 = local_166;
    if (_e699) {
        float _e703 = vs.a;
        float Rs_2 = ((VC_V * _e703) + VC_RING);
        vec3 P_10 = (C_22 + vec3(0.0, 8.0, 0.0));
        float bq_1 = dot(rd_38, P_10);
        float disc_7 = ((bq_1 * bq_1) - (dot(P_10, P_10) - (Rs_2 * Rs_2)));
        if ((disc_7 > 0.0)) {
            float _e724 = vs.a;
            local_167 = (_e724 > 0.0);
        } else {
            local_167 = false;
        }
        bool _e728 = local_167;
        if (_e728) {
            float sq_7 = sqrt(disc_7);
            th_1 = (bq_1 - sq_7);
            float _e732 = th_1;
            if ((_e732 < 0.0)) {
                th_1 = (bq_1 + sq_7);
            }
            float _e736 = th_1;
            vec3 hp = (rd_38 * _e736);
            float _e738 = th_1;
            if ((_e738 > 0.0)) {
                float _e743 = th_1;
                float _e744 = scene_len_2;
                local_168 = (_e743 < (_e744 + 4.0));
            } else {
                local_168 = false;
            }
            bool _e749 = local_168;
            if (_e749) {
                local_169 = (hp.y > (C_22.y - 4.0));
            } else {
                local_169 = false;
            }
            bool _e758 = local_169;
            if (_e758) {
                float edge_2 = exp((-(sq_7) / ((0.05 * Rs_2) + 8.0)));
                float _e768 = vs.a;
                float sf_1 = (1.0 - smoothstep(3.0, 7.0, _e768));
                vec3 _e774 = project_rel(P_10);
                vec2 _e775 = uv_6;
                dirs = (_e775 - _e774.xy);
                if ((_e774.z < 0.0)) {
                    vec2 _e782 = dirs;
                    dirs = -(_e782);
                }
                float soft = (1.0 - exp((-(sq_7) / ((0.012 * Rs_2) + 3.0))));
                vec2 _e793 = dirs;
                vec2 off_3 = (((normalize((_e793 + vec2(1e-5))) * ((0.009 * edge_2) + (0.002 * exp((-(sq_7) / (0.25 * Rs_2)))))) * sf_1) * soft);
                vec2 _e813 = uv_6;
                vec4 _e816 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e813 - off_3)), 0.0);
                vec3 _e818 = srgb_to_linear(_e816.xyz);
                vec3 _e819 = col_7;
                float _e828 = tr_here;
                col_7 = (_e819 + (((((_e818 - _e181) * clamp(((edge_2 * 4.0) + 0.5), 0.0, 1.0)) * sf_1) * _e828) * soft));
                vec3 _e832 = col_7;
                float _e840 = vs.a;
                float _e847 = tr_here;
                col_7 = (_e832 + (((((vec3(0.1, 0.086, 0.072000004) * edge_2) * exp((-(_e840) / 1.4))) * sf_1) * _e847) * soft));
            }
        }
        vec3 P2_ = (C_22 + vec3(0.0, 60.0, 0.0));
        float tP = dot(P2_, rd_38);
        vec3 hp2_ = ((rd_38 * max(tP, 0.0)) - C_22);
        dr2_ = length(vec2((length(hp2_.xz) - VC_RING), (hp2_.y - 30.0)));
        float _e871 = dr2_;
        float _e872 = scene_len_2;
        dc = ((tP < (_e872 + 60.0)) ? _e871 : 100000.0);
        float a2_1 = dot(rd_38.xz, rd_38.xz);
        float b2_4 = dot(rd_38.xz, C_22.xz);
        float e2_2 = ((b2_4 * b2_4) - (a2_1 * (dot(C_22.xz, C_22.xz) - 78400.0)));
        if ((e2_2 > 0.0)) {
            vec2 tx = ((vec2(b2_4) + (vec2(-1.0, 1.0) * sqrt(e2_2))) / vec2(a2_1));
            vec2 vy_4 = (abs((((rd_38.y * tx) - vec2(C_22.y)) - vec2(30.0))) + mix(vec2(0.0), vec2(100000.0), lessThan(tx, vec2(0.0))));
            dr2_ = min(vy_4.x, vy_4.y);
            float _e929 = scene_len_2;
            vec2 vc = (vy_4 + mix(vec2(0.0), vec2(100000.0), greaterThan(tx, vec2((_e929 + 60.0)))));
            dc = min(vc.x, vc.y);
        }
        float _e941 = vs.a;
        float _e952 = vs.a;
        float fl_6 = ((5.0 * exp((-(max(_e941, 0.0)) / 0.12))) + (0.9 * exp((-(max(_e952, 0.0)) / 1.1))));
        vec3 _e962 = col_7;
        float _e968 = dc;
        float _e977 = dr2_;
        float _e992 = vs.a;
        float _e998 = tr_here;
        col_7 = (_e962 + (((((vec3(3.0, 1.2, 0.3) * fl_6) * (((0.07 / (1.0 + pow((_e968 / 40.0), 2.0))) + (0.025 / (1.0 + pow((_e977 / 220.0), 2.0)))) + 0.008)) * smoothstep(-0.02, 0.02, _e992)) * _e18) * _e998));
    }
    float _e1003 = vs.a;
    if ((_e1003 > 0.0)) {
        float _e1010 = vs.a;
        local_170 = (_e1010 < VC_DUST);
    } else {
        local_170 = false;
    }
    bool _e1014 = local_170;
    if (_e1014) {
        float _e1015 = scene_len_2;
        float _e1016 = cloud_t_2;
        vec3 _e1018 = col_7;
        VcLight _e1019 = l_19;
        vec3 _e1020 = vc_dust(C_22, rd_38, min(_e1015, _e1016), _e1018, _e1019);
        col_7 = _e1020;
    }
    float _e1023 = vs.a;
    if ((_e1023 > 0.25)) {
        float _e1030 = vs.a;
        local_171 = (_e1030 < 7.8);
    } else {
        local_171 = false;
    }
    bool _e1034 = local_171;
    if (_e1034) {
        float _e1035 = scene_len_2;
        float _e1036 = cloud_t_2;
        vec3 _e1038 = col_7;
        VcLight _e1039 = l_19;
        vec3 _e1040 = vc_shells(C_22, rd_38, min(_e1035, _e1036), _e1038, _e1039);
        col_7 = _e1040;
    }
    vec3 eq = -(C_22);
    float _e1046 = vs.c;
    if ((_e1046 > 0.0)) {
        float re = length(eq.xz);
        float _e1055 = vc_land(eq.xz);
        vec2 _e1056 = vc_flow(eq, re, atan(eq.z, eq.x), _e1055);
        eye_e = _e1056.y;
        float _e1060 = vc_land(eq.xz);
        float over = max((eq.y - _e1060), 0.0);
        float _e1064 = eye_e;
        if ((_e1064 > 0.0)) {
            local_172 = (over < 400.0);
        } else {
            local_172 = false;
        }
        bool _e1072 = local_172;
        if (_e1072) {
            float _e1073 = eye_e;
            float _e1076 = vs.dRf;
            float tau_3 = (_e1073 / _e1076);
            float thick = ((smoothstep(0.0, 0.9, tau_3) * (1.0 - smoothstep(4.0, 8.5, tau_3))) * (1.0 - smoothstep(180.0, 400.0, over)));
            float clear = smoothstep(8.0, 16.0, tau_3);
            float _e1103 = vs.thin;
            float V = (mix(mix(3000.0, 26000.0, clear), 170.0, thick) / max((1.0 - _e1103), 0.01));
            float _e1118 = scene_len_2;
            bool _e1120 = sky_3;
            float Lf_1 = min((!(_e1120) ? min(_e1118, 1800.0) : (1800.0 + ((6000.0 - 1800.0) * smoothstep(0.0, 0.15, rd_38.y)))), 6000.0);
            float _e1125 = cloud_t_2;
            float _e1127 = tr_here;
            float L_10 = mix(min(Lf_1, _e1125), Lf_1, clamp(_e1127, 0.0, 1.0));
            vec3 toV = normalize((C_22 + vec3(0.0, 40.0, 0.0)));
            float vg = (pow(clamp(dot(rd_38, toV), 0.0, 1.0), 4.0) * (1.0 - smoothstep(VC_LIFT, VC_RED, _e6)));
            float low = (1.0 - smoothstep(-0.05, 0.5, rd_38.y));
            vec3 fogc = (((vec3(0.032, 0.019, 0.014) * (0.3 + day)) + ((vec3(0.1, 0.023, 0.006) * low) * thick)) + ((vec3(0.2, 0.05, 0.01) * vg) * thick));
            vec3 _e1173 = col_7;
            float _e1179 = eye_e;
            col_7 = mix(_e1173, fogc, ((1.0 - exp((-(L_10) / V))) * smoothstep(0.0, 30.0, _e1179)));
        }
    }
    if ((_e6 > VC_COLLAPSE)) {
        float _e1189 = eye_e;
        local_173 = (_e1189 > -700.0);
    } else {
        local_173 = false;
    }
    bool _e1193 = local_173;
    if (_e1193) {
        float _e1194 = eye_e;
        float wall = smoothstep(-40.0, 40.0, _e1194);
        vec3 dirv = normalize((vec3(eq.x, 0.0, eq.z) + vec3(0.001)));
        if ((wall > 0.0)) {
            float _e1224 = scene_len_2;
            float _e1229 = vc_specks(rd_38, ((cam_1 * 0.0) + vec3(0.0, (-(_e6) * 3.0), 0.0)), ((dirv * 34.0) + vec3(0.0, 7.0, 0.0)), min(_e1224, 40.0), _e6, 0.42, 1.5);
            float _e1230 = eye_e;
            float _e1235 = vs.dRf;
            float ek = (wall * (1.0 - smoothstep(6.0, 11.0, (max(_e1230, 0.0) / _e1235))));
            vec3 _e1243 = col_7;
            col_7 = (_e1243 + (((vec3(2.4, 0.7, 0.12) * _e1229) * ek) * _e18));
        }
        float ash_1 = ((wall * (1.0 - smoothstep(82.0, 87.5, _e6))) * smoothstep(VC_COLLAPSE, 58.0, _e6));
        if ((ash_1 > 0.0)) {
            float _e1268 = scene_len_2;
            float _e1273 = vc_specks(rd_38, cam_1, vec3(1.6, -4.5, 0.9), min(_e1268, 60.0), _e6, 0.42, 1.0);
            vec3 _e1274 = col_7;
            col_7 = mix(_e1274, (vec3(0.28, 0.25, 0.23) * (0.2 + (0.8 * day))), ((clamp(_e1273, 0.0, 1.0) * ash_1) * 0.8));
        }
    }
    float _e1291 = vs.a;
    if ((_e1291 > 0.8)) {
        float _e1298 = vs.a;
        local_174 = (_e1298 < 21.0);
    } else {
        local_174 = false;
    }
    bool _e1302 = local_174;
    if (_e1302) {
        float _e1303 = scene_len_2;
        float _e1304 = cloud_t_2;
        vec4 _e1308 = vc_spray(C_22, rd_38, min(_e1303, (_e1304 + 60.0)), seed_26);
        vec3 _e1309 = col_7;
        col_7 = ((_e1309 * _e1308.w) + (_e1308.xyz * _e18));
    }
    if ((_e6 > 19.0)) {
        local_175 = (_e6 < 52.0);
    } else {
        local_175 = false;
    }
    bool _e1322 = local_175;
    if (_e1322) {
        vec3 _e1323 = col_7;
        float _e1324 = scene_len_2;
        float _e1325 = cloud_t_2;
        float _e1326 = tr_here;
        vec3 _e1327 = vc_bombs_heads(C_22, rd_38, _e1324, _e1325, _e1326);
        col_7 = (_e1323 + (_e1327 * _e18));
    }
    if ((_e6 > 24.0)) {
        local_176 = (_e6 < VC_RED);
    } else {
        local_176 = false;
    }
    bool _e1337 = local_176;
    if (_e1337) {
        float kb = (_e18 * (1.0 - (0.8 * smoothstep(1300.0, 1600.0, -(C_22.y)))));
        vec3 _e1348 = col_7;
        float _e1349 = scene_len_2;
        float _e1350 = cloud_t_2;
        float _e1351 = tr_here;
        vec2 _e1353 = vc_px;
        vec3 _e1354 = vc_bolts(_e322, C_22, seed_26, _e1349, _e1350, _e1351, _e1353);
        col_7 = (_e1348 + (_e1354 * kb));
    }
    bool _e1357 = sky_3;
    if (_e1357) {
        local_177 = (_e6 > 72.0);
    } else {
        local_177 = false;
    }
    bool _e1363 = local_177;
    if (_e1363) {
        local_178 = (sun_3.y > -0.03);
    } else {
        local_178 = false;
    }
    bool _e1370 = local_178;
    if (_e1370) {
        float cth = clamp(dot(rd_38, sun_3), 0.0, 1.0);
        float th_12 = sqrt(max((2.0 * (1.0 - cth)), 0.0));
        float show_1 = (smoothstep(73.0, VC_RED, _e6) * (1.0 - smoothstep(85.0, 87.7, _e6)));
        float _e1389 = tr_here;
        float vis_1 = max((1.0 - exp((-7.0 * (_e1389 + 0.05)))), 0.9);
        float disc_8 = (1.0 - smoothstep(0.052, 0.058, th_12));
        vec3 _e1404 = col_7;
        col_7 = (_e1404 + ((((((vec3(1.15, 0.07, 0.02) * disc_8) + (vec3(0.42, 0.05, 0.02) * exp((-(th_12) / 0.22)))) + (vec3(0.12, 0.03, 0.012) * exp((-(th_12) / 0.8)))) * show_1) * vis_1) * sun_up_1));
    }
    vec3 _e1434 = col_7;
    float _e1435 = scene_len_2;
    float _e1436 = cloud_t_2;
    float _e1437 = tr_here;
    VcLight _e1438 = l_19;
    vec3 _e1439 = vm_over(_e1434, C_22, rd_38, _e1435, _e1436, _e1437, _e1438);
    col_7 = _e1439;
    vec3 _e1440 = col_7;
    vec3 _e1444 = linear_to_srgb(max(_e1440, vec3(0.0)));
    vec2 _e1447 = uv_6;
    vec4 _e1449 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e1447), 0.0);
    vec3 out_3 = mix(_e1449.xyz, _e1444, fade_3);
    float _e1452 = capture();
    if ((_e1452 > 2.5)) {
        vec2 _e1456 = vc_px;
        vec2 sp_3 = floor(_e1456);
        float chk = fract(((sp_3.x + sp_3.y) * 0.5));
        float ycc_y = ((out_3.y * 0.5) + ((out_3.x + out_3.z) * 0.25));
        float ycc_co = (out_3.x - out_3.z);
        float ycc_cg = (out_3.y - ((out_3.x + out_3.z) * 0.5));
        return VcOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return VcOut(vec4(out_3, 1.0), vec4(0.0));
}

void main() {
    StageIn in0_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    StageIn _e1 = vc_jolt(in0_);
    VcOut _e9 = volcano(_e1, 0u, vec4(0.0, 0.0, 0.0, 1.0), 1000000000.0);
    _fs2p_location0 = _e9.c;
    return;
}

