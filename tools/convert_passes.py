"""Convert every post pass the original mod can hand the game (its build's OUT_DIR) into Minecraft GLSL, named by the
SHA-1 of the WGSL the mod passes to set-post, plus passes.txt mapping hash -> shader name."""
import hashlib, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, sys.argv[1])  # java/tools
import build_shader as bs
tools, original, outdir, convert = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])
work = Path(__file__).resolve().parent / "work" / "passes"; work.mkdir(parents=True, exist_ok=True)
outdir.mkdir(parents=True, exist_ok=True)
gen = sorted((original / "mod/target/wasm32-unknown-unknown/release/build").glob("orbital-laser-*/out"))[0]
prelude = (original / "tools/wgslcheck/prelude.wgsl").read_text()
sources = {"strike": (original / "mod/shaders/strike.wgsl").read_text()}
for f in sorted(gen.glob("pass_*.wgsl")):
    sources[f.stem[5:]] = f.read_text()
UNUSED = """
uint orbitalF2H(float f) {
    uint x = floatBitsToUint(f);
    uint sign = (x >> 16u) & 0x8000u;
    int e = int((x >> 23u) & 0xffu) - 127 + 15;
    uint m = x & 0x7fffffu;
    if (e <= 0) {
        if (e < -10) { return sign; }
        m = (m | 0x800000u) >> uint(1 - e);
        return sign | ((m + 0x1000u) >> 13u);
    }
    if (e >= 31) { return sign | 0x7c00u; }
    uint h = sign | (uint(e) << 10u) | (m >> 13u);
    return h + ((m >> 12u) & 1u);
}
float orbitalH2F(uint h) {
    uint sign = (h & 0x8000u) << 16u;
    uint e = (h >> 10u) & 0x1fu;
    uint m = h & 0x3ffu;
    if (e == 0u) {
        float v = float(m) * 5.9604644775390625e-8;
        return sign != 0u ? -v : v;
    }
    if (e == 31u) { return uintBitsToFloat(sign | 0x7f800000u | (m << 13u)); }
    return uintBitsToFloat(sign | ((e + 112u) << 23u) | (m << 13u));
}
uint orbitalPackHalf2x16(vec2 v) { return orbitalF2H(v.x) | (orbitalF2H(v.y) << 16u); }
vec2 orbitalUnpackHalf2x16(uint u) { return vec2(orbitalH2F(u & 0xffffu), orbitalH2F(u >> 16u)); }

"""
WPOLY = """
fn orb_f2h(f: f32) -> u32 {
    let x = bitcast<u32>(f);
    let sgn = (x >> 16u) & 0x8000u;
    let e = i32((x >> 23u) & 0xffu) - 112;
    var m = x & 0x7fffffu;
    if (e <= 0) {
        if (e < -10) { return sgn; }
        m = (m | 0x800000u) >> u32(1 - e);
        return sgn | ((m + 0x1000u) >> 13u);
    }
    if (e >= 31) { return sgn | 0x7c00u; }
    let h = sgn | (u32(e) << 10u) | (m >> 13u);
    return h + ((m >> 12u) & 1u);
}
fn orb_h2f(h: u32) -> f32 {
    let sgn = (h & 0x8000u) << 16u;
    let e = (h >> 10u) & 0x1fu;
    let m = h & 0x3ffu;
    if (e == 0u) {
        let v = f32(m) * 5.9604644775390625e-8;
        return select(v, -v, sgn != 0u);
    }
    if (e == 31u) { return bitcast<f32>(sgn | 0x7f800000u | (m << 13u)); }
    return bitcast<f32>(sgn | ((e + 112u) << 23u) | (m << 13u));
}
fn orb_pack_h(v: vec2<f32>) -> u32 { return orb_f2h(v.x) | (orb_f2h(v.y) << 16u); }
fn orb_unpack_h(u: u32) -> vec2<f32> { return vec2<f32>(orb_h2f(u & 0xffffu), orb_h2f(u >> 16u)); }
"""
names = {}
for name, text in sources.items():
    h = hashlib.sha1(text.encode()).hexdigest()
    short = name.replace("_false", "").replace("_true", "_fast")
    names[h] = short
mapping = []
for name, text in sources.items():
    h = hashlib.sha1(text.encode()).hexdigest()
    short = names[h]
    if name.endswith("_true"):
        # QUALITY FAST: drawn with its full-size fs_main here (no half-size stage): the FULL pass's shader
        mapping.append((h, name[:-5])); continue
    target = name.replace("_false", "")
    mapping.append((h, target))
    src = (prelude + "\n" + text).replace("unpack2x16float(", "orb_unpack_h(").replace("pack2x16float(", "orb_pack_h(")
    pass  # (the payload's packed billows: build_shader.py makes them plain floats)
    if "    q: array<vec2<u32>, 18>," in src:
        src = src.replace("orb_unpack_h(", "unpack2x16float(").replace("orb_pack_h(", "pack2x16float(")
    if "orb_pack_h(" in src or "orb_unpack_h(" in src:
        src = WPOLY + src
        print(target, ": half-float packing polyfilled")
    wgsl = bs.patch_wgsl(target, src)
    # (the words' count, as arrayLength gives it: the texture's last texel holds it, PostPass.uploadData)
    old = "fn md_len() -> u32 { let d = textureDimensions(mod_data_tex); return d.x * d.y; }"
    assert old in wgsl
    # (the words come as an RGBA8 texture, a word's four bytes in a texel's four channels: Minecraft's OpenGL backend
    # doesn't upload integer textures on every driver)
    wgsl = wgsl.replace(old, "fn md_word(q: vec2<i32>) -> u32 { let c = vec4<u32>(round(textureLoad(mod_data_tex, q, 0) * 255.0)); return c.x | (c.y << 8u) | (c.z << 16u) | (c.w << 24u); }\n"
                        "fn md_len() -> u32 { let d = textureDimensions(mod_data_tex); return md_word(vec2<i32>(i32(d.x) - 1, i32(d.y) - 1)); }")
    olddecl = "@group(0) @binding(5) var mod_data_tex: texture_2d<u32>;"
    assert olddecl in wgsl
    wgsl = wgsl.replace(olddecl, "@group(0) @binding(5) var mod_data_tex: texture_2d<f32>;")
    oldat = "fn md_at(i: u32) -> u32 { return textureLoad(mod_data_tex, vec2<i32>(i32(i & 4095u), i32(i >> 12u)), 0).r; }"
    assert oldat in wgsl
    wgsl = wgsl.replace(oldat, "fn md_at(i: u32) -> u32 { return md_word(vec2<i32>(i32(i & 4095u), i32(i >> 12u))); }")
    wp = work / (target + ".wgsl"); gp = work / (target + ".glsl")
    wp.write_text(wgsl)
    r = subprocess.run([str(convert), str(wp), str(gp), "fs_main", "330"], capture_output=True, text=True)
    if r.returncode != 0:
        print("FAIL", target, r.stderr[-2000:]); continue
    print(target, r.stderr.strip().splitlines()[-2:])
    try:
        glsl = bs.minecraft_format(target, gp.read_text())
    except AssertionError as e:
        print("FORMAT FAIL", target, e); continue
    glsl = glsl.replace("#extension GL_ARB_texture_query_levels : require\n", "")
    if "textureQueryLevels(" in glsl:
        glsl = re.sub(r"textureQueryLevels\(_group_0_binding_8_fs\)", "1", glsl)
        assert "textureQueryLevels(" not in glsl
    if re.search(r"mix\((ivec|uvec)\d", glsl):
        helpers = ""
        for t, b in (("ivec", "bvec"), ("uvec", "bvec")):
            helpers += f"{t}2 orbMixI({t}2 a, {t}2 c, {b}2 s) {{ return {t}2(s.x ? c.x : a.x, s.y ? c.y : a.y); }}\n"
            helpers += f"{t}3 orbMixI({t}3 a, {t}3 c, {b}3 s) {{ return {t}3(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z); }}\n"
            helpers += f"{t}4 orbMixI({t}4 a, {t}4 c, {b}4 s) {{ return {t}4(s.x ? c.x : a.x, s.y ? c.y : a.y, s.z ? c.z : a.z, s.w ? c.w : a.w); }}\n"
        glsl = re.sub(r"mix\((?=(ivec|uvec)\d)", "orbMixI(", glsl)
        marker = "layout(std140) uniform Frame_block_0Fragment"
        glsl = glsl.replace(marker, helpers + "\n" + marker, 1)
    if "_group_0_binding_8_fs" in glsl:
        # Minecraft's OpenGL backend has no texture arrays: the block textures come as one atlas, 64 x 64 tiles of 16 x 16,
        # layer n the tile n (FabricHost's block-sprites lays them out so)
        glsl = glsl.replace("uniform sampler2DArray _group_0_binding_8_fs;", "uniform sampler2D _group_0_binding_8_fs;")
        glsl = glsl.replace("textureLod(_group_0_binding_8_fs, ", "orbBlockLod(")
        helper = """vec4 orbBlockLod(vec3 c, float lod) {
    int tile = clamp(int(c.z + 0.5), 0, 4095);
    vec2 inner = clamp(fract(c.xy), vec2(0.5 / 16.0), vec2(15.5 / 16.0));
    vec2 uv = (vec2(float(tile % 64), float(tile / 64)) + inner) / 64.0;
    return textureLod(_group_0_binding_8_fs, uv, 0.0);
}
"""
        decl = "uniform sampler2D _group_0_binding_8_fs;"
        glsl = glsl.replace(decl, decl + "\n" + helper, 1)
    # (WGSL's fragment position counts y down from the top, GLSL's up from the bottom)
    assert glsl.count("StageIn(gl_FragCoord,") == 1, "fragment position not found"
    glsl = glsl.replace("StageIn(gl_FragCoord,", "StageIn(vec4(gl_FragCoord.x, _group_0_binding_4_fs.resolution.y - gl_FragCoord.y, gl_FragCoord.zw),")
    glsl = re.sub(r"\bgl_(\d+)\b", lambda m: "orbgl_" + m.group(1), glsl)
    (outdir / (target + ".fsh")).write_text(glsl)
(outdir.parent.parent / "passes.txt").write_text("".join(f"{h} {n}\n" for h, n in mapping))
print(len(mapping), "passes mapped")
