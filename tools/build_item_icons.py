r"""
build_item_icons.py — Starlight Tales item & equipment icon generator.

Style: "Celestial Enamel & Gold Filigree" (same SDF language as build_menu_icons.py and
build_skill_icons_45.py). Every icon is rendered as NumPy signed-distance fields at 256x256 and
box-downsampled to a crisp 128x128 RGBA PNG.

Outputs
  assets/ui/icons/gear/<equipment_id>.png   420 gear icons (weapon/offhand/armor/accessory x 21 tiers)
  assets/ui/icons/items/<item_id>.png        24 consumables & materials (+ potion_mp reserve icon)
  assets/ui/icons/slots/<slot>.png           8 empty-slot silhouettes
  assets/ui/icons/ui/<name>.png              small UI glyphs (coin, lock, filters, stat arrows, ...)
  docs/showcase/item_icons_contact_sheet.png visual inspection sheet

It also writes `icon_path` into every data/equipment/**/*.tres and `icon_path` + `rarity`
into every data/items/*.tres so the game resolves icons without any hand editing.

Tier look (21 tiers): bronze -> silver -> crystal blue -> astral violet -> gold -> cosmic.
Ornaments grow every 5 tiers (gem inset, filigree trim, aura, cosmic halo).
Frame rim follows rarity (common / uncommon / rare / epic / legendary).

Run:  python tools/build_item_icons.py
"""
import math
import os
import re
import struct
import zlib
import numpy as np

PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ICON_ROOT = os.path.join(PROJECT_DIR, "assets", "ui", "icons")
GEAR_DIR = os.path.join(ICON_ROOT, "gear")
ITEM_DIR = os.path.join(ICON_ROOT, "items")
SLOT_DIR = os.path.join(ICON_ROOT, "slots")
UI_DIR = os.path.join(ICON_ROOT, "ui")
SHEET_DIR = os.path.join(PROJECT_DIR, "docs", "showcase")
DATA_EQ = os.path.join(PROJECT_DIR, "data", "equipment")
DATA_ITEMS = os.path.join(PROJECT_DIR, "data", "items")
for d in (GEAR_DIR, ITEM_DIR, SLOT_DIR, UI_DIR, SHEET_DIR):
    os.makedirs(d, exist_ok=True)

SZ = 256
OUT = 128


# ----------------------------------------------------------------------------- PNG + math helpers
def write_png(path, rgba_u8):
    h, w, _ = rgba_u8.shape
    raw = b"".join(b"\x00" + rgba_u8[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def hx(h):
    if isinstance(h, np.ndarray):
        return h.astype(np.float32)
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def mix(a, b, t):
    return hx(a) * (1.0 - t) + hx(b) * t


def lighten(c, t):
    return mix(c, "#FFFFFF", t)


def darken(c, t):
    return mix(c, "#000000", t)


def sd_circle(x, y, cx, cy, r):
    return np.sqrt((x - cx) ** 2 + (y - cy) ** 2) - r


def sd_ellipse(x, y, cx, cy, rx, ry):
    k = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)
    return (k - 1.0) * min(rx, ry)


def sd_box(x, y, cx, cy, bx, by, r=0.0):
    qx = np.abs(x - cx) - bx + r
    qy = np.abs(y - cy) - by + r
    return np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2) + np.minimum(np.maximum(qx, qy), 0.0) - r


def sd_seg(x, y, ax, ay, bx, by, r=0.0):
    pax, pay = x - ax, y - ay
    bax, bay = bx - ax, by - ay
    h = np.clip((pax * bax + pay * bay) / max(1e-6, bax * bax + bay * bay), 0.0, 1.0)
    return np.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2) - r


def sd_tri(x, y, p0, p1, p2):
    def edge(a, b):
        ex, ey = b[0] - a[0], b[1] - a[1]
        wx, wy = x - a[0], y - a[1]
        t = np.clip((wx * ex + wy * ey) / max(1e-6, ex * ex + ey * ey), 0.0, 1.0)
        dx, dy = wx - ex * t, wy - ey * t
        return dx * dx + dy * dy, ex * wy - ey * wx

    d0, s0 = edge(p0, p1)
    d1, s1 = edge(p1, p2)
    d2, s2 = edge(p2, p0)
    d = np.sqrt(np.minimum(np.minimum(d0, d1), d2))
    inside = ((s0 >= 0) & (s1 >= 0) & (s2 >= 0)) | ((s0 <= 0) & (s1 <= 0) & (s2 <= 0))
    return np.where(inside, -d, d)


def sd_poly(x, y, pts):
    # Convex or concave polygon SDF (even-odd winding)
    d = None
    inside = np.zeros_like(x, dtype=bool)
    n = len(pts)
    for i in range(n):
        ax, ay = pts[i]
        bx, by = pts[(i + 1) % n]
        seg = sd_seg(x, y, ax, ay, bx, by, 0.0)
        d = seg if d is None else np.minimum(d, seg)
        cond = ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay + 1e-9) + ax)
        inside ^= cond
    return np.where(inside, -d, d)


def sd_diamond(x, y, cx, cy, rx, ry):
    return (np.abs(x - cx) / max(1e-4, rx) + np.abs(y - cy) / max(1e-4, ry) - 1.0) * min(rx, ry) * 0.7


def sd_star(x, y, cx, cy, r, n=4, inner=0.42):
    ang = np.arctan2(y - cy, x - cx)
    rad = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
    k = np.abs(np.cos(ang * n * 0.5))
    rr = inner * r + (r - inner * r) * k ** 6
    return (rad - rr) * 0.8


def sd_arc(x, y, cx, cy, r, w, a0, a1):
    # Ring segment between angles a0..a1 (radians, atan2 convention, y down)
    rad = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
    ang = np.arctan2(y - cy, x - cx)
    mid = (a0 + a1) * 0.5
    half = (a1 - a0) * 0.5
    da = np.abs(np.angle(np.exp(1j * (ang - mid))))
    ring = np.abs(rad - r) - w
    # cap ends with circles
    e0 = sd_circle(x, y, cx + r * math.cos(a0), cy + r * math.sin(a0), w)
    e1 = sd_circle(x, y, cx + r * math.cos(a1), cy + r * math.sin(a1), w)
    body = np.where(da <= half, ring, 1.0)
    return np.minimum(body, np.minimum(e0, e1))


def rot(x, y, deg, cx=0.0, cy=0.0):
    rad = math.radians(deg)
    c, s = math.cos(rad), math.sin(rad)
    dx, dy = x - cx, y - cy
    return dx * c + dy * s + cx, -dx * s + dy * c + cy


def union(*ds):
    out = ds[0]
    for d in ds[1:]:
        out = np.minimum(out, d)
    return out


def subtract(a, b):
    return np.maximum(a, -b)


def intersect(a, b):
    return np.maximum(a, b)


# ----------------------------------------------------------------------------- palettes
TIER_ANCHORS = [
    # tier, hi, mid, lo, gem, glow
    (1, "#F7D3A0", "#C8833F", "#5E3214", "#FFB35C", "#FFB46B"),     # bronze
    (5, "#F8FBFF", "#BCC8DA", "#4E5C74", "#7CE3FF", "#DDEBFF"),     # silver
    (9, "#E4F9FF", "#5CC8F5", "#17528F", "#C9F6FF", "#74DCFF"),     # crystal blue
    (13, "#F4E4FF", "#B07AF4", "#3F2182", "#FF9BEA", "#C084FC"),    # astral violet
    (17, "#FFF8D2", "#F3C44F", "#7E4E0C", "#FF5A72", "#FFE082"),    # gold
    (20, "#C4F8FF", "#E08CFF", "#4A2399", "#8CF6FF", "#FF9BF0"),    # cosmic
    (21, "#FFFFFF", "#9FE8FF", "#5B2BB3", "#FFE38A", "#FFFFFF"),    # celestial cosmic
]

RARITY_FRAME = {
    "common": ("#8D99AD", "#E6ECF5", "#26344F", "#101A2E"),
    "uncommon": ("#3FBF6E", "#C3F8D6", "#17383A", "#0A1A1F"),
    "rare": ("#3AA8E8", "#CBEEFF", "#1B3A72", "#0B1734"),
    "epic": ("#A66BF0", "#EBD8FF", "#32206A", "#140C30"),
    "legendary": ("#F0B93A", "#FFF2BE", "#4A2340", "#1C0D20"),
}

GOLD = "#FFE082"
GOLD_D = "#C88E2E"
GOLD_HI = "#FFF6D0"
INK = "#0A1226"
WHITE = "#F6FAFF"


def tier_palette(tier):
    tier = max(1, min(21, int(tier)))
    lo_a = TIER_ANCHORS[0]
    hi_a = TIER_ANCHORS[-1]
    for i in range(len(TIER_ANCHORS) - 1):
        if TIER_ANCHORS[i][0] <= tier <= TIER_ANCHORS[i + 1][0]:
            lo_a, hi_a = TIER_ANCHORS[i], TIER_ANCHORS[i + 1]
            break
    span = max(1, hi_a[0] - lo_a[0])
    t = (tier - lo_a[0]) / span
    # bias toward the band start so each band reads clearly
    t = t ** 1.6
    pal = {
        "hi": mix(lo_a[1], hi_a[1], t),
        "mid": mix(lo_a[2], hi_a[2], t),
        "lo": mix(lo_a[3], hi_a[3], t),
        "gem": mix(lo_a[4], hi_a[4], t),
        "glow": mix(lo_a[5], hi_a[5], t),
        "tier": tier,
        "orn": (tier - 1) // 5,      # 0..4: ornaments grow every 5 tiers
        "cosmic": tier >= 20,
    }
    return pal


# ----------------------------------------------------------------------------- canvas
class Canvas:
    def __init__(self, sz=SZ):
        self.sz = sz
        lin = np.linspace(-1.0, 1.0, sz, dtype=np.float32)
        self.x, self.y = np.meshgrid(lin, lin)
        self.rgb = np.zeros((sz, sz, 3), dtype=np.float32)
        self.a = np.zeros((sz, sz), dtype=np.float32)
        self.aa = 2.0 / sz * 1.2

    def blend(self, mask, col, alpha=1.0):
        m = np.clip(mask, 0.0, 1.0) * alpha
        col = np.asarray(col, dtype=np.float32)
        if col.ndim == 1:
            col = col[None, None, :]
        self.rgb = self.rgb * (1.0 - m[..., None]) + col * m[..., None]
        self.a = np.clip(self.a + m * (1.0 - self.a), 0.0, 1.0)

    def glow(self, sdf, col, radius=0.14, strength=0.45, under=False):
        g = np.exp(-np.maximum(0.0, sdf) / max(0.01, radius)) * strength
        c = hx(col)[None, None, :]
        if under:
            # paints behind: adds alpha too (used on transparent slot icons)
            self.blend(g, c, 1.0)
        else:
            self.rgb = np.clip(self.rgb + c * g[..., None] * np.maximum(self.a, 0.0)[..., None], 0.0, 1.0)

    def mask(self, sdf):
        return np.clip((-sdf) / self.aa + 0.5, 0.0, 1.0)

    def fill(self, sdf, col, outline=INK, ow=0.028, alpha=1.0):
        if outline is not None:
            self.blend(np.clip((ow - sdf) / self.aa + 0.5, 0.0, 1.0), hx(outline), 0.92 * alpha)
        self.blend(self.mask(sdf), hx(col), alpha)

    def grad(self, c0, c1, angle_deg=45.0, c_mid=None, span=1.25):
        a = math.radians(angle_deg)
        t = np.clip(((self.x * math.cos(a) + self.y * math.sin(a)) / span + 1.0) * 0.5, 0.0, 1.0)[..., None]
        c0, c1 = hx(c0)[None, None, :], hx(c1)[None, None, :]
        if c_mid is None:
            return c0 * (1.0 - t) + c1 * t
        cm = hx(c_mid)[None, None, :]
        t2 = t * 2.0
        return np.where(t < 0.5, c0 * (1.0 - t2) + cm * t2, cm * (2.0 - t2) + c1 * (t2 - 1.0))

    def metal(self, sdf, pal, outline=INK, ow=0.028, angle=45.0, shine=True, span=0.9):
        """Bevelled metallic fill: 3-stop gradient + bright top-left rim + dark inner shade."""
        if outline is not None:
            self.blend(np.clip((ow - sdf) / self.aa + 0.5, 0.0, 1.0), hx(outline), 0.92)
        col = self.grad(pal["hi"], pal["lo"], angle, pal["mid"], span)
        self.blend(self.mask(sdf), col)
        if shine:
            band = self.mask(sdf) * np.clip((sdf + 0.035) / self.aa + 0.5, 0.0, 1.0)
            light = np.clip(-(self.x + self.y) * 0.9 + 0.35, 0.0, 1.0)
            self.blend(band * light, lighten(pal["hi"], 0.5), 0.55)
            shade = np.clip((self.x + self.y) * 0.9 - 0.2, 0.0, 1.0)
            self.blend(band * shade, darken(pal["lo"], 0.25), 0.35)

    def cloth(self, sdf, base, outline=INK, ow=0.028, angle=60.0):
        base = hx(base)
        hi = lighten(base, 0.35)
        lo = darken(base, 0.45)
        self.metal(sdf, {"hi": hi, "mid": base, "lo": lo}, outline, ow, angle, shine=True, span=1.0)

    def sparkle(self, cx, cy, r, col=WHITE, glow=None):
        s = sd_star(self.x, self.y, cx, cy, r, 4, 0.18)
        if glow is not None:
            self.glow(s, glow, 0.06, 0.35)
        self.fill(s, col, outline=None)

    def gem(self, cx, cy, r, col, cut="round"):
        col = hx(col)
        if cut == "diamond":
            d = sd_diamond(self.x, self.y, cx, cy, r, r * 1.15)
        elif cut == "oval":
            d = sd_ellipse(self.x, self.y, cx, cy, r * 0.8, r * 1.1)
        else:
            d = sd_circle(self.x, self.y, cx, cy, r)
        self.glow(d, col, 0.05, 0.45)
        self.fill(d, darken(col, 0.15), outline=GOLD_D, ow=0.022)
        # facet highlight
        self.fill(sd_circle(self.x, self.y, cx - r * 0.3, cy - r * 0.32, r * 0.34), lighten(col, 0.75), outline=None, alpha=0.9)

    def frame(self, rarity):
        rim, rim_hi, bg_top, bg_bot = RARITY_FRAME.get(rarity, RARITY_FRAME["common"])
        x, y = self.x, self.y
        sd_out = sd_box(x, y, 0, 0, 0.95, 0.95, 0.24)
        sd_rim = sd_box(x, y, 0, 0, 0.885, 0.885, 0.20)
        sd_in = sd_box(x, y, 0, 0, 0.80, 0.80, 0.15)
        inside = self.mask(sd_out)
        col = self.grad(bg_top, bg_bot, 90.0)
        # radial enamel sheen
        rr = np.sqrt(x * x + (y + 0.15) ** 2)
        col = np.clip(col + (hx(rim) * 0.16)[None, None, :] * np.clip(1.0 - rr, 0.0, 1.0)[..., None], 0.0, 1.0)
        gloss = np.clip((0.0 - y - 0.25 * x ** 2) * 1.8, 0.0, 1.0) * 0.10
        col = np.clip(col + gloss[..., None], 0.0, 1.0)
        self.rgb = col * inside[..., None]
        self.a = inside
        # dark outer bevel
        self.blend(inside * np.clip(sd_rim / self.aa + 0.5, 0.0, 1.0), hx("#060C1A"), 0.95)
        # rarity rim (bevelled)
        rm = self.mask(sd_rim) * np.clip(sd_in / self.aa + 0.5, 0.0, 1.0)
        rc = self.grad(rim_hi, darken(rim, 0.25), 45.0, rim, 1.3)
        self.blend(rm, rc)
        # thin gold filigree inner line
        line = np.abs(sd_box(x, y, 0, 0, 0.775, 0.775, 0.13)) - 0.008
        self.blend(self.mask(line), hx(GOLD), 0.65)

    def frame_corners(self, rarity, orn):
        # gold filigree corner diamonds (+ extra sparkle for higher ornaments)
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx, cy = sx * 0.80, sy * 0.80
                self.fill(sd_diamond(self.x, self.y, cx, cy, 0.075, 0.075), GOLD, outline="#4A300A", ow=0.016)
                if rarity in ("epic", "legendary") or orn >= 2:
                    self.fill(sd_circle(self.x, self.y, cx, cy, 0.022), WHITE, outline=None)

    def to_rgba(self):
        rgba = np.concatenate([np.clip(self.rgb, 0.0, 1.0), np.clip(self.a, 0.0, 1.0)[..., None]], axis=-1)
        # premultiplied box downsample avoids dark fringes
        pm = rgba.copy()
        pm[..., :3] *= pm[..., 3:4]
        f = self.sz // OUT
        ds = pm.reshape(OUT, f, OUT, f, 4).mean(axis=(1, 3))
        a = ds[..., 3:4]
        ds[..., :3] = np.where(a > 1e-4, ds[..., :3] / np.maximum(a, 1e-4), 0.0)
        return np.clip(ds * 255.0 + 0.5, 0, 255).astype(np.uint8)


# ----------------------------------------------------------------------------- ornament layers
def item_aura(c, sdf, pal):
    orn = pal["orn"]
    if orn >= 3:
        c.glow(sdf, pal["glow"], 0.16, 0.30 + 0.08 * (orn - 3))
    if orn >= 4 or pal["cosmic"]:
        ring = np.abs(sd_circle(c.x, c.y, 0, 0, 0.62)) - 0.012
        c.fill(ring, pal["glow"], outline=None, alpha=0.55)
        for i in range(8):
            a = i * math.pi / 4 + 0.3
            c.sparkle(0.62 * math.cos(a), 0.62 * math.sin(a), 0.05, WHITE)


def sparkles(c, pal):
    orn = pal["orn"]
    spots = [(0.52, -0.55, 0.09), (-0.56, 0.50, 0.07), (0.55, 0.38, 0.06), (-0.50, -0.48, 0.06)]
    n = 0 if orn == 0 else (1 if orn == 1 else (2 if orn == 2 else 4))
    for i in range(n):
        sx, sy, r = spots[i]
        c.sparkle(sx, sy, r, WHITE, glow=pal["glow"])


# ----------------------------------------------------------------------------- weapons (drawn upright, rotated)
WEAPON_SCALE = 1.15  # weapons are long & thin: enlarge so they fill the medallion


def W(c, deg=-45.0):
    return rot(c.x / WEAPON_SCALE, c.y / WEAPON_SCALE, deg)


def draw_sword(c, pal, great=False):
    x, y = W(c)
    bw = 0.12 if great else 0.085
    top = -0.74 if great else -0.66
    blade = union(sd_box(x, y, 0, (top + 0.18) * 0.5 + 0.0, bw, (0.18 - top) * 0.5 - 0.06),
                  sd_tri(x, y, (-bw, top + 0.14), (bw, top + 0.14), (0, top - 0.02)))
    item_aura(c, blade, pal)
    c.metal(blade, pal)
    c.fill(sd_seg(x, y, 0, top + 0.12, 0, 0.10, 0.018), lighten(pal["hi"], 0.4), outline=None, alpha=0.8)
    gw = 0.36 if great else 0.27
    guard = union(sd_box(x, y, 0, 0.20, gw, 0.045, 0.03),
                  sd_circle(x, y, -gw, 0.20, 0.055), sd_circle(x, y, gw, 0.20, 0.055))
    if great:
        guard = union(guard, sd_tri(x, y, (-gw, 0.15), (-gw - 0.06, 0.02), (-gw + 0.12, 0.16)),
                      sd_tri(x, y, (gw, 0.15), (gw + 0.06, 0.02), (gw - 0.12, 0.16)))
    c.metal(guard, gold_pal(pal))
    grip = sd_box(x, y, 0, 0.40, 0.05, 0.16, 0.03)
    c.cloth(grip, "#4A2E1C")
    for gy in (0.31, 0.39, 0.47):
        c.fill(sd_seg(x, y, -0.05, gy, 0.05, gy + 0.04, 0.01), "#2A170C", outline=None)
    pom = sd_circle(x, y, 0, 0.60, 0.075)
    c.metal(pom, gold_pal(pal))
    return to_world(0, 0.20), to_world(0, 0.60)


def gold_pal(pal):
    # trims are always gold filigree, deeper for low tiers, white-gold for cosmic
    if pal["orn"] == 0:
        return {"hi": hx("#F4D28A"), "mid": hx("#B98A3A"), "lo": hx("#5A3B10")}
    if pal["cosmic"]:
        return {"hi": hx("#FFFFFF"), "mid": hx("#FFE38A"), "lo": hx("#9A6A1A")}
    return {"hi": hx(GOLD_HI), "mid": hx("#E9B949"), "lo": hx("#7A4F10")}


def to_world(lx, ly, deg=-45.0):
    # inverse of W(): local upright coords -> canvas coords
    rad = math.radians(deg)
    c, s = math.cos(rad), math.sin(rad)
    return (lx * c - ly * s) * WEAPON_SCALE, (lx * s + ly * c) * WEAPON_SCALE


def draw_dagger(c, pal):
    x, y = W(c)
    blade = union(sd_box(x, y, 0, -0.18, 0.09, 0.26, 0.02), sd_tri(x, y, (-0.09, -0.40), (0.09, -0.40), (0, -0.62)))
    blade = subtract(blade, sd_circle(x, y, 0.16, -0.30, 0.09))
    item_aura(c, blade, pal)
    c.metal(blade, pal)
    guard = union(sd_box(x, y, 0, 0.12, 0.25, 0.04, 0.03), sd_tri(x, y, (0.22, 0.10), (0.34, -0.04), (0.20, 0.15)),
                  sd_tri(x, y, (-0.22, 0.10), (-0.34, -0.04), (-0.20, 0.15)))
    c.metal(guard, gold_pal(pal))
    c.cloth(sd_box(x, y, 0, 0.30, 0.048, 0.14, 0.03), "#3A2436")
    c.metal(sd_diamond(x, y, 0, 0.50, 0.08, 0.08), gold_pal(pal))
    return to_world(0, 0.12), to_world(0, 0.50)


def draw_axe(c, pal):
    x, y = W(c, -30)
    haft = sd_box(x, y, 0, 0.08, 0.05, 0.62, 0.04)
    c.cloth(haft, "#5A3A22")
    head = subtract(sd_circle(x, y, 0.06, -0.34, 0.40), sd_circle(x, y, 0.42, -0.34, 0.30))
    head = intersect(head, -(x - 0.02))
    head = union(head, sd_box(x, y, 0.02, -0.34, 0.09, 0.14, 0.03))
    item_aura(c, head, pal)
    c.metal(head, pal)
    c.fill(sd_arc(x, y, 0.06, -0.34, 0.33, 0.014, math.radians(120), math.radians(240)), lighten(pal["hi"], 0.5), outline=None, alpha=0.8)
    c.metal(sd_box(x, y, 0, 0.62, 0.07, 0.05, 0.03), gold_pal(pal))
    return to_world(0.02, -0.34, -30), to_world(0, 0.62, -30)


def draw_hammer(c, pal):
    x, y = W(c, -30)
    c.cloth(sd_box(x, y, 0, 0.12, 0.05, 0.58, 0.04), "#4E3420")
    head = union(sd_box(x, y, 0, -0.42, 0.36, 0.17, 0.05), sd_box(x, y, 0, -0.42, 0.12, 0.22, 0.04))
    item_aura(c, head, pal)
    c.metal(head, pal)
    c.metal(sd_box(x, y, -0.30, -0.42, 0.05, 0.19, 0.02), gold_pal(pal), shine=False)
    c.metal(sd_box(x, y, 0.30, -0.42, 0.05, 0.19, 0.02), gold_pal(pal), shine=False)
    c.metal(sd_circle(x, y, 0, 0.68, 0.06), gold_pal(pal))
    return to_world(0, -0.42, -30), to_world(0, 0.68, -30)


def draw_spear(c, pal, variant="spear"):
    x, y = W(c)
    c.cloth(sd_box(x, y, 0, 0.18, 0.042, 0.58, 0.03), "#5A3A22")
    if variant == "scythe":
        blade = subtract(sd_circle(x, y, 0.30, -0.42, 0.42), sd_circle(x, y, 0.42, -0.30, 0.40))
        blade = intersect(blade, -(y + 0.36))
        blade = intersect(blade, x + 0.02)
    else:
        blade = union(sd_tri(x, y, (-0.12, -0.36), (0.12, -0.36), (0, -0.82)), sd_tri(x, y, (-0.12, -0.36), (0.12, -0.36), (0, -0.22)))
        if variant == "halberd":
            ax_b = subtract(sd_circle(x, y, -0.06, -0.36, 0.28), sd_circle(x, y, -0.36, -0.36, 0.22))
            ax_b = intersect(ax_b, x + 0.02)
            blade = union(blade, ax_b)
    item_aura(c, blade, pal)
    c.metal(blade, pal)
    c.metal(sd_box(x, y, 0, -0.30, 0.10, 0.045, 0.03), gold_pal(pal))
    c.metal(sd_box(x, y, 0, 0.76, 0.06, 0.04, 0.02), gold_pal(pal))
    return to_world(0, -0.30), to_world(0, 0.76)


def draw_fist(c, pal):
    x, y = c.x, c.y
    blades = union(*[sd_tri(x, y, (bx - 0.06, -0.06), (bx + 0.06, -0.06), (bx + 0.02, -0.70)) for bx in (-0.26, 0.0, 0.26)])
    item_aura(c, blades, pal)
    c.metal(blades, pal)
    guard = sd_box(x, y, 0, 0.10, 0.42, 0.17, 0.08)
    c.metal(guard, gold_pal(pal))
    c.cloth(sd_box(x, y, 0, 0.40, 0.30, 0.17, 0.06), "#3B2A4E")
    for kx in (-0.26, 0.0, 0.26):
        c.metal(sd_circle(x, y, kx, 0.10, 0.07), pal)
    return (0.0, 0.10), (0.0, 0.42)


def draw_bow(c, pal, cross=False):
    x, y = W(c)
    if cross:
        c.cloth(sd_box(x, y, 0, 0.12, 0.07, 0.56, 0.04), "#5A3A22")
        limb = sd_arc(x, y, 0, 0.10, 0.52, 0.05, math.radians(205), math.radians(335))
        item_aura(c, limb, pal)
        c.metal(limb, pal)
        c.fill(sd_seg(x, y, -0.47, -0.12, 0.47, -0.12, 0.010), "#EAF2FF", outline=None)
        c.metal(sd_box(x, y, 0, -0.30, 0.03, 0.26, 0.01), pal, shine=False)
        c.fill(sd_tri(x, y, (-0.06, -0.52), (0.06, -0.52), (0, -0.66)), WHITE)
        c.metal(sd_box(x, y, 0, 0.30, 0.10, 0.06, 0.03), gold_pal(pal))
        return to_world(0, -0.10), to_world(0, 0.30)
    limb = sd_arc(x, y, 0.42, 0, 0.66, 0.055, math.radians(128), math.radians(232))
    item_aura(c, limb, pal)
    c.metal(limb, pal)
    ex = 0.42 + 0.66 * math.cos(math.radians(128))
    ey = 0.66 * math.sin(math.radians(128))
    c.fill(sd_seg(x, y, ex, -ey, ex, ey, 0.010), "#EAF2FF", outline=None)
    # arrow nocked
    c.fill(sd_seg(x, y, ex, 0, -0.32 + 0.02, 0, 0.018), "#C9A46A", outline=INK, ow=0.012)
    c.fill(sd_tri(x, y, (-0.30, -0.07), (-0.30, 0.07), (-0.46, 0)), pal["hi"])
    c.metal(sd_box(x, y, -0.25, 0, 0.06, 0.10, 0.03), gold_pal(pal))
    return to_world(-0.25, 0), to_world(-0.40, 0)


def draw_staff(c, pal, head="orb"):
    x, y = W(c, -35)
    c.cloth(sd_box(x, y, 0, 0.20, 0.045, 0.56, 0.03), "#5C3B21")
    c.metal(sd_box(x, y, 0, 0.74, 0.06, 0.04, 0.02), gold_pal(pal))
    if head == "crystal":
        core = union(sd_tri(x, y, (-0.13, -0.40), (0.13, -0.40), (0, -0.80)), sd_tri(x, y, (-0.13, -0.40), (0.13, -0.40), (0, -0.30)))
        side = union(sd_tri(x, y, (-0.24, -0.38), (-0.12, -0.38), (-0.20, -0.62)), sd_tri(x, y, (0.12, -0.38), (0.24, -0.38), (0.20, -0.62)))
        item_aura(c, union(core, side), pal)
        c.glow(core, pal["gem"], 0.10, 0.6)
        c.metal(side, {"hi": lighten(pal["gem"], 0.6), "mid": pal["gem"], "lo": darken(pal["gem"], 0.4)})
        c.metal(core, {"hi": lighten(pal["gem"], 0.8), "mid": pal["gem"], "lo": darken(pal["gem"], 0.3)})
        c.metal(sd_box(x, y, 0, -0.30, 0.16, 0.05, 0.03), gold_pal(pal))
        return to_world(0, -0.30, -35), to_world(0, 0.74, -35)
    if head == "holy":
        cross = union(sd_box(x, y, 0, -0.52, 0.06, 0.26, 0.02), sd_box(x, y, 0, -0.58, 0.20, 0.06, 0.02))
        halo = np.abs(sd_circle(x, y, 0, -0.58, 0.17)) - 0.03
        item_aura(c, union(cross, halo), pal)
        c.metal(halo, gold_pal(pal))
        c.metal(cross, pal)
        c.gem(0, -0.58, 0.06, pal["gem"])
        return to_world(0, -0.30, -35), to_world(0, 0.74, -35)
    # orb in crescent cradle
    cradle = subtract(sd_circle(x, y, 0, -0.46, 0.26), sd_circle(x, y, 0, -0.56, 0.24))
    orb = sd_circle(x, y, 0, -0.56, 0.17)
    item_aura(c, union(cradle, orb), pal)
    c.glow(orb, pal["gem"], 0.14, 0.7)
    c.metal(orb, {"hi": lighten(pal["gem"], 0.85), "mid": pal["gem"], "lo": darken(pal["gem"], 0.45)})
    c.fill(sd_circle(x, y, -0.06, -0.62, 0.05), WHITE, outline=None)
    c.metal(cradle, pal)
    return to_world(0, -0.24, -35), to_world(0, 0.74, -35)


def draw_wand(c, pal):
    x, y = W(c)
    c.cloth(sd_box(x, y, 0, 0.26, 0.045, 0.36, 0.03), "#3B2A56")
    c.metal(sd_box(x, y, 0, -0.10, 0.07, 0.05, 0.03), gold_pal(pal))
    c.metal(sd_box(x, y, 0, 0.64, 0.06, 0.05, 0.03), gold_pal(pal))
    star = sd_star(x, y, 0, -0.42, 0.30, 5, 0.45)
    item_aura(c, star, pal)
    c.glow(star, pal["gem"], 0.10, 0.6)
    c.metal(star, pal)
    c.gem(*to_world(0, -0.42), 0.07, pal["gem"])
    return None, to_world(0, 0.64)


def draw_grimoire(c, pal, tint):
    x, y = c.x, c.y
    book = sd_box(x, y, 0.04, 0.02, 0.46, 0.58, 0.06)
    pages = sd_box(x, y, 0.10, 0.06, 0.42, 0.55, 0.04)
    item_aura(c, book, pal)
    c.fill(pages, "#F1E6C8")
    for py in (0.36, 0.44, 0.52):
        c.fill(sd_seg(x, y, -0.20, py + 0.06, 0.48, py + 0.06, 0.006), "#B9A77E", outline=None)
    cover = sd_box(x, y, 0.0, 0.0, 0.44, 0.56, 0.05)
    c.cloth(cover, tint)
    c.metal(sd_box(x, y, -0.40, 0.0, 0.07, 0.56, 0.03), gold_pal(pal))
    for cy in (-0.47, 0.47):
        c.metal(sd_tri(x, y, (0.44, cy - 0.12 * np.sign(cy)), (0.44, cy + 0.09 * np.sign(cy)), (0.26, cy + 0.09 * np.sign(cy))), gold_pal(pal), shine=False)
    emb = sd_star(x, y, 0.04, -0.02, 0.26, 4, 0.30)
    c.metal(emb, pal)
    ring = np.abs(sd_circle(x, y, 0.04, -0.02, 0.24)) - 0.02
    c.metal(ring, gold_pal(pal), shine=False)
    return (0.04, -0.02), None


def draw_shield(c, pal, tint, round_=False):
    x, y = c.x, c.y
    if round_:
        sh = sd_circle(x, y, 0, 0, 0.66)
        item_aura(c, sh, pal)
        c.metal(sh, pal)
        c.cloth(sd_circle(x, y, 0, 0, 0.52), tint)
        for i in range(8):
            a = i * math.pi / 4
            c.metal(sd_circle(x, y, 0.59 * math.cos(a), 0.59 * math.sin(a), 0.035), gold_pal(pal), shine=False)
        c.metal(sd_circle(x, y, 0, 0, 0.17), gold_pal(pal))
        return (0.0, 0.0), None
    sh = intersect(sd_box(x, y, 0, -0.10, 0.58, 0.58, 0.16), (np.abs(x) * 0.95 + y - 0.56))
    item_aura(c, sh, pal)
    c.metal(sh, pal)
    inner = intersect(sd_box(x, y, 0, -0.10, 0.46, 0.46, 0.12), (np.abs(x) * 0.95 + y - 0.44))
    c.cloth(inner, tint)
    cross = union(sd_box(x, y, 0, -0.06, 0.055, 0.40, 0.02), sd_box(x, y, 0, -0.18, 0.32, 0.055, 0.02))
    c.metal(intersect(cross, inner), gold_pal(pal), shine=False)
    return (0.0, -0.18), None


def draw_quiver(c, pal, tint):
    x, y = W(c, -25)
    for i, ax in enumerate((-0.12, 0.0, 0.12)):
        c.fill(sd_seg(x, y, ax, -0.30, ax, -0.70, 0.016), "#C9A46A", outline=INK, ow=0.012)
        c.fill(sd_tri(x, y, (ax - 0.07, -0.58), (ax + 0.07, -0.58), (ax, -0.80)), [WHITE, "#7CE3FF", "#FF9BB0"][i])
    body = sd_box(x, y, 0, 0.12, 0.22, 0.50, 0.12)
    item_aura(c, body, pal)
    c.cloth(body, tint)
    for by in (-0.24, 0.48):
        c.metal(sd_box(x, y, 0, by, 0.24, 0.05, 0.03), pal)
    c.fill(sd_seg(x, y, -0.20, -0.30, 0.20, 0.60, 0.022), "#2A170C", outline=None, alpha=0.9)
    return to_world(0, 0.12, -25), None


# ----------------------------------------------------------------------------- armor
def draw_head(c, pal, cls, tint):
    x, y = c.x, c.y
    if cls == "plate":
        helm = union(sd_circle(x, y, 0, -0.06, 0.48), sd_box(x, y, 0, 0.22, 0.44, 0.30, 0.10))
        item_aura(c, helm, pal)
        c.metal(helm, pal)
        c.fill(sd_box(x, y, 0, 0.10, 0.30, 0.05, 0.02), INK, outline=None)
        c.fill(sd_box(x, y, 0, 0.30, 0.04, 0.16, 0.02), INK, outline=None, alpha=0.85)
        c.metal(sd_box(x, y, 0, -0.30, 0.05, 0.22, 0.03), gold_pal(pal))
        if pal["orn"] >= 2:
            plume = intersect(sd_ellipse(x, y, 0.0, -0.50, 0.10, 0.30), y + 0.40)
            c.cloth(plume, tint)
            c.metal(sd_box(x, y, 0, -0.30, 0.05, 0.22, 0.03), gold_pal(pal))
        return (0.0, -0.32), None
    if cls == "leather":
        hood = union(sd_circle(x, y, 0, 0.02, 0.52), sd_tri(x, y, (-0.36, -0.20), (0.36, -0.20), (0.10, -0.72)))
        item_aura(c, hood, pal)
        c.cloth(hood, tint)
        c.fill(sd_ellipse(x, y, 0, 0.16, 0.28, 0.32), "#0B0F1C", outline=None)
        c.fill(sd_ellipse(x, y, -0.10, 0.10, 0.05, 0.03), "#7CE3FF", outline=None)
        c.fill(sd_ellipse(x, y, 0.10, 0.10, 0.05, 0.03), "#7CE3FF", outline=None)
        trim = np.abs(sd_ellipse(x, y, 0, 0.16, 0.31, 0.35)) - 0.025
        c.metal(intersect(trim, y - 0.42), pal, shine=False)
        return (0.0, 0.50), None
    # cloth wizard hat
    cone = sd_poly(x, y, [(-0.36, 0.26), (0.36, 0.26), (0.18, -0.30), (0.42, -0.62), (0.02, -0.40)])
    brim = sd_ellipse(x, y, 0, 0.30, 0.66, 0.16)
    item_aura(c, union(cone, brim), pal)
    c.cloth(brim, darken(hx(tint), 0.15))
    c.cloth(cone, tint)
    c.metal(sd_box(x, y, 0, 0.18, 0.36, 0.06, 0.03), pal)
    c.metal(sd_star(x, y, 0.42, -0.62, 0.12, 5, 0.45), gold_pal(pal))
    return (0.0, 0.18), None


def torso(x, y):
    return sd_poly(x, y, [(-0.34, -0.42), (0.34, -0.42), (0.40, -0.10), (0.30, 0.56), (-0.30, 0.56), (-0.40, -0.10)])


def draw_body(c, pal, cls, tint):
    x, y = c.x, c.y
    if cls == "plate":
        t = torso(x, y)
        item_aura(c, t, pal)
        c.metal(t, pal)
        c.fill(sd_seg(x, y, 0, -0.36, 0, 0.30, 0.012), darken(pal["lo"], 0.2), outline=None, alpha=0.7)
        for sx in (-1, 1):
            pau = sd_ellipse(x, y, sx * 0.44, -0.34, 0.22, 0.17)
            c.metal(pau, pal)
            c.metal(np.abs(sd_ellipse(x, y, sx * 0.44, -0.34, 0.16, 0.11)) - 0.015, gold_pal(pal), outline=None, shine=False)
        c.fill(sd_tri(x, y, (-0.12, -0.42), (0.12, -0.42), (0, -0.26)), INK, outline=None)
        c.metal(sd_box(x, y, 0, 0.40, 0.32, 0.06, 0.03), gold_pal(pal))
        return (0.0, -0.06), None
    if cls == "leather":
        t = torso(x, y)
        item_aura(c, t, pal)
        c.cloth(t, tint)
        c.fill(sd_tri(x, y, (-0.16, -0.42), (0.16, -0.42), (0, -0.08)), "#1A1426", outline=None)
        for ly in (-0.30, -0.20):
            c.fill(sd_seg(x, y, -0.07, ly, 0.07, ly + 0.07, 0.012), GOLD, outline=None)
            c.fill(sd_seg(x, y, 0.07, ly, -0.07, ly + 0.07, 0.012), GOLD, outline=None)
        c.cloth(sd_box(x, y, 0, 0.30, 0.36, 0.07, 0.03), "#3A2414")
        c.metal(sd_box(x, y, 0, 0.30, 0.09, 0.08, 0.02), pal)
        for sx in (-1, 1):
            c.cloth(sd_ellipse(x, y, sx * 0.42, -0.32, 0.14, 0.11), darken(hx(tint), 0.2))
        return (0.0, 0.30), None
    robe = sd_poly(x, y, [(-0.30, -0.46), (0.30, -0.46), (0.36, -0.10), (0.52, 0.66), (-0.52, 0.66), (-0.36, -0.10)])
    sleeves = union(sd_poly(x, y, [(-0.30, -0.42), (-0.66, 0.20), (-0.46, 0.30), (-0.30, -0.04)]),
                    sd_poly(x, y, [(0.30, -0.42), (0.66, 0.20), (0.46, 0.30), (0.30, -0.04)]))
    item_aura(c, union(robe, sleeves), pal)
    c.cloth(sleeves, darken(hx(tint), 0.15))
    c.cloth(robe, tint)
    c.metal(sd_box(x, y, 0, 0.12, 0.06, 0.52, 0.02), pal, shine=False)
    c.metal(sd_ellipse(x, y, 0, -0.42, 0.22, 0.08), gold_pal(pal))
    c.metal(sd_box(x, y, 0, 0.0, 0.36, 0.05, 0.02), pal)
    return (0.0, 0.0), None


def draw_pants(c, pal, cls, tint):
    x, y = c.x, c.y
    legs = union(sd_poly(x, y, [(-0.36, -0.40), (0.02, -0.40), (-0.04, 0.66), (-0.30, 0.66)]),
                 sd_poly(x, y, [(-0.02, -0.40), (0.36, -0.40), (0.30, 0.66), (0.04, 0.66)]),
                 sd_box(x, y, 0, -0.34, 0.36, 0.10, 0.04))
    item_aura(c, legs, pal)
    if cls == "plate":
        c.metal(legs, pal)
        for sx in (-1, 1):
            c.metal(sd_circle(x, y, sx * 0.17, 0.10, 0.12), gold_pal(pal))
            c.fill(sd_seg(x, y, sx * 0.17, 0.26, sx * 0.17, 0.60, 0.012), darken(pal["lo"], 0.2), outline=None)
        c.metal(sd_box(x, y, 0, -0.36, 0.40, 0.08, 0.03), gold_pal(pal))
        return (0.0, -0.36), None
    if cls == "leather":
        c.cloth(legs, tint)
        c.cloth(sd_box(x, y, 0, -0.36, 0.38, 0.07, 0.03), "#3A2414")
        c.metal(sd_box(x, y, 0, -0.36, 0.08, 0.07, 0.02), pal)
        for sx in (-1, 1):
            c.fill(sd_seg(x, y, sx * 0.17, -0.24, sx * 0.17, 0.62, 0.008), lighten(hx(tint), 0.4), outline=None, alpha=0.6)
            c.cloth(sd_box(x, y, sx * 0.17, 0.56, 0.15, 0.06, 0.02), darken(hx(tint), 0.3))
        return (0.0, -0.36), None
    skirt = sd_poly(x, y, [(-0.32, -0.42), (0.32, -0.42), (0.56, 0.62), (-0.56, 0.62)])
    item_aura(c, skirt, pal)
    c.cloth(skirt, tint)
    c.metal(sd_box(x, y, 0, 0.58, 0.54, 0.05, 0.02), pal)
    c.metal(sd_box(x, y, 0, -0.38, 0.34, 0.07, 0.03), gold_pal(pal))
    c.fill(sd_seg(x, y, 0, -0.30, 0, 0.52, 0.02), lighten(hx(tint), 0.3), outline=None, alpha=0.7)
    return (0.0, -0.38), None


def draw_hands(c, pal, cls, tint):
    x, y = c.x, c.y
    if cls == "cloth":
        br = sd_poly(x, y, [(-0.30, -0.56), (0.30, -0.56), (0.38, 0.56), (-0.38, 0.56)])
        item_aura(c, br, pal)
        c.cloth(br, tint)
        for by in (-0.46, 0.46):
            c.metal(sd_box(x, y, 0, by, 0.36, 0.07, 0.03), pal)
        c.metal(sd_diamond(x, y, 0, 0.0, 0.16, 0.22), gold_pal(pal))
        return (0.0, 0.0), None
    palm = sd_box(x, y, -0.02, 0.0, 0.30, 0.26, 0.10)
    fingers = union(*[sd_box(x, y, fx, -0.40, 0.065, 0.20, 0.06) for fx in (-0.22, -0.07, 0.08, 0.23)])
    thumb = sd_seg(x, y, -0.30, 0.05, -0.50, -0.18, 0.075)
    cuff = sd_box(x, y, 0, 0.42, 0.36, 0.17, 0.06)
    hand = union(palm, fingers, thumb, cuff)
    item_aura(c, hand, pal)
    if cls == "plate":
        c.metal(union(palm, fingers, thumb), pal)
        for fx in (-0.22, -0.07, 0.08, 0.23):
            c.fill(sd_seg(x, y, fx - 0.06, -0.36, fx + 0.06, -0.36, 0.008), darken(pal["lo"], 0.3), outline=None)
            c.fill(sd_seg(x, y, fx - 0.06, -0.48, fx + 0.06, -0.48, 0.008), darken(pal["lo"], 0.3), outline=None)
        c.metal(cuff, gold_pal(pal))
        c.metal(sd_box(x, y, 0, -0.16, 0.30, 0.06, 0.03), pal)
        return (0.0, 0.42), None
    c.cloth(union(palm, fingers, thumb), tint)
    c.cloth(cuff, darken(hx(tint), 0.3))
    c.metal(sd_box(x, y, 0, 0.42, 0.10, 0.08, 0.02), pal)
    return (0.0, 0.42), None


# ----------------------------------------------------------------------------- accessories
def draw_ring(c, pal):
    x, y = c.x, c.y
    band = np.abs(sd_ellipse(x, y, 0, 0.12, 0.44, 0.38)) - 0.07
    item_aura(c, band, pal)
    c.metal(band, gold_pal(pal) if pal["orn"] >= 1 else pal)
    setting = sd_box(x, y, 0, -0.30, 0.16, 0.10, 0.04)
    c.metal(setting, pal)
    c.gem(0, -0.40, 0.15, pal["gem"], "diamond")
    return None, None


def draw_amulet(c, pal):
    x, y = c.x, c.y
    chain = sd_arc(x, y, 0, -0.40, 0.46, 0.022, math.radians(15), math.radians(165))
    c.metal(chain, gold_pal(pal), outline=INK, ow=0.016, shine=False)
    pend = union(sd_diamond(x, y, 0, 0.26, 0.30, 0.40), sd_circle(x, y, 0, 0.12, 0.10))
    item_aura(c, pend, pal)
    c.metal(pend, gold_pal(pal))
    c.gem(0, 0.26, 0.17, pal["gem"], "oval")
    return None, None


def draw_charm(c, pal):
    x, y = c.x, c.y
    c.fill(sd_seg(x, y, 0, -0.66, 0, -0.30, 0.02), GOLD, outline=INK, ow=0.012)
    star = sd_star(x, y, 0, -0.02, 0.40, 5, 0.46)
    item_aura(c, star, pal)
    c.metal(star, pal)
    c.gem(0, -0.02, 0.11, pal["gem"])
    for tx in (-0.06, 0.0, 0.06):
        c.fill(sd_seg(x, y, 0, 0.34, tx * 2.2, 0.66, 0.022), "#E0517A", outline=INK, ow=0.012)
    return None, None


def draw_cape(c, pal, tint):
    x, y = c.x, c.y
    cape = sd_poly(x, y, [(-0.26, -0.50), (0.26, -0.50), (0.58, 0.64), (0.20, 0.56), (0.0, 0.66), (-0.20, 0.56), (-0.58, 0.64)])
    item_aura(c, cape, pal)
    c.cloth(cape, tint)
    for fx in (-0.22, 0.0, 0.22):
        c.fill(sd_seg(x, y, fx * 0.5, -0.30, fx * 1.6, 0.56, 0.012), darken(hx(tint), 0.35), outline=None, alpha=0.7)
    c.metal(sd_box(x, y, 0, -0.50, 0.34, 0.07, 0.04), gold_pal(pal))
    c.gem(0, -0.50, 0.09, pal["gem"])
    return None, None


def draw_wings(c, pal):
    x, y = c.x, c.y
    parts = []
    for sx in (-1, 1):
        for i, (ox, oy, rx, ry) in enumerate([(0.30, -0.22, 0.34, 0.16), (0.36, 0.02, 0.32, 0.13), (0.34, 0.22, 0.26, 0.11)]):
            xx, yy = rot(x, y, sx * (18 + i * 12), sx * ox, oy)
            parts.append(sd_ellipse(xx, yy, sx * ox, oy, rx, ry))
    wings = union(*parts)
    item_aura(c, wings, pal)
    c.glow(wings, pal["glow"], 0.10, 0.35)
    c.metal(wings, {"hi": hx(WHITE), "mid": lighten(pal["mid"], 0.45), "lo": pal["mid"]})
    c.gem(0, -0.04, 0.12, pal["gem"])
    return None, None


# ----------------------------------------------------------------------------- gear dispatch
def classify_weapon(eq):
    mp = eq["mesh_path"].lower()
    nm = eq["display_name"].lower()
    slot = eq["slot"]
    if slot == "offhand":
        if "quiver" in nm:
            return "quiver"
        if "grimoire" in nm or "spellbook" in mp:
            return "grimoire"
        return "shield_round" if "round" in mp else "shield"
    for key, kind in [("claymore", "greatsword"), ("sword_e", "greatsword"), ("greatsword", "greatsword"),
                      ("dragon_greataxe", "axe"), ("axe", "axe"), ("hammer", "hammer"), ("halberd", "halberd"),
                      ("scythe", "scythe"), ("spear", "spear"), ("crossbow", "crossbow"), ("bow", "bow"),
                      ("fistweapon", "fist"), ("dagger", "dagger"), ("wand", "wand"), ("ice_staff", "staff_crystal"),
                      ("holy", "staff_holy"), ("staff", "staff"), ("sword", "sword")]:
        if key in mp:
            return kind
    return "sword"


ARMOR_CLASS = {"fighter": "plate", "rogue": "leather", "mage": "cloth"}


def render_gear(eq, pal_override=None):
    pal = pal_override or tier_palette(eq["tier_index"])
    tint = eq.get("tint")
    if tint is None:
        tint = hx("#5B7AC4")
    elif eq["slot"] in ("weapon", "offhand"):
        # keep offhand fabric (grimoire covers, shield field, quiver leather) rich instead of washed-out tints
        tint = mix(tint, "#1E3A78", 0.35)
    c = Canvas()
    c.frame(eq["rarity"])
    slot = eq["slot"]
    job = eq["job"]
    gem_at = None
    if slot in ("weapon", "offhand"):
        kind = classify_weapon(eq)
        eq["_kind"] = kind
        if kind in ("sword", "greatsword"):
            gem_at, _ = draw_sword(c, pal, kind == "greatsword")
        elif kind == "dagger":
            gem_at, _ = draw_dagger(c, pal)
        elif kind == "axe":
            gem_at, _ = draw_axe(c, pal)
        elif kind == "hammer":
            gem_at, _ = draw_hammer(c, pal)
        elif kind in ("spear", "halberd", "scythe"):
            gem_at, _ = draw_spear(c, pal, kind)
        elif kind == "fist":
            gem_at, _ = draw_fist(c, pal)
        elif kind in ("bow", "crossbow"):
            gem_at, _ = draw_bow(c, pal, kind == "crossbow")
        elif kind.startswith("staff"):
            gem_at, _ = draw_staff(c, pal, kind.split("_")[1] if "_" in kind else "orb")
            gem_at = None if kind != "staff" else gem_at
        elif kind == "wand":
            gem_at = None
            draw_wand(c, pal)
        elif kind == "grimoire":
            gem_at, _ = draw_grimoire(c, pal, tint)
        elif kind in ("shield", "shield_round"):
            gem_at, _ = draw_shield(c, pal, tint, kind == "shield_round")
        elif kind == "quiver":
            gem_at, _ = draw_quiver(c, pal, tint)
    elif slot in ("head", "body", "pants", "hands"):
        cls = ARMOR_CLASS.get(job, "plate")
        eq["_kind"] = "%s_%s" % (slot, cls)
        fn = {"head": draw_head, "body": draw_body, "pants": draw_pants, "hands": draw_hands}[slot]
        gem_at, _ = fn(c, pal, cls, tint)
    else:
        nm = eq["display_name"].lower()
        if "ring" in nm:
            eq["_kind"] = "ring"
            draw_ring(c, pal)
        elif "amulet" in nm:
            eq["_kind"] = "amulet"
            draw_amulet(c, pal)
        elif "cape" in nm:
            eq["_kind"] = "cape"
            draw_cape(c, pal, "#B3263E")
        elif "wing" in nm:
            eq["_kind"] = "wings"
            draw_wings(c, pal)
        else:
            eq["_kind"] = "charm"
            draw_charm(c, pal)
    # ornament: gem inset from tier 6+
    if gem_at is not None and pal["orn"] >= 1:
        c.gem(gem_at[0], gem_at[1], 0.055 + 0.01 * min(pal["orn"], 3), pal["gem"])
    sparkles(c, pal)
    c.frame_corners(eq["rarity"], pal["orn"])
    return c.to_rgba()


# ----------------------------------------------------------------------------- consumables & materials
ITEM_RARITY = {
    "food_apple": "common", "food_carrot": "common", "food_berries": "common", "potion_s": "common",
    "potion_m": "uncommon", "food_pumpkin": "uncommon", "monster_essence": "uncommon", "potion_mp": "uncommon",
    "potion_l": "rare", "starlight_stone": "rare", "dungeon_key": "rare", "gem_topaz": "rare", "gem_emerald": "rare",
    "scroll_stat_reset": "rare", "scroll_job_reset": "epic",
    "starlight_core": "epic", "protection_scroll": "epic", "gem_ruby": "epic", "gem_sapphire": "epic",
    "egg_bird": "epic", "egg_bat": "epic", "gem_diamond": "legendary", "egg_pegasus": "legendary",
    "egg_dragon": "legendary", "starlight_crown": "legendary",
}


def draw_flask(c, liquid, size):
    x, y = c.x, c.y
    r = 0.30 + 0.07 * size
    cy = 0.20
    body = union(sd_circle(x, y, 0, cy, r), sd_box(x, y, 0, cy - r - 0.08, 0.10, 0.16, 0.03))
    c.glow(body, liquid, 0.10, 0.25)
    c.fill(body, "#CFE6F7", outline=INK, ow=0.03, alpha=0.55)
    liq = intersect(sd_circle(x, y, 0, cy, r - 0.05), -(y - (cy - r * 0.25)))
    c.metal(liq, {"hi": lighten(liquid, 0.45), "mid": hx(liquid), "lo": darken(liquid, 0.45)}, outline=None)
    c.fill(sd_ellipse(x, y, -r * 0.42, cy - r * 0.35, 0.06, 0.12), WHITE, outline=None, alpha=0.75)
    c.cloth(sd_box(x, y, 0, cy - r - 0.24, 0.12, 0.07, 0.03), "#8A5A2C")
    if size >= 1:
        c.metal(sd_box(x, y, 0, cy - r - 0.10, 0.14, 0.035, 0.02), gold_pal(tier_palette(14)), shine=False)
    if size >= 2:
        c.metal(np.abs(sd_circle(x, y, 0, cy, r + 0.02)) - 0.02, gold_pal(tier_palette(17)), outline=None, shine=False)
        c.sparkle(r * 0.75, cy - r * 0.9, 0.09, WHITE, glow=GOLD)
    # size pip letters as dots: S=1, M=2, L=3
    for i in range(size + 1):
        c.fill(sd_circle(x, y, -0.10 + i * 0.10 - (size * 0.05) + 0.05, cy + r * 0.55, 0.035), WHITE, outline=None, alpha=0.9)


def draw_gem_item(c, col, cut):
    x, y = c.x, c.y
    col = hx(col)
    if cut == "brilliant":
        top = sd_poly(x, y, [(-0.48, -0.12), (-0.28, -0.42), (0.28, -0.42), (0.48, -0.12)])
        bot = sd_tri(x, y, (-0.48, -0.12), (0.48, -0.12), (0, 0.56))
        g = union(top, bot)
    elif cut == "emerald":
        g = sd_poly(x, y, [(-0.26, -0.50), (0.26, -0.50), (0.42, -0.30), (0.42, 0.30), (0.26, 0.50), (-0.26, 0.50), (-0.42, 0.30), (-0.42, -0.30)])
    elif cut == "oval":
        g = sd_ellipse(x, y, 0, 0, 0.40, 0.52)
    elif cut == "pear":
        g = union(sd_circle(x, y, 0, 0.14, 0.38), sd_tri(x, y, (-0.33, -0.04), (0.33, -0.04), (0, -0.60)))
    else:
        g = sd_circle(x, y, 0, 0, 0.48)
    c.glow(g, col, 0.14, 0.55)
    c.metal(g, {"hi": lighten(col, 0.7), "mid": col, "lo": darken(col, 0.5)}, outline=INK)
    # facets
    c.fill(sd_seg(x, y, -0.30, -0.10, 0.30, -0.10, 0.010), lighten(col, 0.6), outline=None, alpha=0.7)
    c.fill(sd_seg(x, y, 0, -0.10, -0.18, 0.36, 0.010), lighten(col, 0.5), outline=None, alpha=0.6)
    c.fill(sd_seg(x, y, 0, -0.10, 0.18, 0.36, 0.010), darken(col, 0.3), outline=None, alpha=0.6)
    c.fill(sd_poly(x, y, [(-0.18, -0.36), (0.0, -0.36), (-0.10, -0.16), (-0.26, -0.16)]), WHITE, outline=None, alpha=0.75)
    c.sparkle(0.34, -0.40, 0.12, WHITE, glow=col)


def draw_scroll(c, emblem):
    x, y = c.x, c.y
    paper = sd_box(x, y, 0, 0, 0.36, 0.48, 0.04)
    c.metal(paper, {"hi": hx("#FFF9E6"), "mid": hx("#F2DFB2"), "lo": hx("#B99A62")}, outline=INK)
    for ry in (-0.50, 0.50):
        c.metal(sd_box(x, y, 0, ry, 0.44, 0.08, 0.07), {"hi": hx("#E9C88A"), "mid": hx("#B88745"), "lo": hx("#5B3A15")})
    if emblem == "shield":
        sh = intersect(sd_box(x, y, 0, -0.06, 0.20, 0.20, 0.06), (np.abs(x) * 0.95 + y - 0.22))
        c.glow(sh, "#7CE3FF", 0.10, 0.5)
        c.metal(sh, {"hi": hx("#DDF6FF"), "mid": hx("#4BB4F5"), "lo": hx("#174A86")})
        c.metal(sd_star(x, y, 0, -0.06, 0.12, 4, 0.3), gold_pal(tier_palette(17)), outline=None)
    elif emblem == "swap":
        c.fill(sd_arc(x, y, 0, 0, 0.20, 0.035, math.radians(200), math.radians(340)), "#A970F0")
        c.fill(sd_tri(x, y, (0.14, -0.14), (0.28, -0.02), (0.08, 0.02)), "#A970F0")
        c.fill(sd_arc(x, y, 0, 0, 0.20, 0.035, math.radians(20), math.radians(160)), "#FFB35C")
        c.fill(sd_tri(x, y, (-0.14, 0.14), (-0.28, 0.02), (-0.08, -0.02)), "#FFB35C")
    else:
        c.fill(sd_arc(x, y, 0, 0, 0.20, 0.04, math.radians(-60), math.radians(240)), "#3FBF6E")
        c.fill(sd_tri(x, y, (0.04, -0.30), (0.20, -0.20), (0.02, -0.08)), "#3FBF6E")
        c.fill(sd_seg(x, y, -0.10, 0.30, 0.10, 0.30, 0.02), "#6E5228", outline=None)


def draw_egg(c, base, spot, extra=None):
    x, y = c.x, c.y
    egg = union(sd_ellipse(x, y, 0, 0.08, 0.40, 0.50), sd_ellipse(x, y, 0, -0.08, 0.32, 0.46))
    c.glow(egg, spot, 0.12, 0.3)
    c.metal(egg, {"hi": lighten(base, 0.6), "mid": hx(base), "lo": darken(base, 0.45)})
    for sx, sy, r in [(-0.16, -0.18, 0.07), (0.14, 0.02, 0.09), (-0.08, 0.26, 0.06), (0.20, -0.30, 0.05)]:
        c.fill(intersect(sd_circle(x, y, sx, sy, r), egg), spot, outline=None, alpha=0.9)
    if extra == "moon":
        c.fill(subtract(sd_circle(x, y, 0.0, -0.02, 0.17), sd_circle(x, y, 0.08, -0.08, 0.15)), "#FFE38A", outline=None)
    elif extra == "wing":
        c.fill(union(sd_ellipse(x, y, 0.10, 0.0, 0.18, 0.07), sd_ellipse(x, y, 0.08, 0.10, 0.14, 0.06)), GOLD, outline=INK, ow=0.012)
    elif extra == "scale":
        for sy in (-0.10, 0.08, 0.26):
            c.fill(sd_arc(x, y, 0, sy, 0.16, 0.018, math.radians(20), math.radians(160)), "#FFD36B", outline=None)
    c.fill(sd_ellipse(x, y, -0.16, -0.24, 0.06, 0.12), WHITE, outline=None, alpha=0.6)


def render_item(item_id):
    rarity = ITEM_RARITY.get(item_id, "common")
    c = Canvas()
    c.frame(rarity)
    x, y = c.x, c.y
    if item_id == "potion_s":
        draw_flask(c, "#E84A5F", 0)
    elif item_id == "potion_m":
        draw_flask(c, "#E84A5F", 1)
    elif item_id == "potion_l":
        draw_flask(c, "#E84A5F", 2)
    elif item_id == "potion_mp":
        draw_flask(c, "#3FA9FF", 1)
    elif item_id == "food_apple":
        ap = union(sd_circle(x, y, -0.14, 0.12, 0.34), sd_circle(x, y, 0.14, 0.12, 0.34))
        c.metal(ap, {"hi": hx("#FF9AA6"), "mid": hx("#E23D4F"), "lo": hx("#6E0F1E")})
        c.fill(sd_seg(x, y, 0, -0.18, 0.06, -0.42, 0.03), "#5A3A1A")
        c.cloth(sd_ellipse(x, y, 0.20, -0.36, 0.16, 0.07), "#4CC36A")
        c.sparkle(-0.24, 0.0, 0.09, WHITE)
    elif item_id == "food_berries":
        for bx, by in [(-0.18, 0.10), (0.16, 0.12), (0.0, 0.32), (-0.02, -0.06), (0.30, 0.34), (-0.30, 0.34)]:
            c.metal(sd_circle(x, y, bx, by, 0.15), {"hi": hx("#C9B7FF"), "mid": hx("#6E4BD8"), "lo": hx("#24125E")})
        c.cloth(union(sd_ellipse(x, y, -0.16, -0.32, 0.20, 0.08), sd_ellipse(x, y, 0.16, -0.32, 0.20, 0.08)), "#3FBF6E")
    elif item_id == "food_carrot":
        cx_, cy_ = rot(x, y, -30)
        car = sd_tri(cx_, cy_, (-0.18, -0.30), (0.18, -0.30), (0.0, 0.62))
        c.cloth(car, "#F08A24")
        for ly in (-0.10, 0.10, 0.28):
            c.fill(sd_seg(cx_, cy_, -0.10, ly, 0.02, ly, 0.012), "#A5520E", outline=None)
        for ang in (-25, 0, 25):
            lx, ly = rot(cx_, cy_, ang, 0, -0.34)
            c.cloth(sd_ellipse(lx, ly, 0, -0.52, 0.06, 0.20), "#3FBF6E")
    elif item_id == "food_pumpkin":
        p = union(sd_ellipse(x, y, -0.22, 0.12, 0.26, 0.36), sd_ellipse(x, y, 0.22, 0.12, 0.26, 0.36), sd_ellipse(x, y, 0, 0.12, 0.28, 0.40))
        c.glow(p, GOLD, 0.12, 0.4)
        c.metal(p, {"hi": hx("#FFF0A8"), "mid": hx("#F2B32E"), "lo": hx("#7A4A08")})
        for sx in (-0.12, 0.12):
            c.fill(sd_seg(x, y, sx, -0.16, sx * 1.2, 0.44, 0.010), "#8A5508", outline=None, alpha=0.7)
        c.cloth(sd_box(x, y, 0.02, -0.34, 0.05, 0.08, 0.02), "#4E7A2A")
        c.sparkle(0.36, -0.30, 0.10, WHITE, glow=GOLD)
    elif item_id.startswith("gem_"):
        spec = {"gem_diamond": ("#DFF7FF", "brilliant"), "gem_emerald": ("#2FD07A", "emerald"),
                "gem_ruby": ("#F0384F", "round"), "gem_sapphire": ("#3B6CF5", "oval"), "gem_topaz": ("#F5A524", "pear")}
        col, cut = spec[item_id]
        draw_gem_item(c, col, cut)
    elif item_id == "starlight_stone":
        shards = union(sd_poly(x, y, [(-0.10, 0.50), (-0.30, -0.10), (-0.08, -0.52), (0.12, -0.10), (0.06, 0.50)]),
                       sd_poly(x, y, [(0.04, 0.50), (0.18, -0.06), (0.40, -0.28), (0.42, 0.12), (0.30, 0.50)]),
                       sd_poly(x, y, [(-0.44, 0.50), (-0.48, 0.10), (-0.30, -0.08), (-0.14, 0.50)]))
        c.glow(shards, "#74DCFF", 0.16, 0.6)
        c.metal(shards, {"hi": hx("#E8FBFF"), "mid": hx("#58C4F2"), "lo": hx("#16437F")})
        c.cloth(sd_ellipse(x, y, 0, 0.54, 0.54, 0.10), "#4B5A78")
        c.sparkle(-0.06, -0.20, 0.16, WHITE, glow="#74DCFF")
    elif item_id == "starlight_core":
        core = sd_circle(x, y, 0, 0, 0.26)
        c.glow(core, "#FFE082", 0.22, 0.9)
        for ang in (0, 60, 120):
            rx_, ry_ = rot(x, y, ang)
            c.fill(np.abs(sd_ellipse(rx_, ry_, 0, 0, 0.56, 0.18)) - 0.018, "#9FE8FF", outline=None, alpha=0.85)
        c.metal(core, {"hi": hx("#FFFFFF"), "mid": hx("#FFE082"), "lo": hx("#E08CFF")})
        c.sparkle(0, 0, 0.18, WHITE)
    elif item_id == "protection_scroll":
        draw_scroll(c, "shield")
    elif item_id == "scroll_job_reset":
        draw_scroll(c, "swap")
    elif item_id == "scroll_stat_reset":
        draw_scroll(c, "cycle")
    elif item_id == "dungeon_key":
        kx, ky = rot(x, y, -40)
        bow_ = subtract(sd_circle(kx, ky, 0, -0.36, 0.22), sd_circle(kx, ky, 0, -0.36, 0.10))
        shaft = sd_box(kx, ky, 0, 0.14, 0.05, 0.36, 0.02)
        teeth = union(sd_box(kx, ky, 0.10, 0.38, 0.08, 0.04, 0.01), sd_box(kx, ky, 0.09, 0.26, 0.06, 0.035, 0.01))
        key = union(bow_, shaft, teeth)
        c.glow(key, GOLD, 0.12, 0.45)
        c.metal(key, gold_pal(tier_palette(17)))
        gx, gy = rot(np.array(0.0), np.array(-0.36), 40)
        c.gem(float(gx), float(gy), 0.07, "#74DCFF")
    elif item_id == "monster_essence":
        fl = union(sd_circle(x, y, 0, 0.20, 0.30), sd_tri(x, y, (-0.28, 0.12), (0.28, 0.12), (0.06, -0.62)),
                   sd_tri(x, y, (-0.30, 0.20), (0.0, 0.0), (-0.34, -0.30)))
        c.glow(fl, "#C084FC", 0.18, 0.7)
        c.metal(fl, {"hi": hx("#F4D8FF"), "mid": hx("#A855F7"), "lo": hx("#3B1478")})
        c.fill(sd_circle(x, y, 0, 0.24, 0.13), "#F4D8FF", outline=None, alpha=0.9)
        c.fill(sd_ellipse(x, y, -0.05, 0.22, 0.03, 0.05), INK, outline=None)
        c.fill(sd_ellipse(x, y, 0.06, 0.22, 0.03, 0.05), INK, outline=None)
    elif item_id == "egg_bird":
        draw_egg(c, "#8FD3FF", "#3FA9FF")
    elif item_id == "egg_bat":
        draw_egg(c, "#6A4C9C", "#2A1B4D", "moon")
    elif item_id == "egg_dragon":
        draw_egg(c, "#E5484D", "#7A1522", "scale")
    elif item_id == "egg_pegasus":
        draw_egg(c, "#F5F8FF", "#BFD6FF", "wing")
    elif item_id == "starlight_crown":
        base = sd_box(x, y, 0, 0.30, 0.46, 0.12, 0.04)
        peaks = union(sd_tri(x, y, (-0.46, 0.22), (-0.52, -0.32), (-0.14, 0.22)), sd_tri(x, y, (-0.22, 0.22), (0.0, -0.50), (0.22, 0.22)),
                      sd_tri(x, y, (0.14, 0.22), (0.52, -0.32), (0.46, 0.22)))
        cr = union(base, peaks)
        c.glow(cr, GOLD, 0.14, 0.5)
        c.metal(cr, gold_pal(tier_palette(17)))
        c.gem(0, 0.30, 0.08, "#74DCFF")
        c.gem(-0.30, 0.30, 0.06, "#FF5A72")
        c.gem(0.30, 0.30, 0.06, "#C084FC")
        for px, py in [(-0.52, -0.34), (0.0, -0.52), (0.52, -0.34)]:
            c.fill(sd_circle(x, y, px, py, 0.05), WHITE, outline=INK, ow=0.012)
    c.frame_corners(rarity, 2 if rarity in ("epic", "legendary") else 0)
    return c.to_rgba()


# ----------------------------------------------------------------------------- slot silhouettes & UI glyphs
SIL = "#7F93B8"


def silhouette_canvas():
    return Canvas()


def render_slot(slot):
    c = Canvas()
    x, y = c.x, c.y
    pal = {"hi": hx("#A9BBDA"), "mid": hx(SIL), "lo": hx("#4A5B7C")}
    if slot == "weapon":
        xx, yy = rot(x, y, -45)
        d = union(sd_box(xx, yy, 0, -0.24, 0.09, 0.40, 0.02), sd_tri(xx, yy, (-0.09, -0.62), (0.09, -0.62), (0, -0.78)),
                  sd_box(xx, yy, 0, 0.18, 0.28, 0.05, 0.03), sd_box(xx, yy, 0, 0.40, 0.05, 0.18, 0.03), sd_circle(xx, yy, 0, 0.62, 0.08))
    elif slot == "offhand":
        d = intersect(sd_box(x, y, 0, -0.10, 0.56, 0.56, 0.16), (np.abs(x) * 0.95 + y - 0.58))
        d = subtract(d, intersect(sd_box(x, y, 0, -0.10, 0.40, 0.40, 0.10), (np.abs(x) * 0.95 + y - 0.40)))
        d = union(d, sd_box(x, y, 0, -0.10, 0.05, 0.34, 0.02))
    elif slot == "head":
        d = subtract(union(sd_circle(x, y, 0, -0.06, 0.48), sd_box(x, y, 0, 0.22, 0.44, 0.30, 0.10)), sd_box(x, y, 0, 0.10, 0.30, 0.05, 0.02))
    elif slot == "body":
        d = union(torso(x, y), sd_ellipse(x, y, -0.44, -0.34, 0.20, 0.16), sd_ellipse(x, y, 0.44, -0.34, 0.20, 0.16))
        d = subtract(d, sd_tri(x, y, (-0.12, -0.44), (0.12, -0.44), (0, -0.24)))
    elif slot == "pants":
        d = union(sd_poly(x, y, [(-0.36, -0.40), (0.02, -0.40), (-0.04, 0.66), (-0.30, 0.66)]),
                  sd_poly(x, y, [(-0.02, -0.40), (0.36, -0.40), (0.30, 0.66), (0.04, 0.66)]), sd_box(x, y, 0, -0.34, 0.36, 0.10, 0.04))
    elif slot == "hands":
        d = union(sd_box(x, y, -0.02, 0.0, 0.30, 0.26, 0.10),
                  *[sd_box(x, y, fx, -0.40, 0.065, 0.20, 0.06) for fx in (-0.22, -0.07, 0.08, 0.23)],
                  sd_seg(x, y, -0.30, 0.05, -0.50, -0.18, 0.075), sd_box(x, y, 0, 0.42, 0.36, 0.17, 0.06))
    elif slot == "accessory_1":
        d = union(np.abs(sd_ellipse(x, y, 0, 0.12, 0.44, 0.38)) - 0.07, sd_diamond(x, y, 0, -0.40, 0.17, 0.19))
    else:
        d = union(sd_arc(x, y, 0, -0.40, 0.46, 0.025, math.radians(15), math.radians(165)), sd_diamond(x, y, 0, 0.26, 0.30, 0.40),
                  sd_circle(x, y, 0, 0.12, 0.10))
    c.fill(d, SIL, outline="#2A3756", ow=0.03, alpha=0.9)
    c.blend(c.mask(d) * np.clip(-(x + y) * 0.6 + 0.2, 0, 1), hx("#C8D6EE"), 0.25)
    return c.to_rgba()


def render_ui(name):
    c = Canvas()
    x, y = c.x, c.y
    gold = gold_pal(tier_palette(17))
    if name == "coin":
        coin = sd_circle(x, y, 0, 0, 0.78)
        c.glow(coin, GOLD, 0.08, 0.4, under=True)
        c.metal(coin, gold, outline="#4A300A", ow=0.05)
        c.fill(np.abs(sd_circle(x, y, 0, 0, 0.56)) - 0.035, "#B98A2A", outline=None)
        c.fill(sd_star(x, y, 0, 0, 0.42, 4, 0.30), GOLD_HI, outline="#7A4F10", ow=0.03)
    elif name == "lock":
        shackle = subtract(sd_circle(x, y, 0, -0.26, 0.40), sd_circle(x, y, 0, -0.26, 0.24))
        shackle = intersect(shackle, y + 0.0)
        c.metal(union(shackle, sd_box(x, y, -0.32, -0.12, 0.08, 0.16, 0.02), sd_box(x, y, 0.32, -0.12, 0.08, 0.16, 0.02)),
                {"hi": hx("#F8FBFF"), "mid": hx("#BCC8DA"), "lo": hx("#4E5C74")}, outline=INK, ow=0.05)
        body = sd_box(x, y, 0, 0.34, 0.56, 0.40, 0.10)
        c.metal(body, gold, outline=INK, ow=0.05)
        c.fill(union(sd_circle(x, y, 0, 0.26, 0.11), sd_box(x, y, 0, 0.44, 0.05, 0.14, 0.02)), INK, outline=None)
    elif name == "set_bonus":
        for i, (ox, oy) in enumerate([(-0.24, -0.20), (0.24, -0.20), (-0.24, 0.26), (0.24, 0.26)]):
            sh = intersect(sd_box(x, y, ox, oy - 0.04, 0.20, 0.20, 0.06), (np.abs(x - ox) * 0.95 + (y - oy) - 0.22))
            c.metal(sh, gold if i % 3 == 0 else {"hi": hx("#DDF6FF"), "mid": hx("#4BB4F5"), "lo": hx("#174A86")}, outline=INK, ow=0.04)
    elif name == "power":
        b = union(sd_tri(x, y, (0.16, -0.82), (-0.50, 0.10), (0.04, 0.10)), sd_tri(x, y, (-0.16, 0.82), (0.50, -0.10), (-0.04, -0.10)))
        c.glow(b, GOLD, 0.12, 0.6, under=True)
        c.metal(b, gold, outline="#4A300A", ow=0.05)
    elif name in ("stat_up", "stat_down"):
        col = "#4ADE80" if name == "stat_up" else "#F87171"
        tri = sd_tri(x, y, (-0.70, 0.30), (0.70, 0.30), (0, -0.62))
        if name == "stat_down":
            tri = sd_tri(x, y, (-0.70, -0.30), (0.70, -0.30), (0, 0.62))
        c.fill(tri, col, outline=INK, ow=0.06)
    elif name == "filter_all":
        for ox in (-0.32, 0.32):
            for oy in (-0.32, 0.32):
                c.metal(sd_box(x, y, ox, oy, 0.24, 0.24, 0.07), gold, outline=INK, ow=0.04)
    elif name == "filter_weapon":
        xx, yy = rot(x, y, -45)
        sw = union(sd_box(xx, yy, 0, -0.20, 0.10, 0.48, 0.02), sd_tri(xx, yy, (-0.10, -0.66), (0.10, -0.66), (0, -0.84)))
        c.metal(sw, {"hi": hx("#F8FBFF"), "mid": hx("#BCC8DA"), "lo": hx("#4E5C74")}, outline=INK, ow=0.045)
        c.metal(union(sd_box(xx, yy, 0, 0.30, 0.34, 0.06, 0.03), sd_box(xx, yy, 0, 0.52, 0.06, 0.18, 0.03)), gold, outline=INK, ow=0.04)
    elif name == "filter_armor":
        t = union(torso(x * 1.1, y * 1.1), sd_ellipse(x, y, -0.42, -0.32, 0.22, 0.18), sd_ellipse(x, y, 0.42, -0.32, 0.22, 0.18))
        c.metal(t, {"hi": hx("#DDF6FF"), "mid": hx("#4BB4F5"), "lo": hx("#174A86")}, outline=INK, ow=0.045)
        c.metal(sd_box(x, y, 0, 0.36, 0.30, 0.06, 0.02), gold, outline=None)
    elif name == "filter_accessory":
        c.metal(np.abs(sd_ellipse(x, y, 0, 0.16, 0.50, 0.44)) - 0.09, gold, outline=INK, ow=0.04)
        c.gem(0, -0.40, 0.20, "#C084FC", "diamond")
    elif name == "filter_material":
        sh = union(sd_poly(x, y, [(-0.14, 0.62), (-0.40, -0.10), (-0.10, -0.70), (0.16, -0.10), (0.08, 0.62)]),
                   sd_poly(x, y, [(0.06, 0.62), (0.24, -0.06), (0.54, -0.34), (0.56, 0.14), (0.40, 0.62)]))
        c.metal(sh, {"hi": hx("#E8FBFF"), "mid": hx("#58C4F2"), "lo": hx("#16437F")}, outline=INK, ow=0.045)
    elif name == "filter_consumable":
        body = union(sd_circle(x, y, 0, 0.22, 0.48), sd_box(x, y, 0, -0.34, 0.15, 0.22, 0.04))
        c.fill(body, "#CFE6F7", outline=INK, ow=0.05, alpha=0.7)
        c.metal(intersect(sd_circle(x, y, 0, 0.22, 0.42), -(y - 0.08)), {"hi": hx("#FFB0BB"), "mid": hx("#E84A5F"), "lo": hx("#6E0F1E")}, outline=None)
        c.cloth(sd_box(x, y, 0, -0.60, 0.18, 0.09, 0.03), "#8A5A2C")
    elif name == "sort":
        for i, w in enumerate((0.70, 0.50, 0.30)):
            c.metal(sd_box(x, y, -0.70 + w, -0.46 + i * 0.46, w, 0.12, 0.06), gold, outline=INK, ow=0.04)
    elif name == "job_match":
        sh = intersect(sd_box(x, y, 0, -0.10, 0.66, 0.66, 0.18), (np.abs(x) * 0.95 + y - 0.66))
        c.metal(sh, {"hi": hx("#DDF6FF"), "mid": hx("#4BB4F5"), "lo": hx("#174A86")}, outline=INK, ow=0.05)
        ck = union(sd_seg(x, y, -0.30, -0.06, -0.08, 0.18, 0.09), sd_seg(x, y, -0.08, 0.18, 0.34, -0.30, 0.09))
        c.fill(ck, GOLD_HI, outline="#4A300A", ow=0.04)
    elif name == "stone_chip":
        return render_item("starlight_stone")
    c.frame = None
    return c.to_rgba()


UI_GLYPHS = ["coin", "lock", "set_bonus", "power", "stat_up", "stat_down", "filter_all", "filter_weapon",
             "filter_armor", "filter_accessory", "filter_material", "filter_consumable", "sort", "job_match"]
SLOTS = ["weapon", "offhand", "head", "body", "pants", "hands", "accessory_1", "accessory_2"]


# ----------------------------------------------------------------------------- .tres io
def parse_tres(path):
    with open(path, "r", encoding="utf-8") as f:
        txt = f.read()

    def g(key, default=""):
        m = re.search(r'^%s = "(.*)"$' % key, txt, re.M)
        return m.group(1) if m else default

    def gi(key, default=0):
        m = re.search(r'^%s = (-?\d+)' % key, txt, re.M)
        return int(m.group(1)) if m else default

    tint = None
    m = re.search(r'^armor_tint = Color\(([^)]*)\)', txt, re.M)
    if m:
        r, gg, b = [float(v) for v in m.group(1).split(",")[:3]]
        tint = np.array([r, gg, b], dtype=np.float32)
    jobs = re.search(r'allowed_base_jobs = Array\[String\]\(\[(.*?)\]\)', txt)
    job = "all"
    if jobs:
        js = re.findall(r'"(\w+)"', jobs.group(1))
        if js:
            job = js[0]
    return txt, {
        "id": g("id"), "display_name": g("display_name"), "slot": g("slot", "weapon"), "rarity": g("rarity", "common"),
        "tier_index": gi("tier_index", 1), "mesh_path": g("mesh_path"), "tint": tint, "job": job,
    }


def set_tres_field(txt, key, value_literal, after_keys):
    line = "%s = %s" % (key, value_literal)
    if re.search(r'^%s = .*$' % key, txt, re.M):
        return re.sub(r'^%s = .*$' % key, line.replace("\\", "\\\\"), txt, count=1, flags=re.M)
    for ak in after_keys:
        m = re.search(r'^%s = .*$' % ak, txt, re.M)
        if m:
            return txt[:m.end()] + "\n" + line + txt[m.end():]
    return txt.rstrip("\n") + "\n" + line + "\n"


def write_if_changed(path, txt):
    with open(path, "r", encoding="utf-8") as f:
        old = f.read()
    if old != txt:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)


# ----------------------------------------------------------------------------- contact sheet
def compose(tiles, cols, tile=128, pad=12, bg=(9, 16, 34)):
    rows = (len(tiles) + cols - 1) // cols
    W_ = cols * (tile + pad) + pad
    H_ = rows * (tile + pad) + pad
    sheet = np.zeros((H_, W_, 4), dtype=np.uint8)
    sheet[..., 0], sheet[..., 1], sheet[..., 2], sheet[..., 3] = bg[0], bg[1], bg[2], 255
    for i, t in enumerate(tiles):
        if t is None:
            continue
        r, cc = divmod(i, cols)
        y0, x0 = pad + r * (tile + pad), pad + cc * (tile + pad)
        if t.shape[0] != tile:
            f = tile // t.shape[0]
            t = np.repeat(np.repeat(t, f, axis=0), f, axis=1) if f >= 1 else t
        a = t[..., 3:4].astype(np.float32) / 255.0
        region = sheet[y0:y0 + tile, x0:x0 + tile, :3].astype(np.float32)
        sheet[y0:y0 + tile, x0:x0 + tile, :3] = np.clip(region * (1 - a) + t[..., :3].astype(np.float32) * a, 0, 255).astype(np.uint8)
    return sheet


def vstack(sheets, gap=18, bg=(5, 10, 22)):
    W_ = max(s.shape[1] for s in sheets)
    H_ = sum(s.shape[0] for s in sheets) + gap * (len(sheets) - 1)
    out = np.zeros((H_, W_, 4), dtype=np.uint8)
    out[..., 0], out[..., 1], out[..., 2], out[..., 3] = bg[0], bg[1], bg[2], 255
    y = 0
    for s in sheets:
        out[y:y + s.shape[0], :s.shape[1]] = s
        y += s.shape[0] + gap
    return out


def main():
    gear_paths = []
    for root, _dirs, files in os.walk(DATA_EQ):
        for fn in sorted(files):
            if fn.endswith(".tres"):
                gear_paths.append(os.path.join(root, fn))
    gear_paths.sort()

    samples = {}
    kinds = {}
    for p in gear_paths:
        txt, eq = parse_tres(p)
        img = render_gear(eq)
        write_png(os.path.join(GEAR_DIR, eq["id"] + ".png"), img)
        kinds.setdefault(eq["_kind"], []).append(eq["id"])
        samples.setdefault(eq["_kind"], img)
        txt = set_tres_field(txt, "icon_path", '"res://assets/ui/icons/gear/%s.png"' % eq["id"], ["mesh_path"])
        write_if_changed(p, txt)
    print("GEAR ICONS:", len(gear_paths), "kinds:", {k: len(v) for k, v in sorted(kinds.items())})

    item_imgs = []
    item_ids = []
    for fn in sorted(os.listdir(DATA_ITEMS)):
        if not fn.endswith(".tres"):
            continue
        p = os.path.join(DATA_ITEMS, fn)
        with open(p, "r", encoding="utf-8") as f:
            txt = f.read()
        iid = re.search(r'^id = "(.*)"$', txt, re.M).group(1)
        img = render_item(iid)
        write_png(os.path.join(ITEM_DIR, iid + ".png"), img)
        item_imgs.append(img)
        item_ids.append(iid)
        txt = set_tres_field(txt, "icon_path", '"res://assets/ui/icons/items/%s.png"' % iid, ["model_path", "description"])
        txt = set_tres_field(txt, "rarity", '"%s"' % ITEM_RARITY.get(iid, "common"), ["icon_path"])
        write_if_changed(p, txt)
    mp_img = render_item("potion_mp")
    write_png(os.path.join(ITEM_DIR, "potion_mp.png"), mp_img)
    print("ITEM ICONS:", len(item_ids), "+ potion_mp reserve")

    slot_imgs = []
    for s in SLOTS:
        img = render_slot(s)
        write_png(os.path.join(SLOT_DIR, s + ".png"), img)
        slot_imgs.append(img)
    ui_imgs = []
    for n in UI_GLYPHS:
        img = render_ui(n)
        write_png(os.path.join(UI_DIR, n + ".png"), img)
        ui_imgs.append(img)
    print("SLOT ICONS:", len(slot_imgs), "UI GLYPHS:", len(ui_imgs))

    # Contact sheet: (1) one sample per gear kind, (2) 21-tier ladder of the sword, (3) 21-tier plate helm,
    # (4) items, (5) slot silhouettes + UI glyphs
    kind_tiles = [samples[k] for k in sorted(samples)]
    ladder = []
    ladder_helm = []
    rar_for_tier = ["common"] * 4 + ["uncommon"] * 4 + ["rare"] * 8 + ["epic"] * 1 + ["epic"] * 1 + ["legendary"] * 3
    for t in range(1, 22):
        rr = rar_for_tier[t - 1] if t - 1 < len(rar_for_tier) else "legendary"
        ladder.append(render_gear({"id": "x", "display_name": "Sample Blade", "slot": "weapon", "rarity": rr, "tier_index": t,
                                   "mesh_path": "sword_a", "tint": None, "job": "fighter"}))
        ladder_helm.append(render_gear({"id": "x", "display_name": "Sample Helm", "slot": "head", "rarity": rr, "tier_index": t,
                                        "mesh_path": "", "tint": np.array([0.7, 0.2, 0.25], dtype=np.float32), "job": "fighter"}))
    sheet = vstack([
        compose(kind_tiles, 11),
        compose(ladder, 11),
        compose(ladder_helm, 11),
        compose(item_imgs + [mp_img], 11),
        compose(slot_imgs + ui_imgs, 11, bg=(30, 44, 74)),
    ])
    out = os.path.join(SHEET_DIR, "item_icons_contact_sheet.png")
    write_png(out, sheet)
    print("CONTACT SHEET:", out, sheet.shape)


if __name__ == "__main__":
    main()
