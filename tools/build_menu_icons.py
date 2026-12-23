r"""
build_menu_icons.py — Generates 24 crisp 64x64 (2x supersampled 128x128 -> 64x64)
Fantasy RPG Medallion Menu Icons (assets/ui/icons/menu_<id>.png) matching the
Starlight Royal Crest — Celestial Enamel & Gold Filigree visual language, plus
6 glossy 28x28 hair color crystal orbs (assets/ui/icons/orb_<id>.png) and a
visual inspection contact sheet.
"""
import math
import os
import struct
import zlib
import numpy as np

PROJECT_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
OUT_DIR = os.path.join(PROJECT_DIR, "assets", "ui", "icons")
SHEET_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_menu_icons_24.png"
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


def sd_circle(x, y, cx, cy, r):
    return np.sqrt((x - cx) ** 2 + (y - cy) ** 2) - r


def sd_round_box(x, y, bx, by, r):
    qx = np.abs(x) - bx + r
    qy = np.abs(y) - by + r
    return np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2) + np.minimum(np.maximum(qx, qy), 0.0) - r


def sd_segment(x, y, ax, ay, bx, by, r=0.0):
    pax, pay = x - ax, y - ay
    bax, bay = bx - ax, by - ay
    h = np.clip((pax * bax + pay * bay) / max(1e-6, bax * bax + bay * bay), 0.0, 1.0)
    return np.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2) - r


def sd_triangle(x, y, p0, p1, p2):
    def edge(ax, ay, bx, by):
        ex, ey = bx - ax, by - ay
        wx, wy = x - ax, y - ay
        t = np.clip((wx * ex + wy * ey) / max(1e-6, ex * ex + ey * ey), 0.0, 1.0)
        dx, dy = wx - ex * t, wy - ey * t
        return dx * dx + dy * dy, ex * wy - ey * wx

    d0, s0 = edge(p0[0], p0[1], p1[0], p1[1])
    d1, s1 = edge(p1[0], p1[1], p2[0], p2[1])
    d2, s2 = edge(p2[0], p2[1], p0[0], p0[1])
    d = np.sqrt(np.minimum(np.minimum(d0, d1), d2))
    inside = ((s0 >= 0) & (s1 >= 0) & (s2 >= 0)) | ((s0 <= 0) & (s1 <= 0) & (s2 <= 0))
    return np.where(inside, -d, d)


def sd_star4(x, y, cx, cy, r, sharpness=0.34):
    px, py = np.abs(x - cx), np.abs(y - cy)
    # 4-point diamond star
    d1 = (px + py * sharpness) - r * sharpness
    d2 = (py + px * sharpness) - r * sharpness
    return np.minimum(np.maximum(px + py * 0.25, py + px * 0.25) - r * 0.42,
                      np.maximum(px + py * 2.4, py + px * 0.28) - r * 0.85)


def sd_diamond(x, y, cx, cy, rx, ry):
    return (np.abs(x - cx) / max(1e-4, rx) + np.abs(y - cy) / max(1e-4, ry) - 1.0) * min(rx, ry) * 0.7


def rot_xy(x, y, deg):
    rad = math.radians(deg)
    c, s = math.cos(rad), math.sin(rad)
    return x * c - y * s, x * s + y * c


class MedallionCanvas:
    def __init__(self, sz=128):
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

    def add_glow(self, sdf, col, radius=0.14, strength=0.45):
        g = np.exp(-np.maximum(0.0, sdf) / max(0.01, radius)) * strength
        self.rgb = np.clip(self.rgb + col[None, None, :] * g[..., None] * self.a[..., None], 0.0, 1.0)

    def fill(self, sdf, col, outline="#081226", ow=0.045, glow=None, gr=0.15, gs=0.42):
        aa = 2.2 / self.sz
        if glow is not None:
            self.add_glow(sdf, hex_rgb(glow), gr, gs)
        if outline is not None:
            om = np.clip((ow - sdf) / aa + 0.5, 0.0, 1.0)
            self.blend(om, hex_rgb(outline), 0.92)
        fm = np.clip((-sdf) / aa + 0.5, 0.0, 1.0)
        self.blend(fm, hex_rgb(col), 1.0)

    def frame(self, bg_top="#213E74", bg_bot="#0C1936", rim_col="#E4B859", rim_hi="#FFF0B8"):
        aa = 2.2 / self.sz
        sd_out = sd_round_box(self.x, self.y, 0.94, 0.94, 0.30)
        sd_rim = sd_round_box(self.x, self.y, 0.87, 0.87, 0.25)
        sd_in = sd_round_box(self.x, self.y, 0.77, 0.77, 0.20)
        inside = np.clip((-sd_out) / aa + 0.5, 0.0, 1.0)
        t = np.clip((self.y + 0.85) / 1.7, 0.0, 1.0)
        grad = hex_rgb(bg_top)[None, None, :] * (1.0 - t[..., None]) + hex_rgb(bg_bot)[None, None, :] * t[..., None]
        # Top curved glass enamel highlight
        gloss = np.clip((0.06 - self.y - 0.22 * self.x ** 2) * 2.2, 0.0, 1.0) * 0.16
        grad = np.clip(grad + gloss[..., None], 0.0, 1.0)
        self.rgb = grad * inside[..., None]
        self.a = inside

        # Dark outer shadow bevel
        ob = np.clip((-sd_out) / aa + 0.5, 0.0, 1.0) * np.clip((sd_rim) / aa + 0.5, 0.0, 1.0)
        self.blend(ob, hex_rgb("#081022"), 0.95)
        # Metallic bevelled gold filigree rim
        rm = np.clip((-sd_rim) / aa + 0.5, 0.0, 1.0) * np.clip((sd_in) / aa + 0.5, 0.0, 1.0)
        rim_t = np.clip((self.x + self.y + 1.2) / 2.4, 0.0, 1.0)
        rc = hex_rgb(rim_hi)[None, None, :] * (1.0 - rim_t[..., None]) + hex_rgb(rim_col)[None, None, :] * rim_t[..., None]
        inv = 1.0 - rm
        self.rgb = self.rgb * inv[..., None] + rc * rm[..., None]
        self.a = np.clip(self.a + rm * (1.0 - self.a), 0.0, 1.0)

    def to_rgba64(self):
        rgba = np.concatenate([np.clip(self.rgb, 0.0, 1.0), np.clip(self.a, 0.0, 1.0)[..., None]], axis=-1)
        # 2x2 box downsample 128 -> 64
        ds = rgba.reshape(64, 2, 64, 2, 4).mean(axis=(1, 3))
        return np.clip(ds * 255.0 + 0.5, 0, 255).astype(np.uint8)


def draw_icon(name):
    c = MedallionCanvas(128)
    x, y = c.x, c.y
    if name == "exit":
        c.frame("#3A2033", "#1A0F1B", "#D16B7E", "#FFC2CE")
    elif name in ("play", "store", "cosmetics", "bundle", "forge", "check"):
        c.frame("#234178", "#0E1D3E", "#E8BE5E", "#FFF3C2")
    else:
        c.frame("#1D396E", "#0C1834", "#D9B058", "#F9E3A2")

    GOLD = "#FFE082"
    GOLD_D = "#D49E35"
    CYAN = "#7CE3FF"
    WHITE = "#F5FAFF"
    ROSE = "#FFA3B5"

    if name == "play":
        tri = sd_triangle(x, y, (-0.28, -0.44), (0.48, 0.0), (-0.28, 0.44)) - 0.04
        c.fill(tri, GOLD, glow="#FFD56B", gs=0.52)
        c.fill(sd_triangle(x, y, (-0.18, -0.25), (0.26, 0.0), (-0.18, 0.25)), WHITE, outline=None)

    elif name == "new_game":
        # Sword diagonal + star spark
        blade = sd_segment(x, y, -0.34, 0.34, 0.38, -0.38, 0.085)
        guard = sd_segment(x, y, -0.34, -0.02, 0.02, 0.34, 0.065)
        hilt = sd_segment(x, y, -0.46, 0.46, -0.20, 0.20, 0.065)
        c.fill(blade, WHITE, glow=CYAN, gs=0.45)
        c.fill(guard, GOLD)
        c.fill(hilt, GOLD_D)
        st = sd_diamond(x, y, -0.32, -0.32, 0.22, 0.22)
        c.fill(st, GOLD, glow=GOLD, gs=0.5)

    elif name == "store":
        # Faceted Starlight Gem
        top = sd_triangle(x, y, (-0.46, -0.10), (0.46, -0.10), (0.0, -0.48))
        bot = sd_triangle(x, y, (-0.46, -0.10), (0.46, -0.10), (0.0, 0.52))
        gem = np.minimum(top, bot)
        c.fill(gem, CYAN, glow=CYAN, gs=0.55)
        facet = sd_triangle(x, y, (-0.22, -0.10), (0.22, -0.10), (0.0, 0.44))
        c.fill(facet, "#C8F5FF", outline="#2876A8", ow=0.02)
        c.fill(sd_triangle(x, y, (-0.22, -0.10), (0.22, -0.10), (0.0, -0.42)), WHITE, outline=None)

    elif name == "settings":
        # 8-tooth runic gear
        ang = np.arctan2(y, x)
        rad = np.sqrt(x * x + y * y)
        teeth = 0.46 + 0.11 * np.clip(np.cos(ang * 8.0) * 2.5, -1.0, 1.0)
        gear = np.maximum(rad - teeth, -(rad - 0.19))
        c.fill(gear, GOLD, glow=GOLD, gs=0.35)
        c.fill(sd_circle(x, y, 0, 0, 0.17), "#13264D", outline=GOLD_D, ow=0.03)

    elif name == "exit":
        # Door frame + exit arrow
        frame = np.maximum(sd_round_box(x + 0.16, y, 0.32, 0.46, 0.08),
                           -sd_round_box(x + 0.10, y, 0.22, 0.34, 0.04))
        c.fill(frame, ROSE, glow="#FF6B8A", gs=0.35)
        shaft = sd_segment(x, y, -0.05, 0.0, 0.38, 0.0, 0.07)
        head = sd_triangle(x, y, (0.22, -0.24), (0.52, 0.0), (0.22, 0.24))
        c.fill(np.minimum(shaft, head), WHITE, glow=ROSE, gs=0.4)

    elif name == "save":
        # Crystal Save Rune Disk
        body = sd_round_box(x, y, 0.45, 0.46, 0.09)
        c.fill(body, CYAN, glow=CYAN, gs=0.38)
        top_slot = sd_round_box(x, y + 0.24, 0.24, 0.16, 0.04)
        c.fill(top_slot, WHITE, outline="#1C4E78", ow=0.025)
        bot_lbl = sd_round_box(x, y - 0.22, 0.28, 0.18, 0.05)
        c.fill(bot_lbl, "#132952", outline=GOLD, ow=0.025)
        c.fill(sd_diamond(x, y, 0.0, 0.22, 0.12, 0.12), GOLD, outline=None)

    elif name == "menu":
        # 3 Ornate Crest Bars
        for yy in (-0.30, 0.0, 0.30):
            bar = sd_segment(x, y, -0.34, yy, 0.42, yy, 0.07)
            c.fill(bar, GOLD, glow=GOLD, gs=0.25)
            c.fill(sd_diamond(x, y, -0.44, yy, 0.09, 0.09), CYAN, outline=None)

    elif name == "character":
        # Knight Kite Shield + Star Crest
        sh = np.maximum(sd_round_box(x, y + 0.06, 0.42, 0.42, 0.14), (np.abs(x) * 1.05 + y - 0.56))
        c.fill(sh, GOLD, glow=GOLD, gs=0.38)
        sh_in = np.maximum(sd_round_box(x, y + 0.06, 0.31, 0.31, 0.10), (np.abs(x) * 1.05 + y - 0.44))
        c.fill(sh_in, "#285AA8", outline="#102247", ow=0.025)
        cross = np.minimum(sd_segment(x, y, 0, -0.26, 0, 0.26, 0.055), sd_segment(x, y, -0.20, -0.04, 0.20, -0.04, 0.055))
        c.fill(cross, WHITE, outline=None)

    elif name == "bag":
        # Adventurer Satchel with Gold Clasp
        handle = np.maximum(sd_circle(x, y, 0.0, -0.32, 0.24), -sd_circle(x, y, 0.0, -0.32, 0.14))
        handle = np.maximum(handle, y + 0.26)
        c.fill(handle, GOLD)
        body = sd_round_box(x, y - 0.10, 0.44, 0.36, 0.14)
        c.fill(body, "#D9A44C", glow=GOLD, gs=0.3)
        flap = sd_round_box(x, y + 0.06, 0.44, 0.18, 0.10)
        c.fill(flap, GOLD, outline="#593B0E", ow=0.03)
        clasp = sd_round_box(x, y - 0.08, 0.11, 0.12, 0.04)
        c.fill(clasp, CYAN, outline="#0D2142", ow=0.03)

    elif name == "quest":
        # Wax-Sealed Parchment Scroll
        paper = sd_round_box(x, y, 0.36, 0.48, 0.08)
        c.fill(paper, "#FFF2CE", glow=GOLD, gs=0.35)
        for yy in (-0.24, -0.06, 0.12):
            c.fill(sd_segment(x, y, -0.20, yy, 0.20, yy, 0.032), "#6E5228", outline=None)
        seal = sd_circle(x, y, 0.20, 0.28, 0.15)
        c.fill(seal, "#E6526A", outline=GOLD, ow=0.035)
        c.fill(sd_diamond(x, y, 0.20, 0.28, 0.07, 0.07), GOLD, outline=None)

    elif name == "pet":
        # Cute Winged Paw / Angel Wing Crest
        pad = sd_circle(x, y, 0.0, 0.18, 0.23)
        t1 = sd_circle(x, y, -0.27, -0.10, 0.11)
        t2 = sd_circle(x, y, -0.09, -0.25, 0.11)
        t3 = sd_circle(x, y, 0.09, -0.25, 0.11)
        t4 = sd_circle(x, y, 0.27, -0.10, 0.11)
        paw = np.minimum(pad, np.minimum(np.minimum(t1, t2), np.minimum(t3, t4)))
        c.fill(paw, CYAN, glow=CYAN, gs=0.45)
        c.fill(sd_circle(x, y, 0.0, 0.18, 0.11), WHITE, outline=None)

    elif name == "forge":
        # Blacksmith Hammer (perpendicular T-head!) + Golden Sparks
        handle = sd_segment(x, y, -0.38, 0.42, 0.14, -0.10, 0.068)
        c.fill(handle, GOLD_D)
        hx, hy = rot_xy(x - 0.14, y + 0.14, -45)
        head = sd_round_box(hx, hy, 0.34, 0.16, 0.06)
        c.fill(head, "#DCE9FA", glow=GOLD, gs=0.45)
        for sx, sy in [(-0.34, -0.26), (-0.12, -0.44), (0.38, 0.28)]:
            c.fill(sd_diamond(x, y, sx, sy, 0.11, 0.11), GOLD, glow=GOLD, gs=0.45, outline=None)

    elif name == "skill":
        # Radiant Lightning Bolt
        b1 = sd_triangle(x, y, (0.14, -0.52), (-0.34, 0.06), (0.04, 0.06))
        b2 = sd_triangle(x, y, (-0.14, 0.52), (0.34, -0.06), (-0.04, -0.06))
        bolt = np.minimum(b1, b2)
        c.fill(bolt, CYAN, glow=CYAN, gs=0.58)
        c.fill(bolt + 0.045, WHITE, outline=None)

    elif name == "audio":
        # Speaker Horn + 2 Sound Waves
        box = sd_round_box(x + 0.28, y, 0.14, 0.18, 0.04)
        cone = sd_triangle(x, y, (-0.28, 0.0), (0.08, -0.38), (0.08, 0.38))
        c.fill(np.minimum(box, cone), GOLD, glow=GOLD, gs=0.35)
        r = np.sqrt((x - 0.06) ** 2 + y ** 2)
        a = np.abs(np.arctan2(y, x - 0.06))
        w1 = np.maximum(np.abs(r - 0.22) - 0.045, a - 0.95)
        w2 = np.maximum(np.abs(r - 0.39) - 0.045, a - 0.95)
        c.fill(np.minimum(w1, w2), CYAN, glow=CYAN, gs=0.35, outline=None)

    elif name == "graphics":
        # Crystal Display Monitor + Glowing Sun/Star
        mon = sd_round_box(x, y + 0.08, 0.48, 0.34, 0.08)
        scr = sd_round_box(x, y + 0.08, 0.37, 0.24, 0.04)
        stand = np.minimum(sd_segment(x, y, 0, 0.26, 0, 0.44, 0.06), sd_segment(x, y, -0.22, 0.44, 0.22, 0.44, 0.055))
        c.fill(np.minimum(mon, stand), GOLD)
        c.fill(scr, "#1A4585", outline="#0B1936", ow=0.02)
        c.fill(sd_diamond(x, y, 0.0, -0.08, 0.16, 0.16), CYAN, glow=CYAN, gs=0.5, outline=None)

    elif name == "controls":
        # Classic Gamepad
        left = sd_circle(x, y, -0.26, 0.06, 0.24)
        right = sd_circle(x, y, 0.26, 0.06, 0.24)
        mid = sd_round_box(x, y + 0.02, 0.30, 0.20, 0.08)
        pad = np.minimum(mid, np.minimum(left, right))
        c.fill(pad, "#D5E6FA", glow=CYAN, gs=0.32)
        dp = np.minimum(sd_segment(x, y, -0.34, 0.04, -0.16, 0.04, 0.04), sd_segment(x, y, -0.25, -0.05, -0.25, 0.13, 0.04))
        c.fill(dp, "#14274E", outline=None)
        c.fill(sd_circle(x, y, 0.20, 0.08, 0.055), GOLD_D, outline=None)
        c.fill(sd_circle(x, y, 0.33, -0.02, 0.055), "#2678C4", outline=None)

    elif name == "cosmetics":
        # 3-Peak Royal Crown
        base = sd_round_box(x, y - 0.24, 0.44, 0.13, 0.05)
        p1 = sd_triangle(x, y, (-0.44, 0.18), (-0.48, -0.28), (-0.12, 0.18))
        p2 = sd_triangle(x, y, (-0.22, 0.18), (0.0, -0.40), (0.22, 0.18))
        p3 = sd_triangle(x, y, (0.12, 0.18), (0.48, -0.28), (0.44, 0.18))
        crown = np.minimum(base, np.minimum(p1, np.minimum(p2, p3)))
        c.fill(crown, GOLD, glow=GOLD, gs=0.48)
        c.fill(sd_diamond(x, y, 0.0, 0.18, 0.09, 0.09), CYAN, outline=None)

    elif name == "bundle":
        # Treasure Chest
        chest = sd_round_box(x, y - 0.05, 0.46, 0.36, 0.10)
        c.fill(chest, "#C88A38", glow=GOLD, gs=0.35)
        lid = sd_round_box(x, y + 0.12, 0.47, 0.16, 0.08)
        c.fill(lid, GOLD, outline="#59370B", ow=0.03)
        strap = np.minimum(sd_segment(x, y, -0.24, -0.28, -0.24, 0.36, 0.045), sd_segment(x, y, 0.24, -0.28, 0.24, 0.36, 0.045))
        c.fill(strap, "#FFE99E", outline=None)
        lock = sd_round_box(x, y + 0.02, 0.11, 0.12, 0.04)
        c.fill(lock, CYAN, outline="#0A1B38", ow=0.03)

    elif name == "dice":
        dx, dy = rot_xy(x, y, 12)
        die = sd_round_box(dx, dy, 0.40, 0.40, 0.12)
        c.fill(die, "#FFF7E2", glow=GOLD, gs=0.35)
        for px, py in [(-0.18, -0.18), (0.18, -0.18), (0.0, 0.0), (-0.18, 0.18), (0.18, 0.18)]:
            c.fill(sd_circle(dx, dy, px, py, 0.065), "#152952", outline=None)

    elif name == "zoom":
        # Magnifying Crystal
        handle = sd_segment(x, y, 0.14, 0.14, 0.46, 0.46, 0.08)
        c.fill(handle, GOLD)
        ring = np.maximum(sd_circle(x, y, -0.10, -0.10, 0.35), -sd_circle(x, y, -0.10, -0.10, 0.24))
        c.fill(sd_circle(x, y, -0.10, -0.10, 0.25), "#2467A8", outline=None)
        c.fill(ring, GOLD, glow=CYAN, gs=0.38)
        c.fill(sd_circle(x, y, -0.19, -0.19, 0.08), WHITE, outline=None)

    elif name == "sword":
        blade = sd_segment(x, y, 0.0, -0.46, 0.0, 0.16, 0.08)
        tip = sd_triangle(x, y, (-0.09, -0.34), (0.09, -0.34), (0.0, -0.56))
        guard = sd_segment(x, y, -0.28, 0.16, 0.28, 0.16, 0.06)
        hilt = sd_segment(x, y, 0.0, 0.16, 0.0, 0.46, 0.06)
        c.fill(np.minimum(blade, tip), WHITE, glow=GOLD, gs=0.45)
        c.fill(guard, GOLD)
        c.fill(hilt, GOLD_D)

    elif name == "dagger":
        blade = sd_triangle(x, y, (-0.22, 0.02), (0.02, -0.22), (0.48, -0.48))
        guard = sd_segment(x, y, -0.28, -0.10, 0.10, 0.28, 0.062)
        hilt = sd_segment(x, y, -0.42, 0.42, -0.08, 0.08, 0.065)
        c.fill(blade, CYAN, glow=CYAN, gs=0.48)
        c.fill(guard, GOLD)
        c.fill(hilt, GOLD_D)

    elif name == "staff":
        shaft = sd_segment(x, y, -0.36, 0.44, 0.22, -0.14, 0.06)
        c.fill(shaft, GOLD_D)
        orb = sd_circle(x, y, 0.24, -0.24, 0.21)
        c.fill(orb, CYAN, glow=CYAN, gs=0.62)
        c.fill(sd_circle(x, y, 0.18, -0.30, 0.08), WHITE, outline=None)

    elif name == "check":
        c1 = sd_segment(x, y, -0.36, 0.04, -0.08, 0.32, 0.095)
        c2 = sd_segment(x, y, -0.08, 0.32, 0.40, -0.28, 0.095)
        c.fill(np.minimum(c1, c2), GOLD, glow=GOLD, gs=0.52)
        c.fill(np.minimum(c1, c2) + 0.04, WHITE, outline=None)

    return c.to_rgba64()


def draw_orb(hex_color):
    sz = 56
    lin = np.linspace(-1.0, 1.0, sz, dtype=np.float32)
    x, y = np.meshgrid(lin, lin)
    r = np.sqrt(x * x + y * y)
    aa = 2.2 / sz
    inside = np.clip((0.92 - r) / aa + 0.5, 0.0, 1.0)
    rim = np.clip((0.92 - r) / aa + 0.5, 0.0, 1.0) * np.clip((r - 0.76) / aa + 0.5, 0.0, 1.0)
    base = hex_rgb(hex_color)
    # 3D sphere lighting shading
    z = np.sqrt(np.clip(0.76 ** 2 - r ** 2, 0.0, 1.0)) / 0.76
    shade = 0.55 + 0.55 * z
    spec = np.exp(-((x + 0.24) ** 2 + (y + 0.26) ** 2) / 0.055) * 0.75
    rgb = np.clip(base[None, None, :] * shade[..., None] + spec[..., None], 0.0, 1.0)
    gold = hex_rgb("#F2CB6B")
    rgb = rgb * (1.0 - rim[..., None]) + gold[None, None, :] * rim[..., None]
    rgba = np.concatenate([rgb, inside[..., None]], axis=-1)
    ds = rgba.reshape(28, 2, 28, 2, 4).mean(axis=(1, 3))
    return np.clip(ds * 255.0 + 0.5, 0, 255).astype(np.uint8)


ICONS = [
    "play", "new_game", "store", "settings", "exit", "save",
    "menu", "character", "bag", "quest", "pet", "forge",
    "skill", "audio", "graphics", "controls", "cosmetics", "bundle",
    "dice", "zoom", "sword", "dagger", "staff", "check",
]

ORBS = {
    "default": "#5B463D",
    "blue": "#4BB4F5",
    "white": "#EEF4FF",
    "gold": "#F0CC59",
    "pink": "#F596B6",
    "purple": "#A372F2",
}


def main():
    imgs = []
    for name in ICONS:
        arr = draw_icon(name)
        write_png(os.path.join(OUT_DIR, f"menu_{name}.png"), arr)
        imgs.append(arr)

    for oname, ohex in ORBS.items():
        write_png(os.path.join(OUT_DIR, f"orb_{oname}.png"), draw_orb(ohex))

    # Build 6x4 contact sheet (scaled 2x -> 128px per tile so inspection is crystal clear!)
    cols, rows, pad, tile = 6, 4, 16, 128
    W = cols * (tile + pad) + pad
    H = rows * (tile + pad) + pad
    sheet = np.zeros((H, W, 4), dtype=np.uint8)
    sheet[:, :, 0] = 10
    sheet[:, :, 1] = 18
    sheet[:, :, 2] = 38
    sheet[:, :, 3] = 255
    for idx, arr in enumerate(imgs):
        up = np.repeat(np.repeat(arr, 2, axis=0), 2, axis=1)
        r, c_i = divmod(idx, cols)
        y0 = pad + r * (tile + pad)
        x0 = pad + c_i * (tile + pad)
        alpha = up[:, :, 3:4].astype(np.float32) / 255.0
        bg = sheet[y0:y0 + tile, x0:x0 + tile, :3].astype(np.float32)
        fg = up[:, :, :3].astype(np.float32)
        sheet[y0:y0 + tile, x0:x0 + tile, :3] = np.clip(bg * (1.0 - alpha) + fg * alpha, 0, 255).astype(np.uint8)

    write_png(SHEET_PNG, sheet)
    print(f"GENERATED {len(ICONS)} menu icons + {len(ORBS)} hair orbs -> {OUT_DIR}")
    print(f"CONTACT SHEET: {SHEET_PNG}")


if __name__ == "__main__":
    main()
