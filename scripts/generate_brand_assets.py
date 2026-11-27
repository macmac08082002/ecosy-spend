"""Generate official Ecosy Spend brand icons & store graphics (Apple Wallet x Linear aesthetic).

Produces:
- assets/branding/app_icon_1024.png (1024x1024 RGB, zero alpha — Apple App Store)
- assets/branding/play_icon_512.png (512x512 RGB — Google Play Store)
- assets/branding/play_feature_graphic_1024x500.png (1024x500 RGB — Google Play Feature Graphic)
- android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png (48..192)
- android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_foreground.png (108..432 RGBA)
- android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_monochrome.png (108..432 RGBA)
- ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png (all sizes from Contents.json, RGB zero alpha)
- web/favicon.png & web/icons/Icon-*.png
"""

from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BRANDING_DIR = ROOT / "assets" / "branding"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_APPICON = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
WEB_DIR = ROOT / "web"

# Ecosy Studio Brand Palette
TEAL_TOP = (19, 134, 125)       # #13867D luminous forest teal
TEAL_MID = (15, 118, 110)       # #0F766E Deep Forest Teal (primary brand)
TEAL_BOT = (8, 74, 70)          # #084A46 deep architectural teal
OBSIDIAN = (11, 13, 16)         # #0B0D10 Obsidian Ink
OBSIDIAN_CARD = (20, 23, 29)    # #14171D Surface Dark
OBSIDIAN_SUBTLE = (28, 32, 41)  # #1C2029 Surface Subtle Dark
BORDER_DARK = (38, 43, 54)      # #262B36 Hairline Dark
WARM_PAPER = (248, 247, 244)    # #F8F7F4 Warm Paper
WARM_PAPER_SHADE = (232, 229, 221)
MINT_TEAL = (45, 212, 191)      # #2DD4BF Crisp Mint Teal
MINT_SOFT = (18, 56, 53)        # Soft teal surface
AMBER_BG = (42, 34, 16)
AMBER_FG = (251, 191, 36)
TEXT_LIGHT = (244, 245, 247)    # #F4F5F7
TEXT_MUTED = (154, 163, 178)    # #9AA3B2


def lerp(a: float, b: float, t: float) -> int:
    return int(round(a + (b - a) * t))


def make_teal_background(size: int) -> Image.Image:
    """Create a rich, clean architectural Deep Forest Teal diagonal gradient."""
    # Render at lower resolution then smoothly upscale for crisp banding-free gradient
    g_size = min(size, 512)
    img = Image.new("RGB", (g_size, g_size), TEAL_MID)
    px = img.load()
    for y in range(g_size):
        fy = y / (g_size - 1)
        for x in range(g_size):
            fx = x / (g_size - 1)
            # Subtle diagonal depth + gentle radial top-left illumination
            t = min(1.0, max(0.0, 0.58 * fy + 0.42 * fx))
            dx = fx - 0.25
            dy = fy - 0.18
            glow = max(0.0, 1.0 - math.hypot(dx, dy) * 1.15) * 0.18
            if t < 0.5:
                k = t / 0.5
                r = lerp(TEAL_TOP[0], TEAL_MID[0], k)
                g = lerp(TEAL_TOP[1], TEAL_MID[1], k)
                b = lerp(TEAL_TOP[2], TEAL_MID[2], k)
            else:
                k = (t - 0.5) / 0.5
                r = lerp(TEAL_MID[0], TEAL_BOT[0], k)
                g = lerp(TEAL_MID[1], TEAL_BOT[1], k)
                b = lerp(TEAL_MID[2], TEAL_BOT[2], k)
            r = min(255, int(r + glow * 32))
            g = min(255, int(g + glow * 44))
            b = min(255, int(b + glow * 40))
            px[x, y] = (r, g, b)
    if g_size != size:
        img = img.resize((size, size), Image.Resampling.BICUBIC)
    return img


def draw_emblem_layer(size: int, scale_factor: float = 1.0, monochrome: bool = False) -> Image.Image:
    """Draw the geometric Wallet Folio + Architectural 'E' Ledger Monogram on transparent RGBA.

    Designed at high resolution (e.g. 2048px) and downsampled with LANCZOS for razor-sharp edges.
    `scale_factor`:
      - 1.00 for full-bleed iOS/Play/legacy icon (occupies ~64% of canvas, optical balance)
      - 0.78 for Android Adaptive Icon foreground (strictly inside 66dp/108dp = 61% safe circle)
    """
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    cx = size / 2.0
    cy = size / 2.0
    u = size * 0.62 * scale_factor  # master bounding unit

    # Colors
    if monochrome:
        folio_color = (255, 255, 255, 255)
        peek_color = (255, 255, 255, 185)
        cutout_color = (0, 0, 0, 0)  # punched out via alpha mask below
        clasp_color = (255, 255, 255, 255)
    else:
        folio_color = (*WARM_PAPER, 255)
        peek_color = (*MINT_TEAL, 255)
        cutout_color = (*TEAL_BOT, 255)
        clasp_color = (*MINT_TEAL, 255)

    # Geometry of the Wallet/Ledger Folio
    card_w = u * 0.96
    card_h = u * 0.76
    card_left = cx - card_w / 2.0
    card_top = cy - card_h / 2.0 + u * 0.065
    card_right = card_left + card_w
    card_bottom = card_top + card_h
    card_r = u * 0.155

    # Soft grounding shadow under folio (only for full-color icon)
    if not monochrome:
        shadow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shadow_layer)
        sh_offset = u * 0.038
        sd.rounded_rectangle(
            [card_left + u * 0.01, card_top + sh_offset, card_right - u * 0.01, card_bottom + sh_offset],
            radius=card_r,
            fill=(4, 24, 23, 95),
        )
        shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=u * 0.048))
        layer.alpha_composite(shadow_layer)
        draw = ImageDraw.Draw(layer)

    # 1. Back Mint-Teal Card Peek (Apple Wallet layered precision cue)
    peek_inset_x = u * 0.085
    peek_h = u * 0.24
    peek_top = card_top - u * 0.13
    peek_r = u * 0.115
    draw.rounded_rectangle(
        [card_left + peek_inset_x, peek_top, card_right - peek_inset_x, peek_top + peek_h],
        radius=peek_r,
        fill=peek_color,
    )

    # Subtle separation line between peek card and main folio
    if not monochrome:
        draw.rounded_rectangle(
            [card_left + peek_inset_x, card_top - u * 0.022, card_right - peek_inset_x, card_top + u * 0.06],
            radius=u * 0.02,
            fill=(9, 84, 78, 70),
        )

    # 2. Main Warm Paper Ledger / Wallet Body (pure Swiss-precision rounded silhouette)
    draw.rounded_rectangle(
        [card_left, card_top, card_right, card_bottom],
        radius=card_r,
        fill=folio_color,
    )

    # 3. Architectural Monogram 'E' Ledger Bars inside the folio
    #    - Crisp vertical spine + 3 horizontal precision ledger bars
    #    - Clean right-side wallet clasp dot in Mint Teal (paired with middle bar)
    inner_left = card_left + card_w * 0.165
    inner_right = card_right - card_w * 0.165
    inner_top = card_top + card_h * 0.185
    inner_bottom = card_bottom - card_h * 0.185
    inner_h = inner_bottom - inner_top
    inner_w = inner_right - inner_left

    bar_h = inner_h * 0.215
    spine_w = inner_w * 0.21
    bar_r = bar_h * 0.32

    mid_y = (inner_top + inner_bottom) / 2.0 - bar_h / 2.0
    mid_bar_right = inner_left + inner_w * 0.72

    if monochrome:
        # Punch out the E monogram cleanly from the white folio
        mask = Image.new("L", (size, size), 255)
        md = ImageDraw.Draw(mask)
        # Vertical spine
        md.rounded_rectangle([inner_left, inner_top, inner_left + spine_w, inner_bottom], radius=bar_r, fill=0)
        # Top bar
        md.rounded_rectangle([inner_left, inner_top, inner_right, inner_top + bar_h], radius=bar_r, fill=0)
        # Middle bar
        md.rounded_rectangle([inner_left, mid_y, mid_bar_right, mid_y + bar_h], radius=bar_r, fill=0)
        # Bottom bar
        md.rounded_rectangle([inner_left, inner_bottom - bar_h, inner_right, inner_bottom], radius=bar_r, fill=0)
        # Right precision clasp dot
        dot_d = bar_h * 1.08
        dot_cx = inner_right - dot_d / 2.0
        dot_cy = (inner_top + inner_bottom) / 2.0
        md.ellipse([dot_cx - dot_d / 2.0, dot_cy - dot_d / 2.0, dot_cx + dot_d / 2.0, dot_cy + dot_d / 2.0], fill=0)

        r_ch, g_ch, b_ch, a_ch = layer.split()
        from PIL import ImageChops
        new_a = ImageChops.multiply(a_ch, mask)
        layer = Image.merge("RGBA", (r_ch, g_ch, b_ch, new_a))
    else:
        # Deep Obsidian-Teal geometric E monogram
        e_color = (*TEAL_BOT, 255)
        e_spine_accent = (*OBSIDIAN, 235)
        # Vertical spine
        draw.rounded_rectangle([inner_left, inner_top, inner_left + spine_w, inner_bottom], radius=bar_r, fill=e_color)
        # Top ledger bar
        draw.rounded_rectangle([inner_left, inner_top, inner_right, inner_top + bar_h], radius=bar_r, fill=e_color)
        # Middle ledger bar (recessed for architectural balance)
        draw.rounded_rectangle([inner_left, mid_y, mid_bar_right, mid_y + bar_h], radius=bar_r, fill=e_color)
        # Bottom ledger bar
        draw.rounded_rectangle([inner_left, inner_bottom - bar_h, inner_right, inner_bottom], radius=bar_r, fill=e_color)

        # Crisp Mint Teal circular wallet clasp / precision indicator dot aligned with middle bar
        dot_d = bar_h * 1.12
        dot_cx = inner_right - dot_d / 2.0
        dot_cy = (inner_top + inner_bottom) / 2.0
        draw.ellipse(
            [dot_cx - dot_d / 2.0, dot_cy - dot_d / 2.0, dot_cx + dot_d / 2.0, dot_cy + dot_d / 2.0],
            fill=clasp_color,
        )
        # Subtle inner dark micro-ring for optical jewel crispness
        ring_pad = dot_d * 0.28
        draw.ellipse(
            [dot_cx - dot_d / 2.0 + ring_pad, dot_cy - dot_d / 2.0 + ring_pad,
             dot_cx + dot_d / 2.0 - ring_pad, dot_cy + dot_d / 2.0 - ring_pad],
            fill=e_spine_accent,
        )

    return layer


def build_master_app_icon(target_size: int = 1024) -> Image.Image:
    """Render full-bleed square RGB icon at 2x supersampling."""
    hi = target_size * 2
    bg = make_teal_background(hi).convert("RGBA")
    emblem = draw_emblem_layer(hi, scale_factor=1.08, monochrome=False)
    bg.alpha_composite(emblem)
    out = bg.resize((target_size, target_size), Image.Resampling.LANCZOS)
    return out.convert("RGB")


def build_adaptive_foreground(target_size: int = 432, monochrome: bool = False) -> Image.Image:
    """Render Android Adaptive Icon foreground (strictly centered in 66dp/108dp safe zone)."""
    hi = max(1024, target_size * 2)
    emblem = draw_emblem_layer(hi, scale_factor=0.78, monochrome=monochrome)
    return emblem.resize((target_size, target_size), Image.Resampling.LANCZOS)


def load_font(name: str, size: int) -> ImageFont.FreeTypeFont:
    candidates = [
        Path(r"C:\Windows\Fonts") / name,
        Path(r"C:\Windows\Fonts\segoeuib.ttf"),
        Path(r"C:\Windows\Fonts\segoeui.ttf"),
        Path(r"C:\Windows\Fonts\arialbd.ttf"),
    ]
    for path in candidates:
        if path.exists():
            return ImageFont.truetype(str(path), size=size)
    return ImageFont.load_default()


def build_feature_graphic(icon_rgb: Image.Image) -> Image.Image:
    """Generate 1024x500 RGB Google Play Feature Graphic (Obsidian Ink x Deep Forest Teal)."""
    W, H = 2048, 1000  # 2x supersample -> crisp 1024x500
    canvas = Image.new("RGBA", (W, H), (*OBSIDIAN, 255))

    # Subtle ambient teal radial glow behind right-side preview card
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([W * 0.48, -H * 0.18, W * 1.12, H * 1.18], fill=(15, 118, 110, 72))
    gd.ellipse([W * 0.62, H * 0.12, W * 1.05, H * 0.92], fill=(45, 212, 191, 34))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=140))
    canvas.alpha_composite(glow)

    draw = ImageDraw.Draw(canvas)

    # Architectural ultra-subtle hairline grid
    grid_color = (255, 255, 255, 9)
    for gx in range(128, W, 128):
        draw.line([(gx, 0), (gx, H)], fill=grid_color, width=2)
    for gy in range(128, H, 128):
        draw.line([(0, gy), (W, gy)], fill=grid_color, width=2)

    # Top-left Brand Lockup: App Icon (rounded squircle) + "ECOSY STUDIO"
    pad_x = 124
    top_y = 112
    ico_sz = 124
    ico_small = icon_rgb.resize((ico_sz, ico_sz), Image.Resampling.LANCZOS).convert("RGBA")
    ico_mask = Image.new("L", (ico_sz, ico_sz), 0)
    ImageDraw.Draw(ico_mask).rounded_rectangle([0, 0, ico_sz, ico_sz], radius=28, fill=255)
    canvas.paste(ico_small, (pad_x, top_y), ico_mask)

    f_micro = load_font("seguisb.ttf", 28)
    f_hero = load_font("segoeuib.ttf", 116)
    f_sub = load_font("segoeui.ttf", 44)
    f_chip = load_font("seguisb.ttf", 28)
    f_card_micro = load_font("seguisb.ttf", 24)
    f_card_num = load_font("segoeuib.ttf", 72)
    f_card_body = load_font("segoeui.ttf", 28)
    f_card_bold = load_font("segoeuib.ttf", 30)

    draw.text((pad_x + ico_sz + 28, top_y + 20), "ECOSY STUDIO", font=f_micro, fill=(*MINT_TEAL, 255))
    draw.text((pad_x + ico_sz + 28, top_y + 60), "OFFLINE PERSONAL FINANCE", font=f_card_micro, fill=(*TEXT_MUTED, 255))

    # Main Title
    draw.text((pad_x, 294), "Ecosy Spend", font=f_hero, fill=(*TEXT_LIGHT, 255))

    # Core Value Prop (exact subtitle requested)
    draw.text((pad_x, 446), "3-Second Offline Ledger & Bill Radar", font=f_sub, fill=(203, 211, 223, 255))

    # Supporting crisp editorial line
    draw.text(
        (pad_x, 514),
        "Know your daily safe-to-spend. Catch free trials before they bill.",
        font=load_font("segoeui.ttf", 30),
        fill=(*TEXT_MUTED, 255),
    )

    # 3 Clean Feature Pills (Zero Emoji)
    pills = ["Zero Login", "100% Local SQLite", "Bill & Trial Radar"]
    px = pad_x
    py = 640
    for label in pills:
        bbox = draw.textbbox((0, 0), label, font=f_chip)
        tw = bbox[2] - bbox[0]
        pw = tw + 74
        ph = 64
        draw.rounded_rectangle(
            [px, py, px + pw, py + ph],
            radius=32,
            fill=(*OBSIDIAN_CARD, 255),
            outline=(*BORDER_DARK, 255),
            width=2,
        )
        # Mint dot indicator
        draw.ellipse([px + 24, py + 25, px + 38, py + 39], fill=(*MINT_TEAL, 255))
        draw.text((px + 50, py + 15), label, font=f_chip, fill=(*TEXT_LIGHT, 255))
        px += pw + 20

    # Bottom subtle editorial signature
    draw.text((pad_x, H - 102), "pro.ecosy.spend   |   Warm Paper & Obsidian Ink   |   EN & VI", font=f_card_micro, fill=(116, 126, 144, 255))

    # Right Side: Editorial Minimalist Product Card Mockup (Safe-to-Spend + Bill Radar)
    card_x = 1210
    card_y = 128
    card_w = 716
    card_h = 744

    # Card shadow
    c_sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(c_sh).rounded_rectangle(
        [card_x + 8, card_y + 24, card_x + card_w + 8, card_y + card_h + 24],
        radius=44,
        fill=(0, 0, 0, 145),
    )
    c_sh = c_sh.filter(ImageFilter.GaussianBlur(radius=36))
    canvas.alpha_composite(c_sh)
    draw = ImageDraw.Draw(canvas)

    # Phone/Ledger Surface Container
    draw.rounded_rectangle(
        [card_x, card_y, card_x + card_w, card_y + card_h],
        radius=44,
        fill=(*OBSIDIAN_CARD, 255),
        outline=(52, 60, 74, 255),
        width=3,
    )

    # Top Header inside Preview Card
    ix = card_x + 48
    iy = card_y + 48
    draw.text((ix, iy), "SAFE TO SPEND THIS MONTH", font=f_card_micro, fill=(*TEXT_MUTED, 255))
    draw.text((card_x + card_w - 178, iy), "12 days left", font=f_card_micro, fill=(*MINT_TEAL, 255))

    # Big Tabular Balance
    draw.text((ix, iy + 44), "$1,420.00", font=f_card_num, fill=(*TEXT_LIGHT, 255))

    # Progress Track + Mint Fill
    bar_y = iy + 150
    bar_w = card_w - 96
    draw.rounded_rectangle([ix, bar_y, ix + bar_w, bar_y + 16], radius=8, fill=(*OBSIDIAN_SUBTLE, 255))
    draw.rounded_rectangle([ix, bar_y, ix + int(bar_w * 0.42), bar_y + 16], radius=8, fill=(*MINT_TEAL, 255))

    draw.text((ix, bar_y + 30), "Daily safe pace: $118.33/day", font=f_card_body, fill=(*MINT_TEAL, 255))

    # Divider
    div_y = bar_y + 88
    draw.line([(ix, div_y), (ix + bar_w, div_y)], fill=(*BORDER_DARK, 255), width=2)

    # Alert Strip (Amber Trial Radar)
    al_y = div_y + 28
    al_h = 84
    draw.rounded_rectangle(
        [ix, al_y, ix + bar_w, al_y + al_h],
        radius=20,
        fill=(*AMBER_BG, 255),
        outline=(180, 130, 30, 140),
        width=2,
    )
    draw.rounded_rectangle([ix, al_y, ix + 10, al_y + al_h], radius=4, fill=(*AMBER_FG, 255))
    draw.text((ix + 28, al_y + 24), "Cloud Pro Trial ends in 2 days  -  $14.99", font=f_card_body, fill=(*AMBER_FG, 255))

    # Mini 6-Month Bar Trend + Two Ledger Rows
    row_y = al_y + al_h + 32
    rows = [
        ("Morning Coffee", "08:42  -  Main Wallet", "-$4.50", (251, 146, 60)),
        ("Metro Transit", "09:15  -  Main Wallet", "-$2.75", (96, 165, 250)),
        ("Client Milestone", "11:00  -  Savings", "+$650.00", (74, 222, 128)),
    ]
    for title, meta, amt, dot_col in rows:
        draw.rounded_rectangle(
            [ix, row_y, ix + bar_w, row_y + 82],
            radius=18,
            fill=(*OBSIDIAN_SUBTLE, 255),
            outline=(*BORDER_DARK, 255),
            width=2,
        )
        draw.ellipse([ix + 22, row_y + 29, ix + 46, row_y + 53], fill=(*dot_col, 255))
        draw.text((ix + 64, row_y + 14), title, font=f_card_bold, fill=(*TEXT_LIGHT, 255))
        draw.text((ix + 64, row_y + 48), meta, font=f_card_micro, fill=(*TEXT_MUTED, 255))
        ab = draw.textbbox((0, 0), amt, font=f_card_bold)
        aw = ab[2] - ab[0]
        amt_col = (74, 222, 128) if amt.startswith("+") else TEXT_LIGHT
        draw.text((ix + bar_w - aw - 24, row_y + 24), amt, font=f_card_bold, fill=(*amt_col, 255))
        row_y += 96

    out = canvas.resize((1024, 500), Image.Resampling.LANCZOS)
    return out.convert("RGB")


def main() -> None:
    BRANDING_DIR.mkdir(parents=True, exist_ok=True)
    generated: list[dict[str, object]] = []

    def record(path: Path, img: Image.Image) -> None:
        generated.append({
            "path": str(path.relative_to(ROOT)).replace("\\", "/"),
            "size": f"{img.width}x{img.height}",
            "mode": img.mode,
            "bytes": path.stat().st_size,
        })

    # 1. Master 1024x1024 RGB icon (Apple App Store)
    icon_1024 = build_master_app_icon(1024)
    p_1024 = BRANDING_DIR / "app_icon_1024.png"
    icon_1024.save(p_1024, format="PNG", optimize=True)
    record(p_1024, icon_1024)

    # 2. 512x512 RGB icon (Google Play Store)
    icon_512 = icon_1024.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB")
    p_512 = BRANDING_DIR / "play_icon_512.png"
    icon_512.save(p_512, format="PNG", optimize=True)
    record(p_512, icon_512)

    # 3. 1024x500 RGB Google Play Feature Graphic
    feature = build_feature_graphic(icon_1024)
    p_feat = BRANDING_DIR / "play_feature_graphic_1024x500.png"
    feature.save(p_feat, format="PNG", optimize=True)
    record(p_feat, feature)

    # 4. Android Legacy Mipmaps (48, 72, 96, 144, 192) + Adaptive Foregrounds & Monochrome (108..432)
    android_legacy = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    android_adaptive = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }

    fg_master = build_adaptive_foreground(432, monochrome=False)
    mono_master = build_adaptive_foreground(432, monochrome=True)

    for bucket, sz in android_legacy.items():
        bdir = ANDROID_RES / bucket
        bdir.mkdir(parents=True, exist_ok=True)
        # Legacy launcher icon: rounded squircle on transparent canvas for clean pre-API26 look
        legacy_rgb = icon_1024.resize((sz, sz), Image.Resampling.LANCZOS).convert("RGBA")
        mask = Image.new("L", (sz, sz), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, sz - 1, sz - 1], radius=max(6, int(sz * 0.22)), fill=255)
        legacy_out = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        legacy_out.paste(legacy_rgb, (0, 0), mask)
        lp = bdir / "ic_launcher.png"
        legacy_out.save(lp, format="PNG", optimize=True)
        record(lp, legacy_out)

    for bucket, sz in android_adaptive.items():
        bdir = ANDROID_RES / bucket
        bdir.mkdir(parents=True, exist_ok=True)
        fg = fg_master.resize((sz, sz), Image.Resampling.LANCZOS)
        fp = bdir / "ic_launcher_foreground.png"
        fg.save(fp, format="PNG", optimize=True)
        record(fp, fg)

        mono = mono_master.resize((sz, sz), Image.Resampling.LANCZOS)
        mp = bdir / "ic_launcher_monochrome.png"
        mono.save(mp, format="PNG", optimize=True)
        record(mp, mono)

    # 5. iOS AppIcon.appiconset — strictly RGB (no alpha) for every entry in Contents.json
    contents = json.loads((IOS_APPICON / "Contents.json").read_text(encoding="utf-8"))
    ios_targets: dict[str, int] = {}
    for item in contents.get("images", []):
        fn = item.get("filename")
        size_str = item.get("size", "")
        scale_str = item.get("scale", "1x")
        if not fn or "x" not in size_str:
            continue
        base_pt = float(size_str.split("x")[0])
        scale = int(scale_str.replace("x", ""))
        px = int(round(base_pt * scale))
        ios_targets[fn] = px

    for fn, px in sorted(ios_targets.items()):
        img = icon_1024.resize((px, px), Image.Resampling.LANCZOS).convert("RGB")
        out_p = IOS_APPICON / fn
        img.save(out_p, format="PNG", optimize=True)
        record(out_p, img)

    # 6. Web favicon & PWA icons (remove any remaining Flutter default icons)
    web_targets = [
        (WEB_DIR / "favicon.png", 32),
        (WEB_DIR / "icons" / "Icon-192.png", 192),
        (WEB_DIR / "icons" / "Icon-512.png", 512),
        (WEB_DIR / "icons" / "Icon-maskable-192.png", 192),
        (WEB_DIR / "icons" / "Icon-maskable-512.png", 512),
    ]
    for wp, sz in web_targets:
        if wp.parent.exists():
            img = icon_1024.resize((sz, sz), Image.Resampling.LANCZOS).convert("RGB")
            img.save(wp, format="PNG", optimize=True)
            record(wp, img)

    print(json.dumps({"ok": True, "count": len(generated), "files": generated}, indent=2))


if __name__ == "__main__":
    main()
