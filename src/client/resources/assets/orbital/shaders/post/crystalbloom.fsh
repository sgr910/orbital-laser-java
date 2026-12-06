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
struct Crystal {
    vec3 B;
    vec3 a;
    vec3 e1_;
    vec3 e2_;
    float R;
    float Rt;
    float Hb;
    float tip;
    vec2 apex;
    vec4 cut;
    float hue;
    float skew;
    float g;
    float s;
};
struct CbChunk {
    vec3 C0_;
    vec3 v;
    vec4 spin;
    vec4 lo;
    vec4 hi;
    vec4 sp;
    float tl;
    float tp;
    float L;
    float wid;
    vec3 A;
    float dy;
};
struct CbDL {
    vec3 crel;
    vec3 Ld;
    vec3 sky_l;
    vec3 sun_l;
    float time;
    float seed;
    float glow_k;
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
const int CB_N = 46;
const int CB_LEADS = 6;
const float CB_FIELD = 150.0;
const float CB_SINK = 40.0;
const float CB_STUMP = 0.5;
const float CB_PUNCH0_ = 3.5;
const float CB_PUNCH_DT = 0.62;
const float CB_BULGE = 0.7;
const float CB_STRUGGLE = 0.9;
const float CB_SURGE = 1.5;
const float CB_BLOOM0_ = 7.6;
const float CB_BLOOM_V = 4.6;
const float CB_RES = 14.0;
const float CB_ORBIT = 15.6;
const float CB_DET = 22.0;
const float CB_END = 31.0;
const float CB_LATE = 59.0;
const float CB_G = 22.0;
const int CB_ORBITERS = 32;
const float CB_BOWL = 88.0;
const float CB_BOWL_D = 28.0;
const float CB_WELL = 10.0;
const float CB_DIG_V = 70.0;
const int CB_CRACKS = 9;
const float CB_CRACK_R = 205.0;
const float CB_SHOCK_V = 170.0;
const uint CB_TAB = 1024u;
const uint CB_ORB = 1056u;
const uint CB_SPB = 1152u;
const uint CB_SPW = 96u;
const uint CB_PCB = 5568u;
const uint CB_PCW = 32u;
const vec2 CB_DIRS[6] = vec2[6](vec2(1.0, 0.0), vec2(0.5, 0.8660254), vec2(-0.5, 0.8660254), vec2(-1.0, 0.0), vec2(-0.5, -0.8660254), vec2(0.5, -0.8660254));
const float CB_WEDGE = 0.5;
const float CB_WEDGE_K = 0.003;
const float CB_WEDGE_MAX = 0.4;
const float CB_IMPACT = 0.15;
const float CB_FADE = 0.25;
const float CB_RISE_END = 6.0;
const float CB_SURGE_END = 6.0;
const float CB_SURGE_BLOOM = 3.0;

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
    uvec4 c_21 = uvec4(roundEven((_e3 * 255.0)));
    return (((c_21.x | (c_21.y << 8u)) | (c_21.z << 16u)) | (c_21.w << 24u));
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
    float n_3 = _group_0_binding_4_fs.view_params.x;
    float f_3 = _group_0_binding_4_fs.view_params.y;
    return ((n_3 * f_3) / ((depth_1 * (f_3 - n_3)) + n_3));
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
    int i_34 = int((_e5 + 0.5));
    if ((i_34 <= 0)) {
        return c_3;
    }
    switch(i_34) {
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
    vec2 i_35 = floor(p_2);
    vec2 f_4 = fract(p_2);
    vec2 u_7 = ((f_4 * f_4) * (vec2(3.0) - (2.0 * f_4)));
    float _e10 = hash21_(i_35);
    float _e15 = hash21_((i_35 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_35 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_35 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_7.x), mix(_e20, _e25, u_7.x), u_7.y);
}

float fbm(vec2 p_3) {
    vec2 o_8 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_8);
    vec2 q2_ = ((q1_ * 2.03) + o_8);
    vec2 q3_ = ((q2_ * 2.03) + o_8);
    vec2 q4_ = ((q3_ * 2.03) + o_8);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_36 = floor(p_4);
    vec3 f_5 = fract(p_4);
    vec3 u_8 = ((f_5 * f_5) * (vec3(3.0) - (2.0 * f_5)));
    float _e10 = hash31_(i_36);
    float _e16 = hash31_((i_36 + vec3(1.0, 0.0, 0.0)));
    float a_9 = mix(_e10, _e16, u_8.x);
    float _e24 = hash31_((i_36 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_36 + vec3(1.0, 1.0, 0.0)));
    float b_6 = mix(_e24, _e30, u_8.x);
    float _e38 = hash31_((i_36 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_36 + vec3(1.0, 0.0, 1.0)));
    float c_22 = mix(_e38, _e44, u_8.x);
    float _e52 = hash31_((i_36 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_36 + vec3(1.0, 1.0, 1.0)));
    float d_9 = mix(_e52, _e58, u_8.x);
    return mix(mix(a_9, b_6, u_8.y), mix(c_22, d_9, u_8.y), u_8.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_5 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_9 = ((q_5 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_5);
    float _e22 = vnoise3_(r_9);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_6 = ((x * 747796405u) + 2891336453u);
    uint w_3 = (((s_6 >> ((s_6 >> 28u) + 4u)) ^ s_6) * 277803737u);
    return ((w_3 >> 22u) ^ w_3);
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
    vec2 i_37 = floor(p_8);
    vec2 f_6 = fract(p_8);
    vec2 u_9 = ((f_6 * f_6) * (vec2(3.0) - (2.0 * f_6)));
    float _e10 = fh21_(i_37);
    float _e15 = fh21_((i_37 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_37 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_37 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e22, _e27, u_9.x), u_9.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_38 = floor(p_10);
    vec3 f_7 = fract(p_10);
    vec3 u_10 = ((f_7 * f_7) * (vec3(3.0) - (2.0 * f_7)));
    float _e10 = fh31_(i_38);
    float _e16 = fh31_((i_38 + vec3(1.0, 0.0, 0.0)));
    float a_10 = mix(_e10, _e16, u_10.x);
    float _e24 = fh31_((i_38 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_38 + vec3(1.0, 1.0, 0.0)));
    float b_7 = mix(_e24, _e30, u_10.x);
    float _e38 = fh31_((i_38 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_38 + vec3(1.0, 0.0, 1.0)));
    float c_23 = mix(_e38, _e44, u_10.x);
    float _e52 = fh31_((i_38 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_38 + vec3(1.0, 1.0, 1.0)));
    float d_10 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_10, b_7, u_10.y), mix(c_23, d_10, u_10.y), u_10.z);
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
    float c_24 = cos(_e0);
    float s_7 = sin(_e0);
    return vec4(c_24, s_7, -(s_7), c_24);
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
    float off_1 = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_11 * len_1));
    float d_11 = length(vec2(off_1, along));
    float w_4 = (wid * (1.0 - (0.75 * u_11)));
    float core_1 = exp(-(pow((d_11 / w_4), 2.0)));
    float g_2 = (1.0 / (1.0 + pow((d_11 / (w_4 * 3.0)), 2.0)));
    return vec3(core_1, (g_2 * g_2), u_11);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_12 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_12 = length((p_14 - (a_2 + (ab_1 * u_12))));
    float ww = (w * (1.0 - (0.65 * u_12)));
    return vec2(exp(-(pow((d_12 / ww), 2.0))), (1.0 / (1.0 + pow((d_12 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_11 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_13 = ((r * cos(a_11)) - (R * 0.5));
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
    vec3 q_8 = (d_2 * 140.0);
    vec3 f_8 = (fract(q_8) - vec3(0.5));
    float _e11 = fh31_((floor(q_8) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_8, f_8)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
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
    vec3 c_25 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_25, _e14, (sky_env * 0.94));
    }
    return c_25;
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
    float c_26 = cos(ang_1);
    float s_8 = sin(ang_1);
    return (((v_3 * c_26) + (cross(a_3, v_3) * s_8)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_26)));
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
    vec3 ta_1 = ((vec3(-1.0) - ro_l) * inv);
    vec3 tb_1 = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta_1, tb_1);
    vec3 thi = max(ta_1, tb_1);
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
    float s_9 = (min(ft, BH_END) - _e24);
    if ((s_9 <= 0.0)) {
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
    float ub = (s_9 / T_in);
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
    vec3 dp_3 = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp_3, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_9);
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
        float dt_4 = ((ub - u_f) * T_in);
        vec3 tdir = ((E1_ * sin(th)) - (E2_ * cos(th)));
        vec3 _e187 = c_10;
        c_10 = (_e187 + (((tdir * 65.0) + (n * 16.0)) * dt_4));
        float _e195 = alive;
        alive = (_e195 * (1.0 - smoothstep(2.5, 4.0, dt_4)));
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
    float b_8 = length((H_2 - (rd_1 * tc)));
    float t0_6 = max((tc - infl), 0.0);
    if ((b_8 < infl)) {
        local_9 = ((tc + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_6);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_6) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_6;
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
                float dt_5 = clamp(((r_10 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_10 * r_10);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_) * _e119) / vec3(((r2_ * r2_) * r_10))) * dt_5)));
                vec3 _e128 = pp;
                vec3 _e129 = v_4;
                pp = (_e128 + (_e129 * dt_5));
                float _e132 = travel;
                travel = (_e132 + (dt_5 * rs_l));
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
                    float dr_2 = length(x_10);
                    if ((dr_2 > 2.34)) {
                        local_14 = (dr_2 < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_10, e1_), dot(x_10, e2_));
                        float rot_1 = ((-(time) * 5.5) / pow(dr_2, 1.5));
                        vec2 q_9 = vec2(((dx.x * cos(rot_1)) - (dx.y * sin(rot_1))), ((dx.x * sin(rot_1)) + (dx.y * cos(rot_1))));
                        float _e197 = fbm(((q_9 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr_2 * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge_1 = (smoothstep(2.34, 2.9899998, dr_2) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr_2)));
                        vec3 tdir_1 = normalize(cross(n_1, x_10));
                        float beta = (0.62 * sqrt((DISK_IN / dr_2)));
                        vec3 _e234 = v_4;
                        float g_3 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr_2), 0.85) * (0.7 + (0.4 * _e197))) * g_3) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge_1) * 1.1), 0.0, 1.0) * disk_env);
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
    vec3 i_39 = floor(p_15);
    vec3 f_9 = (p_15 - i_39);
    vec3 u_14 = (((f_9 * f_9) * f_9) * ((f_9 * ((f_9 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_39);
    float n000_ = dot(_e15, f_9);
    vec3 _e22 = grad3_((i_39 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_9 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_39 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_9 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_39 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_9 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_39 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_9 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_39 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_9 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_39 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_9 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_39 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_9 - vec3(1.0, 1.0, 1.0)));
    float x0_1 = mix(mix(n000_, n100_, u_14.x), mix(n010_, n110_, u_14.x), u_14.y);
    float x1_1 = mix(mix(n001_, n101_, u_14.x), mix(n011_, n111_, u_14.x), u_14.y);
    return ((mix(x0_1, x1_1, u_14.z) * 0.75) + 0.5);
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
    vec2 i_40 = floor(p_17);
    vec2 f_10 = (p_17 - i_40);
    vec2 u_15 = (((f_10 * f_10) * f_10) * ((f_10 * ((f_10 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_40);
    float a_12 = dot(_e15, f_10);
    vec2 _e21 = grad2_((i_40 + vec2(1.0, 0.0)));
    float b_9 = dot(_e21, (f_10 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_40 + vec2(0.0, 1.0)));
    float c_27 = dot(_e31, (f_10 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_40 + vec2(1.0, 1.0)));
    float d_14 = dot(_e41, (f_10 - vec2(1.0, 1.0)));
    return ((mix(mix(a_12, b_9, u_15.x), mix(c_27, d_14, u_15.x), u_15.y) * 0.9) + 0.5);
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
    uint i_41 = uint(fi_4);
    uint s_10 = uint(seed_11);
    float _e5 = mh(i_41, s_10, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_41, s_10, 6u);
        uint c_28 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_28, s_10, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_28, s_10, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_41, s_10, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_41, s_10, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_28, s_10, 3u);
        float _e54 = mh(i_41, s_10, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_41, s_10, 1u);
    float a_13 = (_e60 * TAU);
    float _e65 = mh(i_41, s_10, 2u);
    float r_11 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_41, s_10, 3u);
    return vec3((cos(a_13) * r_11), (sin(a_13) * r_11), (2.5 + (9.5 * _e75)));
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
    float t_2 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_2) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_2) - (a_5 + (ab_2 * _e37)))), t_2, _e42);
}

uint cb_u(uint i_8) {
    uint _e2 = md_len();
    uint _e6 = md_at(min(i_8, (_e2 - 1u)));
    uint _e7 = md_len();
    return ((i_8 < _e7) ? _e6 : 0u);
}

float cb_w(uint i_9) {
    uint _e1 = cb_u(i_9);
    return uintBitsToFloat(_e1);
}

vec2 cb_w2_(uint i_10) {
    float _e1 = cb_w(i_10);
    float _e4 = cb_w((i_10 + 1u));
    return vec2(_e1, _e4);
}

vec3 cb_w3_(uint i_11) {
    float _e1 = cb_w(i_11);
    float _e4 = cb_w((i_11 + 1u));
    float _e7 = cb_w((i_11 + 2u));
    return vec3(_e1, _e4, _e7);
}

vec4 cb_w4_(uint i_12) {
    float _e1 = cb_w(i_12);
    float _e4 = cb_w((i_12 + 1u));
    float _e7 = cb_w((i_12 + 2u));
    float _e10 = cb_w((i_12 + 3u));
    return vec4(_e1, _e4, _e7, _e10);
}

uint cb_sp(int i_13) {
    return (CB_SPB + (uint(i_13) * CB_SPW));
}

vec4 cb_place(int i_14, float seed_16) {
    uint _e2 = cb_sp(i_14);
    vec4 _e3 = cb_w4_(_e2);
    return _e3;
}

vec4 cb_form(int i_15, float seed_17, vec4 p_19) {
    uint _e3 = cb_sp(i_15);
    vec4 _e6 = cb_w4_((_e3 + 4u));
    return _e6;
}

vec4 cb_break(int i_16, float seed_18, float ph) {
    uint _e3 = cb_sp(i_16);
    vec4 _e6 = cb_w4_((_e3 + 8u));
    return _e6;
}

float cb_hue_of(int i_17) {
    uint _e1 = cb_sp(i_17);
    float _e4 = cb_w((_e1 + 12u));
    return _e4;
}

vec3 cb_axis(vec4 f) {
    return vec3((sin(f.y) * cos(f.z)), cos(f.y), (sin(f.y) * sin(f.z)));
}

mat2x3 cb_frame(vec3 a_6, float rot) {
    vec3 u_16 = normalize(cross(a_6, vec3(0.0, 0.0, 1.0)));
    vec3 w_6 = cross(u_16, a_6);
    float c_29 = cos(rot);
    float s_11 = sin(rot);
    return mat2x3(((u_16 * c_29) + (w_6 * s_11)), ((-(u_16) * s_11) + (w_6 * c_29)));
}

vec2 cb_apex(int i_18, float seed_19) {
    uint _e2 = cb_sp(i_18);
    vec2 _e5 = cb_w2_((_e2 + 14u));
    return _e5;
}

float cb_ease(float x_6) {
    float y_1 = (1.0 - clamp(x_6, 0.0, 1.0));
    return (1.0 - ((y_1 * y_1) * y_1));
}

float cb_jolt(float s_2, float at, float k_3) {
    return ((s_2 > at) ? exp((-((s_2 - at)) * k_3)) : 0.0);
}

vec2 cb_grow(int i_19, float s_3, float ph_1) {
    float g = 0.0;
    if ((s_3 <= 0.0)) {
        return vec2(0.0);
    }
    if ((i_19 < CB_LEADS)) {
        if ((s_3 < 0.1)) {
            float _e15 = cb_ease((s_3 / 0.1));
            g = (0.06 * _e15);
        } else {
            if ((s_3 < 0.34)) {
                g = mix(0.06, 0.068, ((s_3 - 0.1) / 0.24));
            } else {
                if ((s_3 < 0.42)) {
                    float _e33 = cb_ease(((s_3 - 0.34) / 0.08));
                    g = mix(0.068, 0.1, _e33);
                } else {
                    if ((s_3 < 0.66)) {
                        g = mix(0.1, 0.108, ((s_3 - 0.42) / 0.24));
                    } else {
                        if ((s_3 < 0.74)) {
                            float _e52 = cb_ease(((s_3 - 0.66) / 0.08));
                            g = mix(0.108, 0.14, _e52);
                        } else {
                            if ((s_3 < CB_STRUGGLE)) {
                                g = (0.14 - (0.006 * smoothstep(0.74, CB_STRUGGLE, s_3)));
                            } else {
                                float x_11 = ((s_3 - CB_STRUGGLE) / CB_SURGE);
                                if ((x_11 < 1.0)) {
                                    g = mix(0.134, 1.03, (1.0 - pow((1.0 - x_11), 2.6)));
                                } else {
                                    float y_2 = clamp(((x_11 - 1.0) * 1.5), 0.0, 1.0);
                                    g = mix(1.03, 1.0, ((y_2 * y_2) * (3.0 - (2.0 * y_2))));
                                }
                            }
                        }
                    }
                }
            }
        }
        float strain = (smoothstep(0.75, CB_STRUGGLE, s_3) * float((s_3 < CB_STRUGGLE)));
        float _e108 = cb_jolt(s_3, 0.0, 9.0);
        float _e114 = cb_jolt(s_3, 0.34, 10.0);
        float _e120 = cb_jolt(s_3, 0.66, 10.0);
        float _e129 = cb_jolt(s_3, CB_STRUGGLE, 3.0);
        float sh_1 = ((((((0.25 * float((s_3 < CB_STRUGGLE))) + (1.6 * _e108)) + (1.2 * _e114)) + (1.3 * _e120)) + (1.4 * strain)) + (2.4 * _e129));
        float _e133 = g;
        return vec2(_e133, sh_1);
    }
    float d_15 = (1.3 + (2.2 * clamp((ph_1 / 260.0), 0.0, 1.0)));
    float x_12 = (s_3 / d_15);
    float _e145 = cb_ease((x_12 / 0.12));
    float _e152 = cb_ease(((x_12 - 0.18) / 0.3));
    float _e160 = cb_ease(((x_12 - 0.55) / 0.45));
    float g_4 = (((0.3 * _e145) + (0.4 * _e152)) + (0.3 * _e160));
    float _e166 = cb_jolt(s_3, 0.0, 8.0);
    float _e172 = cb_jolt(s_3, (0.18 * d_15), 9.0);
    float _e179 = cb_jolt(s_3, (0.55 * d_15), 9.0);
    float sh_2 = (((0.5 * _e166) + (0.3 * _e172)) + (0.2 * _e179));
    return vec2(g_4, (sh_2 * (0.5 + (ph_1 / 120.0))));
}

float cb_dig_t(float r_4) {
    return (22.1 + (r_4 / CB_DIG_V));
}

float cb_open(vec2 rel2_, float r_5, float time_1) {
    float _e5 = gnoise2_((rel2_ * 0.05));
    float n_4 = (_e5 - 0.5);
    float _e13 = cb_dig_t(((r_5 + 20.0) + (6.0 * n_4)));
    return smoothstep(0.0, 0.25, (time_1 - _e13));
}

float cb_crack_t(float r_6) {
    float shock = (22.2 + (r_6 / CB_SHOCK_V));
    float _e7 = cb_dig_t((r_6 + 20.0));
    return max(shock, (_e7 + 0.05));
}

vec2 cb_crack(int i_20, float seed_20) {
    vec2 _e7 = cb_w2_((1025u + (uint(i_20) * 2u)));
    return _e7;
}

vec4 cb_plane(Crystal c_11, int k_4) {
    if ((k_4 < 6)) {
        vec2 cs_1 = CB_DIRS[k_4];
        float tp = ((c_11.R - c_11.Rt) / max((c_11.Hb + CB_SINK), 1.0));
        float sk_1 = (1.0 + (c_11.skew * (fract(((c_11.hue * 91.7) + (float(k_4) * 0.618))) - 0.5)));
        return vec4(cs_1.x, tp, cs_1.y, ((c_11.R - (tp * CB_SINK)) * sk_1));
    }
    if ((k_4 < 12)) {
        vec2 cs_2 = CB_DIRS[(k_4 - 6)];
        float m_4 = ((c_11.Rt - (dot(cs_2, c_11.apex) * c_11.Rt)) / max(c_11.tip, 0.5));
        return vec4(cs_2.x, m_4, cs_2.y, (c_11.Rt + (m_4 * c_11.Hb)));
    }
    if ((k_4 == 12)) {
        return vec4(0.0, -1.0, 0.0, 40.0);
    }
    return vec4(c_11.cut.y, 1.0, c_11.cut.z, ((c_11.cut.w > 0.5) ? c_11.cut.x : 10000000.0));
}

vec3 cb_hit(Crystal c_12, vec3 o_1, vec3 d_3) {
    float t0_ = -1000000000.0;
    float t1_ = 1000000000.0;
    int kin = 0;
    int k_5 = 0;
    bool local_18 = false;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e39 = k_5;
            k_5 = (_e39 + 1);
        }
        loop_init_2 = false;
        int _e11 = k_5;
        if ((_e11 < 14)) {
        } else {
            break;
        }
        {
            int _e14 = k_5;
            vec4 _e15 = cb_plane(c_12, _e14);
            float dn = dot(_e15.xyz, d_3);
            float num = (_e15.w - dot(_e15.xyz, o_1));
            if ((abs(dn) < 1e-7)) {
                if ((num < 0.0)) {
                    return vec3(-1.0, -1.0, 0.0);
                }
                continue;
            }
            float t_3 = (num / dn);
            if ((dn < 0.0)) {
                float _e34 = t0_;
                if ((t_3 > _e34)) {
                    t0_ = t_3;
                    int _e36 = k_5;
                    kin = _e36;
                }
            } else {
                float _e37 = t1_;
                t1_ = min(_e37, t_3);
            }
        }
    }
    float _e42 = t0_;
    float _e43 = t1_;
    if (!((_e42 > _e43))) {
        float _e48 = t1_;
        local_18 = (_e48 < 0.0);
    } else {
        local_18 = true;
    }
    bool _e52 = local_18;
    if (_e52) {
        return vec3(-1.0, -1.0, 0.0);
    }
    float _e57 = t0_;
    float _e58 = t1_;
    int _e59 = kin;
    return vec3(_e57, _e58, float(_e59));
}

vec2 cb_exit(Crystal c_13, vec3 q_3, vec3 d_4) {
    float t1_1 = 1000000000.0;
    int kout = 0;
    int k_6 = 0;
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e26 = k_6;
            k_6 = (_e26 + 1);
        }
        loop_init_3 = false;
        int _e9 = k_6;
        if ((_e9 < 14)) {
        } else {
            break;
        }
        {
            int _e12 = k_6;
            vec4 _e13 = cb_plane(c_13, _e12);
            float dn_1 = dot(_e13.xyz, d_4);
            if ((dn_1 > 1e-7)) {
                float t_4 = ((_e13.w - dot(_e13.xyz, q_3)) / dn_1);
                float _e23 = t1_1;
                if ((t_4 < _e23)) {
                    t1_1 = t_4;
                    int _e25 = k_6;
                    kout = _e25;
                }
            }
        }
    }
    float _e29 = t1_1;
    int _e32 = kout;
    return vec2(max(_e29, 0.0), float(_e32));
}

Crystal cb_crystal(int i_21, float seed_21, float time_2, vec3 crel) {
    Crystal c_14 = Crystal(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec2(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0);
    float lean = 0.0;
    vec4 _e5 = cb_place(i_21, seed_21);
    vec4 _e6 = cb_form(i_21, seed_21, _e5);
    vec2 _e10 = cb_grow(i_21, (time_2 - _e5.z), _e5.w);
    float fi_10 = float(i_21);
    c_14.s = (time_2 - _e5.z);
    c_14.g = _e10.x;
    vec3 sh_3 = ((vec3((sin(((time_2 * 41.0) + (fi_10 * 1.3))) + (0.5 * sin(((time_2 * 73.0) + fi_10)))), 0.0, (sin(((time_2 * 37.0) + (fi_10 * 2.1))) + (0.5 * sin(((time_2 * 67.0) + (fi_10 * 0.7)))))) * _e10.y) * 0.35);
    c_14.B = ((crel + vec3(_e5.x, 0.0, _e5.y)) + sh_3);
    lean = _e6.y;
    if ((i_21 < CB_LEADS)) {
        float _e66 = c_14.s;
        lean = ((_e6.y * (1.0 + (0.6 * (1.0 - smoothstep(CB_STRUGGLE, 1.7, _e66))))) + (0.003 * _e10.y));
    }
    float _e81 = lean;
    vec3 _e85 = cb_axis(vec4(_e6.x, _e81, _e6.z, _e6.w));
    c_14.a = _e85;
    vec3 _e87 = c_14.a;
    mat2x3 _e89 = cb_frame(_e87, _e6.w);
    c_14.e1_ = _e89[0];
    c_14.e2_ = _e89[1];
    float H_4 = (_e5.w * _e10.x);
    float w_7 = (0.38 + (0.62 * clamp((_e10.x * 1.15), 0.0, 1.0)));
    c_14.R = (_e6.x * w_7);
    float _e110 = c_14.R;
    c_14.Rt = (_e110 * 0.8);
    float _e115 = c_14.Rt;
    uint _e116 = cb_sp(i_21);
    float _e119 = cb_w((_e116 + 13u));
    c_14.tip = min((_e115 * (1.3 + (1.5 * _e119))), (H_4 + 20.0));
    c_14.skew = 0.35;
    float _e132 = c_14.tip;
    c_14.Hb = (H_4 - _e132);
    vec2 _e135 = cb_apex(i_21, seed_21);
    c_14.apex = _e135;
    c_14.cut = vec4(0.0);
    float _e140 = cb_hue_of(i_21);
    c_14.hue = _e140;
    Crystal _e141 = c_14;
    return _e141;
}

vec3 cb_to(Crystal c_15, vec3 x_7) {
    return vec3(dot(x_7, c_15.e1_), dot(x_7, c_15.a), dot(x_7, c_15.e2_));
}

vec3 cb_from(Crystal c_16, vec3 v_6) {
    return (((c_16.e1_ * v_6.x) + (c_16.a * v_6.y)) + (c_16.e2_ * v_6.z));
}

vec3 cb_hue(float x_8) {
    vec3 pal[6] = vec3[6](vec3(0.58, 0.32, 1.0), vec3(0.92, 0.32, 0.92), vec3(1.0, 0.5, 0.75), vec3(0.8, 0.86, 1.0), vec3(0.3, 0.8, 1.0), vec3(0.32, 0.38, 1.0));
    float h_6 = (fract(x_8) * 6.0);
    int i_42 = int(floor(h_6));
    float f_11 = smoothstep(0.0, 1.0, (h_6 - floor(h_6)));
    vec3 _e38 = pal[i_42];
    vec3 _e44 = pal[((i_42 + 1) % 6)];
    return mix(_e38, _e44, f_11);
}

vec3 cb_spectrum(float x_9) {
    float h_7 = clamp(x_9, 0.0, 1.0);
    return (clamp(vec3((1.5 - (abs((h_7 - 0.15)) * 4.5)), (1.5 - (abs((h_7 - 0.45)) * 4.5)), (1.5 - (abs((h_7 - 0.78)) * 4.5))), vec3(0.0), vec3(1.0)) + (vec3(0.5, 0.0, 0.5) * smoothstep(0.85, 1.0, h_7)));
}

vec3 cb_prism(float lat, vec3 own) {
    vec3 _e9 = cb_spectrum((0.5 + (0.5 * clamp(lat, -1.2, 1.2))));
    vec3 sp = (_e9 * vec3(1.0, 0.7, 1.0));
    return mix((own * 1.2), sp, smoothstep(0.1, 0.6, abs(lat)));
}

vec3 cb_env(vec3 v_7, vec3 sky_c, vec3 sun, float day, float dark, vec3 glow) {
    vec3 e = vec3(0.0);
    float up = v_7.y;
    vec3 zen = (mix(vec3(0.01, 0.012, 0.03), (sky_c * 0.8), day) * (1.0 - (0.6 * dark)));
    vec3 hor = (mix(vec3(0.03, 0.035, 0.07), ((sky_c * 1.25) + vec3(0.15)), day) * (1.0 - (0.5 * dark)));
    e = mix(hor, zen, smoothstep(0.0, 0.6, up));
    vec3 ground_1 = (((vec3(0.05, 0.05, 0.045) * (0.2 + (0.8 * day))) * (1.0 - (0.5 * dark))) + (glow * 0.5));
    vec3 _e56 = e;
    e = mix(_e56, ground_1, smoothstep(0.02, -0.12, up));
    float sd = max(dot(v_7, sun), 0.0);
    vec3 _e64 = e;
    e = ((_e64 + ((vec3(6.0, 5.6, 5.0) * pow(sd, 900.0)) * day)) + (((vec3(0.6, 0.55, 0.5) * pow(sd, 18.0)) * day) * 0.4));
    vec3 _e85 = e;
    return _e85;
}

float cb_occ(float t_1, float scene_len_1, bool sky_1, bool cloud) {
    bool local_19 = false;
    if (!(sky_1)) {
        local_19 = (t_1 < scene_len_1);
    } else {
        local_19 = true;
    }
    bool _e12 = local_19;
    return (_e12 ? 1.0 : (cloud ? 0.5 : 0.0));
}

vec4 cb_shard(vec3 rd_3, vec3 C, float sz, float ln, vec3 ax_2, float ang_4, float tmax) {
    bool local_20 = false;
    bool local_21 = false;
    float t0_1 = -1000000000.0;
    float t1_2 = 1000000000.0;
    vec3 nin = vec3(0.0, 1.0, 0.0);
    int k_7 = 0;
    bool local_22 = false;
    bool local_23 = false;
    float tc_1 = dot(C, rd_3);
    float bound = (max(sz, ln) * 1.05);
    float dc2_ = (dot(C, C) - (tc_1 * tc_1));
    if (!((tc_1 < 0.0))) {
        local_20 = (dc2_ > (bound * bound));
    } else {
        local_20 = true;
    }
    bool _e22 = local_20;
    if (!(_e22)) {
        local_21 = ((tc_1 - bound) > tmax);
    } else {
        local_21 = true;
    }
    bool _e29 = local_21;
    if (_e29) {
        return vec4(-1.0);
    }
    vec3 _e34 = rot_axis(-(C), ax_2, -(ang_4));
    vec3 _e36 = rot_axis(rd_3, ax_2, -(ang_4));
    bool loop_init_4 = true;
    while(true) {
        if (!loop_init_4) {
            int _e93 = k_7;
            k_7 = (_e93 + 1);
        }
        loop_init_4 = false;
        int _e48 = k_7;
        if ((_e48 < 8)) {
        } else {
            break;
        }
        {
            int _e51 = k_7;
            int _e60 = k_7;
            int _e69 = k_7;
            vec3 n_5 = vec3(((((_e51 & 1) == 0) ? 1.0 : -1.0) / sz), ((((_e60 & 2) == 0) ? 1.0 : -1.0) / ln), ((((_e69 & 4) == 0) ? 1.0 : -1.0) / sz));
            float dn_2 = dot(n_5, _e36);
            float num_1 = (1.0 - dot(n_5, _e34));
            if ((abs(dn_2) < 1e-8)) {
                continue;
            }
            float t_5 = (num_1 / dn_2);
            if ((dn_2 < 0.0)) {
                float _e89 = t0_1;
                if ((t_5 > _e89)) {
                    t0_1 = t_5;
                    nin = n_5;
                }
            } else {
                float _e91 = t1_2;
                t1_2 = min(_e91, t_5);
            }
        }
    }
    float _e96 = t0_1;
    float _e97 = t1_2;
    if (!((_e96 > _e97))) {
        float _e102 = t0_1;
        local_22 = (_e102 < 0.0);
    } else {
        local_22 = true;
    }
    bool _e106 = local_22;
    if (!(_e106)) {
        float _e110 = t0_1;
        local_23 = (_e110 > tmax);
    } else {
        local_23 = true;
    }
    bool _e113 = local_23;
    if (_e113) {
        return vec4(-1.0);
    }
    float _e116 = t0_1;
    vec3 _e117 = nin;
    vec3 _e118 = rot_axis(_e117, ax_2, ang_4);
    return vec4(_e116, normalize(_e118));
}

vec3 cb_h3_(int f_1, uint k_8, float seed_22) {
    uvec3 _e6 = pcg3d(uvec3(uint(f_1), k_8, uint(seed_22)));
    return (vec3(_e6) * 2.3283064e-10);
}

int cb_nseg(float R_1, float span) {
    return min(max(int((span / (10.0 + (R_1 * 1.1)))), 2), 6);
}

float cb_cut_h(int i_22, int k_9, int nseg, float h0_, float span_1, float seed_23) {
    float tot = 0.0;
    float at_1 = 0.0;
    int j = 0;
    bool loop_init_5 = true;
    while(true) {
        if (!loop_init_5) {
            int _e32 = j;
            j = (_e32 + 1);
        }
        loop_init_5 = false;
        int _e12 = j;
        if ((_e12 < 6)) {
        } else {
            break;
        }
        {
            int _e15 = j;
            if ((_e15 >= nseg)) {
                break;
            }
            int _e19 = j;
            vec3 _e22 = cb_h3_(((i_22 * 16) + _e19), 501u, seed_23);
            float w_8 = (0.45 + _e22.x);
            int _e26 = j;
            if ((_e26 < k_9)) {
                float _e28 = at_1;
                at_1 = (_e28 + w_8);
            }
            float _e30 = tot;
            tot = (_e30 + w_8);
        }
    }
    float _e35 = at_1;
    float _e37 = tot;
    return (h0_ + ((span_1 * _e35) / _e37));
}

vec4 cb_cut_at(int i_23, int k_10, int nseg_1, float h, float span_2, float R_2, float seed_24) {
    vec3 _e11 = cb_h3_(((i_23 * 16) + k_10), 502u, seed_24);
    vec2 t_6 = ((_e11.xy - vec2(0.5)) * min(1.1, (((0.4 * span_2) / float(nseg_1)) / R_2)));
    return vec4(t_6.x, 1.0, t_6.y, h);
}

vec4 cb_cut_plane(int i_24, int k_11, int nseg_2, float h0_1, float span_3, float R_3, float seed_25) {
    float _e7 = cb_cut_h(i_24, k_11, nseg_2, h0_1, span_3, seed_25);
    vec4 _e8 = cb_cut_at(i_24, k_11, nseg_2, _e7, span_3, R_3, seed_25);
    return _e8;
}

float cb_bowl_dep(float r_7) {
    float u_17 = clamp((r_7 / CB_BOWL), 0.0, 1.0);
    return ((r_7 < CB_BOWL) ? (CB_BOWL_D * pow((1.0 - (u_17 * u_17)), 0.75)) : 0.0);
}

float cb_drop(int f_2) {
    uint i_43 = uint(f_2);
    uint _e2 = md_len();
    if ((i_43 >= _e2)) {
        return 0.0;
    }
    uint _e5 = md_at(i_43);
    float v_9 = uintBitsToFloat(_e5);
    return ((abs(v_9) <= 60.0) ? clamp(v_9, -60.0, 60.0) : 0.0);
}

CbChunk cb_chunk(int i_25, int k_12, int half_, float seed_26, vec3 F, vec3 a_7, vec3 e1_1, vec3 e2_1, float R_4, int nseg_3, float ylo, float yhi) {
    CbChunk o_2 = CbChunk(vec3(0.0), vec3(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0, vec3(0.0), 0.0);
    bool local_24 = false;
    float ym = 0.0;
    vec2 cx = vec2(0.0);
    if ((R_4 > 11.0)) {
        local_24 = (k_12 < (nseg_3 - 1));
    } else {
        local_24 = false;
    }
    bool split = local_24;
    ym = ((ylo + yhi) * 0.5);
    if ((k_12 == (nseg_3 - 1))) {
        ym = (ylo + ((yhi - ylo) * 0.4));
    }
    o_2.sp = vec4(0.0, 0.0, 0.0, 10000000.0);
    o_2.wid = R_4;
    if (split) {
        vec3 _e47 = cb_h3_(((i_25 * 16) + k_12), 503u, seed_26);
        float ph_2 = (_e47.x * TAU);
        vec2 n_6 = vec2(cos(ph_2), sin(ph_2));
        float w_9 = (((_e47.y - 0.5) * R_4) * 0.5);
        o_2.sp = ((half_ == 1) ? vec4(-(n_6.x), 0.0, -(n_6.y), -(w_9)) : vec4(n_6.x, 0.0, n_6.y, w_9));
        cx = (n_6 * (w_9 + ((((half_ == 1) ? 1.0 : -1.0) * R_4) * 0.45)));
        o_2.wid = (R_4 * 0.6);
    }
    o_2.L = (yhi - ylo);
    o_2.A = a_7;
    float _e93 = cx.x;
    float _e96 = ym;
    float _e100 = cx.y;
    o_2.C0_ = (((F + (e1_1 * _e93)) + (a_7 * _e96)) + (e2_1 * _e100));
    int f_12 = (((i_25 * 16) + (k_12 * 2)) + half_);
    vec3 _e110 = cb_h3_(f_12, 504u, seed_26);
    vec3 _e112 = cb_h3_(f_12, 505u, seed_26);
    float _e115 = o_2.C0_.x;
    float _e120 = o_2.C0_.z;
    vec2 out_ = normalize(vec2((_e115 + 0.01), _e120));
    float az = ((_e110.y - 0.5) * 0.9);
    vec2 o2_ = vec2(((out_.x * cos(az)) - (out_.y * sin(az))), ((out_.x * sin(az)) + (out_.y * cos(az))));
    float vy = (6.0 + (17.0 * _e110.z));
    float _e149 = o_2.wid;
    float _e151 = o_2.L;
    float mass = (1.4 - (0.5 * clamp(((_e149 * _e151) / 600.0), 0.0, 1.0)));
    float _e162 = o_2.C0_.y;
    float y0_1 = max(_e162, 0.0);
    float tl0_ = ((vy + sqrt(((vy * vy) + (44.0 * y0_1)))) / CB_G);
    vec3 _e183 = o_2.C0_;
    float vh = min((((11.0 + (26.0 * _e110.x)) + (y0_1 * 0.08)) * mass), (max((225.0 - length(_e183.xz)), 10.0) / tl0_));
    vec3 _e193 = o_2.C0_;
    float r1_ = length((_e193.xz + ((o2_ * vh) * tl0_)));
    float _e202 = cb_bowl_dep(r1_);
    o_2.tl = ((vy + sqrt(((vy * vy) + (44.0 * (y0_1 + _e202))))) / CB_G);
    vec3 _e211 = o_2.C0_;
    float _e215 = o_2.tl;
    float rl = length((_e211.xz + ((o2_ * vh) * _e215)));
    float _e221 = o_2.tl;
    float _e223 = o_2.tl;
    float _e226 = cb_dig_t((rl + 20.0));
    float _e236 = o_2.tl;
    o_2.tp = max(((rl < 150.0) ? max(_e223, ((_e226 + 0.15) - CB_DET)) : _e221), (_e236 + 0.16));
    o_2.v = vec3((o2_.x * vh), vy, (o2_.y * vh));
    float _e247 = cb_drop(f_12);
    o_2.dy = _e247;
    float _e256 = o_2.L;
    float _e262 = o_2.wid;
    float rate = ((((0.8 + (2.6 * _e112.x)) * 14.0) / ((14.0 + (_e256 * 0.35)) + (_e262 * 0.25))) * ((_e112.y > 0.5) ? 1.0 : -1.0));
    o_2.spin = vec4(normalize(((_e112 - vec3(0.5)) + vec3(0.0, 0.01, 0.0))), rate);
    CbChunk _e285 = o_2;
    return _e285;
}

void cb_chunk_cuts(inout CbChunk o_3, int i_26, int k_13, int nseg_4, float ylo_1, float yhi_1, float span_4, float R_5, vec4 brk, float seed_27) {
    bool local_25 = false;
    if ((k_13 == 0)) {
        local_25 = (brk.x > 0.5);
    } else {
        local_25 = false;
    }
    bool _e18 = local_25;
    if (_e18) {
        o_3.lo = vec4(-(brk.z), -1.0, -(brk.w), -(brk.x));
    } else {
        vec4 _e29 = cb_cut_at(i_26, k_13, nseg_4, ylo_1, span_4, R_5, seed_27);
        o_3.lo = -(_e29);
    }
    vec4 _e34 = cb_cut_at(i_26, (k_13 + 1), nseg_4, yhi_1, span_4, R_5, seed_27);
    o_3.hi = ((k_13 == (nseg_4 - 1)) ? vec4(0.0, 1.0, 0.0, 10000000.0) : _e34);
    return;
}

vec4 cb_chunk_at(CbChunk o_4, float dt) {
    vec3 P = vec3(0.0);
    float tf_1 = min(dt, o_4.tl);
    P = ((o_4.C0_ + (o_4.v * tf_1)) - vec3(0.0, (((11.0 * tf_1) * tf_1) - ((o_4.dy * tf_1) / o_4.tl)), 0.0));
    if ((dt > o_4.tl)) {
        vec3 vl = normalize((o_4.v + vec3(0.0, ((o_4.dy / o_4.tl) - (CB_G * o_4.tl)), 0.0)));
        vec3 _e43 = rot_axis(o_4.A, o_4.spin.xyz, (o_4.spin.w * o_4.tl));
        float ay = _e43.y;
        float hv_1 = (0.25 * ((o_4.L * abs(ay)) + ((2.0 * o_4.wid) * sqrt(max((1.0 - (ay * ay)), 0.0)))));
        float wd = min((CB_WEDGE + ((CB_WEDGE_K * (o_4.L + o_4.wid)) * (o_4.L + o_4.wid))), ((CB_WEDGE_MAX * hv_1) / max(abs(vl.y), 0.3)));
        float u_18 = (1.0 - clamp(((dt - o_4.tl) / CB_IMPACT), 0.0, 1.0));
        vec3 _e87 = P;
        P = (_e87 + ((vl * wd) * (1.0 - ((u_18 * u_18) * u_18))));
    }
    vec3 _e95 = P;
    return vec4(_e95, (o_4.spin.w * tf_1));
}

float cb_chunk_scale(CbChunk o_5, float dt_1) {
    float u_19 = clamp((dt_1 / o_5.tl), 0.0, 1.0);
    return (1.0 - (((0.5 * u_19) * u_19) * (3.0 - (2.0 * u_19))));
}

vec4 cb_piece_at(uint pb, vec4 vt, float dt_2) {
    vec3 P_1 = vec3(0.0);
    float tl_1 = vt.w;
    vec3 v_10 = vt.xyz;
    uint _e7 = cb_u((pb + 3u));
    float _e9 = cb_drop(int(_e7));
    float _e12 = cb_w((pb + 11u));
    float tf_2 = min(dt_2, tl_1);
    vec3 _e14 = cb_w3_(pb);
    P_1 = ((_e14 + (v_10 * tf_2)) - vec3(0.0, (((11.0 * tf_2) * tf_2) - ((_e9 * tf_2) / tl_1)), 0.0));
    if ((dt_2 > tl_1)) {
        vec3 vl_1 = normalize((v_10 + vec3(0.0, ((_e9 / tl_1) - (CB_G * tl_1)), 0.0)));
        float _e40 = cb_w((pb + 29u));
        float _e44 = cb_w((pb + 28u));
        float wd_1 = min(_e40, ((CB_WEDGE_MAX * _e44) / max(abs(vl_1.y), 0.3)));
        float u_20 = (1.0 - clamp(((dt_2 - tl_1) / CB_IMPACT), 0.0, 1.0));
        vec3 _e58 = P_1;
        P_1 = (_e58 + ((vl_1 * wd_1) * (1.0 - ((u_20 * u_20) * u_20))));
    }
    vec3 _e66 = P_1;
    return vec4(_e66, (_e12 * tf_2));
}

float cb_piece_scale(float tl, float dt_3) {
    float u_21 = clamp((dt_3 / tl), 0.0, 1.0);
    return (1.0 - (((0.5 * u_21) * u_21) * (3.0 - (2.0 * u_21))));
}

vec4 cb_piece_plane(uint sb, uint pb_1, int k_14) {
    vec4 _e9 = cb_w4_(((sb + 40u) + (uint(k_14) * 4u)));
    vec4 _e18 = cb_w4_(((pb_1 + 12u) + (uint((k_14 - 13)) * 4u)));
    return ((k_14 >= 13) ? _e18 : _e9);
}

vec3 cb_hit_t(uint sb_1, vec3 o_6, vec3 d_5, uint pb_2) {
    float t0_2 = -1000000000.0;
    float t1_3 = 1000000000.0;
    int kin_1 = 0;
    int k_15 = 0;
    bool local_26 = false;
    bool loop_init_6 = true;
    while(true) {
        if (!loop_init_6) {
            int _e60 = k_15;
            k_15 = (_e60 + 1);
        }
        loop_init_6 = false;
        int _e12 = k_15;
        if ((_e12 < 16)) {
        } else {
            break;
        }
        {
            int _e17 = k_15;
            vec4 _e22 = cb_w4_(((sb_1 + 40u) + (uint(_e17) * 4u)));
            int _e25 = k_15;
            vec4 _e32 = cb_w4_(((pb_2 + 12u) + (uint((_e25 - 13)) * 4u)));
            int _e33 = k_15;
            vec4 pl_1 = ((_e33 >= 13) ? _e32 : _e22);
            float dn_3 = dot(pl_1.xyz, d_5);
            float num_2 = (pl_1.w - dot(pl_1.xyz, o_6));
            if ((abs(dn_3) < 1e-7)) {
                if ((num_2 < 0.0)) {
                    return vec3(-1.0, -1.0, 0.0);
                }
                continue;
            }
            float t_7 = (num_2 / dn_3);
            if ((dn_3 < 0.0)) {
                float _e55 = t0_2;
                if ((t_7 > _e55)) {
                    t0_2 = t_7;
                    int _e57 = k_15;
                    kin_1 = _e57;
                }
            } else {
                float _e58 = t1_3;
                t1_3 = min(_e58, t_7);
            }
        }
    }
    float _e63 = t0_2;
    float _e64 = t1_3;
    if (!((_e63 > _e64))) {
        float _e69 = t1_3;
        local_26 = (_e69 < 0.0);
    } else {
        local_26 = true;
    }
    bool _e73 = local_26;
    if (_e73) {
        return vec3(-1.0, -1.0, 0.0);
    }
    float _e78 = t0_2;
    float _e79 = t1_3;
    int _e80 = kin_1;
    return vec3(_e78, _e79, float(_e80));
}

vec3 cb_hit3_(Crystal c_17, vec3 o_7, vec3 d_6, vec4 x0_, vec4 x1_, vec4 x2_) {
    float t0_3 = -1000000000.0;
    float t1_4 = 1000000000.0;
    int kin_2 = 0;
    int k_16 = 0;
    vec4 pl = vec4(0.0);
    bool local_27 = false;
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            int _e56 = k_16;
            k_16 = (_e56 + 1);
        }
        loop_init_7 = false;
        int _e14 = k_16;
        if ((_e14 < 16)) {
        } else {
            break;
        }
        {
            pl = vec4(0.0);
            int _e19 = k_16;
            if ((_e19 < 13)) {
                int _e22 = k_16;
                vec4 _e23 = cb_plane(c_17, _e22);
                pl = _e23;
            } else {
                int _e24 = k_16;
                if ((_e24 == 13)) {
                    pl = x0_;
                } else {
                    int _e27 = k_16;
                    if ((_e27 == 14)) {
                        pl = x1_;
                    } else {
                        pl = x2_;
                    }
                }
            }
            vec4 _e30 = pl;
            float dn_4 = dot(_e30.xyz, d_6);
            float _e34 = pl.w;
            vec4 _e35 = pl;
            float num_3 = (_e34 - dot(_e35.xyz, o_7));
            if ((abs(dn_4) < 1e-7)) {
                if ((num_3 < 0.0)) {
                    return vec3(-1.0, -1.0, 0.0);
                }
                continue;
            }
            float t_8 = (num_3 / dn_4);
            if ((dn_4 < 0.0)) {
                float _e51 = t0_3;
                if ((t_8 > _e51)) {
                    t0_3 = t_8;
                    int _e53 = k_16;
                    kin_2 = _e53;
                }
            } else {
                float _e54 = t1_4;
                t1_4 = min(_e54, t_8);
            }
        }
    }
    float _e59 = t0_3;
    float _e60 = t1_4;
    if (!((_e59 > _e60))) {
        float _e65 = t1_4;
        local_27 = (_e65 < 0.0);
    } else {
        local_27 = true;
    }
    bool _e69 = local_27;
    if (_e69) {
        return vec3(-1.0, -1.0, 0.0);
    }
    float _e74 = t0_3;
    float _e75 = t1_4;
    int _e76 = kin_2;
    return vec3(_e74, _e75, float(_e76));
}

vec4 cb_heave(vec2 q_4, float R_6, float H_3, float g_1, int id) {
    float d1_ = 1000000000.0;
    float d2_ = 1000000000.0;
    vec2 c1_ = vec2(0.0);
    vec3 hz = vec3(0.0);
    int j_1 = 0;
    float h_1 = 0.0;
    float cell = (R_6 * 0.3);
    vec2 u_22 = (q_4 / vec2(cell));
    vec2 iu = floor(u_22);
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e69 = j_1;
            j_1 = (_e69 + 1);
        }
        loop_init_8 = false;
        int _e22 = j_1;
        if ((_e22 < 9)) {
        } else {
            break;
        }
        {
            int _e25 = j_1;
            int _e31 = j_1;
            vec2 o_9 = (iu + vec2(float(((_e25 % 3) - 1)), float(((_e31 / 3) - 1))));
            uvec3 _e51 = pcg3d(uvec3(ivec3((int(o_9.x) + 4096), (int(o_9.y) + 4096), (id + 77))));
            vec3 hh = (vec3(_e51) * 2.3283064e-10);
            vec2 c_30 = ((o_9 + vec2(0.15)) + (0.7 * hh.xy));
            float dd = length((u_22 - c_30));
            float _e64 = d1_;
            if ((dd < _e64)) {
                float _e66 = d1_;
                d2_ = _e66;
                d1_ = dd;
                c1_ = c_30;
                hz = hh;
            } else {
                float _e67 = d2_;
                d2_ = min(_e67, dd);
            }
        }
    }
    float _e72 = d2_;
    float _e73 = d1_;
    float edge_2 = (((_e72 - _e73) * 0.5) * cell);
    vec2 _e78 = c1_;
    vec2 cw = (_e78 * cell);
    float rc = (length(cw) / R_6);
    float dome = clamp((1.0 - (rc * rc)), 0.0, 1.0);
    float swell = (dome * dome);
    vec2 outd = (cw / vec2(max(length(cw), 0.5)));
    float slope = (((H_3 / R_6) * ((1.6 * sqrt(dome)) + 0.3)) * g_1);
    vec3 _e102 = hz;
    vec2 tilt = ((-(outd) * slope) + (((((_e102.xz - vec2(0.5)) * 0.35) * H_3) / vec2(R_6)) * g_1));
    float _e116 = hz.z;
    h_1 = ((((H_3 * swell) * (0.8 + (0.4 * _e116))) * g_1) + dot((q_4 - cw), tilt));
    float rq = (length(q_4) / R_6);
    float outer = clamp((1.0 - (rq * rq)), 0.0, 1.0);
    float _e138 = h_1;
    h_1 = ((rc < 0.92) ? max(_e138, 0.0) : ((((H_3 * 0.12) * outer) * outer) * g_1));
    float w_10 = ((0.12 + (((cell * 0.09) * g_1) * dome)) * float((rc < 0.92)));
    float _e154 = h_1;
    float _e162 = hz.y;
    h_1 = (_e154 * smoothstep((w_10 * 0.5), (((w_10 * 0.5) + 0.5) + (0.25 * _e162)), edge_2));
    float _e168 = h_1;
    float _e170 = hz.z;
    return vec4(_e168, edge_2, _e170, w_10);
}

float cb_burst(float r_8, float y, float a_8, float S) {
    bool local_28 = false;
    if (!((a_8 <= 0.0))) {
        local_28 = (a_8 > 4.5);
    } else {
        local_28 = true;
    }
    bool _e12 = local_28;
    if (_e12) {
        return 0.0;
    }
    float _e16 = cb_ease((a_8 / 1.2));
    float rb = (S * (0.45 + (1.5 * _e16)));
    float _e24 = cb_ease((a_8 / 0.8));
    float hb = ((S * (0.3 + (1.9 * _e24))) * (1.0 - (0.45 * smoothstep(0.7, 3.5, a_8))));
    float rf = (rb * (0.5 + (0.5 * clamp((y / max(hb, 1.0)), 0.0, 1.0))));
    float f_13 = clamp((1.0 - length(vec2((r_8 / rf), ((y - clamp(y, 0.0, hb)) / (rb * 0.7))))), 0.0, 1.0);
    return (((((f_13 * f_13) * (3.0 - (2.0 * f_13))) * smoothstep(0.0, 0.06, a_8)) * exp((-(a_8) / 1.2))) * 2.2);
}

vec2 cb_rise(vec3 p_20, float s_4, float S_1, float R_7, float Hc, float dp) {
    float dirt = 0.0;
    float d_7 = 0.0;
    bool local_29 = false;
    bool lead = (dp == 0.0);
    float r_12 = length(p_20.xz);
    float y_3 = max(p_20.y, 0.0);
    float _e13 = cb_burst(r_12, y_3, s_4, S_1);
    dirt = _e13;
    if (lead) {
        float _e15 = dirt;
        float _e20 = cb_burst(r_12, y_3, (s_4 - CB_STRUGGLE), (S_1 * 1.2));
        dirt = (_e15 + (1.3 * _e20));
    } else {
        float _e24 = dirt;
        float _e30 = cb_burst(r_12, y_3, (s_4 - (0.18 * dp)), (S_1 * 0.8));
        float _e39 = cb_burst(r_12, y_3, (s_4 - (0.55 * dp)), (S_1 * 0.7));
        dirt = ((_e24 + (0.6 * _e30)) + (0.45 * _e39));
    }
    if (lead) {
        local_29 = (s_4 < 0.3);
    } else {
        local_29 = false;
    }
    bool _e50 = local_29;
    if (_e50) {
        float sb_2 = smoothstep(-0.7, 0.05, s_4);
        d_7 = ((((sb_2 * sb_2) * smoothstep((R_7 + (S_1 * 0.9)), (R_7 * 0.5), r_12)) * smoothstep((S_1 * 0.6), 0.0, y_3)) * 0.9);
    }
    float sc_2 = (lead ? (s_4 - CB_STRUGGLE) : s_4);
    if ((sc_2 > -0.2)) {
        float up_1 = ((smoothstep(-0.2, 0.5, sc_2) * exp((-(max((sc_2 - 1.0), 0.0)) / 4.5))) * (1.0 - smoothstep(4.0, CB_RISE_END, sc_2)));
        float _e96 = cb_ease((sc_2 / 4.0));
        float rc_1 = (((R_7 * 1.02) + (S_1 * (0.3 + (0.55 * _e96)))) + (y_3 * 0.16));
        float body = (smoothstep(rc_1, (R_7 * 0.85), r_12) * smoothstep(Hc, (Hc * 0.3), y_3));
        float hh_1 = (Hc * 0.82);
        float fh = clamp((1.0 - length(vec2((r_12 / (rc_1 * 1.35)), ((y_3 - hh_1) / (rc_1 * 0.9))))), 0.0, 1.0);
        float _e127 = d_7;
        d_7 = (_e127 + ((max(body, ((fh * fh) * (3.0 - (2.0 * fh)))) * up_1) * 1.4));
    }
    float _e139 = d_7;
    float _e140 = dirt;
    float _e142 = dirt;
    return vec2((_e139 + _e140), _e142);
}

vec3 cb_surge_at(float sc, float S_2, float R_8) {
    float _e5 = cb_ease((sc / 3.6));
    float _e19 = cb_ease((sc / 3.0));
    return vec3((R_8 + (S_2 * (0.3 + (3.4 * _e5)))), (S_2 * (0.4 + (0.7 * _e5))), (S_2 * (0.45 + (0.6 * _e19))));
}

float cb_surge(vec3 p_21, float sc_1, float S_3, float R_9, float end) {
    vec3 _e5 = cb_surge_at(sc_1, S_3, R_9);
    float r_13 = length(p_21.xz);
    float ring_1 = (exp(-(pow(((r_13 - _e5.x) / _e5.y), 2.0))) + (0.2 * smoothstep(_e5.x, R_9, r_13)));
    return (((((ring_1 * smoothstep(_e5.z, (_e5.z * 0.05), max(p_21.y, 0.0))) * smoothstep(-0.2, 0.3, sc_1)) * exp((-(max(sc_1, 0.0)) / 3.4))) * (1.0 - smoothstep((end * 0.6), end, sc_1))) * 1.6);
}

float cb_wn3_(vec3 p_22) {
    float a_14 = ((sin((p_22.x + (1.1 * sin(((p_22.z * 0.73) + 1.3))))) * sin(((p_22.y * 1.13) + (1.2 * sin((p_22.x * 0.81)))))) * sin(((p_22.z * 0.91) + sin(((p_22.y * 0.62) + 2.0)))));
    vec3 q_10 = (((mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64)) * p_22) * 2.1) + vec3(1.7, 9.2, 5.3));
    float b_10 = ((sin((q_10.x + (1.1 * sin(((q_10.z * 0.77) + 0.4))))) * sin(((q_10.y * 1.07) + (1.1 * sin(((q_10.x * 0.69) + 2.2)))))) * sin(((q_10.z * 0.95) + sin(((q_10.y * 0.58) + 0.7)))));
    return clamp(((0.5 + (0.62 * a_14)) + (0.3 * b_10)), 0.0, 1.0);
}

vec4 cb_dshade(float env, float dirt_1, vec3 glw, vec3 qt, CbDL L_1) {
    if ((env < 0.12)) {
        return vec4(0.0);
    }
    vec3 np = ((qt * 0.07692308) + vec3(((L_1.seed * 0.37) - (L_1.time * 0.12)), (-(L_1.time) * 0.32), (L_1.time * 0.06)));
    float _e27 = cb_wn3_(np);
    float _e37 = cb_wn3_(((np * 2.3) + vec3(11.0, 3.0, 7.0)));
    float n_7 = ((_e27 * 0.68) + (_e37 * 0.32));
    float er = clamp(((env - ((1.0 - n_7) * 1.5)) * 2.4), 0.0, 1.0);
    float dens_1 = (((er * er) * (3.0 - (2.0 * er))) * (0.55 + (0.45 * min(env, 2.0))));
    if ((dens_1 < 0.003)) {
        return vec4(0.0);
    }
    float _e70 = cb_wn3_((np + (L_1.Ld * 0.35)));
    float lit = clamp((0.5 + ((_e27 - _e70) * 3.5)), 0.0, 1.0);
    float occ = (0.5 + (0.5 * exp((-(env) * 0.45))));
    float tops = (0.7 + (0.3 * clamp((qt.y / 60.0), 0.0, 1.0)));
    vec3 alb = mix(vec3(0.62, 0.55, 0.47), vec3(0.36, 0.29, 0.22), clamp((dirt_1 / env), 0.0, 1.0));
    vec3 li_1 = ((alb * ((((L_1.sky_l * (0.3 + (0.7 * lit))) * occ) * tops) + (((L_1.sun_l * lit) * lit) * occ))) + (((glw / vec3(env)) * (0.55 + (0.45 * (1.0 - lit)))) * L_1.glow_k));
    return vec4(li_1, dens_1);
}

vec2 cb_cyl(vec3 rd_4, vec3 C_1, float R_10, float y0_, float y1_) {
    float t0_4 = 0.0;
    float t1_5 = 0.0;
    bool local_30 = false;
    float a_15 = max(dot(rd_4.xz, rd_4.xz), 1e-8);
    float b_11 = -(dot(rd_4.xz, C_1.xz));
    float c_31 = (dot(C_1.xz, C_1.xz) - (R_10 * R_10));
    float disc = ((b_11 * b_11) - (a_15 * c_31));
    if ((disc <= 0.0)) {
        return vec2(1.0, 0.0);
    }
    t0_4 = ((-(b_11) - sqrt(disc)) / a_15);
    t1_5 = ((-(b_11) + sqrt(disc)) / a_15);
    if ((abs(rd_4.y) > 1e-5)) {
        float ya = ((C_1.y + y0_) / rd_4.y);
        float yb = ((C_1.y + y1_) / rd_4.y);
        float _e49 = t0_4;
        t0_4 = max(_e49, min(ya, yb));
        float _e52 = t1_5;
        t1_5 = min(_e52, max(ya, yb));
    } else {
        if (!(((C_1.y + y0_) > 0.0))) {
            local_30 = ((C_1.y + y1_) < 0.0);
        } else {
            local_30 = true;
        }
        bool _e67 = local_30;
        if (_e67) {
            return vec2(1.0, 0.0);
        }
    }
    float _e71 = t0_4;
    float _e74 = t1_5;
    return vec2(max(_e71, 0.0), _e74);
}

vec4 cb_dseg(vec3 rd_5, float t0_5, float t1_6, int kind_1, int N, vec3 F_1, vec4 v_8, float dp_1, vec3 gc, CbDL L_2, float jit) {
    float T = 1.0;
    vec3 acc_1 = vec3(0.0);
    int k_17 = 0;
    float env_1 = 0.0;
    float dirt_2 = 0.0;
    vec3 glw_1 = vec3(0.0);
    float stp = ((t1_6 - t0_5) / float(N));
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            int _e189 = k_17;
            k_17 = (_e189 + 1);
        }
        loop_init_9 = false;
        int _e21 = k_17;
        if ((_e21 < N)) {
        } else {
            break;
        }
        {
            int _e23 = k_17;
            vec3 x_13 = (rd_5 * (t0_5 + ((float(_e23) + jit) * stp)));
            vec3 p_24 = (x_13 - F_1);
            vec3 qt_1 = (x_13 - L_2.crel);
            env_1 = 0.0;
            dirt_2 = 0.0;
            glw_1 = vec3(0.0);
            if ((kind_1 == 2)) {
                float rr = length(qt_1.xz);
                float ang_5 = atan(qt_1.z, qt_1.x);
                float hw = (v_8.z * (0.7 + ((0.3 * sin(((ang_5 * 5.0) + L_2.seed))) * sin((((ang_5 * 3.0) - 1.3) + (L_2.seed * 0.7))))));
                env_1 = ((exp(-(pow(((rr - v_8.x) / v_8.y), 2.0))) * smoothstep(hw, (hw * 0.1), qt_1.y)) * v_8.w);
                vec3 _e91 = cb_hue((((ang_5 / TAU) + (rr * 0.002)) + (L_2.time * 0.02)));
                float _e92 = env_1;
                glw_1 = (((_e91 * _e92) * 0.25) * exp((-(max(qt_1.y, 0.0)) / 15.0)));
            } else {
                if ((kind_1 == 0)) {
                    vec2 _e110 = cb_rise(p_24, v_8.x, v_8.y, v_8.z, v_8.w, dp_1);
                    env_1 = _e110.x;
                    dirt_2 = _e110.y;
                } else {
                    float _e127 = cb_surge(p_24, ((dp_1 == 0.0) ? (v_8.x - CB_STRUGGLE) : v_8.x), v_8.y, v_8.z, ((dp_1 > 0.0) ? CB_SURGE_BLOOM : CB_SURGE_END));
                    env_1 = _e127;
                }
                float rr_1 = length(p_24.xz);
                float _e130 = env_1;
                float _e131 = dirt_2;
                glw_1 = (((gc * (_e130 - (0.7 * _e131))) * exp((-(max((rr_1 - v_8.z), 0.0)) / (v_8.y * 1.1)))) * (0.35 + (0.65 * exp((-(max(p_24.y, 0.0)) / (v_8.y * 2.0))))));
            }
            float _e161 = env_1;
            float _e162 = dirt_2;
            vec3 _e163 = glw_1;
            vec4 _e164 = cb_dshade(_e161, _e162, _e163, qt_1, L_2);
            if ((_e164.w > 0.0)) {
                float al_1 = (1.0 - exp(((-(_e164.w) * 0.11) * stp)));
                vec3 _e176 = acc_1;
                float _e177 = T;
                acc_1 = (_e176 + ((_e177 * al_1) * _e164.xyz));
                float _e182 = T;
                T = (_e182 * (1.0 - al_1));
                float _e186 = T;
                if ((_e186 < 0.02)) {
                    break;
                }
            }
        }
    }
    vec3 _e192 = acc_1;
    float _e193 = T;
    return vec4(_e192, _e193);
}

vec4 crystal_bloom(StageIn in_1) {
    vec2 off = vec2(0.0);
    float sh = 0.0;
    int i_27 = 0;
    bool local_31 = false;
    bool local_32 = false;
    bool local_33 = false;
    bool sky_2 = false;
    bool solid = false;
    float scene_len_2 = 0.0;
    bool local_34 = false;
    bool cloud_1 = false;
    vec3 col = vec3(0.0);
    vec3 add = vec3(0.0);
    bool heaved = false;
    int i_28 = 0;
    bool local_35 = false;
    bool local_36 = false;
    float tprev = 0.0;
    float thit = 0.0;
    int m_1 = 0;
    float a0_ = 0.0;
    float a1_ = 0.0;
    int b_4 = 0;
    bool local_37 = false;
    bool local_38 = false;
    vec3 gc_1 = vec3(0.0);
    bool local_39 = false;
    bool local_40 = false;
    vec3 lc = vec3(0.0);
    int best = -1;
    float best_t = 0.0;
    float best_k = 0.0;
    float best_out = 0.0;
    vec4 lp_1[16] = vec4[16](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));
    vec3 lc_1[16] = vec3[16](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    int li[16] = int[16](0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
    vec3 ltip[16] = vec3[16](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    vec3 lax[16] = vec3[16](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    vec3 le1_[16] = vec3[16](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    int nl_1 = 0;
    float near_glint = 0.0;
    vec3 near_col = vec3(0.0);
    int i_29 = 0;
    vec4 brk_1 = vec4(0.0);
    bool local_41 = false;
    Crystal c_18 = Crystal(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec2(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0);
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    bool local_45 = false;
    bool local_46 = false;
    Crystal c_19 = Crystal(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec2(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0);
    vec3 inner = vec3(0.0);
    float path = 0.0;
    float core = 0.0;
    float kout_1 = 0.0;
    int ch = 0;
    vec3 dr = vec3(0.0);
    vec3 vo = vec3(0.0);
    int fk = 0;
    vec3 cc = vec3(0.0);
    float edge = 1000000000.0;
    int kk = 0;
    bool local_47 = false;
    bool local_48 = false;
    bool local_49 = false;
    float crk = 0.0;
    int kk_1 = 1;
    bool local_50 = false;
    float da = 0.0;
    bool local_51 = false;
    vec3 lt = vec3(0.0);
    int j_2 = 0;
    bool local_52 = false;
    bool local_53 = false;
    bool local_54 = false;
    vec3 cs = vec3(0.0);
    int ch_1 = 0;
    bool local_55 = false;
    bool local_56 = false;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    float crack = 0.0;
    int i_30 = 0;
    float da_1 = 0.0;
    float ta = 0.0;
    float tb = 0.0;
    bool local_60 = false;
    bool local_61 = false;
    vec3 lt_1 = vec3(0.0);
    int j_3 = 0;
    int j_4 = 0;
    int b_5 = 0;
    bool local_62 = false;
    bool local_63 = false;
    vec3 acc_2 = vec3(0.0);
    int l_1 = 0;
    int i_31 = 0;
    bool local_64 = false;
    bool local_65 = false;
    int j_5 = 0;
    bool local_66 = false;
    bool local_67 = false;
    int i_32 = CB_LEADS;
    bool local_68 = false;
    int j_6 = 0;
    bool local_69 = false;
    bool local_70 = false;
    CbDL L_3 = CbDL(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0);
    vec3 sum_c = vec3(0.0);
    float sum_a = 0.0;
    float Tall = 1.0;
    bool local_71 = false;
    float od = 0.0;
    int u_6 = 0;
    bool local_72 = false;
    float S_4 = 0.0;
    float R_11 = 0.0;
    float dp_2 = 0.0;
    bool local_73 = false;
    float a0_1 = 0.0;
    float a1_1 = 0.0;
    float b0_ = 1.0;
    float b1_ = 0.0;
    float sh_t = 0.0;
    vec3 sh_n = vec3(0.0);
    float sh_hue = 0.0;
    float sh_glow = 0.0;
    bool local_74 = false;
    int j_7 = 0;
    Crystal c_20 = Crystal(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec2(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0);
    bool local_75 = false;
    float sh_brk = 0.0;
    int sh_pc = -1;
    int sh_kin = 0;
    bool local_76 = false;
    int i_33 = 0;
    uint n_2 = 0u;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    bool local_80 = false;
    bool local_81 = false;
    float sh_edge = 0.0;
    vec3 sh_thru = vec3(-1.0);
    float sh_path = 0.0;
    float sh_sheet = 0.0;
    float e1_2 = 1000000000.0;
    float e2_2 = 1000000000.0;
    int kk_2 = 0;
    vec3 dr_1 = vec3(0.0);
    float tout = 1000000000.0;
    int kout_2 = 0;
    int kk_3 = 0;
    vec3 vo_1 = vec3(0.0);
    int fk_1 = 0;
    vec3 cc_1 = vec3(0.0);
    bool local_82 = false;
    int s_5 = 0;
    int side = 0;
    bool local_83 = false;
    bool local_84 = false;
    bool local_85 = false;
    bool local_86 = false;
    int l_2 = 0;
    bool local_87 = false;
    vec3 outc = vec3(0.0);
    vec2 uv_3 = in_1.uv;
    float _e5 = _group_0_binding_4_fs.resolution.x;
    float _e9 = _group_0_binding_4_fs.resolution.y;
    float aspect = (_e5 / _e9);
    float _e11 = now();
    vec4 _e14 = _group_0_binding_4_fs.camera_position;
    vec3 cam_1 = _e14.xyz;
    vec3 _e16 = target_pos();
    vec3 crel_1 = (_e16 - cam_1);
    float _e18 = intensity_v();
    float _e19 = seed_v();
    float _e23 = _group_0_binding_4_fs.view_params.w;
    float _e27 = _group_0_binding_4_fs.resolution.y;
    float px_a = (_e23 / _e27);
    float wake = smoothstep(0.2, 3.0, _e11);
    float dt_6 = (_e11 - CB_DET);
    bool det = (dt_6 > 0.0);
    float dark_1 = ((smoothstep(0.0, 3.0, _e11) * (0.8 + (0.15 * smoothstep(CB_RES, CB_DET, _e11)))) * (1.0 - smoothstep(25.0, CB_END, _e11)));
    float res = (smoothstep(CB_RES, 21.6, _e11) * float(!(det)));
    float breath = (smoothstep(21.68, 21.88, _e11) * float(!(det)));
    float pulse_f = (0.5 + ((6.5 * res) * res));
    float pulse_ph = ((_e11 * 0.5) + ((((6.5 * max((_e11 - CB_RES), 0.0)) * res) * res) * 0.6));
    float hue_t = ((_e11 * 0.02) + (((res * res) * (_e11 - CB_RES)) * 0.08));
    float flash = (det ? ((exp((-(dt_6) * 6.0)) * 1.2) + (exp((-(dt_6) * 25.0)) * 1.8)) : 0.0);
    float after = (1.0 - smoothstep(28.0, CB_END, _e11));
    vec4 _e114 = _group_0_binding_4_fs.sun;
    vec3 sun_1 = _e114.xyz;
    float day_1 = clamp(((sun_1.y * 2.5) + 0.35), 0.0, 1.0);
    vec4 _e124 = _group_0_binding_4_fs.sky_color;
    vec3 _e126 = srgb_to_linear(_e124.xyz);
    vec3 _e127 = project_rel(crel_1);
    vec3 heart = (crel_1 + vec3(0.0, 150.0, 0.0));
    vec3 _e133 = project_rel(heart);
    float _e134 = depth_at(uv_3);
    bool _e135 = is_sky(_e134);
    vec3 _e137 = world_offset(uv_3, RAY_DEPTH);
    vec3 rd0_ = normalize(_e137);
    vec3 _e141 = world_offset(uv_3, (_e135 ? 0.5 : _e134));
    vec3 p0_ = (cam_1 + _e141);
    if ((res > 0.01)) {
        bool loop_init_10 = true;
        while(true) {
            if (!loop_init_10) {
                int _e197 = i_27;
                i_27 = (_e197 + 1);
            }
            loop_init_10 = false;
            int _e152 = i_27;
            if ((_e152 < CB_LEADS)) {
            } else {
                break;
            }
            {
                int _e155 = i_27;
                vec4 _e156 = cb_place(_e155, _e19);
                int _e157 = i_27;
                vec4 _e158 = cb_form(_e157, _e19, _e156);
                vec3 A = (crel_1 + vec3(_e156.x, 0.0, _e156.y));
                vec3 _e164 = cb_axis(_e158);
                vec3 _e168 = ray_seg(rd0_, A, (A + (_e164 * _e156.w)));
                float _e169 = sh;
                if (!(_e135)) {
                    local_31 = (_e168.y > (length((p0_ - cam_1)) + 20.0));
                } else {
                    local_31 = false;
                }
                bool _e191 = local_31;
                sh = (_e169 + (exp((-(max((_e168.x - _e158.x), 0.0)) / (_e158.x * 1.5))) * (_e191 ? 0.0 : 1.0)));
            }
        }
        float _e210 = gnoise2_(((uv_3 * vec2(70.0, 30.0)) + vec2(0.0, (-(_e11) * 3.0))));
        float _e221 = gnoise2_(((uv_3 * vec2(70.0, 30.0)) + vec2(31.0, (-(_e11) * 2.6))));
        vec2 hw_1 = (vec2(_e210, _e221) - vec2(0.5));
        vec2 _e226 = off;
        float _e229 = sh;
        off = (_e226 + (((((hw_1 * 0.007) * clamp(_e229, 0.0, 1.0)) * res) * (0.5 + (0.5 * sin(((_e11 * pulse_f) * 6.0))))) * _e18));
    }
    if (det) {
        local_32 = (dt_6 < 4.0);
    } else {
        local_32 = false;
    }
    bool _e249 = local_32;
    if (_e249) {
        local_33 = (_e127.z > 0.0);
    } else {
        local_33 = false;
    }
    bool _e256 = local_33;
    if (_e256) {
        float rs_3 = (CB_SHOCK_V * dt_6);
        if (!(_e135)) {
            float r0_3 = length((p0_.xz - _e16.xz));
            vec2 _e264 = off;
            off = (_e264 + ((((normalize(((uv_3 - _e127.xy) + vec2(1e-5))) * exp(-(pow(((r0_3 - rs_3) / 8.0), 2.0)))) * exp((-(dt_6) * 0.7))) * 0.02) * _e18));
        }
        float tcs = dot(heart, rd0_);
        float dcs = length(((rd0_ * max(tcs, 0.0)) - heart));
        float Rs = (40.0 + (260.0 * (1.0 - exp((-(dt_6) * 1.4)))));
        vec2 _e304 = off;
        off = (_e304 + (((((normalize(((uv_3 - _e133.xy) + vec2(1e-5))) * exp(-(pow(((dcs - Rs) / 10.0), 2.0)))) * exp((-(dt_6) * 1.2))) * 0.012) * float((tcs > 0.0))) * _e18));
    }
    vec2 _e332 = off;
    vec2 uv2_1 = clamp((uv_3 + _e332), vec2(0.002), vec2(0.998));
    float _e339 = depth_at(uv2_1);
    bool _e340 = is_sky(_e339);
    sky_2 = _e340;
    bool _e344 = sky_2;
    vec3 _e347 = world_offset(uv2_1, (_e344 ? 0.5 : _e339));
    bool _e349 = sky_2;
    scene_len_2 = (!(_e349) ? length(_e347) : 1000000000.0);
    vec3 _e355 = world_offset(uv2_1, RAY_DEPTH);
    vec3 rd_6 = normalize(_e355);
    vec3 P_2 = (cam_1 + _e347);
    bool _e358 = sky_2;
    if (!(_e358)) {
        local_34 = (abs(((P_2.y - CLOUD_Y) - 2.0)) < 6.0);
    } else {
        local_34 = false;
    }
    bool _e371 = local_34;
    cloud_1 = _e371;
    float ca_1 = (((flash * 0.02) + ((res * res) * 0.004)) * _e18);
    vec2 ca_dir = ((uv2_1 - vec2(0.5)) * ca_1);
    vec4 _e388 = orbitalSceneLod(_group_0_binding_0_fs, vec2((uv2_1 + ca_dir)), 0.0);
    vec4 _e393 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uv2_1), 0.0);
    vec4 _e399 = orbitalSceneLod(_group_0_binding_0_fs, vec2((uv2_1 - ca_dir)), 0.0);
    vec3 _e402 = srgb_to_linear(vec3(_e388.x, _e393.y, _e399.z));
    col = _e402;
    vec3 night = (vec3(0.008, 0.008, 0.03) + ((vec3(0.05, 0.03, 0.12) * exp((-(abs(rd_6.y)) / 0.1))) * wake));
    bool _e421 = sky_2;
    if (_e421) {
        vec3 _e422 = col;
        col = mix(_e422, night, (dark_1 * _e18));
    } else {
        vec3 _e425 = col;
        col = (_e425 * (1.0 - ((0.7 * dark_1) * _e18)));
    }
    vec3 amb_c = (mix(vec3(0.012, 0.014, 0.035), vec3(0.22, 0.25, 0.32), day_1) * (1.0 - (0.6 * dark_1)));
    vec3 sun_c = ((vec3(1.6, 1.5, 1.35) * day_1) * (1.0 - (0.7 * dark_1)));
    vec4 _e461 = _group_0_binding_4_fs.fog_color;
    vec3 _e463 = srgb_to_linear(_e461.xyz);
    vec3 hazec = ((_e463 * (0.3 + (0.7 * day_1))) * (1.0 - (0.7 * dark_1)));
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e909 = i_28;
            i_28 = (_e909 + 1);
        }
        loop_init_11 = false;
        int _e478 = i_28;
        if ((_e478 < CB_LEADS)) {
        } else {
            break;
        }
        {
            int _e481 = i_28;
            vec4 _e482 = cb_place(_e481, _e19);
            float s_12 = (_e11 - _e482.z);
            if (!((s_12 < -0.7))) {
                local_35 = (s_12 > 0.35);
            } else {
                local_35 = true;
            }
            bool _e493 = local_35;
            if (_e493) {
                continue;
            }
            float sb_3 = smoothstep(-0.7, 0.0, s_12);
            float g_5 = ((sb_3 * (0.8 + (0.2 * sb_3))) + (0.25 * clamp((s_12 * 4.0), 0.0, 1.0)));
            int _e508 = i_28;
            vec4 _e509 = cb_form(_e508, _e19, _e482);
            vec3 S0_ = (crel_1 + vec3(_e482.x, 0.0, _e482.y));
            float Rd = (_e509.x * 1.55);
            float Hm = (_e509.x * 0.32);
            int _e523 = i_28;
            int _e529 = i_28;
            vec2 shk = ((vec2(sin(((_e11 * 43.0) + float(_e523))), sin(((_e11 * 37.0) + (float(_e529) * 2.0)))) * 0.12) * sb_3);
            vec2 _e544 = cb_cyl(rd_6, S0_, Rd, -0.5, ((Hm * 1.4) + 1.0));
            if (!((_e544.y <= _e544.x))) {
                float _e552 = scene_len_2;
                local_36 = (_e544.x > (_e552 + 2.0));
            } else {
                local_36 = true;
            }
            bool _e557 = local_36;
            if (_e557) {
                continue;
            }
            float dtm = ((_e544.y - _e544.x) / float(40));
            tprev = _e544.x;
            thit = -1.0;
            m_1 = 0;
            bool loop_init_12 = true;
            while(true) {
                if (!loop_init_12) {
                    int _e612 = m_1;
                    m_1 = (_e612 + 1);
                }
                loop_init_12 = false;
                int _e570 = m_1;
                if ((_e570 <= 40)) {
                } else {
                    break;
                }
                {
                    int _e573 = m_1;
                    float tm = (_e544.x + (dtm * float(_e573)));
                    vec3 X = ((rd_6 * tm) - S0_);
                    int _e581 = i_28;
                    vec4 _e582 = cb_heave((X.xz + shk), Rd, Hm, g_5, _e581);
                    if ((X.y < _e582.x)) {
                        float _e586 = tprev;
                        a0_ = _e586;
                        a1_ = tm;
                        b_4 = 0;
                        bool loop_init_13 = true;
                        while(true) {
                            if (!loop_init_13) {
                                int _e608 = b_4;
                                b_4 = (_e608 + 1);
                            }
                            loop_init_13 = false;
                            int _e591 = b_4;
                            if ((_e591 < 6)) {
                            } else {
                                break;
                            }
                            {
                                float _e594 = a0_;
                                float _e595 = a1_;
                                float am = ((_e594 + _e595) * 0.5);
                                vec3 Xm = ((rd_6 * am) - S0_);
                                int _e604 = i_28;
                                vec4 _e605 = cb_heave((Xm.xz + shk), Rd, Hm, g_5, _e604);
                                if ((Xm.y < _e605.x)) {
                                    a1_ = am;
                                } else {
                                    a0_ = am;
                                }
                            }
                        }
                        float _e611 = a1_;
                        thit = _e611;
                        break;
                    }
                    tprev = tm;
                }
            }
            float _e615 = thit;
            if (!((_e615 < 0.0))) {
                float _e621 = thit;
                float _e622 = scene_len_2;
                local_37 = (_e621 > (_e622 + 1.5));
            } else {
                local_37 = true;
            }
            bool _e627 = local_37;
            if (_e627) {
                continue;
            }
            float _e628 = thit;
            vec3 X_1 = ((rd_6 * _e628) - S0_);
            vec2 q_11 = (X_1.xz + shk);
            int _e633 = i_28;
            vec4 _e634 = cb_heave(q_11, Rd, Hm, g_5, _e633);
            if ((_e634.x < 0.04)) {
                local_38 = (_e634.y > _e634.w);
            } else {
                local_38 = false;
            }
            bool _e644 = local_38;
            if (_e644) {
                continue;
            }
            int _e649 = i_28;
            vec4 _e650 = cb_heave((q_11 + vec2(0.35, 0.0)), Rd, Hm, g_5, _e649);
            float hx = _e650.x;
            int _e655 = i_28;
            vec4 _e656 = cb_heave((q_11 + vec2(0.0, 0.35)), Rd, Hm, g_5, _e655);
            float hz_1 = _e656.x;
            vec3 nrm_1 = normalize(vec3((_e634.x - hx), 0.35, (_e634.x - hz_1)));
            vec3 _e669 = project_rel((S0_ + vec3(q_11.x, 0.0, q_11.y)));
            vec3 _e670 = col;
            gc_1 = _e670;
            if ((_e669.z > 0.0)) {
                local_39 = all(greaterThan(_e669.xy, vec2(0.0)));
            } else {
                local_39 = false;
            }
            bool _e683 = local_39;
            if (_e683) {
                local_40 = all(lessThan(_e669.xy, vec2(1.0)));
            } else {
                local_40 = false;
            }
            bool _e692 = local_40;
            if (_e692) {
                vec4 _e697 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e669.xy), 0.0);
                vec3 _e699 = srgb_to_linear(_e697.xyz);
                gc_1 = (_e699 * (1.0 - ((0.7 * dark_1) * _e18)));
            }
            vec3 Ls = normalize(((sun_1.y > 0.05) ? sun_1 : vec3(0.3, 1.0, 0.2)));
            float lam = ((0.45 + (0.75 * max(dot(nrm_1, Ls), 0.0))) / (0.45 + (0.75 * max(Ls.y, 0.0))));
            vec3 _e730 = gc_1;
            lc = (((_e730 * lam) * (1.0 - (0.3 * sb_3))) * (0.85 + (0.3 * _e634.z)));
            vec3 dirt_3 = ((vec3(0.075, 0.055, 0.04) * (0.35 + (0.65 * day_1))) * (1.0 - (0.5 * dark_1)));
            float steep = (1.0 - nrm_1.y);
            float _e769 = hash21_(floor(((q_11 * 2.5) + vec2(0.0, (_e11 * 6.0)))));
            float torn = (clamp(((steep * 2.2) + (smoothstep((_e634.w * 3.5), (_e634.w * 1.2), _e634.y) * (0.6 + (0.4 * _e769)))), 0.0, 1.0) * sb_3);
            vec3 _e788 = lc;
            lc = mix(_e788, (dirt_3 * (0.6 + (0.6 * _e769))), torn);
            int _e795 = i_28;
            vec3 _e800 = cb_hue(((float(_e795) * 0.17) + hue_t));
            float _e801 = thit;
            float pw = (_e801 * px_a);
            float in_crack = (smoothstep((_e634.w + pw), max((_e634.w - pw), 0.0), _e634.y) * step(0.01, _e634.w));
            float leak = (exp((-(max((_e634.y - _e634.w), 0.0)) / (0.25 + (_e634.w * 0.6)))) * exp((-(max(X_1.y, 0.0)) / (0.6 + _e634.w))));
            float rq_1 = (length(q_11) / Rd);
            float bright = (((0.6 + ((2.4 * sb_3) * sb_3)) * (0.85 + (0.15 * sin(((_e11 * 30.0) + (_e634.z * 20.0)))))) * (1.0 - (0.5 * rq_1)));
            int _e876 = i_28;
            float _e880 = gnoise2_(((q_11 * 1.3) + vec2((_e11 * 3.0), float(_e876))));
            float seam = (exp((-(_e634.y) / max(((_e634.w * 0.3) + pw), 0.05))) * (0.6 + (0.4 * _e880)));
            vec3 _e886 = lc;
            col = mix(_e886, (dirt_3 * 0.25), in_crack);
            add = (((_e800 * ((((seam * in_crack) * 2.4) + (in_crack * 0.12)) + ((leak * 0.5) * (1.0 - in_crack)))) * bright) * _e18);
            float _e905 = thit;
            scene_len_2 = _e905;
            heaved = true;
            sky_2 = false;
            cloud_1 = false;
        }
    }
    float _e914 = scene_len_2;
    best_t = _e914;
    bool loop_init_14 = true;
    while(true) {
        if (!loop_init_14) {
            int _e1187 = i_29;
            i_29 = (_e1187 + 1);
        }
        loop_init_14 = false;
        int _e934 = i_29;
        if ((_e934 < CB_N)) {
        } else {
            break;
        }
        {
            brk_1 = vec4(0.0);
            if (det) {
                int _e940 = i_29;
                vec4 _e941 = cb_place(_e940, _e19);
                int _e942 = i_29;
                vec4 _e944 = cb_break(_e942, _e19, _e941.w);
                brk_1 = _e944;
                float _e946 = brk_1.x;
                if (!((_e946 < 0.5))) {
                    int _e954 = i_29;
                    vec4 _e955 = cb_form(_e954, _e19, _e941);
                    float _e961 = brk_1.x;
                    float _e967 = cb_dig_t((((length(_e941.xy) + (_e955.x * 1.3)) + (_e961 * 0.8)) + 20.0));
                    local_41 = (_e11 > (_e967 + 0.15));
                } else {
                    local_41 = true;
                }
                bool _e972 = local_41;
                if (_e972) {
                    continue;
                }
            }
            int _e973 = i_29;
            Crystal _e974 = cb_crystal(_e973, _e19, _e11, crel_1);
            c_18 = _e974;
            float _e977 = c_18.s;
            if ((_e977 <= 0.0)) {
                continue;
            }
            float _e981 = c_18.s;
            float glow_i = (((0.5 + (0.5 * smoothstep(0.0, 1.5, _e981))) * (1.0 + (2.0 * res))) * (1.0 - (breath * 0.85)));
            float _e1000 = c_18.Hb;
            float _e1002 = c_18.tip;
            float H_5 = (_e1000 + _e1002);
            if (det) {
                float _e1006 = brk_1.x;
                float _e1008 = brk_1.z;
                float _e1010 = brk_1.w;
                c_18.cut = vec4(_e1006, _e1008, _e1010, 1.0);
                float _e1015 = c_18.R;
                c_18.R = (_e1015 * CB_STUMP);
                float _e1020 = c_18.R;
                c_18.Rt = (_e1020 * 0.8);
            }
            int _e1023 = i_29;
            if (!((_e1023 < CB_LEADS))) {
                int _e1029 = i_29;
                local_42 = (((_e1029 - 6) % 4) == 0);
            } else {
                local_42 = true;
            }
            bool _e1037 = local_42;
            if (_e1037) {
                int _e1040 = nl_1;
                local_43 = (_e1040 < 16);
            } else {
                local_43 = false;
            }
            bool _e1044 = local_43;
            if (_e1044) {
                local_44 = !(det);
            } else {
                local_44 = false;
            }
            bool _e1049 = local_44;
            if (_e1049) {
                int _e1050 = nl_1;
                vec3 _e1053 = c_18.B;
                vec3 _e1055 = c_18.a;
                float _e1061 = c_18.g;
                lp_1[_e1050] = vec4((_e1053 + ((_e1055 * H_5) * 0.45)), ((glow_i * clamp(_e1061, 0.0, 1.0)) * (0.25 + (H_5 / 300.0))));
                int _e1070 = nl_1;
                float _e1073 = c_18.hue;
                vec3 _e1075 = cb_hue((_e1073 + hue_t));
                lc_1[_e1070] = _e1075;
                int _e1076 = nl_1;
                int _e1078 = i_29;
                li[_e1076] = _e1078;
                int _e1079 = nl_1;
                vec3 _e1082 = c_18.B;
                vec3 _e1084 = c_18.a;
                ltip[_e1079] = (_e1082 + (_e1084 * H_5));
                int _e1087 = nl_1;
                vec3 _e1090 = c_18.a;
                lax[_e1087] = _e1090;
                int _e1091 = nl_1;
                vec3 _e1094 = c_18.e1_;
                le1_[_e1091] = _e1094;
                int _e1095 = nl_1;
                nl_1 = (_e1095 + 1);
            }
            vec3 _e1099 = c_18.B;
            vec3 _e1101 = c_18.a;
            vec3 _e1106 = c_18.B;
            vec3 _e1108 = c_18.a;
            vec3 _e1111 = ray_seg(rd_6, (_e1099 - (_e1101 * 6.0)), (_e1106 + (_e1108 * H_5)));
            float _e1112 = near_glint;
            float _e1115 = c_18.R;
            float _e1121 = c_18.R;
            float _e1131 = scene_len_2;
            bool _e1132 = sky_2;
            bool _e1133 = cloud_1;
            float _e1134 = cb_occ(_e1111.y, _e1131, _e1132, _e1133);
            float _e1137 = c_18.g;
            near_glint = (_e1112 + (((((exp((-(max((_e1111.x - _e1115), 0.0)) / ((_e1121 * 0.7) + 2.0))) * glow_i) * res) * _e1134) * clamp(_e1137, 0.0, 1.0)) * 0.06));
            float _e1145 = c_18.R;
            if (!((_e1111.x > ((_e1145 * 1.2) + 1.0)))) {
                float _e1156 = c_18.R;
                float _e1160 = best_t;
                local_45 = ((_e1111.y - (_e1156 * 2.0)) > _e1160);
            } else {
                local_45 = true;
            }
            bool _e1163 = local_45;
            if (_e1163) {
                continue;
            }
            Crystal _e1164 = c_18;
            Crystal _e1165 = c_18;
            vec3 _e1167 = c_18.B;
            vec3 _e1169 = cb_to(_e1165, -(_e1167));
            Crystal _e1170 = c_18;
            vec3 _e1171 = cb_to(_e1170, rd_6);
            vec3 _e1172 = cb_hit(_e1164, _e1169, _e1171);
            if ((_e1172.x > 0.0)) {
                float _e1179 = best_t;
                local_46 = (_e1172.x < _e1179);
            } else {
                local_46 = false;
            }
            bool _e1182 = local_46;
            if (_e1182) {
                int _e1183 = i_29;
                best = _e1183;
                best_t = _e1172.x;
                best_k = _e1172.z;
                best_out = _e1172.y;
            }
        }
    }
    int _e1190 = best;
    if ((_e1190 >= 0)) {
        int _e1193 = best;
        Crystal _e1194 = cb_crystal(_e1193, _e19, _e11, crel_1);
        c_19 = _e1194;
        if (det) {
            int _e1196 = best;
            int _e1197 = best;
            vec4 _e1198 = cb_place(_e1197, _e19);
            vec4 _e1200 = cb_break(_e1196, _e19, _e1198.w);
            c_19.cut = vec4(_e1200.x, _e1200.z, _e1200.w, 1.0);
            float _e1209 = c_19.R;
            c_19.R = (_e1209 * CB_STUMP);
            float _e1214 = c_19.R;
            c_19.Rt = (_e1214 * 0.8);
        }
        float _e1217 = best_t;
        vec3 X_2 = (rd_6 * _e1217);
        Crystal _e1219 = c_19;
        vec3 _e1221 = c_19.B;
        vec3 _e1223 = cb_to(_e1219, (X_2 - _e1221));
        Crystal _e1224 = c_19;
        vec3 _e1225 = cb_to(_e1224, rd_6);
        Crystal _e1226 = c_19;
        float _e1227 = best_k;
        vec4 _e1229 = cb_plane(_e1226, int(_e1227));
        vec3 nlc = normalize(_e1229.xyz);
        Crystal _e1232 = c_19;
        vec3 _e1233 = cb_from(_e1232, nlc);
        vec3 n_8 = normalize(_e1233);
        float _e1236 = c_19.Hb;
        float _e1238 = c_19.tip;
        float H_6 = (_e1236 + _e1238);
        float _e1241 = c_19.hue;
        vec3 _e1243 = cb_hue((_e1241 + hue_t));
        float burst_w = smoothstep(21.4, CB_DET, _e11);
        vec3 glow_c = mix(_e1243, vec3(1.0, 0.97, 1.0), (burst_w * 0.7));
        float cosi = max(dot(-(rd_6), n_8), 0.0);
        float fres = (0.045 + (0.955 * pow((1.0 - cosi), 5.0)));
        vec3 lglow = ((_e1243 * 0.15) * (1.0 + (2.0 * res)));
        vec3 _e1274 = cb_env(reflect(rd_6, n_8), _e126, sun_1, day_1, dark_1, lglow);
        bool loop_init_15 = true;
        while(true) {
            if (!loop_init_15) {
                int _e1423 = ch;
                ch = (_e1423 + 1);
            }
            loop_init_15 = false;
            int _e1286 = ch;
            if ((_e1286 < 3)) {
            } else {
                break;
            }
            {
                int _e1289 = ch;
                float eta = (1.0 / (1.52 + (0.025 * float(_e1289))));
                dr = refract(_e1225, nlc, eta);
                vec3 _e1299 = dr;
                vec3 _e1300 = dr;
                if ((dot(_e1299, _e1300) < 1e-6)) {
                    dr = reflect(_e1225, nlc);
                }
                vec3 _e1305 = dr;
                dr = normalize(_e1305);
                Crystal _e1307 = c_19;
                vec3 _e1308 = dr;
                vec3 _e1312 = dr;
                vec2 _e1313 = cb_exit(_e1307, (_e1223 + (_e1308 * 0.01)), _e1312);
                Crystal _e1314 = c_19;
                vec4 _e1317 = cb_plane(_e1314, int(_e1313.y));
                vec3 n2_1 = normalize(_e1317.xyz);
                vec3 _e1320 = dr;
                int _e1322 = ch;
                vo = refract(_e1320, -(n2_1), (1.52 + (0.025 * float(_e1322))));
                vec3 _e1330 = vo;
                vec3 _e1331 = vo;
                if ((dot(_e1330, _e1331) < 1e-6)) {
                    vec3 _e1335 = dr;
                    vo = reflect(_e1335, -(n2_1));
                }
                Crystal _e1338 = c_19;
                vec3 _e1339 = vo;
                vec3 _e1340 = cb_from(_e1338, _e1339);
                vec3 vw = normalize(_e1340);
                vec3 _e1342 = cb_env(vw, _e126, sun_1, day_1, dark_1, lglow);
                int _e1343 = ch;
                int _e1345 = ch;
                inner[_e1343] = _e1342[_e1345];
                int _e1347 = ch;
                if ((_e1347 == 1)) {
                    path = _e1313.x;
                    kout_1 = _e1313.y;
                    vec3 _e1352 = dr;
                    vec3 mid = (_e1223 + ((_e1352 * _e1313.x) * 0.5));
                    float _e1362 = c_19.R;
                    core = exp((-(length(mid.xz)) / (_e1362 * 0.5)));
                    fk = 0;
                    bool loop_init_16 = true;
                    while(true) {
                        if (!loop_init_16) {
                            int _e1420 = fk;
                            fk = (_e1420 + 1);
                        }
                        loop_init_16 = false;
                        int _e1369 = fk;
                        if ((_e1369 < 3)) {
                        } else {
                            break;
                        }
                        {
                            int _e1372 = best;
                            int _e1375 = fk;
                            vec3 _e1378 = cb_h3_(((_e1372 * 3) + _e1375), 777u, _e19);
                            vec3 fn = normalize(((_e1378 - vec3(0.5)) + vec3(0.0, 0.2, 0.0)));
                            float _e1392 = c_19.R;
                            float off_2 = (((_e1378.x - 0.5) * _e1392) * 0.8);
                            float a0_2 = (dot(_e1223, fn) - off_2);
                            vec3 _e1398 = dr;
                            float a1_2 = (dot((_e1223 + (_e1398 * _e1313.x)), fn) - off_2);
                            float _e1404 = core;
                            vec3 _e1405 = dr;
                            core = (_e1404 + (((a0_2 * a1_2) < 0.0) ? (0.55 * (0.4 + (0.6 * abs(dot(_e1405, fn))))) : 0.0));
                        }
                    }
                }
            }
        }
        vec3 deepc = (_e1243 * _e1243);
        float _e1427 = path;
        float _e1430 = c_19.R;
        vec3 absorb = exp((((-(_e1427) / (_e1430 * 1.6)) * (vec3(1.0) - (deepc * 0.9))) * 2.5));
        float _e1443 = kout_1;
        int _e1446 = best;
        float facet = (0.35 + (1.3 * pow(fract((sin(((_e1443 * 12.9898) + (float(_e1446) * 3.7))) * 43758.5)), 2.0)));
        float yw = ((X_2.y + cam_1.y) - _e16.y);
        float pls = ((pow((0.5 + (0.5 * sin(((yw * 0.045) - (pulse_ph * TAU))))), 10.0) * res) * 3.0);
        float _e1482 = c_19.s;
        float wakeg = ((0.3 + (0.7 * smoothstep(0.0, 1.6, _e1482))) * (1.0 - (breath * 0.9)));
        float _e1495 = core;
        float _e1498 = core;
        float _e1502 = core;
        float lit_up = (((((0.12 + ((0.9 * _e1495) * _e1498)) + (pls * (0.3 + _e1502))) * wakeg) * (1.0 + (1.5 * res))) + ((burst_w * 2.0) * float(!(det))));
        vec3 _e1519 = inner;
        cc = (((((_e1519 * absorb) * facet) * 0.35) + ((((glow_c * lit_up) * facet) * absorb) * 1.6)) + (((glow_c * glow_c) * 0.03) * wakeg));
        bool loop_init_17 = true;
        while(true) {
            if (!loop_init_17) {
                int _e1559 = kk;
                kk = (_e1559 + 1);
            }
            loop_init_17 = false;
            int _e1540 = kk;
            if ((_e1540 < 14)) {
            } else {
                break;
            }
            {
                int _e1543 = kk;
                float _e1544 = best_k;
                if ((_e1543 == int(_e1544))) {
                    continue;
                }
                Crystal _e1547 = c_19;
                int _e1548 = kk;
                vec4 _e1549 = cb_plane(_e1547, _e1548);
                float _e1550 = edge;
                edge = min(_e1550, ((_e1549.w - dot(_e1549.xyz, _e1223)) / length(_e1549.xyz)));
            }
        }
        float _e1562 = best_t;
        float ew = max(0.15, ((_e1562 * px_a) * 0.8));
        float _e1568 = edge;
        float edg = (exp((-(max(_e1568, 0.0)) / ew)) * min(1.0, ((0.15 / ew) * 2.0)));
        vec3 _e1581 = cc;
        cc = (_e1581 + (((_e1274 * 0.5) + ((glow_c * (0.5 + (1.8 * res))) * wakeg)) * edg));
        vec3 _e1593 = cc;
        cc = ((_e1593 + ((_e1274 * fres) * 1.1)) + ((sun_c * pow(max(dot(n_8, normalize((sun_1 - rd_6))), 0.0), 300.0)) * 3.0));
        int _e1609 = best;
        vec4 _e1610 = cb_place(_e1609, _e19);
        if (!(det)) {
            local_47 = (_e11 > 19.4);
        } else {
            local_47 = false;
        }
        bool _e1617 = local_47;
        if (_e1617) {
            int _e1620 = best;
            if (!((_e1620 < CB_LEADS))) {
                local_49 = (_e1610.w > 150.0);
            } else {
                local_49 = true;
            }
            bool _e1630 = local_49;
            local_48 = _e1630;
        } else {
            local_48 = false;
        }
        bool _e1632 = local_48;
        if (_e1632) {
            int _e1633 = best;
            vec4 _e1635 = cb_break(_e1633, _e19, _e1610.w);
            float h0_2 = ((_e1635.x > 0.5) ? _e1635.x : 0.0);
            float _e1643 = c_19.R;
            int _e1645 = cb_nseg(_e1643, (H_6 - h0_2));
            float ang_6 = atan(_e1223.z, _e1223.x);
            float _e1649 = best_t;
            float ew_1 = max(0.08, ((_e1649 * px_a) * 0.7));
            bool loop_init_18 = true;
            while(true) {
                if (!loop_init_18) {
                    int _e1773 = kk_1;
                    kk_1 = (_e1773 + 1);
                }
                loop_init_18 = false;
                int _e1659 = kk_1;
                if ((_e1659 < 6)) {
                } else {
                    break;
                }
                {
                    int _e1662 = kk_1;
                    if ((_e1662 >= _e1645)) {
                        break;
                    }
                    int _e1664 = best;
                    int _e1667 = kk_1;
                    vec3 _e1670 = cb_h3_(((_e1664 * 16) + _e1667), 507u, _e19);
                    float g_6 = (_e11 - (19.6 + (_e1670.y * 1.7)));
                    if (!((_e1670.x > 0.5))) {
                        local_50 = (g_6 < 0.0);
                    } else {
                        local_50 = true;
                    }
                    bool _e1686 = local_50;
                    if (_e1686) {
                        continue;
                    }
                    int _e1687 = best;
                    int _e1688 = kk_1;
                    float _e1691 = c_19.R;
                    vec4 _e1692 = cb_cut_plane(_e1687, _e1688, _e1645, h0_2, (H_6 - h0_2), _e1691, _e19);
                    float dpl = ((dot(_e1692.xyz, _e1223) - _e1692.w) / length(_e1692.xyz));
                    da = (ang_6 - (_e1670.z * TAU));
                    float _e1705 = da;
                    float _e1707 = da;
                    da = (_e1705 - (TAU * floor(((_e1707 / TAU) + 0.5))));
                    float _e1716 = c_19.R;
                    int _e1720 = kk_1;
                    float _e1725 = gnoise2_(vec2(((ang_6 * _e1716) * 0.3), (float(_e1720) * 7.1)));
                    float _e1731 = c_19.R;
                    int _e1735 = kk_1;
                    float _e1740 = gnoise2_(vec2(((ang_6 * _e1731) * 1.1), (float(_e1735) * 3.3)));
                    float wig = (((_e1725 - 0.5) * 2.4) + ((_e1740 - 0.5) * 0.7));
                    float _e1747 = c_19.R;
                    float _e1748 = da;
                    float arc = (_e1747 * abs(_e1748));
                    float mask = smoothstep((2.0 + (7.0 * g_6)), (0.5 + (4.0 * g_6)), arc);
                    float _e1760 = crk;
                    crk = (_e1760 + ((exp((-(abs((dpl - wig))) / ew_1)) * min(1.0, (0.1 / ew_1))) * mask));
                }
            }
            int _e1778 = best;
            float flick = (0.6 + (0.4 * sin(((_e11 * 37.0) + float(_e1778)))));
            vec3 _e1786 = cc;
            float _e1791 = crk;
            cc = (_e1786 + (((mix(glow_c, vec3(1.0), 0.6) * clamp(_e1791, 0.0, 1.0)) * (1.5 + (2.5 * flick))) * (1.0 - (breath * 0.5))));
        }
        float _e1806 = c_19.s;
        float _e1820 = c_19.cut.w;
        float earth = (smoothstep(4.0, -2.0, (yw - ((1.0 - clamp((_e1806 * 0.35), 0.0, 1.0)) * 10.0))) * float((_e1820 < 0.5)));
        vec3 _e1825 = cc;
        cc = mix(_e1825, ((vec3(0.07, 0.058, 0.045) * (0.3 + (0.6 * day_1))) * (1.0 - (0.4 * dark_1))), (earth * 0.85));
        float _e1843 = best_t;
        float haze_1 = (1.0 - exp((-(_e1843) / 3000.0)));
        vec3 _e1850 = cc;
        vec3 _e1852 = col;
        col = mix(((_e1850 * _e18) + (_e1852 * (1.0 - _e18))), hazec, (haze_1 * 0.7));
        add = vec3(0.0);
        float _e1862 = best_t;
        scene_len_2 = _e1862;
        sky_2 = false;
        cloud_1 = false;
        solid = true;
    }
    vec3 _e1866 = add;
    float _e1867 = near_glint;
    add = (_e1866 + ((_e1867 * vec3(0.7, 0.6, 1.0)) * _e18));
    vec2 rel2_1 = (P_2.xz - _e16.xz);
    float r_14 = length(rel2_1);
    float dy = (P_2.y - _e16.y);
    bool _e1882 = sky_2;
    if (!(_e1882)) {
        bool _e1886 = solid;
        local_51 = !(_e1886);
    } else {
        local_51 = false;
    }
    bool _e1889 = local_51;
    if (_e1889) {
        float on_ground = (1.0 - smoothstep(20.0, 40.0, dy));
        bool loop_init_19 = true;
        while(true) {
            if (!loop_init_19) {
                int _e1926 = j_2;
                j_2 = (_e1926 + 1);
            }
            loop_init_19 = false;
            int _e1900 = j_2;
            int _e1901 = nl_1;
            if ((_e1900 < _e1901)) {
            } else {
                break;
            }
            {
                int _e1903 = j_2;
                vec4 _e1905 = lp_1[_e1903];
                vec3 L_4 = (_e1905.xyz - (P_2 - cam_1));
                float dd_1 = dot(L_4, L_4);
                vec3 _e1910 = lt;
                int _e1911 = j_2;
                vec3 _e1913 = lc_1[_e1911];
                int _e1914 = j_2;
                float _e1917 = lp_1[_e1914].w;
                lt = (_e1910 + (((_e1913 * _e1917) * 9000.0) / vec3((dd_1 + 3000.0))));
            }
        }
        vec3 _e1929 = lt;
        vec3 _e1930 = lt;
        float _e1931 = luminance(_e1930);
        vec3 ltc = (_e1929 / vec3((1.0 + (_e1931 * 0.5))));
        vec3 _e1938 = col;
        vec3 _e1939 = col;
        col = (_e1938 + (((_e1939 * ltc) * 0.6) * _e18));
        vec3 _e1945 = add;
        add = (_e1945 + (((ltc * 0.002) * on_ground) * _e18));
        if (!(det)) {
            local_52 = (_e11 > CB_BLOOM0_);
        } else {
            local_52 = false;
        }
        bool _e1957 = local_52;
        if (_e1957) {
            local_53 = (on_ground > 0.01);
        } else {
            local_53 = false;
        }
        bool _e1963 = local_53;
        if (_e1963) {
            float _e1964 = scene_len_2;
            float cf = clamp((1.5 - ((_e1964 * px_a) * 1.2)), 0.0, 1.0);
            float near = smoothstep(170.0, 30.0, r_14);
            if ((near > 0.01)) {
                local_54 = (cf > 0.01);
            } else {
                local_54 = false;
            }
            bool _e1981 = local_54;
            if (_e1981) {
                float tt = (_e11 * 0.5);
                bool loop_init_20 = true;
                while(true) {
                    if (!loop_init_20) {
                        int _e2036 = ch_1;
                        ch_1 = (_e2036 + 1);
                    }
                    loop_init_20 = false;
                    int _e1989 = ch_1;
                    if ((_e1989 < 3)) {
                    } else {
                        break;
                    }
                    {
                        int _e1994 = ch_1;
                        int _e1998 = ch_1;
                        vec2 q_12 = ((rel2_1 * 0.075) + vec2((float(_e1994) * 0.03), (float(_e1998) * 0.014)));
                        float _e2009 = gnoise2_((q_12 + vec2(tt, (-(tt) * 0.7))));
                        float _e2022 = gnoise2_((((q_12 * 1.6) + vec2((-(tt) * 0.8), (tt * 0.55))) + vec2(3.1, _e19)));
                        int _e2023 = ch_1;
                        cs[_e2023] = pow(clamp((1.0 - (abs(((_e2009 + _e2022) - 1.0)) * 3.5)), 0.0, 1.0), 8.0);
                    }
                }
                vec3 _e2039 = add;
                vec3 _e2040 = cs;
                add = (_e2039 + ((((((((ltc * _e2040) * cf) * near) * (0.25 + (0.9 * res))) * (1.0 - breath)) * on_ground) * 1.0) * _e18));
            }
        }
        float front = ((190.0 * smoothstep(0.0, 3.6, _e11)) * (0.6 + (0.4 * smoothstep(3.0, 9.6, _e11))));
        float _e2075 = gnoise2_(((rel2_1 * 0.013) + vec2(_e19, 1.7)));
        float _e2083 = gnoise2_(((rel2_1 * 0.041) + vec2(4.1, _e19)));
        float en = (((_e2075 * 0.65) + (_e2083 * 0.35)) - 0.5);
        float rw = min(75.0, ((front * 0.45) + 4.0));
        float reach = smoothstep(front, (front - rw), (r_14 + ((rw * 1.1) * en)));
        if ((reach > 0.01)) {
            local_55 = !(det);
        } else {
            local_55 = false;
        }
        bool _e2107 = local_55;
        if (_e2107) {
            local_56 = (on_ground > 0.01);
        } else {
            local_56 = false;
        }
        bool _e2113 = local_56;
        if (_e2113) {
            bool _e2116 = heaved;
            local_57 = !(_e2116);
        } else {
            local_57 = false;
        }
        bool _e2119 = local_57;
        if (_e2119) {
            float _e2120 = scene_len_2;
            float pw_1 = (_e2120 * px_a);
            float w1_ = max(0.004, (pw_1 * 0.05));
            float _e2131 = gnoise2_(((rel2_1 * 0.011) + vec2(3.0, _e19)));
            float _e2137 = gnoise2_(((rel2_1 * 0.011) + vec2(_e19, 7.0)));
            vec2 warp = (vec2(_e2131, _e2137) * 40.0);
            float _e2148 = gnoise2_((((rel2_1 + warp) * 0.022) + vec2((_e19 * 0.37))));
            float cn1_ = abs((_e2148 - 0.5));
            float _e2160 = gnoise2_((((rel2_1 + (warp * 0.6)) * 0.07) + vec2(5.0, _e19)));
            float cn2_ = abs((_e2160 - 0.5));
            float crk_1 = (((exp((-(cn1_) / w1_)) * min(1.0, (0.016 / w1_))) + (((0.5 * exp((-(cn2_) / (w1_ * 0.8)))) * min(1.0, (0.008 / w1_))) * smoothstep(1.0, 3.0, _e11))) * reach);
            float throb = ((0.7 + (0.3 * sin(((_e11 * 2.2) - (r_14 * 0.04))))) + ((1.2 * res) * pow((0.5 + (0.5 * sin(((pulse_ph * TAU) - (r_14 * 0.03))))), 6.0)));
            vec3 _e2225 = cb_hue((((atan(rel2_1.y, rel2_1.x) / TAU) + (r_14 * 0.002)) + hue_t));
            vec3 _e2226 = add;
            add = (_e2226 + ((((((((_e2225 * crk_1) * (0.6 + (1.4 * wake))) * throb) * (1.0 - (breath * 0.8))) * (1.0 + (0.5 * exp((-(r_14) / 40.0))))) * on_ground) * 4.5) * _e18));
            vec3 _e2253 = add;
            add = (_e2253 + ((((((_e2225 * exp((-(cn1_) / 0.07))) * reach) * 0.12) * wake) * on_ground) * _e18));
        }
        if (det) {
            float rs_4 = ((CB_SHOCK_V * dt_6) * (1.0 - (0.18 * clamp((dt_6 / 2.5), 0.0, 1.0))));
            float fr = ((exp(-(pow(((r_14 - rs_4) / 5.0), 2.0))) * exp((-(dt_6) * 1.4))) * on_ground);
            vec3 _e2289 = add;
            vec3 _e2300 = cb_spectrum(clamp((((r_14 - rs_4) / 16.0) + 0.5), 0.0, 1.0));
            add = (_e2289 + (((mix(vec3(0.95, 0.9, 1.05), _e2300, 0.18) * fr) * 1.3) * _e18));
            vec3 _e2308 = col;
            col = mix(_e2308, ((vec3(0.32, 0.29, 0.3) * (0.3 + (0.7 * day_1))) * (1.0 - (0.4 * dark_1))), ((((exp(-(pow((((r_14 - rs_4) + 9.0) / 14.0), 2.0))) * 0.5) * exp((-(dt_6) * 0.4))) * on_ground) * _e18));
            float _e2342 = cb_open(rel2_1, r_14, _e11);
            if ((_e2342 > 0.0)) {
                local_58 = (r_14 < 110.0);
            } else {
                local_58 = false;
            }
            bool _e2350 = local_58;
            if (_e2350) {
                float _e2358 = gfbm2_(((rel2_1 * 0.07) + vec2((P_2.y * 0.15), _e19)));
                float rim = smoothstep(107.36, 74.8, (r_14 + (30.0 * (_e2358 - 0.5))));
                float veins = exp(-(pow(((_e2358 - 0.5) / 0.05), 2.0)));
                float deep = clamp((-(dy) / CB_BOWL_D), 0.0, 1.0);
                float _e2379 = cb_dig_t(r_14);
                float fresh = exp((-(max((_e11 - _e2379), 0.0)) / 6.0));
                vec3 _e2395 = cb_hue(((atan(rel2_1.y, rel2_1.x) / TAU) + (0.02 * r_14)));
                vec3 _e2396 = add;
                add = (_e2396 + ((((((_e2395 * (((veins * (0.5 + (1.2 * fresh))) + ((0.5 * fresh) * deep)) + (smoothstep(16.0, 0.0, r_14) * 2.0))) * _e2342) * rim) * after) * 1.3) * _e18));
                float late = ((1.0 - after) * (1.0 - smoothstep(47.0, CB_LATE, _e11)));
                float wp = (smoothstep(26.0, 3.0, r_14) * (0.5 + (0.5 * deep)));
                vec3 _e2436 = add;
                add = (_e2436 + ((((mix(_e2395, vec3(0.85, 0.8, 1.0), 0.4) * (((veins * 0.2) * smoothstep(CB_BOWL, 39.6, (r_14 + (20.0 * (_e2358 - 0.5))))) + ((wp * 1.6) * (0.85 + (0.15 * sin((_e11 * 1.7))))))) * _e2342) * late) * _e18));
            }
            float ang_7 = atan(rel2_1.y, rel2_1.x);
            if ((r_14 > 70.4)) {
                local_59 = (r_14 < 215.0);
            } else {
                local_59 = false;
            }
            bool _e2480 = local_59;
            if (_e2480) {
                bool loop_init_21 = true;
                while(true) {
                    if (!loop_init_21) {
                        int _e2586 = i_30;
                        i_30 = (_e2586 + 1);
                    }
                    loop_init_21 = false;
                    int _e2485 = i_30;
                    if ((_e2485 < CB_CRACKS)) {
                    } else {
                        break;
                    }
                    {
                        int _e2488 = i_30;
                        vec2 _e2489 = cb_crack(_e2488, _e19);
                        if ((r_14 > _e2489.y)) {
                            continue;
                        }
                        int _e2495 = i_30;
                        int _e2506 = i_30;
                        float a_16 = ((_e2489.x + (0.08 * sin(((r_14 * 0.05) + (float(_e2495) * 3.0))))) + (0.04 * sin(((r_14 * 0.13) + float(_e2506)))));
                        da_1 = (ang_7 - a_16);
                        float _e2515 = da_1;
                        float _e2517 = da_1;
                        da_1 = (_e2515 - (TAU * floor(((_e2517 / TAU) + 0.5))));
                        float _e2525 = da_1;
                        float lat_1 = (abs(_e2525) * r_14);
                        float hw_2 = (1.0 + (2.2 * (1.0 - ((r_14 - CB_BOWL) / (_e2489.y - CB_BOWL)))));
                        float _e2540 = cb_crack_t(r_14);
                        float opened = smoothstep(0.0, 0.2, (_e11 - _e2540));
                        int _e2551 = i_30;
                        float tap = (smoothstep(_e2489.y, (_e2489.y - 35.0), (r_14 + (10.0 * sin(((r_14 * 0.21) + (float(_e2551) * 2.3)))))) * smoothstep(70.4, 86.240005, r_14));
                        float _e2565 = crack;
                        crack = max(_e2565, ((((1.0 - smoothstep(((hw_2 * tap) - 0.3), ((hw_2 * tap) + 0.7), lat_1)) + (exp((-(lat_1) / (hw_2 * 2.0))) * 0.3)) * opened) * tap));
                    }
                }
                float fade = (0.35 + (0.65 * exp((-(max((dt_6 - 1.5), 0.0)) / 5.0))));
                vec3 _e2601 = add;
                vec3 _e2606 = cb_hue(((ang_7 / TAU) + 0.3));
                float _e2607 = crack;
                add = (_e2601 + ((((((_e2606 * _e2607) * fade) * on_ground) * after) * 1.8) * _e18));
            }
        }
    }
    if (!(det)) {
        float front_1 = (190.0 * smoothstep(0.0, 3.6, _e11));
        float Hh = (14.0 + (30.0 * smoothstep(CB_BLOOM0_, CB_RES, _e11)));
        float y0_2 = ((_e16.y - 40.0) - cam_1.y);
        float y1_1 = ((_e16.y + Hh) - cam_1.y);
        float _e2640 = scene_len_2;
        bool _e2641 = sky_2;
        tb = (_e2641 ? 10000.0 : _e2640);
        if ((abs(rd_6.y) > 0.0001)) {
            ta = max(min((y0_2 / rd_6.y), (y1_1 / rd_6.y)), 0.0);
            float _e2656 = tb;
            tb = min(_e2656, max((y0_2 / rd_6.y), (y1_1 / rd_6.y)));
        } else {
            if (!((cam_1.y < (_e16.y - 40.0)))) {
                local_60 = (cam_1.y > (_e16.y + Hh));
            } else {
                local_60 = true;
            }
            bool _e2676 = local_60;
            if (_e2676) {
                tb = -1.0;
            }
        }
        float _e2678 = tb;
        float _e2679 = ta;
        if ((_e2678 > _e2679)) {
            float _e2690 = ta;
            float _e2691 = tb;
            float tcl = clamp((dot(crel_1.xz, rd_6.xz) / max(dot(rd_6.xz, rd_6.xz), 1e-6)), _e2690, _e2691);
            vec3 mid_1 = ((rd_6 * tcl) - crel_1);
            float rm = length(mid_1.xz);
            float m_5 = (smoothstep(front_1, (front_1 * 0.4), rm) * exp((-(rm) / 90.0)));
            vec3 _e2707 = cb_hue((hue_t + 0.1));
            vec3 _e2714 = cb_hue(((atan(mid_1.z, mid_1.x) / TAU) + hue_t));
            vec3 hc = mix(_e2707, _e2714, smoothstep(20.0, 120.0, rm));
            float _e2719 = tb;
            float _e2720 = ta;
            float path_1 = min((_e2719 - _e2720), 400.0);
            float throb_1 = ((0.75 + (0.25 * sin((_e11 * 2.2)))) + ((0.6 * res) * pow((0.5 + (0.5 * sin((pulse_ph * TAU)))), 4.0)));
            vec3 _e2744 = add;
            add = (_e2744 + (((((((hc * (1.0 - exp((-(path_1) / 160.0)))) * m_5) * wake) * throb_1) * (1.0 - breath)) * 0.6) * _e18));
        }
    }
    bool _e2762 = cloud_1;
    if (_e2762) {
        int _e2765 = nl_1;
        local_61 = (_e2765 > 0);
    } else {
        local_61 = false;
    }
    bool _e2769 = local_61;
    if (_e2769) {
        bool loop_init_22 = true;
        while(true) {
            if (!loop_init_22) {
                int _e2801 = j_3;
                j_3 = (_e2801 + 1);
            }
            loop_init_22 = false;
            int _e2775 = j_3;
            int _e2776 = nl_1;
            if ((_e2775 < _e2776)) {
            } else {
                break;
            }
            {
                int _e2778 = j_3;
                vec4 _e2780 = lp_1[_e2778];
                vec3 L_5 = (_e2780.xyz - (P_2 - cam_1));
                vec3 _e2784 = lt_1;
                int _e2785 = j_3;
                vec3 _e2787 = lc_1[_e2785];
                int _e2788 = j_3;
                float _e2791 = lp_1[_e2788].w;
                lt_1 = (_e2784 + (((_e2787 * _e2791) * 30000.0) / vec3((dot(L_5, L_5) + 30000.0))));
            }
        }
        vec3 _e2804 = add;
        vec3 _e2805 = lt_1;
        add = (_e2804 + ((_e2805 * 0.06) * _e18));
    }
    float beam_k = ((((smoothstep(9.6, 17.0, _e11) * (0.3 + (0.7 * res))) * (1.0 - breath)) * float(!(det))) * _e18);
    if ((beam_k > 0.001)) {
        bool loop_init_23 = true;
        while(true) {
            if (!loop_init_23) {
                int _e3049 = j_4;
                j_4 = (_e3049 + 1);
            }
            loop_init_23 = false;
            int _e2829 = j_4;
            int _e2830 = nl_1;
            if ((_e2829 < _e2830)) {
            } else {
                break;
            }
            {
                int _e2832 = j_4;
                vec3 O = ltip[_e2832];
                int _e2835 = j_4;
                vec3 A_1 = lax[_e2835];
                int _e2838 = j_4;
                vec3 E1_1 = le1_[_e2838];
                vec3 E2_1 = cross(A_1, E1_1);
                b_5 = 0;
                bool loop_init_24 = true;
                while(true) {
                    if (!loop_init_24) {
                        int _e3046 = b_5;
                        b_5 = (_e3046 + 1);
                    }
                    loop_init_24 = false;
                    int _e2844 = b_5;
                    if ((_e2844 < 2)) {
                    } else {
                        break;
                    }
                    {
                        int _e2847 = j_4;
                        int _e2849 = li[_e2847];
                        uint _e2850 = cb_sp(_e2849);
                        int _e2853 = b_5;
                        vec3 _e2858 = cb_w3_(((_e2850 + 33u) + (uint(_e2853) * 3u)));
                        int _e2868 = b_5;
                        float phi_1 = ((_e2858.x * TAU) + ((_e11 * (0.04 + (0.06 * _e2858.y))) * ((_e2868 == 0) ? 1.0 : -1.0)));
                        float tilt_1 = (0.3 + (0.55 * _e2858.z));
                        vec3 D = normalize((((A_1 * cos(tilt_1)) + (((E1_1 * cos(phi_1)) + (E2_1 * sin(phi_1))) * sin(tilt_1))) + vec3(0.0, 0.25, 0.0)));
                        vec3 _e2900 = ray_seg(rd_6, O, (O + (D * 1800.0)));
                        float along_1 = (_e2900.z * 1800.0);
                        float w_11 = (1.6 + (0.05 * along_1));
                        float pulse = (0.55 + (0.45 * pow((0.5 + (0.5 * sin((((pulse_ph * TAU) - (along_1 * 0.008)) + (_e2858.y * 6.0))))), 3.0)));
                        float fall = ((exp((-(along_1) / 1100.0)) * smoothstep(0.0, 30.0, along_1)) * (0.6 + (0.4 * _e2858.y)));
                        if ((_e2900.x < (w_11 * 1.6))) {
                            vec3 S_5 = normalize((cross(D, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
                            float lat_2 = (dot((((rd_6 * _e2900.y) - O) - (D * along_1)), S_5) / w_11);
                            float prof = exp((-(pow((_e2900.x / w_11), 2.0)) * 1.6));
                            float cov = min(1.0, (w_11 / max((_e2900.y * px_a), 0.001)));
                            vec3 _e2978 = add;
                            int _e2979 = j_4;
                            vec3 _e2981 = lc_1[_e2979];
                            vec3 _e2982 = cb_prism(lat_2, _e2981);
                            float _e2988 = scene_len_2;
                            bool _e2989 = sky_2;
                            bool _e2990 = cloud_1;
                            float _e2991 = cb_occ(_e2900.y, _e2988, _e2989, _e2990);
                            add = (_e2978 + (((((((_e2982 * prof) * fall) * pulse) * cov) * _e2991) * beam_k) * 0.26));
                        }
                        bool _e2997 = cloud_1;
                        if (_e2997) {
                            vec3 X_3 = (P_2 - cam_1);
                            float sa = clamp(dot((X_3 - O), D), 0.0, 1800.0);
                            vec3 v_11 = ((X_3 - O) - (D * sa));
                            float wc = ((1.6 + (0.05 * sa)) * 1.8);
                            vec3 S_6 = normalize((cross(D, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)));
                            vec3 _e3023 = add;
                            int _e3026 = j_4;
                            vec3 _e3028 = lc_1[_e3026];
                            vec3 _e3029 = cb_prism((dot(v_11, S_6) / wc), _e3028);
                            add = (_e3023 + (((((_e3029 * exp((-(dot(v_11, v_11)) / (wc * wc)))) * exp((-(sa) / 1400.0))) * pulse) * beam_k) * 0.8));
                        }
                    }
                }
            }
        }
    }
    float aur_k = (((smoothstep(12.0, 19.0, _e11) * (1.0 - smoothstep(CB_DET, 29.0, _e11))) * (1.0 - ((0.6 * day_1) * (1.0 - dark_1)))) * _e18);
    if ((aur_k > 0.001)) {
        bool _e3074 = sky_2;
        local_62 = _e3074;
    } else {
        local_62 = false;
    }
    bool _e3076 = local_62;
    if (_e3076) {
        local_63 = (rd_6.y > 0.0);
    } else {
        local_63 = false;
    }
    bool _e3083 = local_63;
    if (_e3083) {
        float ya_1 = ((_e16.y + 400.0) - cam_1.y);
        float yb_1 = ((_e16.y + 680.0) - cam_1.y);
        float t0_7 = max((ya_1 / rd_6.y), 0.0);
        float t1_7 = min(max((yb_1 / rd_6.y), 0.0), (t0_7 + 2600.0));
        float _e3110 = ign(in_1.position.xy);
        bool loop_init_25 = true;
        while(true) {
            if (!loop_init_25) {
                int _e3220 = l_1;
                l_1 = (_e3220 + 1);
            }
            loop_init_25 = false;
            int _e3113 = l_1;
            if ((_e3113 < 10)) {
            } else {
                break;
            }
            {
                int _e3116 = l_1;
                float t_9 = mix(t0_7, t1_7, ((float(_e3116) + _e3110) / 10.0));
                vec3 pw3_ = ((cam_1 + (rd_6 * t_9)) - _e16);
                vec2 pxz = pw3_.xz;
                float fl = clamp(((pw3_.y - 400.0) / 280.0), 0.0, 1.0);
                float R_12 = length(pxz);
                float _e3142 = gnoise2_(((pxz * 0.003) + vec2((-(_e11) * 0.04), (2.0 + _e19))));
                float _e3149 = gnoise2_(((pxz * 0.0011) + vec2((_e11 * 0.01), _e19)));
                float line = (_e3149 + (0.2 * _e3142));
                float band = exp(-(pow(((line - 0.5) / 0.03), 2.0)));
                float rays = (0.6 + (0.4 * sin(((((pxz.x * 0.03) + (pxz.y * 0.021)) + (_e3142 * 9.0)) + (_e11 * 1.3)))));
                vec3 colr = mix(mix(vec3(0.25, 0.9, 0.85), vec3(0.6, 0.4, 1.0), smoothstep(0.0, 0.45, fl)), vec3(1.0, 0.4, 0.85), smoothstep(0.45, 1.0, fl));
                vec3 _e3199 = acc_2;
                acc_2 = (_e3199 + (((((((colr * band) * rays) * pow((1.0 - fl), 1.5)) * smoothstep(2800.0, 800.0, R_12)) * (t1_7 - t0_7)) / vec3(10.0)) / vec3(120.0)));
            }
        }
        vec3 _e3223 = add;
        vec3 _e3224 = acc_2;
        add = (_e3223 + (((_e3224 * aur_k) * (0.35 + (0.4 * res))) * (0.8 + (0.2 * sin((_e11 * 0.9))))));
    }
    bool loop_init_26 = true;
    while(true) {
        if (!loop_init_26) {
            int _e3435 = i_31;
            i_31 = (_e3435 + 1);
        }
        loop_init_26 = false;
        int _e3242 = i_31;
        if ((_e3242 < CB_LEADS)) {
        } else {
            break;
        }
        {
            int _e3245 = i_31;
            vec4 _e3246 = cb_place(_e3245, _e19);
            float s_13 = (_e11 - _e3246.z);
            if (!((s_13 < 0.0))) {
                local_64 = (s_13 > 5.0);
            } else {
                local_64 = true;
            }
            bool _e3257 = local_64;
            if (!(_e3257)) {
                local_65 = det;
            } else {
                local_65 = true;
            }
            bool _e3262 = local_65;
            if (_e3262) {
                continue;
            }
            int _e3263 = i_31;
            vec4 _e3264 = cb_form(_e3263, _e19, _e3246);
            vec3 F_2 = (crel_1 + vec3(_e3246.x, 0.0, _e3246.y));
            vec3 _e3275 = ray_seg(rd_6, F_2, (F_2 + vec3(0.0, 120.0, 0.0)));
            if ((_e3275.x > ((_e3264.x * 6.0) + 40.0))) {
                continue;
            }
            j_5 = 0;
            bool loop_init_27 = true;
            while(true) {
                if (!loop_init_27) {
                    int _e3432 = j_5;
                    j_5 = (_e3432 + 1);
                }
                loop_init_27 = false;
                int _e3285 = j_5;
                if ((_e3285 < 12)) {
                } else {
                    break;
                }
                {
                    int _e3288 = j_5;
                    int _e3290 = i_31;
                    uvec3 _e3294 = pcg3d(uvec3(uint(_e3288), uint(_e3290), uint(_e19)));
                    vec3 hv_2 = (vec3(_e3294) * 2.3283064e-10);
                    int _e3299 = j_5;
                    float t_th = (((_e3299 % 2) == 1) ? CB_STRUGGLE : 0.0);
                    float a_17 = (s_13 - t_th);
                    if (!((a_17 < 0.0))) {
                        local_66 = (a_17 > 4.0);
                    } else {
                        local_66 = true;
                    }
                    bool _e3315 = local_66;
                    if (_e3315) {
                        continue;
                    }
                    float az_1 = (hv_2.x * TAU);
                    float vh_1 = (8.0 + (30.0 * hv_2.y));
                    float vy_1 = (18.0 + ((40.0 * hv_2.z) * hv_2.z));
                    vec3 s3_ = ((F_2 + ((vec3(cos(az_1), 0.0, sin(az_1)) * _e3264.x) * 1.1)) + vec3(0.0, 2.0, 0.0));
                    float a1_3 = max((a_17 - 0.05), 0.0);
                    vec3 pa = (s3_ + vec3(((cos(az_1) * vh_1) * a_17), ((vy_1 * a_17) - ((16.0 * a_17) * a_17)), ((sin(az_1) * vh_1) * a_17)));
                    vec3 pb_3 = (s3_ + vec3(((cos(az_1) * vh_1) * a1_3), ((vy_1 * a1_3) - ((16.0 * a1_3) * a1_3)), ((sin(az_1) * vh_1) * a1_3)));
                    if ((pa.y < (F_2.y - 2.0))) {
                        continue;
                    }
                    vec3 _e3380 = ray_seg(rd_6, pa, pb_3);
                    float wj = (0.6 + (1.6 * hv_2.y));
                    float cov_1 = (smoothstep(1.0, 0.5, (_e3380.x / max(wj, (_e3380.y * px_a)))) * (wj / max(wj, (_e3380.y * px_a))));
                    float _e3399 = scene_len_2;
                    float _e3402 = scene_len_2;
                    bool _e3409 = sky_2;
                    float vj = (!(_e3409) ? (1.0 - smoothstep((_e3399 - 0.5), (_e3402 + 0.5), _e3380.y)) : 1.0);
                    vec3 _e3413 = col;
                    col = mix(_e3413, (vec3(0.045, 0.038, 0.032) * (0.4 + (0.6 * day_1))), (cov_1 * vj));
                    vec3 _e3425 = add;
                    add = (_e3425 * (1.0 - ((cov_1 * vj) * 0.8)));
                }
            }
        }
    }
    if (!(det)) {
        local_67 = (_e11 > 7.5);
    } else {
        local_67 = false;
    }
    bool _e3444 = local_67;
    if (_e3444) {
        bool loop_init_28 = true;
        while(true) {
            if (!loop_init_28) {
                int _e3611 = i_32;
                i_32 = (_e3611 + 1);
            }
            loop_init_28 = false;
            int _e3447 = i_32;
            if ((_e3447 < CB_N)) {
            } else {
                break;
            }
            {
                int _e3450 = i_32;
                vec4 _e3451 = cb_place(_e3450, _e19);
                float s_14 = (_e11 - _e3451.z);
                if (!((s_14 < 0.0))) {
                    local_68 = (s_14 > 2.2);
                } else {
                    local_68 = true;
                }
                bool _e3462 = local_68;
                if (_e3462) {
                    continue;
                }
                vec3 F_3 = (crel_1 + vec3(_e3451.x, 0.0, _e3451.y));
                vec3 _e3473 = ray_seg(rd_6, F_3, (F_3 + vec3(0.0, 40.0, 0.0)));
                if ((_e3473.x > 45.0)) {
                    continue;
                }
                int _e3477 = i_32;
                vec4 _e3478 = cb_form(_e3477, _e19, _e3451);
                j_6 = 0;
                bool loop_init_29 = true;
                while(true) {
                    if (!loop_init_29) {
                        int _e3608 = j_6;
                        j_6 = (_e3608 + 1);
                    }
                    loop_init_29 = false;
                    int _e3481 = j_6;
                    if ((_e3481 < 6)) {
                    } else {
                        break;
                    }
                    {
                        int _e3484 = j_6;
                        int _e3486 = i_32;
                        uvec3 _e3492 = pcg3d(uvec3(uint(_e3484), (uint(_e3486) + 77u), uint(_e19)));
                        vec3 hv_3 = (vec3(_e3492) * 2.3283064e-10);
                        float az_2 = (hv_3.x * TAU);
                        float vh_2 = (6.0 + (18.0 * hv_3.y));
                        float vy_2 = (12.0 + (22.0 * hv_3.z));
                        vec3 s3_1 = ((F_3 + (vec3(cos(az_2), 0.0, sin(az_2)) * _e3478.x)) + vec3(0.0, 1.0, 0.0));
                        float a1_4 = max((s_14 - 0.05), 0.0);
                        vec3 pa_1 = (s3_1 + vec3(((cos(az_2) * vh_2) * s_14), ((vy_2 * s_14) - ((16.0 * s_14) * s_14)), ((sin(az_2) * vh_2) * s_14)));
                        vec3 pb_4 = (s3_1 + vec3(((cos(az_2) * vh_2) * a1_4), ((vy_2 * a1_4) - ((16.0 * a1_4) * a1_4)), ((sin(az_2) * vh_2) * a1_4)));
                        if ((pa_1.y < (F_3.y - 1.0))) {
                            continue;
                        }
                        vec3 _e3556 = ray_seg(rd_6, pa_1, pb_4);
                        float wj_1 = (0.4 + (0.8 * hv_3.y));
                        float cov_2 = (smoothstep(1.0, 0.5, (_e3556.x / max(wj_1, (_e3556.y * px_a)))) * (wj_1 / max(wj_1, (_e3556.y * px_a))));
                        float _e3575 = scene_len_2;
                        float _e3578 = scene_len_2;
                        bool _e3585 = sky_2;
                        float vj_1 = (!(_e3585) ? (1.0 - smoothstep((_e3575 - 0.5), (_e3578 + 0.5), _e3556.y)) : 1.0);
                        vec3 _e3589 = col;
                        col = mix(_e3589, (vec3(0.05, 0.042, 0.035) * (0.4 + (0.6 * day_1))), (cov_2 * vj_1));
                        vec3 _e3601 = add;
                        add = (_e3601 * (1.0 - ((cov_2 * vj_1) * 0.8)));
                    }
                }
            }
        }
    }
    float dfade = (1.0 - smoothstep(13.0, 20.5, _e11));
    if (!(det)) {
        local_69 = (_e11 > 2.8);
    } else {
        local_69 = false;
    }
    bool _e3625 = local_69;
    if (_e3625) {
        local_70 = (dfade > 0.0);
    } else {
        local_70 = false;
    }
    bool _e3631 = local_70;
    if (_e3631) {
        float _e3632 = scene_len_2;
        bool _e3633 = sky_2;
        float tmax_d = (_e3633 ? 1000000000.0 : _e3632);
        L_3.crel = crel_1;
        L_3.Ld = normalize(vec3((sun_1.x * 0.6), 1.0, (sun_1.z * 0.6)));
        L_3.sky_l = (((amb_c * 3.0) + (hazec * 0.3)) * dfade);
        L_3.sun_l = (((sun_c * 0.45) * clamp((sun_1.y * 3.0), 0.0, 1.0)) * dfade);
        L_3.time = _e11;
        L_3.seed = _e19;
        L_3.glow_k = ((0.8 * (1.0 + (0.5 * res))) * dfade);
        float _e3676 = ign(in_1.position.xy);
        float tau_1 = (_e11 - CB_BLOOM0_);
        float rw_1 = (235.0 * (1.0 - pow((1.0 - clamp((tau_1 / 8.0), 0.0, 1.0)), 1.6)));
        float _e3703 = cb_ease((((_e11 - CB_PUNCH0_) - 1.0) / 6.0));
        float Rh = max((70.0 + (120.0 * _e3703)), rw_1);
        float _e3715 = cb_ease((((_e11 - CB_PUNCH0_) - 1.0) / 7.0));
        float Hh_1 = (14.0 + (36.0 * _e3715));
        float ha = ((smoothstep(4.3, 7.0, _e11) * (0.6 + (0.4 * smoothstep(CB_BLOOM0_, 10.6, _e11)))) * dfade);
        vec2 _e3733 = cb_cyl(rd_6, crel_1, Rh, -3.0, Hh_1);
        float th1_ = min(_e3733.y, tmax_d);
        if ((th1_ > _e3733.x)) {
            local_71 = (ha > 0.0);
        } else {
            local_71 = false;
        }
        bool _e3743 = local_71;
        if (_e3743) {
            float tm_1 = clamp((dot(crel_1.xz, rd_6.xz) / max(dot(rd_6.xz, rd_6.xz), 1e-6)), _e3733.x, th1_);
            vec3 mid_2 = ((rd_6 * tm_1) - crel_1);
            float _e3767 = gnoise2_(((mid_2.xz * 0.012) + vec2((_e19 - (_e11 * 0.05)), (_e11 * 0.03))));
            float m_6 = (smoothstep(Rh, (Rh * 0.4), length(mid_2.xz)) * (0.4 + ((1.2 * _e3767) * _e3767)));
            float hs_1 = (Hh_1 * 0.4);
            float ya_2 = max(((_e3733.x * rd_6.y) - crel_1.y), 0.0);
            float yb_2 = max(((th1_ * rd_6.y) - crel_1.y), 0.0);
            od = ((th1_ - _e3733.x) * exp((-(ya_2) / hs_1)));
            if ((abs(rd_6.y) > 0.001)) {
                float _e3805 = od;
                od = min(_e3805, ((hs_1 * abs((exp((-(ya_2) / hs_1)) - exp((-(yb_2) / hs_1))))) / abs(rd_6.y)));
            }
            float _e3819 = od;
            float a_18 = (((1.0 - exp(((-(_e3819) * 0.006) * m_6))) * ha) * 0.85);
            vec3 _e3842 = cb_hue((hue_t + 0.1));
            vec3 hc_1 = (((vec3(0.62, 0.55, 0.47) * ((amb_c * 3.0) + (hazec * 0.3))) + ((_e3842 * 0.05) * wake)) * dfade);
            vec3 _e3848 = sum_c;
            sum_c = (_e3848 + (hc_1 * a_18));
            float _e3851 = sum_a;
            sum_a = (_e3851 + a_18);
            float _e3853 = Tall;
            Tall = (_e3853 * (1.0 - a_18));
        }
        bool loop_init_30 = true;
        while(true) {
            if (!loop_init_30) {
                int _e4071 = u_6;
                u_6 = (_e4071 + 1);
            }
            loop_init_30 = false;
            int _e3859 = u_6;
            if ((_e3859 < 16)) {
            } else {
                break;
            }
            {
                int _e3862 = u_6;
                bool bloom = (_e3862 >= CB_LEADS);
                int _e3865 = u_6;
                int _e3867 = u_6;
                int i_44 = (bloom ? (CB_LEADS + ((_e3867 - CB_LEADS) * 4)) : _e3865);
                vec4 _e3874 = cb_place(i_44, _e19);
                float s_15 = (_e11 - _e3874.z);
                if (!((s_15 < -0.7))) {
                    local_72 = (s_15 > 14.0);
                } else {
                    local_72 = true;
                }
                bool _e3885 = local_72;
                if (_e3885) {
                    continue;
                }
                vec4 _e3886 = cb_form(i_44, _e19, _e3874);
                S_4 = 32.0;
                R_11 = _e3886.x;
                dp_2 = 0.0;
                if ((i_44 == 5)) {
                    S_4 = 44.0;
                    R_11 = 24.0;
                }
                if (bloom) {
                    R_11 = (_e3886.x + 7.0);
                    S_4 = ((0.7 * _e3886.x) + 6.0);
                    dp_2 = (1.3 + (2.2 * clamp((_e3874.w / 260.0), 0.0, 1.0)));
                }
                vec3 F_4 = (crel_1 + vec3(_e3874.x, 0.0, _e3874.y));
                float sc_3 = (bloom ? s_15 : (s_15 - CB_STRUGGLE));
                float _e3921 = cb_hue_of(i_44);
                vec3 _e3923 = cb_hue((_e3921 + hue_t));
                vec3 gc_2 = ((_e3923 * (0.5 + (0.5 * smoothstep(0.0, 1.5, s_15)))) * (bloom ? 0.7 : 1.0));
                if ((sc_3 < CB_RISE_END)) {
                    vec2 _e3941 = cb_grow(i_44, max(s_15, 0.0), _e3874.w);
                    float g_7 = _e3941.x;
                    float _e3943 = S_4;
                    float _e3952 = S_4;
                    float Hc_1 = ((_e3943 * 0.7) + min(((g_7 * _e3874.w) * (bloom ? 0.45 : 0.6)), (_e3952 * (bloom ? 3.6 : 5.0))));
                    float _e3959 = dp_2;
                    bool bursts = (s_15 < (bloom ? (4.6 + (0.55 * _e3959)) : 5.5));
                    float _e3967 = R_11;
                    float _e3970 = S_4;
                    float Rc = ((((_e3967 * 1.02) + (_e3970 * 0.85)) + (Hc_1 * 0.16)) * 1.35);
                    float _e3979 = R_11;
                    float _e3980 = S_4;
                    float _e3991 = S_4;
                    vec2 _e3996 = cb_cyl(rd_6, F_4, (bursts ? max(Rc, (_e3979 + (_e3980 * 2.4))) : Rc), -3.0, (bursts ? max((Hc_1 * 1.1), (_e3991 * 4.2)) : (Hc_1 * 1.1)));
                    float t1_8 = min(_e3996.y, tmax_d);
                    if ((t1_8 > _e3996.x)) {
                        float _e4006 = S_4;
                        float _e4007 = R_11;
                        float _e4009 = dp_2;
                        CbDL _e4010 = L_3;
                        vec4 _e4011 = cb_dseg(rd_6, _e3996.x, t1_8, 0, (bloom ? 3 : 5), F_4, vec4(s_15, _e4006, _e4007, Hc_1), _e4009, gc_2, _e4010, _e3676);
                        vec3 _e4012 = sum_c;
                        sum_c = (_e4012 + _e4011.xyz);
                        float _e4015 = sum_a;
                        sum_a = ((_e4015 + 1.0) - _e4011.w);
                        float _e4020 = Tall;
                        Tall = (_e4020 * _e4011.w);
                    }
                }
                if ((sc_3 > -0.2)) {
                    local_73 = (sc_3 < (bloom ? CB_SURGE_BLOOM : CB_SURGE_END));
                } else {
                    local_73 = false;
                }
                bool _e4032 = local_73;
                if (_e4032) {
                    float _e4033 = S_4;
                    float _e4034 = R_11;
                    vec3 _e4035 = cb_surge_at(sc_3, _e4033, _e4034);
                    vec2 _e4045 = cb_cyl(rd_6, F_4, (_e4035.x + (_e4035.y * 2.0)), -3.0, (_e4035.z * 1.1));
                    float t1_9 = min(_e4045.y, tmax_d);
                    if ((t1_9 > _e4045.x)) {
                        float _e4053 = S_4;
                        float _e4054 = R_11;
                        float _e4057 = dp_2;
                        CbDL _e4058 = L_3;
                        vec4 _e4059 = cb_dseg(rd_6, _e4045.x, t1_9, 1, 5, F_4, vec4(s_15, _e4053, _e4054, 0.0), _e4057, gc_2, _e4058, _e3676);
                        vec3 _e4060 = sum_c;
                        sum_c = (_e4060 + _e4059.xyz);
                        float _e4063 = sum_a;
                        sum_a = ((_e4063 + 1.0) - _e4059.w);
                        float _e4068 = Tall;
                        Tall = (_e4068 * _e4059.w);
                    }
                }
            }
        }
        if ((tau_1 > 0.0)) {
            float xw = clamp((tau_1 / 8.0), 0.0, 1.0);
            float ww_1 = (12.0 + (16.0 * xw));
            float _e4085 = cb_ease((tau_1 / 5.0));
            float Hw = (14.0 + (52.0 * _e4085));
            float wamp = ((smoothstep(0.0, 1.2, tau_1) * (0.4 + (0.6 * exp((-(max((tau_1 - 4.6), 0.0)) / 2.5))))) * 1.7);
            vec4 wv = vec4(rw_1, ww_1, Hw, wamp);
            vec2 _e4115 = cb_cyl(rd_6, crel_1, (rw_1 + (ww_1 * 2.2)), -3.0, (Hw * 1.4));
            if ((_e4115.y > _e4115.x)) {
                vec2 _e4127 = cb_cyl(rd_6, crel_1, max((rw_1 - (ww_1 * 2.2)), 0.0), -3.0, (Hw * 1.4));
                a0_1 = _e4115.x;
                a1_1 = _e4115.y;
                if ((_e4127.y > _e4127.x)) {
                    a1_1 = _e4127.x;
                    b0_ = _e4127.y;
                    b1_ = _e4115.y;
                }
                float _e4142 = a1_1;
                a1_1 = min(_e4142, tmax_d);
                float _e4144 = b1_;
                b1_ = min(_e4144, tmax_d);
                float _e4146 = a1_1;
                float _e4147 = a0_1;
                if ((_e4146 > _e4147)) {
                    float _e4149 = a0_1;
                    float _e4150 = a1_1;
                    CbDL _e4156 = L_3;
                    vec4 _e4157 = cb_dseg(rd_6, _e4149, _e4150, 2, 5, crel_1, wv, 0.0, vec3(0.0), _e4156, _e3676);
                    vec3 _e4158 = sum_c;
                    sum_c = (_e4158 + _e4157.xyz);
                    float _e4161 = sum_a;
                    sum_a = ((_e4161 + 1.0) - _e4157.w);
                    float _e4166 = Tall;
                    Tall = (_e4166 * _e4157.w);
                }
                float _e4169 = b1_;
                float _e4170 = b0_;
                if ((_e4169 > _e4170)) {
                    float _e4172 = b0_;
                    float _e4173 = b1_;
                    CbDL _e4179 = L_3;
                    vec4 _e4180 = cb_dseg(rd_6, _e4172, _e4173, 2, 4, crel_1, wv, 0.0, vec3(0.0), _e4179, _e3676);
                    vec3 _e4181 = sum_c;
                    sum_c = (_e4181 + _e4180.xyz);
                    float _e4184 = sum_a;
                    sum_a = ((_e4184 + 1.0) - _e4180.w);
                    float _e4189 = Tall;
                    Tall = (_e4189 * _e4180.w);
                }
            }
        }
        float _e4192 = sum_a;
        if ((_e4192 > 0.0001)) {
            vec3 _e4195 = sum_c;
            float _e4196 = sum_a;
            float _e4199 = Tall;
            vec3 dc = ((_e4195 / vec3(_e4196)) * (1.0 - _e4199));
            vec3 _e4203 = col;
            float _e4204 = Tall;
            vec3 _e4208 = col;
            float _e4212 = Tall;
            col = (((_e4203 * _e4204) + (dc * _e18)) + ((_e4208 * (1.0 - _e18)) * (1.0 - _e4212)));
            vec3 _e4217 = add;
            float _e4218 = Tall;
            add = (_e4217 * mix(1.0, _e4218, 0.85));
        }
    }
    float _e4223 = scene_len_2;
    sh_t = _e4223;
    if ((_e11 > CB_ORBIT)) {
        local_74 = !(det);
    } else {
        local_74 = false;
    }
    bool _e4238 = local_74;
    if (_e4238) {
        bool loop_init_31 = true;
        while(true) {
            if (!loop_init_31) {
                int _e4464 = j_7;
                j_7 = (_e4464 + 1);
            }
            loop_init_31 = false;
            int _e4241 = j_7;
            if ((_e4241 < CB_ORBITERS)) {
            } else {
                break;
            }
            {
                int _e4245 = j_7;
                vec3 _e4250 = cb_w3_((CB_ORB + (uint(_e4245) * 3u)));
                int _e4251 = j_7;
                int pi = (_e4251 % 16);
                int _e4254 = nl_1;
                if ((pi >= _e4254)) {
                    continue;
                }
                float born = (CB_ORBIT + (4.0 * _e4250.x));
                float ot = (_e11 - born);
                if ((ot < 0.0)) {
                    continue;
                }
                int si = li[pi];
                vec4 _e4266 = cb_place(si, _e19);
                vec4 _e4267 = cb_form(si, _e19, _e4266);
                vec3 _e4268 = cb_axis(_e4267);
                vec3 B = (crel_1 + vec3(_e4266.x, 0.0, _e4266.y));
                float ro_1 = ((_e4267.x * (1.4 + (1.6 * _e4250.z))) + (4.0 * clamp((ot * 0.7), 0.0, 1.0)));
                float y0_3 = (_e4266.w * (0.25 + (0.6 * _e4250.y)));
                vec3 _e4302 = ray_seg(rd_6, (B + (_e4268 * (y0_3 - 4.0))), (B + (_e4268 * (y0_3 + 4.0))));
                if ((_e4302.x > (ro_1 + 8.0))) {
                    continue;
                }
                mat2x3 _e4308 = cb_frame(_e4268, _e4267.w);
                c_20 = Crystal(vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, 0.0, vec2(0.0), vec4(0.0), 0.0, 0.0, 0.0, 0.0);
                c_20.B = B;
                c_20.a = _e4268;
                c_20.e1_ = _e4308[0];
                c_20.e2_ = _e4308[1];
                float _e4318 = cb_hue_of(si);
                c_20.hue = _e4318;
                float w_12 = (((0.5 + (0.8 * _e4250.z)) * (1.0 + ((3.0 * res) * res))) * ((_e4250.x > 0.5) ? 1.0 : -1.0));
                float ph_3 = (((_e4250.y * TAU) + (w_12 * ot)) + ((((0.6 * res) * res) * ot) * ot));
                vec3 _e4349 = c_20.B;
                vec3 _e4351 = c_20.a;
                vec3 A_2 = (_e4349 + (_e4351 * (y0_3 + (3.0 * sin(((_e11 * 1.3) + (_e4250.x * 9.0)))))));
                vec3 _e4365 = c_20.e1_;
                vec3 _e4369 = c_20.e2_;
                vec3 Cs = (A_2 + (((_e4365 * cos(ph_3)) + (_e4369 * sin(ph_3))) * ro_1));
                float _e4385 = c_20.R;
                float sz_1 = (((0.6 + (1.2 * _e4250.z)) * smoothstep(0.0, 0.4, ot)) * (1.0 + ((0.15 * _e4385) / 10.0)));
                float _e4410 = sh_t;
                vec4 _e4411 = cb_shard(rd_6, Cs, sz_1, (sz_1 * 2.4), normalize(((_e4250 - vec3(0.5)) + vec3(0.0, 0.01, 0.0))), (_e11 * (2.0 + (4.0 * _e4250.x))), _e4410);
                if ((_e4411.x > 0.0)) {
                    float _e4418 = sh_t;
                    local_75 = (_e4411.x < _e4418);
                } else {
                    local_75 = false;
                }
                bool _e4421 = local_75;
                if (_e4421) {
                    sh_t = _e4411.x;
                    sh_n = _e4411.yzw;
                    float _e4425 = c_20.hue;
                    sh_hue = _e4425;
                    sh_glow = (1.0 + (2.0 * res));
                }
                vec3 _e4435 = ray_seg(rd_6, Cs, (Cs + vec3(0.0, 0.01, 0.0)));
                vec3 _e4436 = add;
                float _e4438 = c_20.hue;
                vec3 _e4440 = cb_hue((_e4438 + hue_t));
                float _e4457 = scene_len_2;
                bool _e4458 = sky_2;
                bool _e4459 = cloud_1;
                float _e4460 = cb_occ(_e4435.y, _e4457, _e4458, _e4459);
                add = (_e4436 + (((((_e4440 * exp((-(_e4435.x) / max((sz_1 * 1.5), ((_e4435.y * px_a) * 2.0))))) * 0.08) * res) * _e4460) * _e18));
            }
        }
    }
    if (det) {
        local_76 = (dt_6 < 12.0);
    } else {
        local_76 = false;
    }
    bool _e4478 = local_76;
    if (_e4478) {
        bool loop_init_32 = true;
        while(true) {
            if (!loop_init_32) {
                int _e4687 = i_33;
                i_33 = (_e4687 + 1);
            }
            loop_init_32 = false;
            int _e4481 = i_33;
            if ((_e4481 < CB_N)) {
            } else {
                break;
            }
            {
                int _e4484 = i_33;
                uint _e4485 = cb_sp(_e4484);
                vec4 _e4486 = cb_w4_(_e4485);
                vec4 _e4489 = cb_w4_((_e4485 + 4u));
                vec3 F_5 = vec3(_e4486.x, 0.0, _e4486.y);
                vec3 Fc = (crel_1 + F_5);
                float reach_1 = ((((_e4489.x * 1.5) + (_e4486.w * sin(_e4489.y))) + ((40.0 + (_e4486.w * 0.06)) * min(dt_6, 6.0))) + 10.0);
                vec3 _e4526 = ray_seg(rd_6, (Fc - vec3(0.0, 32.0, 0.0)), (Fc + vec3(0.0, (_e4486.w + 30.0), 0.0)));
                if ((_e4526.x > reach_1)) {
                    continue;
                }
                vec3 _e4531 = cb_w3_((_e4485 + 22u));
                vec3 _e4534 = cb_w3_((_e4485 + 25u));
                vec3 _e4537 = cb_w3_((_e4485 + 28u));
                uint _e4540 = cb_u((_e4485 + 31u));
                uint _e4543 = cb_u((_e4485 + 32u));
                uint p1_ = (_e4540 + _e4543);
                n_2 = _e4540;
                bool loop_init_33 = true;
                while(true) {
                    if (!loop_init_33) {
                        uint _e4684 = n_2;
                        n_2 = (_e4684 + 1u);
                    }
                    loop_init_33 = false;
                    uint _e4546 = n_2;
                    if ((_e4546 < p1_)) {
                    } else {
                        break;
                    }
                    {
                        uint _e4549 = n_2;
                        uint pb_5 = (CB_PCB + (_e4549 * CB_PCW));
                        vec4 _e4555 = cb_w4_((pb_5 + 24u));
                        if ((dt_6 > _e4555.x)) {
                            float _e4564 = _group_0_binding_4_fs.mod_params[3].z;
                            local_77 = (_e4564 >= ((CB_DET + _e4555.x) - 0.01));
                        } else {
                            local_77 = false;
                        }
                        bool _e4572 = local_77;
                        if (_e4572) {
                            float fu = ((dt_6 - _e4555.x) / CB_FADE);
                            if (!((fu >= 1.0))) {
                                local_78 = (fract((sin((dot(rd_6, vec3(127.1, 311.7, 74.7)) * 1000.0)) * 43758.55)) < fu);
                            } else {
                                local_78 = true;
                            }
                            bool _e4595 = local_78;
                            if (_e4595) {
                                continue;
                            }
                        }
                        vec4 _e4598 = cb_w4_((pb_5 + 4u));
                        vec4 _e4599 = cb_piece_at(pb_5, _e4598, dt_6);
                        float _e4601 = cb_piece_scale(_e4598.w, dt_6);
                        vec3 Cw = (crel_1 + _e4599.xyz);
                        float bnd = (_e4555.w * _e4601);
                        float tc_2 = dot(Cw, rd_6);
                        if (!((tc_2 < -(bnd)))) {
                            float _e4613 = sh_t;
                            local_79 = ((tc_2 - bnd) > _e4613);
                        } else {
                            local_79 = true;
                        }
                        bool _e4616 = local_79;
                        if (!(_e4616)) {
                            local_80 = ((dot(Cw, Cw) - (tc_2 * tc_2)) > (bnd * bnd));
                        } else {
                            local_80 = true;
                        }
                        bool _e4626 = local_80;
                        if (_e4626) {
                            continue;
                        }
                        vec4 _e4629 = cb_w4_((pb_5 + 8u));
                        vec3 _e4630 = cb_w3_(pb_5);
                        vec3 _e4635 = rot_axis(-(Cw), _e4629.xyz, -(_e4599.w));
                        vec3 oo = ((_e4630 + (_e4635 / vec3(_e4601))) - F_5);
                        vec3 _e4643 = rot_axis(rd_6, _e4629.xyz, -(_e4599.w));
                        vec3 dd_2 = (_e4643 / vec3(_e4601));
                        vec3 _e4654 = cb_hit_t(_e4485, vec3(dot(oo, _e4534), dot(oo, _e4531), dot(oo, _e4537)), vec3(dot(dd_2, _e4534), dot(dd_2, _e4531), dot(dd_2, _e4537)), pb_5);
                        if ((_e4654.x > 0.0)) {
                            float _e4661 = sh_t;
                            local_81 = (_e4654.x < _e4661);
                        } else {
                            local_81 = false;
                        }
                        bool _e4664 = local_81;
                        if (_e4664) {
                            int kin_3 = int(_e4654.z);
                            vec4 _e4667 = cb_piece_plane(_e4485, pb_5, kin_3);
                            vec3 nl_2 = _e4667.xyz;
                            sh_t = _e4654.x;
                            vec3 _e4680 = rot_axis((((_e4534 * nl_2.x) + (_e4531 * nl_2.y)) + (_e4537 * nl_2.z)), _e4629.xyz, _e4599.w);
                            sh_n = normalize(_e4680);
                            uint _e4682 = n_2;
                            sh_pc = int(_e4682);
                            sh_kin = kin_3;
                        }
                    }
                }
            }
        }
    }
    int _e4699 = sh_pc;
    if ((_e4699 >= 0)) {
        int _e4703 = sh_pc;
        uint pb_6 = (CB_PCB + (uint(_e4703) * CB_PCW));
        uint _e4710 = cb_u((pb_6 + 31u));
        int i_45 = int(_e4710);
        uint _e4714 = cb_u((pb_6 + 3u));
        int f_14 = int(_e4714);
        uint _e4716 = cb_sp(i_45);
        vec4 _e4719 = cb_w4_((pb_6 + 4u));
        vec4 _e4722 = cb_w4_((pb_6 + 24u));
        vec4 _e4725 = cb_w4_((pb_6 + 8u));
        float _e4726 = cb_hue_of(i_45);
        sh_hue = _e4726;
        int _e4727 = sh_kin;
        sh_brk = float((_e4727 >= 13));
        vec3 _e4732 = cb_h3_(f_14, 508u, _e19);
        float u_23 = clamp((dt_6 / _e4719.w), 0.0, 1.0);
        float _e4746 = gnoise2_(vec2((dt_6 * (2.5 + (6.0 * _e4732.x))), (_e4732.y * 61.0)));
        float _e4757 = gnoise2_(vec2((dt_6 * 17.0), (_e4732.z * 43.0)));
        float flk = clamp(((0.25 + (0.95 * _e4746)) + (0.3 * (_e4757 - 0.5))), 0.0, 1.0);
        float _e4772 = sh_brk;
        sh_glow = (((((0.15 + (1.2 * exp((-(dt_6) * 1.8)))) * (1.0 + (_e4772 * 0.6))) * (1.0 - u_23)) * (1.0 - u_23)) * flk);
        float _e4785 = sh_t;
        float _e4786 = scene_len_2;
        if ((_e4785 < _e4786)) {
            vec3 _e4790 = cb_w3_((_e4716 + 22u));
            vec3 _e4793 = cb_w3_((_e4716 + 25u));
            vec3 _e4796 = cb_w3_((_e4716 + 28u));
            float _e4797 = cb_w(_e4716);
            float _e4800 = cb_w((_e4716 + 1u));
            vec3 F_6 = vec3(_e4797, 0.0, _e4800);
            vec3 _e4803 = cb_w3_(pb_6);
            vec4 _e4804 = cb_piece_at(pb_6, _e4719, dt_6);
            float _e4806 = cb_piece_scale(_e4719.w, dt_6);
            float _e4807 = sh_t;
            vec3 _e4815 = rot_axis((((rd_6 * _e4807) - crel_1) - _e4804.xyz), _e4725.xyz, -(_e4804.w));
            vec3 Xo = ((_e4803 + (_e4815 / vec3(_e4806))) - F_6);
            vec3 ql = vec3(dot(Xo, _e4793), dot(Xo, _e4790), dot(Xo, _e4796));
            vec3 _e4827 = rot_axis(rd_6, _e4725.xyz, -(_e4804.w));
            vec3 dl = vec3(dot(_e4827, _e4793), dot(_e4827, _e4790), dot(_e4827, _e4796));
            bool loop_init_34 = true;
            while(true) {
                if (!loop_init_34) {
                    int _e4858 = kk_2;
                    kk_2 = (_e4858 + 1);
                }
                loop_init_34 = false;
                int _e4838 = kk_2;
                if ((_e4838 < 16)) {
                } else {
                    break;
                }
                {
                    int _e4841 = kk_2;
                    vec4 _e4842 = cb_piece_plane(_e4716, pb_6, _e4841);
                    float dpk = (max(((_e4842.w - dot(_e4842.xyz, ql)) / length(_e4842.xyz)), 0.0) * _e4806);
                    float _e4853 = e1_2;
                    if ((dpk < _e4853)) {
                        float _e4855 = e1_2;
                        e2_2 = _e4855;
                        e1_2 = dpk;
                    } else {
                        float _e4856 = e2_2;
                        e2_2 = min(_e4856, dpk);
                    }
                }
            }
            int _e4861 = sh_kin;
            vec4 _e4862 = cb_piece_plane(_e4716, pb_6, _e4861);
            vec3 nin_1 = normalize(_e4862.xyz);
            float _e4865 = sh_t;
            float ew_2 = max(0.06, ((_e4865 * px_a) * 0.6));
            float _e4883 = gnoise2_(vec2((dot(ql, vec3(0.9, 0.6, 0.7)) * 0.8), (float(i_45) + (dt_6 * 2.0))));
            float glint = (0.5 + ((1.5 * pow(_e4883, 6.0)) * 6.0));
            float _e4892 = e2_2;
            sh_edge = ((exp((-(_e4892) / ew_2)) * min(1.0, ((0.1 / ew_2) * 2.0))) * glint);
            dr_1 = refract(dl, nin_1, 0.65789473);
            vec3 _e4907 = dr_1;
            vec3 _e4908 = dr_1;
            if ((dot(_e4907, _e4908) < 1e-6)) {
                dr_1 = reflect(dl, nin_1);
            }
            vec3 _e4913 = dr_1;
            dr_1 = normalize(_e4913);
            bool loop_init_35 = true;
            while(true) {
                if (!loop_init_35) {
                    int _e4939 = kk_3;
                    kk_3 = (_e4939 + 1);
                }
                loop_init_35 = false;
                int _e4921 = kk_3;
                if ((_e4921 < 16)) {
                } else {
                    break;
                }
                {
                    int _e4924 = kk_3;
                    vec4 _e4925 = cb_piece_plane(_e4716, pb_6, _e4924);
                    vec3 _e4927 = dr_1;
                    float dn_5 = dot(_e4925.xyz, _e4927);
                    if ((dn_5 > 1e-6)) {
                        float t_10 = ((_e4925.w - dot(_e4925.xyz, ql)) / dn_5);
                        float _e4936 = tout;
                        if ((t_10 < _e4936)) {
                            tout = t_10;
                            int _e4938 = kk_3;
                            kout_2 = _e4938;
                        }
                    }
                }
            }
            float _e4942 = tout;
            tout = clamp(_e4942, 0.0, 200.0);
            int _e4946 = kout_2;
            vec4 _e4947 = cb_piece_plane(_e4716, pb_6, _e4946);
            vec3 nout = normalize(_e4947.xyz);
            vec3 _e4950 = dr_1;
            vo_1 = refract(_e4950, -(nout), 1.52);
            vec3 _e4955 = vo_1;
            vec3 _e4956 = vo_1;
            if ((dot(_e4955, _e4956) < 1e-6)) {
                vec3 _e4960 = dr_1;
                vo_1 = reflect(_e4960, -(nout));
            }
            vec3 _e4963 = vo_1;
            vec3 von = normalize(_e4963);
            vec3 _e4975 = rot_axis((((_e4793 * von.x) + (_e4790 * von.y)) + (_e4796 * von.z)), _e4725.xyz, _e4804.w);
            float _e4976 = sh_t;
            float _e4979 = dr_1.x;
            float _e4982 = dr_1.y;
            float _e4986 = dr_1.z;
            vec3 _e4991 = rot_axis((((_e4793 * _e4979) + (_e4790 * _e4982)) + (_e4796 * _e4986)), _e4725.xyz, _e4804.w);
            float _e4992 = tout;
            vec3 Xe = ((rd_6 * _e4976) + ((_e4991 * _e4992) * _e4806));
            float _e4996 = scene_len_2;
            bool _e4997 = sky_2;
            float _e5000 = sh_t;
            vec3 behind = (Xe + (_e4975 * clamp(((_e4997 ? 300.0 : _e4996) - _e5000), 3.0, 300.0)));
            vec3 _e5007 = project_rel(behind);
            if ((_e5007.z > 0.0)) {
                vec2 ub_1 = clamp(_e5007.xy, vec2(0.002), vec2(0.998));
                vec4 _e5020 = orbitalSceneLod(_group_0_binding_0_fs, vec2(ub_1), 0.0);
                vec3 _e5022 = srgb_to_linear(_e5020.xyz);
                float _e5031 = depth_at(ub_1);
                bool _e5032 = is_sky(_e5031);
                sh_thru = (_e5032 ? mix(_e5022, night, (dark_1 * _e18)) : (_e5022 * (1.0 - ((0.7 * dark_1) * _e18))));
            } else {
                vec3 _e5036 = cb_env(_e4975, _e126, sun_1, day_1, dark_1, vec3(0.0));
                sh_thru = _e5036;
            }
            float _e5037 = tout;
            sh_path = (_e5037 * _e4806);
            vec3 C0l = (_e4803 - F_6);
            bool loop_init_36 = true;
            while(true) {
                if (!loop_init_36) {
                    int _e5090 = fk_1;
                    fk_1 = (_e5090 + 1);
                }
                loop_init_36 = false;
                int _e5042 = fk_1;
                if ((_e5042 < 2)) {
                } else {
                    break;
                }
                {
                    int _e5046 = fk_1;
                    vec3 _e5049 = cb_h3_(f_14, (777u + uint(_e5046)), _e19);
                    vec3 fn_1 = normalize((_e5049 - vec3(0.5)));
                    float a0_3 = ((dot(ql, fn_1) - dot(vec3(dot(C0l, _e4793), dot(C0l, _e4790), dot(C0l, _e4796)), fn_1)) - (((_e5049.x - 0.5) * _e4722.z) * 0.6));
                    vec3 _e5069 = dr_1;
                    float _e5071 = tout;
                    float a1_5 = (a0_3 + (dot(_e5069, fn_1) * _e5071));
                    float _e5074 = sh_sheet;
                    vec3 _e5075 = dr_1;
                    sh_sheet = (_e5074 + (((a0_3 * a1_5) < 0.0) ? (0.5 * (0.4 + (0.6 * abs(dot(_e5075, fn_1))))) : 0.0));
                }
            }
        }
    }
    float _e5093 = sh_t;
    float _e5094 = scene_len_2;
    if ((_e5093 < _e5094)) {
        float _e5096 = sh_hue;
        vec3 _e5098 = cb_hue((_e5096 + hue_t));
        vec3 _e5100 = sh_n;
        float cosi_1 = max(dot(-(rd_6), _e5100), 0.0);
        float fres_1 = (0.045 + (0.955 * pow((1.0 - cosi_1), 5.0)));
        vec3 _e5112 = sh_n;
        vec3 _e5116 = cb_env(reflect(rd_6, _e5112), _e126, sun_1, day_1, dark_1, (_e5098 * 0.2));
        vec3 _e5117 = sh_n;
        vec3 _e5122 = cb_env(refract(rd_6, _e5117, 0.66), _e126, sun_1, day_1, dark_1, (_e5098 * 0.2));
        vec3 _e5123 = sh_n;
        float facet_1 = (0.6 + (0.8 * fract((sin(dot(_e5123, vec3(12.9, 78.2, 37.7))) * 43758.5))));
        vec3 deep_1 = (_e5098 * _e5098);
        float _e5142 = sh_brk;
        vec3 glw_c = mix(deep_1, mix(_e5098, vec3(1.0), 0.15), (_e5142 * 0.8));
        vec3 _e5146 = sh_n;
        vec3 _e5156 = cb_spectrum(fract((dot(_e5146, vec3(3.1, 1.7, 2.3)) + (dt_6 * 0.2))));
        float _e5159 = sh_thru.x;
        if ((_e5159 >= 0.0)) {
            float _e5162 = sh_path;
            vec3 absorb_1 = exp((((-(_e5162) / 9.0) * (vec3(1.0) - (deep_1 * 0.9))) * 1.6));
            vec3 tint_1 = mix(vec3(1.0), (_e5098 * 1.3), 0.55);
            vec3 _e5181 = sh_thru;
            float _e5194 = sh_glow;
            float _e5205 = sh_glow;
            float _e5214 = sh_sheet;
            float _e5216 = sh_glow;
            vec3 _e5235 = sh_n;
            cc_1 = ((((((((((_e5181 * absorb_1) * tint_1) * (1.0 - fres_1)) * 0.95) + (((_e5122 * deep_1) * facet_1) * 0.12)) + ((((glw_c * _e5194) * 0.6) * facet_1) * absorb_1)) + ((((deep_1 * _e5156) * 0.1) * facet_1) * (0.3 + _e5205))) + (((mix(_e5098, vec3(1.0), 0.6) * _e5214) * (0.04 + (0.25 * _e5216))) * ((0.3 + (0.7 * day_1)) + (0.3 * dark_1)))) + ((_e5116 * fres_1) * 1.3)) + ((sun_c * pow(max(dot(_e5235, normalize((sun_1 - rd_6))), 0.0), 200.0)) * 3.0));
            vec3 _e5247 = cc_1;
            float _e5254 = sh_glow;
            float _e5261 = sh_edge;
            cc_1 = (_e5247 + (((_e5116 * 0.6) + (mix(_e5098, vec3(1.0), 0.6) * (0.12 + (_e5254 * 0.5)))) * _e5261));
        } else {
            float _e5268 = sh_glow;
            vec3 _e5278 = sh_n;
            float _e5294 = sh_glow;
            cc_1 = (((((((_e5122 * deep_1) * facet_1) * 0.5) + (((glw_c * _e5268) * 0.6) * facet_1)) + ((_e5116 * fres_1) * 1.3)) + ((sun_c * pow(max(dot(_e5278, normalize((sun_1 - rd_6))), 0.0), 160.0)) * 3.0)) + ((((deep_1 * _e5156) * 0.12) * facet_1) * _e5294));
            vec3 _e5297 = cc_1;
            float _e5304 = sh_glow;
            float _e5311 = sh_edge;
            cc_1 = (_e5297 + (((_e5116 * 0.5) + (mix(_e5098, vec3(1.0), 0.4) * (0.3 + (_e5304 * 0.5)))) * _e5311));
        }
        float _e5314 = sh_t;
        float haze_2 = (1.0 - exp((-(_e5314) / 3000.0)));
        vec3 _e5321 = cc_1;
        vec3 _e5323 = col;
        col = mix(((_e5321 * _e18) + (_e5323 * (1.0 - _e18))), hazec, (haze_2 * 0.7));
        vec3 _e5331 = add;
        add = (_e5331 * 0.1);
        float _e5334 = sh_t;
        scene_len_2 = _e5334;
        sky_2 = false;
    }
    if (det) {
        local_82 = (dt_6 < 10.0);
    } else {
        local_82 = false;
    }
    bool _e5341 = local_82;
    if (_e5341) {
        vec3 fallc = vec3(0.0, (((-4.5 * dt_6) * dt_6) * 0.35), 0.0);
        bool loop_init_37 = true;
        while(true) {
            if (!loop_init_37) {
                int _e5581 = s_5;
                s_5 = (_e5581 + 1);
            }
            loop_init_37 = false;
            int _e5352 = s_5;
            if ((_e5352 < 5)) {
            } else {
                break;
            }
            {
                int _e5355 = s_5;
                float fs = float(_e5355);
                float Rg = ((35.0 + (48.0 * fs)) * (0.25 + ((1.0 - exp((-(dt_6) * (1.6 - (0.15 * fs))))) * (1.1 + (0.3 * fs)))));
                vec3 C_2 = ((heart - vec3(0.0, (60.0 + (10.0 * fs)), 0.0)) + (fallc * (1.0 + (0.2 * fs))));
                float tc_3 = dot(C_2, rd_6);
                float dc2_1 = (dot(C_2, C_2) - (tc_3 * tc_3));
                if ((dc2_1 > (Rg * Rg))) {
                    continue;
                }
                float hq = sqrt(((Rg * Rg) - dc2_1));
                side = 0;
                bool loop_init_38 = true;
                while(true) {
                    if (!loop_init_38) {
                        int _e5578 = side;
                        side = (_e5578 + 1);
                    }
                    loop_init_38 = false;
                    int _e5403 = side;
                    if ((_e5403 < 2)) {
                    } else {
                        break;
                    }
                    {
                        int _e5407 = side;
                        float th_1 = (tc_3 + ((_e5407 == 1) ? hq : -(hq)));
                        if (!((th_1 < 0.0))) {
                            float _e5417 = scene_len_2;
                            local_83 = (th_1 > _e5417);
                        } else {
                            local_83 = true;
                        }
                        bool _e5420 = local_83;
                        if (_e5420) {
                            continue;
                        }
                        vec3 Q = ((rd_6 * th_1) - C_2);
                        vec3 v_12 = (Q / vec3(Rg));
                        int _e5433 = s_5;
                        float lon = (atan(v_12.z, v_12.x) + ((dt_6 * (0.1 + (0.05 * fs))) * (((_e5433 % 2) == 0) ? 1.0 : -1.0)));
                        float lat_3 = asin(clamp(v_12.y, -1.0, 1.0));
                        float ncell = (55.0 + (14.0 * fs));
                        vec2 g2_ = vec2(((lon * ncell) / TAU), (((lat_3 * ncell) / TAU) * 2.0));
                        vec2 cid = floor(g2_);
                        int _e5464 = s_5;
                        uvec3 _e5471 = pcg3d(uvec3(uvec2(ivec2(cid)), (uint(_e5464) + (uint(_e19) * 7u))));
                        vec3 hv_4 = (vec3(_e5471) * 2.3283064e-10);
                        if ((hv_4.z > 0.3)) {
                            continue;
                        }
                        vec2 star_1 = ((cid + vec2(0.2, 0.2)) + (hv_4.xy * 0.6));
                        vec2 dd_3 = ((g2_ - star_1) * vec2((((Rg * cos(lat_3)) * TAU) / ncell), (((Rg * TAU) / ncell) * 0.5)));
                        float w_13 = max(0.25, ((th_1 * px_a) * 0.7));
                        float tw = pow((0.5 + (0.5 * sin(((_e11 * (9.0 + (14.0 * hv_4.x))) + (hv_4.y * 40.0))))), 3.0);
                        float lum = ((exp((-(dot(dd_3, dd_3)) / (w_13 * w_13))) * min(1.0, (0.25 / w_13))) * (0.2 + ((3.0 * tw) * tw)));
                        float dens_2 = ((smoothstep(-1.0, -0.3, (v_12.y + ((0.25 * dt_6) / 3.0))) * exp((-(dt_6) / (2.5 + (0.4 * fs))))) * smoothstep(0.0, 0.2, dt_6));
                        vec3 _e5558 = add;
                        vec3 _e5566 = cb_spectrum(fract(((hv_4.x * 3.7) + (dt_6 * 0.3))));
                        add = (_e5558 + (((((_e5566 * mix(1.0, 0.4, hv_4.y)) * lum) * dens_2) * 2.4) * _e18));
                    }
                }
            }
        }
    }
    if (det) {
        local_84 = (dt_6 < 6.0);
    } else {
        local_84 = false;
    }
    bool _e5589 = local_84;
    if (_e5589) {
        float Rs_1 = (40.0 + (260.0 * (1.0 - exp((-(dt_6) * 1.4)))));
        float tcs_1 = dot(heart, rd_6);
        vec3 ps = ((rd_6 * max(tcs_1, 0.0)) - heart);
        float dcs_1 = length(ps);
        float wpx = max((6.0 + (10.0 * dt_6)), (max(tcs_1, 1.0) * 0.002));
        float limb = exp(-(pow(((dcs_1 - Rs_1) / wpx), 2.0)));
        vec3 _e5621 = add;
        vec3 _e5633 = cb_spectrum(clamp((((dcs_1 - Rs_1) / (wpx * 2.0)) + 0.5), 0.0, 1.0));
        float _e5644 = scene_len_2;
        bool _e5645 = sky_2;
        bool _e5646 = cloud_1;
        float _e5647 = cb_occ(tcs_1, _e5644, _e5645, _e5646);
        add = (_e5621 + (((((mix(vec3(0.8, 0.85, 1.0), _e5633, 0.15) * limb) * exp((-(dt_6) * 2.5))) * 0.18) * _e5647) * _e18));
        float ball = ((exp((-(dcs_1) / (30.0 + (40.0 * dt_6)))) * exp((-(dt_6) * 2.2))) * 3.0);
        vec3 _e5665 = add;
        vec3 _e5674 = cb_hue(((hue_t + (dcs_1 * 0.006)) + (dt_6 * 0.4)));
        float _e5689 = scene_len_2;
        bool _e5690 = sky_2;
        bool _e5691 = cloud_1;
        float _e5692 = cb_occ((tcs_1 - 30.0), _e5689, _e5690, _e5691);
        add = (_e5665 + (((mix(vec3(1.0), _e5674, (0.25 + (0.5 * clamp((dcs_1 / (40.0 + (60.0 * dt_6))), 0.0, 1.0)))) * ball) * _e5692) * _e18));
    }
    if (det) {
        local_85 = (dt_6 > 1.0);
    } else {
        local_85 = false;
    }
    bool _e5701 = local_85;
    if (_e5701) {
        local_86 = (_e11 < CB_LATE);
    } else {
        local_86 = false;
    }
    bool _e5707 = local_86;
    if (_e5707) {
        float mk = ((smoothstep(1.0, 5.0, dt_6) * (1.0 - smoothstep(31.0, CB_LATE, _e11))) * _e18);
        bool loop_init_39 = true;
        while(true) {
            if (!loop_init_39) {
                int _e5883 = l_2;
                l_2 = (_e5883 + 1);
            }
            loop_init_39 = false;
            int _e5720 = l_2;
            if ((_e5720 < 5)) {
            } else {
                break;
            }
            {
                int _e5725 = l_2;
                float ph_4 = fract(((_e11 * 0.03) + (float(_e5725) * 0.2)));
                float y_4 = (-28.0 + (ph_4 * 80.0));
                float t_11 = (((_e16.y + y_4) - cam_1.y) / rd_6.y);
                if (!((t_11 <= 0.0))) {
                    float _e5746 = scene_len_2;
                    local_87 = (t_11 > _e5746);
                } else {
                    local_87 = true;
                }
                bool _e5749 = local_87;
                if (_e5749) {
                    continue;
                }
                vec2 Q_1 = ((cam_1 + (rd_6 * t_11)) - _e16).xz;
                float rq_2 = length(Q_1);
                if ((rq_2 > 125.0)) {
                    continue;
                }
                int _e5760 = l_2;
                int _e5764 = l_2;
                vec2 g_8 = ((Q_1 / vec2(6.0)) + vec2((float(_e5760) * 13.1), (float(_e5764) * 7.7)));
                vec2 cid_1 = floor(g_8);
                int _e5773 = l_2;
                uvec3 _e5782 = pcg3d(uvec3(uvec2(ivec2(cid_1)), ((uint(_e5773) + (uint(_e19) * 5u)) + 900u)));
                vec3 hv_5 = (vec3(_e5782) * 2.3283064e-10);
                if ((hv_5.z > 0.16)) {
                    continue;
                }
                vec2 star_2 = (((cid_1 + vec2(0.2)) + (hv_5.xy * 0.6)) + (0.12 * vec2(sin(((_e11 * 0.4) + (hv_5.x * 20.0))), cos(((_e11 * 0.33) + (hv_5.y * 17.0))))));
                vec2 dd_4 = ((g_8 - star_2) * 6.0);
                float w_14 = max(0.12, ((t_11 * px_a) * 0.8));
                float tw_1 = (0.55 + (0.45 * sin(((_e11 * (0.8 + (1.6 * hv_5.x))) + (hv_5.y * 30.0)))));
                float lum_1 = ((exp((-(dot(dd_4, dd_4)) / (w_14 * w_14))) * min(1.0, (0.18 / w_14))) * tw_1);
                float _e5852 = gnoise2_(((Q_1 * 0.02) + vec2(_e19)));
                float edge_3 = smoothstep(125.0, 50.0, (rq_2 + (25.0 * (_e5852 - 0.5))));
                vec3 _e5861 = add;
                int _e5863 = l_2;
                vec3 _e5868 = cb_hue((hv_5.x + (float(_e5863) * 0.13)));
                add = (_e5861 + (((((mix(_e5868, vec3(1.0), 0.35) * lum_1) * sin((ph_4 * 3.1415927))) * edge_3) * mk) * 3.0));
            }
        }
    }
    if ((_e133.z > 0.0)) {
        vec2 dd_5 = ((uv_3 - _e133.xy) * vec2(aspect, 1.0));
        float dl_1 = length(dd_5);
        float l_3 = ((((res * res) * 0.4) * (1.0 - breath)) + (det ? (exp((-(dt_6) * 1.2)) * 1.5) : 0.0));
        vec3 _e5910 = add;
        vec3 _e5915 = cb_hue(hue_t);
        add = (_e5910 + ((((mix(vec3(0.9, 0.8, 1.0), _e5915, 0.4) * l_3) / vec3((1.0 + ((dl_1 * dl_1) * 300.0)))) * 0.3) * _e18));
    }
    vec3 _e5930 = add;
    add = (_e5930 + ((((mix(vec3(1.0), vec3(1.0, 0.85, 1.1), 0.5) * flash) * flash) * 0.5) * _e18));
    vec3 _e5945 = col;
    vec3 _e5946 = add;
    outc = ((_e5945 + _e5946) * (1.0 - ((breath * 0.35) * _e18)));
    float vg = length(((uv_3 - vec2(0.5)) * vec2(aspect, 1.0)));
    vec3 _e5962 = outc;
    outc = (_e5962 * (1.0 - ((smoothstep(0.3, 1.0, vg) * (0.2 + (0.3 * dark_1))) * _e18)));
    vec3 _e5975 = outc;
    float _e5978 = luminance((_e5975 * 0.9));
    float lum_o = max(_e5978, 1e-5);
    vec3 _e5981 = outc;
    vec3 _e5985 = aces(vec3(lum_o));
    vec3 hue = ((_e5981 * 0.9) * (_e5985.x / lum_o));
    vec3 _e5989 = outc;
    vec3 _e5992 = aces((_e5989 * 0.9));
    outc = mix(_e5992, (hue / vec3(max(1.0, max(hue.x, max(hue.y, hue.z))))), 0.45);
    vec3 _e6004 = outc;
    vec3 _e6005 = linear_to_srgb(_e6004);
    float _e6006 = capture();
    if ((_e6006 > 2.5)) {
        vec2 sp_1 = floor(in_1.position.xy);
        float chk = fract(((sp_1.x + sp_1.y) * 0.5));
        float ycc_y = ((_e6005.y * 0.5) + ((_e6005.x + _e6005.z) * 0.25));
        float ycc_co = (_e6005.x - _e6005.z);
        float ycc_cg = (_e6005.y - ((_e6005.x + _e6005.z) * 0.5));
        return vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0);
    }
    return vec4(_e6005, 1.0);
}

void main() {
    StageIn in_ = StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw), _vs2fs_location0);
    vec4 _e1 = crystal_bloom(in_);
    _fs2p_location0 = _e1;
    return;
}

