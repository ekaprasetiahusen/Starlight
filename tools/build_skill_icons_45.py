r"""
build_skill_icons_45.py — Generates 45 bespoke 128x128 stylized RPG Skill Icons
(assets/ui/icons/skills/<skill_id>.png) + 3 HUD utility icons (basic_attack, hp_potion, auto_battle)
using 2x supersampled (256x256 -> 128x128) analytical SDF vector rendering in NumPy,
plus a crisp 1280x720 9x5 visual showcase PNG for mandatory visual inspection!
"""
import math
import os
import struct
import zlib
import numpy as np

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
OUT_DIR = os.path.join(IDE_DIR, "Starlight Tales", "assets", "ui", "icons", "skills")
SHOWCASE_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_skill_icons_45.png"
os.makedirs(OUT_DIR, exist_ok=True)


def write_png(path, rgba_u8):
    h, w, _ = rgba_u8.shape
    raw = b"".join(b"\x00" + rgba_u8[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def hex_rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0], dtype=np.float32)


class IconCanvas:
    def __init__(self, sz=256):
        self.sz = sz
        lin = np.linspace(-1.0, 1.0, sz, dtype=np.float32)
        self.x, self.y = np.meshgrid(lin, lin)
        self.rgb = np.zeros((sz, sz, 3), dtype=np.float32)
        self.a = np.zeros((sz, sz), dtype=np.float32)

    def blend(self, mask, col, alpha=1.0):
        m = np.clip(mask, 0.0, 1.0) * alpha
        inv = 1.0 - m
        self.rgb = self.rgb * inv[..., None] + col[None, None, :] * m[..., None]
        self.a = np.clip(self.a + m * (1.0 - self.a), 0.0, 1.0)

    def add_glow(self, sdf, col, radius=0.14, strength=0.65):
        g = np.exp(-np.maximum(0.0, sdf) / max(0.01, radius)) * strength
        self.rgb = np.clip(self.rgb + col[None, None, :] * g[..., None], 0.0, 1.0)

    def fill_sdf(self, sdf, col, outline_col=None, outline_w=0.025, glow_col=None, glow_r=0.11, glow_s=0.55):
        aa = 2.0 / self.sz
        if glow_col is not None:
            self.add_glow(sdf, glow_col, glow_r, glow_s)
        if outline_col is not None:
            om = np.clip((outline_w - sdf) / aa + 0.5, 0.0, 1.0)
            self.blend(om, outline_col, 0.92)
        fm = np.clip((-sdf) / aa + 0.5, 0.0, 1.0)
        self.blend(fm, col, 1.0)

    def bg_frame(self, bg_in, bg_out, border_col, is_ult=False, seed=0):
        # Starlight Astral Royal — Celestial Enamel & Gold Filigree Frame!
        sd_box = sd_round_box(self.x, self.y, 0.92, 0.92, 0.22)
        aa = 2.0 / self.sz
        inside = np.clip((-sd_box) / aa + 0.5, 0.0, 1.0)
        # Deep cosmic nebula radial gradient
        r = np.sqrt((self.x * 0.95) ** 2 + (self.y + 0.12) ** 2)
        t = np.clip(r / 1.18, 0.0, 1.0)
        grad = bg_in[None, None, :] * (1.0 - t[..., None]) + bg_out[None, None, :] * t[..., None]
        # Subtle starry dust shimmer inside midnight enamel
        rng = np.random.default_rng(100 + seed)
        stars = np.zeros_like(self.x)
        for _ in range(11):
            sx, sy = float(rng.uniform(-0.72, 0.72)), float(rng.uniform(-0.72, 0.72))
            sr = float(rng.uniform(0.012, 0.026))
            stars += np.exp(-((self.x - sx) ** 2 + (self.y - sy) ** 2) / (sr * sr)) * float(rng.uniform(0.22, 0.50))
        grad = np.clip(grad + stars[..., None] * hex_rgb("#CFEAFF")[None, None, :], 0.0, 1.0)
        # Soft curved glass enamel top sheen
        gloss = np.clip((0.10 - self.y - 0.18 * self.x ** 2) * 2.2, 0.0, 1.0) * 0.14
        grad = np.clip(grad + gloss[..., None], 0.0, 1.0)
        self.rgb = grad * inside[..., None]
        self.a = inside

        # Outer midnight bevel -> Metallic Gold Filigree rim -> Inner crystal accent
        sd_mid = sd_round_box(self.x, self.y, 0.87, 0.87, 0.19)
        sd_in = sd_round_box(self.x, self.y, 0.78, 0.78, 0.15)
        outer_bevel = np.clip((-sd_box) / aa + 0.5, 0.0, 1.0) * np.clip((sd_mid) / aa + 0.5, 0.0, 1.0)
        self.blend(outer_bevel, hex_rgb("#091124"), 0.96)

        gold_rim = np.clip((-sd_mid) / aa + 0.5, 0.0, 1.0) * np.clip((sd_in) / aa + 0.5, 0.0, 1.0)
        gold_base = hex_rgb("#E8BF62") if is_ult else hex_rgb("#C99E4E")
        rim_shine = 0.72 + 0.42 * np.clip(-self.y * 0.65 - self.x * 0.55 + 0.35, 0.0, 1.0)
        rim_col = np.clip(gold_base[None, None, :] * rim_shine[..., None], 0.0, 1.0)
        self.rgb = self.rgb * (1.0 - gold_rim[..., None]) + rim_col * gold_rim[..., None]

        # Crisp branch-tinted inner crystal filament
        thin = np.clip((0.017 - np.abs(sd_in)) / aa + 0.5, 0.0, 1.0)
        self.blend(thin, border_col, 0.82)

        # 4 Filigree Corner Diamonds (small refined gold studs on normal, blazing starlight gems on Ultimates!)
        gold_hi = hex_rgb("#FFF2B2")
        dk_gold = hex_rgb("#261A08")
        if is_ult:
            for sx, sy in ((-0.74, -0.74), (0.74, -0.74), (-0.74, 0.74), (0.74, 0.74)):
                self.fill_sdf(sd_star4(self.x - sx, self.y - sy, 0.125, 0.032), gold_hi, dk_gold, 0.014, hex_rgb("#FFD859"), 0.06, 0.38)
            # Royal crescent top gem accent matching official Starlight Tales logo!
            self.fill_sdf(sd_star4(self.x, self.y + 0.82, 0.11, 0.034), hex_rgb("#7BE8FF"), dk_gold, 0.014, hex_rgb("#57D7FF"), 0.06, 0.45)
        else:
            for sx, sy in ((-0.75, -0.75), (0.75, -0.75), (-0.75, 0.75), (0.75, 0.75)):
                self.fill_sdf(sd_star4(self.x - sx, self.y - sy, 0.075, 0.026), gold_hi, dk_gold, 0.012)

    def to_128_u8(self):
        # 2x2 box downsample for razor-sharp anti-aliasing
        rgba = np.concatenate([self.rgb, self.a[..., None]], axis=-1)
        h = self.sz // 2
        ds = rgba.reshape(h, 2, h, 2, 4).mean(axis=(1, 3))
        return np.clip(ds * 255.0 + 0.5, 0, 255).astype(np.uint8)


# --- Analytical 2D SDF Primitives ---
def rot(x, y, deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return x * c - y * s, x * s + y * c

def sd_circle(x, y, cx, cy, r):
    return np.sqrt((x - cx) ** 2 + (y - cy) ** 2) - r

def sd_round_box(x, y, bx, by, r):
    qx = np.abs(x) - bx + r
    qy = np.abs(y) - by + r
    return np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2) + np.minimum(np.maximum(qx, qy), 0.0) - r

def sd_segment(x, y, ax, ay, bx, by, r):
    pax, pay = x - ax, y - ay
    bax, bay = bx - ax, by - ay
    h = np.clip((pax * bax + pay * bay) / max(1e-5, bax * bax + bay * bay), 0.0, 1.0)
    return np.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2) - r

def sd_taper_seg(x, y, ax, ay, bx, by, r1, r2):
    pax, pay = x - ax, y - ay
    bax, bay = bx - ax, by - ay
    h = np.clip((pax * bax + pay * bay) / max(1e-5, bax * bax + bay * bay), 0.0, 1.0)
    rr = r1 + (r2 - r1) * h
    return np.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2) - rr

def sd_ring(x, y, cx, cy, r, w):
    return np.abs(np.sqrt((x - cx) ** 2 + (y - cy) ** 2) - r) - w

def sd_arc(x, y, cx, cy, r, w, a_deg, span_deg):
    rx, ry = rot(x - cx, y - cy, -a_deg)
    ang = np.arctan2(ry, rx)
    sp = math.radians(span_deg)
    ca = np.clip(ang, -sp, sp)
    px, py = r * np.cos(ca), r * np.sin(ca)
    return np.sqrt((rx - px) ** 2 + (ry - py) ** 2) - w

def sd_star4(x, y, rad, inner):
    ax, ay = np.abs(x), np.abs(y)
    # 4-point sharp sparkle star
    d1 = np.maximum((ax / rad + ay / inner) - 1.0, (ay / rad + ax / inner) - 1.0)
    # better union of 2 stretched diamonds
    s1 = (ax / rad + ay / inner - 1.0) * inner
    s2 = (ay / rad + ax / inner - 1.0) * inner
    return np.minimum(s1, s2)

def sd_shield(x, y, sc=0.52):
    sx, sy = x / sc, y / sc
    top = np.maximum(np.abs(sx) - 0.78, np.maximum(-sy - 0.85, sy - 0.05))
    bot = np.sqrt((sx * 1.15) ** 2 + np.maximum(0.0, sy + 0.05) ** 2) - 0.90
    d = np.where(sy < 0.0, top, bot)
    return (d - 0.06) * sc

def sd_sword(x, y, deg=-45.0, sc=1.0):
    rx, ry = rot(x, y, deg)
    rx, ry = rx / sc, ry / sc
    blade = sd_taper_seg(rx, ry, 0.0, 0.16, 0.0, -0.62, 0.095, 0.015)
    guard = sd_segment(rx, ry, -0.22, 0.18, 0.22, 0.18, 0.045)
    hilt = sd_segment(rx, ry, 0.0, 0.20, 0.0, 0.50, 0.042)
    pom = sd_circle(rx, ry, 0.0, 0.54, 0.065)
    return np.minimum(np.minimum(blade, guard), np.minimum(hilt, pom)) * sc

def sd_arrow(x, y, cx, cy, deg=-45.0, sc=1.0):
    rx, ry = rot(x - cx, y - cy, deg)
    rx, ry = rx / sc, ry / sc
    shaft = sd_segment(rx, ry, 0.0, 0.48, 0.0, -0.36, 0.032)
    h1 = sd_taper_seg(rx, ry, 0.0, -0.52, -0.15, -0.26, 0.02, 0.045)
    h2 = sd_taper_seg(rx, ry, 0.0, -0.52, 0.15, -0.26, 0.02, 0.045)
    f1 = sd_segment(rx, ry, 0.0, 0.42, -0.12, 0.56, 0.026)
    f2 = sd_segment(rx, ry, 0.0, 0.42, 0.12, 0.56, 0.026)
    return np.minimum(np.minimum(shaft, np.minimum(h1, h2)), np.minimum(f1, f2)) * sc

def sd_drop(x, y, cx, cy, sc=0.52):
    rx, ry = (x - cx) / sc, (y - cy) / sc
    c = sd_circle(rx, ry, 0.0, 0.22, 0.46)
    tip = sd_taper_seg(rx, ry, 0.0, -0.72, 0.0, 0.18, 0.02, 0.44)
    return np.minimum(c, tip) * sc

def sd_cross(x, y, cx, cy, l=0.48, w=0.13):
    v = sd_round_box(x - cx, y - cy, w, l, 0.04)
    h = sd_round_box(x - cx, y - cy, l, w, 0.04)
    return np.minimum(v, h)

def sd_wing_pair(x, y, cy=0.0, sc=1.0):
    ax = np.abs(x) / sc
    ry = (y - cy) / sc
    f1 = sd_taper_seg(ax, ry, 0.12, 0.12, 0.68, -0.34, 0.08, 0.03)
    f2 = sd_taper_seg(ax, ry, 0.14, 0.18, 0.60, -0.08, 0.075, 0.028)
    f3 = sd_taper_seg(ax, ry, 0.12, 0.24, 0.48, 0.16, 0.065, 0.025)
    return np.minimum(f1, np.minimum(f2, f3)) * sc


def render_skill_icon(sid):
    global DK_ULT
    c = IconCanvas(256)
    x, y = c.x, c.y
    W = hex_rgb("#FFFFFF")
    DK = hex_rgb("#1A1F33")
    DK_ULT = hex_rgb("#2C1C08")
    GLD = hex_rgb("#FFD859")
    ORG = hex_rgb("#FF7A38")
    RED = hex_rgb("#FF3D5A")
    SKY = hex_rgb("#4ED8FF")
    BLU = hex_rgb("#3B8BFF")
    PUR = hex_rgb("#B06CFF")
    MAG = hex_rgb("#FF66E0")
    GRN = hex_rgb("#48E585")
    LIM = hex_rgb("#9BFF4D")

    is_ult = sid in ("cr_judgment", "ds_cataclysm", "hk_meteor_bow", "ph_eclipse", "sw_galaxy", "st_miracle")

    # Starlight Astral Royal — Rich Deep Midnight-Sapphire Enamel Gradients per Job branch
    if sid.startswith(("f_", "k_", "p_", "cr_")):
        bg = (hex_rgb("#1E4588"), hex_rgb("#0A1530"), GLD if is_ult else hex_rgb("#68D8FF"))
    elif sid.startswith(("w_", "g_", "ds_")):
        bg = (hex_rgb("#78242C"), hex_rgb("#1E0A16"), GLD if is_ult else hex_rgb("#FF9666"))
    elif sid.startswith(("r_", "rg_", "sn_", "hk_")):
        bg = (hex_rgb("#145C58"), hex_rgb("#081C24"), GLD if is_ult else hex_rgb("#5CF0C2"))
    elif sid.startswith(("as_", "sh_", "ph_")):
        bg = (hex_rgb("#481E78"), hex_rgb("#120926"), GLD if is_ult else hex_rgb("#CA88FF"))
    elif sid.startswith(("m_", "wz_", "am_", "sw_")):
        bg = (hex_rgb("#1D3984"), hex_rgb("#09102C"), GLD if is_ult else hex_rgb("#68CCFF"))
    elif sid.startswith(("cl_", "bs_", "st_")):
        bg = (hex_rgb("#6E541E"), hex_rgb("#1C150C"), GLD if is_ult else hex_rgb("#FFE484"))
    else:
        bg = (hex_rgb("#1A3566"), hex_rgb("#0A142B"), hex_rgb("#57D7FF"))

    c.bg_frame(bg[0], bg[1], bg[2], is_ult=is_ult, seed=sum(ord(ch) for ch in sid))

    # --- 45 BESPOKE EMBLEMS ---
    if sid == "f_slash":
        c.fill_sdf(sd_arc(x, y, 0.12, 0.12, 0.56, 0.08, -145, 72), SKY, DK, 0.025, SKY, 0.16, 0.8)
        c.fill_sdf(sd_sword(x + 0.05, y + 0.05, -35, 0.92), W, DK, 0.025, GLD, 0.10, 0.45)
    elif sid == "f_guard":
        c.fill_sdf(sd_shield(x, y, 0.56), hex_rgb("#B8D4F0"), DK, 0.03, SKY, 0.14, 0.65)
        c.fill_sdf(sd_cross(x, y - 0.04, 0.0, 0.0, 0.30, 0.065), GLD, DK, 0.02)
    elif sid == "f_charge":
        for dy in (-0.28, 0.0, 0.28):
            c.fill_sdf(sd_segment(x, y, -0.60, dy, 0.04, dy, 0.036), SKY, DK, 0.018, SKY, 0.09, 0.50)
        c.fill_sdf(sd_arrow(x, y, 0.14, 0.0, -90, 1.02), GLD, DK, 0.025, GLD, 0.10, 0.55)
    elif sid == "k_bash":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.56, 0.045), GLD, None, 0, GLD, 0.12, 0.75)
        c.fill_sdf(sd_shield(x, y, 0.48), GLD, DK, 0.03, ORG, 0.12, 0.5)
        c.fill_sdf(sd_star4(x, y - 0.02, 0.26, 0.07), W, DK, 0.015)
    elif sid == "k_taunt":
        for r in (0.28, 0.48, 0.66):
            c.fill_sdf(sd_ring(x, y, 0.0, 0.0, r, 0.038), ORG if r > 0.4 else GLD, DK, 0.015, ORG, 0.09, 0.5)
        c.fill_sdf(sd_shield(x, y, 0.34), W, DK, 0.025, GLD, 0.10, 0.55)
    elif sid == "p_holy":
        c.fill_sdf(sd_wing_pair(x, y, -0.02, 0.96), W, DK, 0.02, GLD, 0.14, 0.75)
        c.fill_sdf(sd_shield(x, y, 0.42), GLD, DK, 0.028)
        c.fill_sdf(sd_star4(x, y - 0.02, 0.24, 0.06), W, None, 0)
    elif sid == "p_lance":
        c.fill_sdf(sd_taper_seg(x, y, -0.58, 0.58, 0.58, -0.58, 0.04, 0.14), GLD, DK, 0.025, GLD, 0.18, 0.85)
        c.fill_sdf(sd_taper_seg(x, y, -0.52, 0.52, 0.52, -0.52, 0.015, 0.06), W, None, 0)
        c.fill_sdf(sd_star4(x - 0.40, y + 0.40, 0.26, 0.06), W, None, 0, SKY, 0.12, 0.7)
    elif sid == "cr_consecrate":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.08, 0.58, 0.045), GLD, DK, 0.02, GLD, 0.15, 0.8)
        c.fill_sdf(sd_cross(x, y, 0.0, 0.0, 0.48, 0.095), W, GLD, 0.025, GLD, 0.12, 0.6)
    elif sid == "cr_judgment":
        c.fill_sdf(sd_ring(x, y, 0.0, -0.18, 0.44, 0.044), GLD, DK, 0.02, GLD, 0.10, 0.45)
        c.fill_sdf(sd_wing_pair(x, y, 0.06, 0.90), SKY, DK, 0.022, SKY, 0.09, 0.42)
        c.fill_sdf(sd_sword(x, y, 180, 1.02), W, DK, 0.028, GLD, 0.10, 0.40)
    elif sid == "w_spin":
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.50, 0.075, 20, 120), ORG, DK, 0.022, ORG, 0.15, 0.8)
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.50, 0.075, 200, 120), GLD, DK, 0.022, GLD, 0.15, 0.8)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.16), W, DK, 0.02)
    elif sid == "w_warcry":
        for a in range(0, 360, 45):
            rx, ry = rot(x, y, a)
            c.fill_sdf(sd_taper_seg(rx, ry, 0.0, -0.18, 0.0, -0.62, 0.07, 0.015), RED if a % 90 else GLD, DK, 0.018, ORG, 0.09, 0.45)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.24), GLD, DK, 0.025, RED, 0.14, 0.65)
    elif sid == "g_cleave":
        c.fill_sdf(sd_arc(x, y, -0.15, 0.18, 0.58, 0.11, -55, 65), ORG, DK, 0.025, RED, 0.18, 0.85)
        c.fill_sdf(sd_sword(x + 0.08, y, 32, 1.0), GLD, DK, 0.028)
    elif sid == "g_rend":
        for ax, ay, bx, by in ((-0.48, -0.16, 0.16, 0.48), (-0.36, -0.36, 0.36, 0.36), (-0.16, -0.48, 0.48, 0.16)):
            c.fill_sdf(sd_taper_seg(x, y, ax, ay, bx, by, 0.016, 0.058), RED, DK, 0.02, RED, 0.10, 0.65)
    elif sid == "ds_quake":
        segs = [(-0.62, 0.20, -0.22, -0.22), (-0.22, -0.22, 0.06, 0.18), (0.06, 0.18, 0.56, -0.30)]
        for ax, ay, bx, by in segs:
            c.fill_sdf(sd_segment(x, y, ax, ay, bx, by, 0.075), ORG, DK, 0.025, ORG, 0.16, 0.8)
            c.fill_sdf(sd_segment(x, y, ax, ay, bx, by, 0.032), GLD, None, 0)
    elif sid == "ds_cataclysm":
        for r in (0.32, 0.54):
            c.fill_sdf(sd_ring(x, y, 0.0, 0.22, r, 0.048), ORG, DK, 0.02, RED, 0.14, 0.8)
        c.fill_sdf(sd_star4(x, y - 0.14, 0.46, 0.14), GLD, DK, 0.025, GLD, 0.18, 0.9)
        c.fill_sdf(sd_star4(x, y - 0.14, 0.26, 0.08), W, None, 0)

    # --- ROGUE LINE ---
    elif sid == "r_dash":
        c.fill_sdf(sd_sword(x + 0.12, y, 42, 0.78), GRN, DK, 0.022, GRN, 0.14, 0.75)
        c.fill_sdf(sd_sword(x - 0.14, y - 0.06, 42, 0.78), W, DK, 0.022, SKY, 0.12, 0.65)
    elif sid == "r_agility":
        c.fill_sdf(sd_wing_pair(x, y, 0.0, 0.98), GRN, DK, 0.022, GRN, 0.15, 0.8)
        c.fill_sdf(sd_arc(x, y, 0.0, 0.22, 0.40, 0.045, 25, 95), W, None, 0, SKY, 0.10, 0.6)
    elif sid == "r_throw":
        for a in (0, 45):
            rx, ry = rot(x, y, a)
            c.fill_sdf(sd_star4(rx, ry, 0.62, 0.16), W if a == 0 else GRN, DK, 0.022, GRN, 0.12, 0.65)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.14), DK, GLD, 0.025)
    elif sid == "rg_volley":
        for ox, oy in ((-0.26, -0.14), (0.02, 0.0), (0.28, 0.14)):
            c.fill_sdf(sd_arrow(x, y, ox, oy, 135, 0.76), GLD if ox == 0.02 else GRN, DK, 0.02, GRN, 0.10, 0.55)
    elif sid == "rg_backflip":
        c.fill_sdf(sd_arc(x, y, -0.15, 0.18, 0.46, 0.055, -130, 85), SKY, DK, 0.02, SKY, 0.12, 0.7)
        c.fill_sdf(sd_arrow(x, y, 0.20, -0.12, 65, 0.85), GLD, DK, 0.022, GLD, 0.12, 0.7)
    elif sid == "sn_pierce":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.44, 0.042), RED, DK, 0.018, RED, 0.12, 0.6)
        c.fill_sdf(sd_arrow(x, y, 0.0, 0.0, 45, 1.10), GLD, DK, 0.022, GLD, 0.15, 0.85)
    elif sid == "sn_mark":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.52, 0.048), RED, DK, 0.02, RED, 0.16, 0.8)
        c.fill_sdf(sd_cross(x, y, 0.0, 0.0, 0.62, 0.032), GLD, DK, 0.015)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.14), RED, W, 0.02)
    elif sid == "hk_cyclone":
        for r, a in ((0.22, 0), (0.40, 120), (0.58, 240)):
            c.fill_sdf(sd_arc(x, y, 0.0, 0.0, r, 0.048, a, 125), SKY if r > 0.35 else GRN, DK, 0.018, SKY, 0.12, 0.7)
        c.fill_sdf(sd_arrow(x, y, 0.0, 0.0, 35, 0.85), W, DK, 0.02)
    elif sid == "hk_meteor_bow":
        c.fill_sdf(sd_arc(x, y, -0.15, 0.10, 0.54, 0.065, -45, 78), GLD, DK, 0.024, GLD, 0.16, 0.85)
        for ox, oy in ((-0.12, -0.12), (0.14, 0.04), (-0.02, 0.22)):
            c.fill_sdf(sd_arrow(x, y, ox, oy, 45, 0.80), SKY if ox > 0 else W, DK, 0.02, GLD, 0.12, 0.7)
    elif sid == "as_venom":
        c.fill_sdf(sd_drop(x, y, 0.0, 0.02, 0.68), LIM, DK, 0.03, LIM, 0.18, 0.85)
        c.fill_sdf(sd_circle(x, y, -0.12, 0.16, 0.10), W, None, 0)
    elif sid == "as_smoke":
        for cx, cy, r in ((-0.26, 0.12, 0.28), (0.24, 0.14, 0.26), (0.0, -0.12, 0.34)):
            c.fill_sdf(sd_circle(x, y, cx, cy, r), PUR, DK, 0.022, PUR, 0.14, 0.65)
        c.fill_sdf(sd_circle(x, y, -0.16, -0.04, 0.075), GLD, DK, 0.015)
        c.fill_sdf(sd_circle(x, y, 0.16, -0.04, 0.075), GLD, DK, 0.015)
    elif sid == "sh_flurry":
        for a, col in ((-55, MAG), (-15, PUR), (25, W), (65, MAG)):
            rx, ry = rot(x, y, a)
            c.fill_sdf(sd_taper_seg(rx, ry, -0.58, 0.0, 0.58, 0.0, 0.015, 0.055), col, DK, 0.018, MAG, 0.10, 0.6)
    elif sid == "sh_blink":
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.52, 0.085, 160, 110), PUR, DK, 0.024, MAG, 0.18, 0.85)
        c.fill_sdf(sd_sword(x - 0.06, y, 42, 0.88), W, DK, 0.024, PUR, 0.12, 0.6)
    elif sid == "ph_blades":
        for a in (0, 90, 180, 270):
            c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.48, 0.075, a, 38), MAG if a % 180 else LIM, DK, 0.022, PUR, 0.12, 0.7)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.18), DK, PUR, 0.03)
    elif sid == "ph_eclipse":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.48, 0.065), RED, None, 0, MAG, 0.20, 0.95)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.42), DK, PUR, 0.02)
        c.fill_sdf(sd_taper_seg(x, y, -0.68, 0.58, 0.68, -0.58, 0.02, 0.085), GLD, DK, 0.02, GLD, 0.16, 0.9)
        c.fill_sdf(sd_taper_seg(x, y, -0.62, 0.52, 0.62, -0.52, 0.01, 0.035), W, None, 0)

    # --- MAGE LINE ---
    elif sid == "m_bolt":
        c.fill_sdf(sd_taper_seg(x, y, -0.58, 0.55, 0.15, -0.15, 0.015, 0.11), SKY, None, 0, SKY, 0.15, 0.85)
        c.fill_sdf(sd_star4(x - 0.18, y + 0.18, 0.42, 0.12), W, SKY, 0.024, SKY, 0.18, 0.9)
    elif sid == "m_nova":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.56, 0.042), SKY, DK, 0.018, SKY, 0.16, 0.85)
        for a in (0, 60, 120):
            rx, ry = rot(x, y, a)
            c.fill_sdf(sd_segment(rx, ry, -0.46, 0.0, 0.46, 0.0, 0.042), W, BLU, 0.018)
    elif sid == "m_shield":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.54, 0.068), SKY, DK, 0.022, BLU, 0.18, 0.85)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.46), hex_rgb("#6EC8FF"), None, 0)
        c.fill_sdf(sd_star4(x, y, 0.28, 0.07), W, None, 0)
    elif sid == "wz_meteor":
        c.fill_sdf(sd_taper_seg(x, y, 0.54, -0.54, -0.08, 0.10, 0.02, 0.24), ORG, None, 0, RED, 0.20, 0.9)
        c.fill_sdf(sd_circle(x, y, -0.14, 0.16, 0.30), GLD, RED, 0.032, ORG, 0.16, 0.85)
        c.fill_sdf(sd_circle(x, y, -0.18, 0.12, 0.14), W, None, 0)
    elif sid == "wz_chain":
        pts = [(-0.48, -0.52), (0.06, -0.12), (-0.18, 0.06), (0.48, 0.54)]
        for i in range(len(pts) - 1):
            c.fill_sdf(sd_segment(x, y, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], 0.072), GLD, DK, 0.024, SKY, 0.16, 0.85)
            c.fill_sdf(sd_segment(x, y, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], 0.030), W, None, 0)
    elif sid == "am_supernova":
        for a in (0, 45):
            rx, ry = rot(x, y, a)
            c.fill_sdf(sd_star4(rx, ry, 0.64 if a == 0 else 0.48, 0.14), MAG if a == 0 else PUR, DK, 0.02, MAG, 0.18, 0.9)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.22), W, GLD, 0.025)
    elif sid == "am_blizzard":
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.54, 0.06, 30, 140), SKY, None, 0, SKY, 0.16, 0.8)
        for ox, oy, sc in ((-0.26, -0.22, 0.22), (0.24, -0.14, 0.26), (0.0, 0.24, 0.28)):
            for a in (0, 60, 120):
                rx, ry = rot(x - ox, y - oy, a)
                c.fill_sdf(sd_segment(rx, ry, -sc, 0.0, sc, 0.0, 0.032), W, BLU, 0.015)
    elif sid == "sw_blackhole":
        for r, a, col in ((0.58, 20, PUR), (0.48, 200, SKY), (0.38, 100, MAG)):
            c.fill_sdf(sd_arc(x, y, 0.0, 0.0, r, 0.055, a, 125), col, None, 0, col, 0.14, 0.8)
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.28), hex_rgb("#070814"), MAG, 0.028)
    elif sid == "sw_galaxy":
        for r, a, col in ((0.58, 0, SKY), (0.48, 180, MAG), (0.34, 90, GLD)):
            c.fill_sdf(sd_arc(x, y, 0.0, 0.0, r, 0.055, a, 130), col, DK, 0.018, col, 0.10, 0.42)
        c.fill_sdf(sd_star4(x, y, 0.38, 0.10), W, DK, 0.024, GLD, 0.10, 0.45)
    elif sid == "cl_heal":
        c.fill_sdf(sd_circle(x, y, 0.0, 0.0, 0.54), hex_rgb("#35B868"), GLD, 0.025, GRN, 0.18, 0.8)
        c.fill_sdf(sd_cross(x, y, 0.0, 0.0, 0.38, 0.12), W, GLD, 0.02)
    elif sid == "cl_smite":
        c.fill_sdf(sd_round_box(x, y, 0.15, 0.66, 0.06), GLD, DK, 0.024, GLD, 0.20, 0.9)
        c.fill_sdf(sd_round_box(x, y, 0.07, 0.62, 0.03), W, None, 0)
        c.fill_sdf(sd_ring(x, y, 0.0, 0.44, 0.34, 0.04), W, GLD, 0.018)
    elif sid == "bs_sanctuary":
        c.fill_sdf(sd_ring(x, y, 0.0, 0.0, 0.56, 0.052), GLD, DK, 0.02, GLD, 0.16, 0.85)
        c.fill_sdf(sd_cross(x, y, 0.0, 0.0, 0.36, 0.095), W, GLD, 0.02)
        c.fill_sdf(sd_star4(x, y, 0.24, 0.06), SKY, None, 0)
    elif sid == "bs_aegis_buff":
        for dy in (0.24, -0.04, -0.32):
            c.fill_sdf(sd_segment(x, y, -0.36, dy + 0.16, 0.0, dy - 0.14, 0.055), GLD, DK, 0.02, GLD, 0.12, 0.7)
            c.fill_sdf(sd_segment(x, y, 0.36, dy + 0.16, 0.0, dy - 0.14, 0.055), GLD, DK, 0.02, GLD, 0.12, 0.7)
    elif sid == "st_beam":
        c.fill_sdf(sd_wing_pair(x, y, 0.08, 0.96), W, GLD, 0.022, GLD, 0.16, 0.85)
        c.fill_sdf(sd_taper_seg(x, y, 0.0, 0.62, 0.0, -0.62, 0.08, 0.16), SKY, W, 0.025, SKY, 0.18, 0.9)
    elif sid == "st_miracle":
        c.fill_sdf(sd_ring(x, y, 0.0, -0.18, 0.42, 0.044), GLD, DK, 0.02, GLD, 0.10, 0.45)
        c.fill_sdf(sd_wing_pair(x, y, 0.10, 0.98), W, DK, 0.022, SKY, 0.09, 0.40)
        c.fill_sdf(sd_cross(x, y, 0.0, 0.04, 0.34, 0.088), GLD, DK, 0.022, GLD, 0.09, 0.40)
        c.fill_sdf(sd_star4(x, y - 0.04, 0.22, 0.055), W, None, 0)

    # --- 3 HUD UTILITY ICONS ---
    elif sid == "basic_attack":
        c.fill_sdf(sd_sword(x, y, -45, 0.98), W, DK, 0.028, SKY, 0.14, 0.7)
    elif sid == "hp_potion":
        c.fill_sdf(sd_circle(x, y, 0.0, 0.16, 0.42), RED, DK, 0.03, RED, 0.16, 0.8)
        c.fill_sdf(sd_round_box(x, y + 0.36, 0.14, 0.18, 0.05), hex_rgb("#D9E8FF"), DK, 0.024)
        c.fill_sdf(sd_round_box(x, y + 0.54, 0.18, 0.08, 0.03), GLD, DK, 0.02)
        c.fill_sdf(sd_circle(x, y, -0.14, 0.08, 0.10), W, None, 0)
    elif sid == "auto_battle":
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.48, 0.075, 25, 115), GLD, DK, 0.024, GLD, 0.16, 0.85)
        c.fill_sdf(sd_arc(x, y, 0.0, 0.0, 0.48, 0.075, 205, 115), SKY, DK, 0.024, SKY, 0.16, 0.85)
        c.fill_sdf(sd_star4(x, y, 0.26, 0.08), W, DK, 0.015)

    return c.to_128_u8()


ALL_45 = [
    # Fighter (15)
    "f_slash", "f_guard", "f_charge", "k_bash", "k_taunt", "p_holy", "p_lance", "cr_consecrate", "cr_judgment",
    "w_spin", "w_warcry", "g_cleave", "g_rend", "ds_quake", "ds_cataclysm",
    # Rogue (15)
    "r_dash", "r_agility", "r_throw", "rg_volley", "rg_backflip", "sn_pierce", "sn_mark", "hk_cyclone", "hk_meteor_bow",
    "as_venom", "as_smoke", "sh_flurry", "sh_blink", "ph_blades", "ph_eclipse",
    # Mage (15)
    "m_bolt", "m_nova", "m_shield", "wz_meteor", "wz_chain", "am_supernova", "am_blizzard", "sw_blackhole", "sw_galaxy",
    "cl_heal", "cl_smite", "bs_sanctuary", "bs_aegis_buff", "st_beam", "st_miracle",
]

UTILITY_3 = ["basic_attack", "hp_potion", "auto_battle"]


def main():
    imgs = {}
    for sid in ALL_45 + UTILITY_3:
        im = render_skill_icon(sid)
        imgs[sid] = im
        write_png(os.path.join(OUT_DIR, f"{sid}.png"), im)

    # Compose crisp 1280x720 9x5 showcase sheet of all 45 Skill Icons!
    sheet = np.zeros((720, 1280, 4), dtype=np.uint8)
    sheet[:, :, 0] = 20
    sheet[:, :, 1] = 28
    sheet[:, :, 2] = 46
    sheet[:, :, 3] = 255

    cols, rows = 9, 5
    cell = 118
    pad_x, pad_y = 18, 18
    ox = (1280 - (cols * cell + (cols - 1) * pad_x)) // 2
    oy = (720 - (rows * cell + (rows - 1) * pad_y)) // 2

    for idx, sid in enumerate(ALL_45):
        r = idx // cols
        col = idx % cols
        src = imgs[sid]
        # Nearest/crop-free resize 128 -> 118
        yi = np.linspace(0, 127, cell).astype(np.int32)
        xi = np.linspace(0, 127, cell).astype(np.int32)
        tile = src[np.ix_(yi, xi)]
        x0 = ox + col * (cell + pad_x)
        y0 = oy + r * (cell + pad_y)
        a = tile[:, :, 3:4].astype(np.float32) / 255.0
        bg = sheet[y0:y0 + cell, x0:x0 + cell, :3].astype(np.float32)
        sheet[y0:y0 + cell, x0:x0 + cell, :3] = np.clip(bg * (1.0 - a) + tile[:, :, :3].astype(np.float32) * a, 0, 255).astype(np.uint8)

    write_png(SHOWCASE_PNG, sheet)
    print(f"BUILT {len(ALL_45)} SKILL ICONS + {len(UTILITY_3)} HUD ICONS & SHOWCASE: {SHOWCASE_PNG}")


if __name__ == "__main__":
    main()
