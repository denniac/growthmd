"""Generate GrowthMD app icon and native splash screen source PNGs.

Renders the clinical-teal GrowthMD emblem (WHO ascending P50 curve, upper/lower
percentile reference bands, stadiometer calibration ticks, and amber patient
marker dot) plus `DM Sans` wordmark/subtitle at 4x supersampling for crisp
anti-aliased outputs across Android, iOS, Web, and desktop targets.
"""

from __future__ import annotations

from pathlib import Path
from typing import Iterable, Sequence

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
BRANDING_DIR = ROOT / "assets" / "branding"
FONT_PATH = ROOT / "assets" / "fonts" / "DMSans-VariableFont_opsz,wght.ttf"

# Design tokens from DESIGN.md & GrowthChartTheme
PRIMARY_TEAL = (25, 107, 124)  # #196B7C
PRIMARY_TEAL_ALPHA = (25, 107, 124, 255)
WHITE = (255, 255, 255, 255)
PALE_ICE_BAND = (212, 229, 233, 97)  # #D4E5E9 @ ~38%
PALE_ICE_TICKS = (212, 229, 233, 166)  # #D4E5E9 @ ~65%
PALE_ICE_TEXT = (212, 229, 233, 255)  # #D4E5E9
PATIENT_AMBER = (242, 154, 74, 255)  # #F29A4A
TRANSPARENT = (0, 0, 0, 0)

SUPERSAMPLE = 4


def _cubic_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    t: float,
) -> tuple[float, float]:
    """Evaluate a cubic Bezier curve at parameter `t` in [0, 1]."""
    u = 1.0 - t
    x = (
        (u**3) * p0[0]
        + 3 * (u**2) * t * p1[0]
        + 3 * u * (t**2) * p2[0]
        + (t**3) * p3[0]
    )
    y = (
        (u**3) * p0[1]
        + 3 * (u**2) * t * p1[1]
        + 3 * u * (t**2) * p2[1]
        + (t**3) * p3[1]
    )
    return (x, y)


def _sample_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    steps: int = 160,
) -> list[tuple[float, float]]:
    """Sample a cubic Bezier curve into a dense polyline."""
    return [_cubic_bezier(p0, p1, p2, p3, i / steps) for i in range(steps + 1)]


def _draw_round_stroke(
    draw: ImageDraw.ImageDraw,
    points: Sequence[tuple[float, float]],
    width: float,
    color: tuple[int, int, int, int],
) -> None:
    """Draw a smooth round-capped stroke along `points`."""
    if len(points) < 2:
        return
    radius = width / 2.0
    for a, b in zip(points, points[1:]):
        draw.line([a, b], fill=color, width=max(1, round(width)))
    # Draw circular discs at all interior joints and endpoints for smooth caps/joins
    for x, y in points:
        draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color)


def _draw_tick(
    draw: ImageDraw.ImageDraw,
    x0: float,
    x1: float,
    y: float,
    thickness: float,
    color: tuple[int, int, int, int],
) -> None:
    """Draw a horizontal pill-shaped calibration tick."""
    r = thickness / 2.0
    draw.rounded_rectangle([x0, y - r, x1, y + r], radius=r, fill=color)


def _load_dm_sans(size: int, weight: int = 500) -> ImageFont.FreeTypeFont:
    """Load DM Sans variable font at `size` and set weight/opsz axes if supported."""
    font = ImageFont.truetype(str(FONT_PATH), size=size)
    try:
        axes = font.get_variation_axes()
        # DM Sans Variable has 'opsz' and 'wght'
        coords: list[float] = []
        for axis in axes:
            name = axis.get("name")
            if isinstance(name, bytes):
                name = name.decode("ascii", errors="ignore")
            tag = str(name).lower()
            default = float(axis.get("default", 400))
            minimum = float(axis.get("minimum", default))
            maximum = float(axis.get("maximum", default))
            if "weight" in tag or "wght" in tag:
                coords.append(min(max(float(weight), minimum), maximum))
            elif "optical" in tag or "opsz" in tag:
                coords.append(min(max(float(size), minimum), maximum))
            else:
                coords.append(default)
        if coords:
            font.set_variation_by_axes(coords)
    except Exception:
        pass
    return font


def _draw_emblem(
    canvas: Image.Image,
    *,
    cx: float,
    cy: float,
    scale: float,
    monochrome: bool = False,
) -> None:
    """Draw the GrowthMD emblem centered at (`cx`, `cy`) with logical `scale`.

    All geometry is defined in normalized coordinates in [-0.5, 0.5] so the entire
    mark fits comfortably inside a circle of diameter `scale` (approx. 62% of the
    canvas when `scale == 0.62 * canvas_size`).
    """
    if monochrome:
        # Draw onto an isolated layer so the knockout ring around the dot cleanly
        # cuts transparent pixels through the white curve.
        layer = Image.new("RGBA", canvas.size, TRANSPARENT)
        draw = ImageDraw.Draw(layer)
    else:
        draw = ImageDraw.Draw(canvas)

    def pt(nx: float, ny: float) -> tuple[float, float]:
        return (cx + nx * scale, cy + ny * scale)

    # Normalized Bezier definitions (visual bounding box within [-0.46, 0.46])
    upper_pts = _sample_bezier(
        pt(-0.27, 0.16),
        pt(-0.14, -0.15),
        pt(0.11, -0.32),
        pt(0.42, -0.40),
    )
    lower_pts = _sample_bezier(
        pt(-0.25, 0.39),
        pt(-0.08, 0.18),
        pt(0.15, 0.08),
        pt(0.42, 0.03),
    )
    p50_p0 = pt(-0.26, 0.28)
    p50_p1 = pt(-0.10, 0.02)
    p50_p2 = pt(0.14, -0.12)
    p50_p3 = pt(0.42, -0.19)
    p50_pts = _sample_bezier(p50_p0, p50_p1, p50_p2, p50_p3)

    band_color = (255, 255, 255, 115) if monochrome else PALE_ICE_BAND
    tick_color = (255, 255, 255, 175) if monochrome else PALE_ICE_TICKS
    curve_color = WHITE

    # 1. Left-side calibration ticks (stadiometer reference)
    tick_w = 0.031 * scale
    for ty in (-0.23, 0.01, 0.25):
        _draw_tick(
            draw,
            cx - 0.43 * scale,
            cx - 0.355 * scale,
            cy + ty * scale,
            tick_w,
            tick_color,
        )

    # 2. Upper & lower percentile reference bands
    band_w = 0.015 * scale
    _draw_round_stroke(draw, upper_pts, band_w, band_color)
    _draw_round_stroke(draw, lower_pts, band_w, band_color)

    # 3. Primary P50 growth curve
    p50_w = 0.044 * scale
    _draw_round_stroke(draw, p50_pts, p50_w, curve_color)

    # 4. Patient marker dot on upper-right third of the P50 curve
    dot_x, dot_y = _cubic_bezier(p50_p0, p50_p1, p50_p2, p50_p3, 0.68)
    ring_r = 0.088 * scale
    dot_r = 0.059 * scale

    if monochrome:
        # Transparent knockout gap around the white dot so it reads clearly in monochrome
        draw.ellipse(
            [dot_x - ring_r, dot_y - ring_r, dot_x + ring_r, dot_y + ring_r],
            fill=TRANSPARENT,
        )
        draw.ellipse(
            [dot_x - dot_r, dot_y - dot_r, dot_x + dot_r, dot_y + dot_r],
            fill=WHITE,
        )
        canvas.alpha_composite(layer)
    else:
        draw.ellipse(
            [dot_x - ring_r, dot_y - ring_r, dot_x + ring_r, dot_y + ring_r],
            fill=WHITE,
        )
        draw.ellipse(
            [dot_x - dot_r, dot_y - dot_r, dot_x + dot_r, dot_y + dot_r],
            fill=PATIENT_AMBER,
        )


def _draw_tracked_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    *,
    cx: float,
    y: float,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int, int],
    tracking: float = 0.0,
) -> tuple[float, float]:
    """Draw centered horizontal text with explicit letter-spacing (`tracking`).

    Returns `(width, height)` of the rendered text line.
    """
    glyph_widths: list[float] = []
    max_bottom = 0.0
    min_top = 0.0
    for ch in text:
        bbox = draw.textbbox((0, 0), ch, font=font)
        # Advance width gives natural spacing; fallback to bbox width
        adv = font.getlength(ch)
        glyph_widths.append(adv)
        min_top = min(min_top, bbox[1])
        max_bottom = max(max_bottom, bbox[3])

    total_w = sum(glyph_widths) + tracking * max(0, len(text) - 1)
    cursor_x = cx - total_w / 2.0
    draw_y = y - min_top
    for ch, adv in zip(text, glyph_widths):
        draw.text((cursor_x, draw_y), ch, font=font, fill=fill)
        cursor_x += adv + tracking

    return (total_w, max_bottom - min_top)


def _save_downsampled(hi_res: Image.Image, path: Path, rgb: bool = False) -> None:
    """Downsample 4x supersampled image to final dimensions and save PNG."""
    target_size = (hi_res.width // SUPERSAMPLE, hi_res.height // SUPERSAMPLE)
    out = hi_res.resize(target_size, Image.Resampling.LANCZOS)
    if rgb:
        out = out.convert("RGB")
    out.save(path, format="PNG", optimize=True)


def generate_all() -> list[Path]:
    """Generate all GrowthMD branding assets in `assets/branding/`."""
    BRANDING_DIR.mkdir(parents=True, exist_ok=True)
    generated: list[Path] = []

    # 1. Full-bleed opaque 1024x1024 app icon (iOS + legacy Android + Web/Desktop)
    s = 1024 * SUPERSAMPLE
    icon = Image.new("RGBA", (s, s), PRIMARY_TEAL_ALPHA)
    _draw_emblem(icon, cx=s * 0.5, cy=s * 0.5, scale=s * 0.62)
    p = BRANDING_DIR / "app_icon.png"
    _save_downsampled(icon, p, rgb=True)
    generated.append(p)

    # 2. Android Adaptive Icon foreground (1024x1024 RGBA)
    # flutter_launcher_icons applies a 16% inset on each edge (leaving 68%), so
    # drawing at 0.88 scale places the final emblem at ~60% of the adaptive icon.
    fg = Image.new("RGBA", (s, s), TRANSPARENT)
    _draw_emblem(fg, cx=s * 0.5, cy=s * 0.5, scale=s * 0.88)
    p = BRANDING_DIR / "app_icon_foreground.png"
    _save_downsampled(fg, p)
    generated.append(p)

    # 3. Android 13+ monochrome themed icon (1024x1024 RGBA)
    mono = Image.new("RGBA", (s, s), TRANSPARENT)
    _draw_emblem(mono, cx=s * 0.5, cy=s * 0.5, scale=s * 0.88, monochrome=True)
    p = BRANDING_DIR / "app_icon_monochrome.png"
    _save_downsampled(mono, p)
    generated.append(p)

    # 4. Android 12+ SplashScreen API center icon (1152x1152, emblem inside 768px circle)
    s12 = 1152 * SUPERSAMPLE
    splash_mark = Image.new("RGBA", (s12, s12), TRANSPARENT)
    # 768 / 1152 = 0.666; keep emblem within ~0.52 of canvas so it has generous breathing room
    _draw_emblem(splash_mark, cx=s12 * 0.5, cy=s12 * 0.5, scale=s12 * 0.50)
    p = BRANDING_DIR / "splash_mark.png"
    _save_downsampled(splash_mark, p)
    generated.append(p)

    # 5. Center splash lockup (emblem + GrowthMD wordmark) for Android <12, iOS, Web
    logo = Image.new("RGBA", (s, s), TRANSPARENT)
    _draw_emblem(logo, cx=s * 0.5, cy=s * 0.36, scale=s * 0.44)
    logo_draw = ImageDraw.Draw(logo)
    wordmark_font = _load_dm_sans(size=round(108 * SUPERSAMPLE), weight=500)
    _draw_tracked_text(
        logo_draw,
        "GrowthMD",
        cx=s * 0.5,
        y=s * 0.625,
        font=wordmark_font,
        fill=WHITE,
        tracking=0.0,
    )
    p = BRANDING_DIR / "splash_logo.png"
    _save_downsampled(logo, p)
    generated.append(p)

    # 6. Bottom subtitle branding for Android <12 & iOS (avoids duplicating GrowthMD)
    fw, fh = 800 * SUPERSAMPLE, 120 * SUPERSAMPLE
    footer = Image.new("RGBA", (fw, fh), TRANSPARENT)
    footer_draw = ImageDraw.Draw(footer)
    sub_font = _load_dm_sans(size=round(38 * SUPERSAMPLE), weight=500)
    footer_w, _ = _draw_tracked_text(
        footer_draw,
        "PERCENTILES OMS · 0–5 AÑOS",
        cx=fw * 0.5,
        y=fh * 0.30,
        font=sub_font,
        fill=PALE_ICE_TEXT,
        tracking=2.4 * SUPERSAMPLE,
    )
    assert footer_w <= fw * 0.94, f"Footer text too wide: {footer_w / SUPERSAMPLE}"
    p = BRANDING_DIR / "splash_footer.png"
    _save_downsampled(footer, p)
    generated.append(p)

    # 7. Bottom branding for Android 12+ (exact 200dp x 80dp = 2.50:1 ratio)
    bw, bh = 800 * SUPERSAMPLE, 320 * SUPERSAMPLE
    a12_brand = Image.new("RGBA", (bw, bh), TRANSPARENT)
    a12_draw = ImageDraw.Draw(a12_brand)
    a12_wordmark = _load_dm_sans(size=round(128 * SUPERSAMPLE), weight=500)
    wordmark_w, _ = _draw_tracked_text(
        a12_draw,
        "GrowthMD",
        cx=bw * 0.5,
        y=44 * SUPERSAMPLE,
        font=a12_wordmark,
        fill=WHITE,
        tracking=0.0,
    )
    assert wordmark_w <= bw * 0.94, (
        f"Android 12 wordmark too wide: {wordmark_w / SUPERSAMPLE}"
    )
    a12_sub = _load_dm_sans(size=round(38 * SUPERSAMPLE), weight=500)
    sub_w, _ = _draw_tracked_text(
        a12_draw,
        "PERCENTILES OMS · 0–5 AÑOS",
        cx=bw * 0.5,
        y=208 * SUPERSAMPLE,
        font=a12_sub,
        fill=PALE_ICE_TEXT,
        tracking=2.4 * SUPERSAMPLE,
    )
    assert sub_w <= bw * 0.94, f"Android 12 subtitle too wide: {sub_w / SUPERSAMPLE}"
    p = BRANDING_DIR / "splash_branding_android12.png"
    _save_downsampled(a12_brand, p)
    generated.append(p)

    return generated


if __name__ == "__main__":
    paths: Iterable[Path] = generate_all()
    for path in paths:
        with Image.open(path) as im:
            print(f"{path.relative_to(ROOT)}: {im.size[0]}x{im.size[1]} mode={im.mode}")
