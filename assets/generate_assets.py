#!/usr/bin/env python3
"""
OnyxOS Asset Generator v3.1
Génère :
  - Logos (SVG, PNG)
  - Fonds d'écran nets (sans flou artificiel)
  - Thème Plymouth boot splash
  - Thème SDDM épuré (OnyxSDDM)
  - Thème de décoration de fenêtres Aurorae (OnyxAurorae)
  - Thème de bureau Plasma (OnyxTheme - Obsidian Matte & Electric Violet, sans flou)
  - Pack d'icônes OnyxIcons (SVG vectoriel noir & violet)

Palette "Obsidian Matte & Electric Violet" :
  #0B0A10  Deep Black       (11,  10,  16)
  #0F0D18  Obsidian Matte   (15,  13,  24)
  #151320  Anthracite       (21,  19,  32)
  #8B5CF6  Electric Violet  (139, 92, 246)
  #A855F7  Vivid Purple     (168, 85, 247)
  #C084FC  Light Violet     (192, 132, 252)
  #EDE9FE  Lavender White   (237, 233, 254)
"""

import argparse
import math
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:
    print("ERREUR : Pillow requis → pip install Pillow", file=sys.stderr)
    sys.exit(1)

OUTPUT_DIR  = Path(__file__).resolve().parent
PROJECT_DIR = OUTPUT_DIR.parent
ASSETS_DIR  = OUTPUT_DIR
THEME_DIR   = PROJECT_DIR / "theme"

COLOR_DEEP_BLACK     = (11,  10,  16)
COLOR_OBSIDIAN_MATTE = (15,  13,  24)   # #0F0D18
COLOR_ANTHRACITE     = (21,  19,  32)
COLOR_SURFACE        = (30,  27,  46)
COLOR_VIOLET_1       = (139, 92, 246)   # #8B5CF6
COLOR_VIOLET_2       = (168, 85, 247)   # #A855F7
COLOR_VIOLET_3       = (192, 132, 252)  # #C084FC
COLOR_TEXT_LIGHT     = (237, 233, 254)  # #EDE9FE

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# SVG logo
# ---------------------------------------------------------------------------

def create_svg_logo(output_path: Path):
    svg = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">
  <defs>
    <linearGradient id="onyxRing" x1="15%" y1="10%" x2="85%" y2="90%">
      <stop offset="0%" stop-color="#C084FC"/>
      <stop offset="50%" stop-color="#8B5CF6"/>
      <stop offset="100%" stop-color="#5B21B6"/>
    </linearGradient>
    <mask id="onyxCut">
      <rect width="256" height="256" fill="white"/>
      <path d="M173 83 L199 57" stroke="black" stroke-width="18"/>
    </mask>
  </defs>
  <circle cx="128" cy="128" r="80" fill="none" stroke="url(#onyxRing)"
          stroke-width="28" mask="url(#onyxCut)"/>
</svg>
"""
    with open(output_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg)
    print(f"[OK] SVG anneau O : {output_path}")

def generate_transparent_logo_png(output_path: Path, size=256):
    """Render the O mark with supersampling so it remains clear at small sizes."""
    scale = max(4, min(8, 1024 // size))
    canvas_size = size * scale
    center = canvas_size / 2
    radius = canvas_size * 0.3125
    stroke = canvas_size * 0.11
    outer = radius + stroke / 2
    inner = radius - stroke / 2

    mask = Image.new("L", (canvas_size, canvas_size), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((center - outer, center - outer, center + outer, center + outer), fill=255)
    draw.ellipse((center - inner, center - inner, center + inner, center + inner), fill=0)
    draw.line(
        (center + inner * 0.707, center - inner * 0.707,
         center + (outer + canvas_size * 0.025) * 0.707,
         center - (outer + canvas_size * 0.025) * 0.707),
        fill=0,
        width=max(1, round(canvas_size * 0.07)),
    )

    gradient = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    gradient_draw = ImageDraw.Draw(gradient)
    stops = ((192, 132, 252), (139, 92, 246), (91, 33, 182))
    for y in range(canvas_size):
        position = y / max(canvas_size - 1, 1) * 2
        segment = min(int(position), 1)
        amount = position - segment
        first, second = stops[segment], stops[segment + 1]
        color = tuple(round(a + (b - a) * amount) for a, b in zip(first, second))
        gradient_draw.line((0, y, canvas_size, y), fill=color + (255,))
    gradient.putalpha(mask)
    image = gradient.resize((size, size), Image.Resampling.LANCZOS)
    image.save(output_path, "PNG", optimize=True)
    print(f"[OK] PNG anneau O transparent ({size}x{size}) : {output_path}")

def generate_logo_png(output_path: Path, size=512):
    generate_transparent_logo_png(output_path, size=size)

# ---------------------------------------------------------------------------
# Wallpaper (Abstrait moderne minimaliste noir #09080F + degrade fluide violet)
# ---------------------------------------------------------------------------

def generate_wallpaper(output_path: Path, width=1920, height=1080):
    print(f"[*] Wallpaper abstrait moderne {width}x{height}…")
    # Base noir profond #09080F (9, 8, 15)
    base = Image.new("RGB", (width, height), (9, 8, 15))
    overlay = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    # Halo fluide violet electrique (#8B5CF6) en haut a droite et bas a gauche
    blobs = [
        (int(width * 0.78), int(height * 0.22), int(min(width, height) * 0.55), (139, 92, 246, 48)),
        (int(width * 0.22), int(height * 0.78), int(min(width, height) * 0.60), (109, 40, 217, 42)),
        (int(width * 0.52), int(height * 0.48), int(min(width, height) * 0.42), (168, 85, 247, 24)),
    ]
    for bx, by, br, color in blobs:
        steps = 28
        for s in range(steps, 0, -1):
            frac = s / steps
            rad = int(br * frac)
            alpha = int(color[3] * (1.0 - frac) * 0.35)
            if alpha > 0:
                draw.ellipse([bx - rad, by - rad, bx + rad, by + rad], fill=(color[0], color[1], color[2], alpha))

    # Lissage fluide et subtil
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=max(32, width // 30)))
    combined = Image.alpha_composite(base.convert("RGBA"), overlay).convert("RGB")
    combined.save(output_path, "PNG", optimize=True)
    print(f"[OK] Wallpaper moderne : {output_path}")

# ---------------------------------------------------------------------------
# Plymouth Splash (Net)
# ---------------------------------------------------------------------------

def generate_plymouth_watermark(output_path: Path):
    generate_transparent_logo_png(output_path, size=128)

def generate_plymouth_background(output_path: Path, width=1920, height=1080):
    img = Image.new("RGB", (width, height), COLOR_DEEP_BLACK)
    draw = ImageDraw.Draw(img)
    for y in range(height):
        t = y / height
        draw.line([(0, y), (width, y)], fill=(int(11+t*10), int(10+t*9), int(16+t*16)))
    draw.rectangle([0, height-4, width, height], fill=COLOR_VIOLET_1)
    img.save(output_path, "PNG", optimize=True)
    print(f"[OK] Plymouth background : {output_path}")

def generate_plymouth_throbber(output_dir: Path, frames=24, size=64):
    for index in range(frames):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        start = (index * 360) // frames
        box = [8, 8, size-8, size-8]
        draw.arc(box, start, start+250, fill=COLOR_VIOLET_1+(255,), width=7)
        draw.arc(box, start+250, start+320, fill=COLOR_VIOLET_3+(255,), width=7)
        angle = math.radians(start)
        cx = size/2 + (size/2-12)*math.cos(angle)
        cy = size/2 + (size/2-12)*math.sin(angle)
        draw.ellipse([cx-4, cy-4, cx+4, cy+4], fill=COLOR_TEXT_LIGHT+(255,))
        img.save(output_dir / f"throbber-{index+1:04d}.png", "PNG")
    print(f"[OK] {frames} frames Plymouth throbber générées.")

def generate_plymouth_theme(output_dir: Path):
    plymouth_dir = output_dir / "plymouth" / "onyxos"
    plymouth_dir.mkdir(parents=True, exist_ok=True)
    conf = """[Plymouth Theme]
Name=OnyxOS
Description=OnyxOS 3.1 boot splash
ModuleName=two-step

[two-step]
ImageDir=/usr/share/plymouth/themes/onyxos
ScaleBackgroundImage=true
UseFirmwareBackground=false
BackgroundStartColor=0x0B0A10
BackgroundEndColor=0x151320
ProgressBarBackgroundColor=0x1E1B2E
ProgressBarForegroundColor=0x8B5CF6
ProgressBarHorizontalAlignment=.5
ProgressBarVerticalAlignment=.86
WatermarkHorizontalAlignment=.5
WatermarkVerticalAlignment=.50
TitleHorizontalAlignment=.5
TitleVerticalAlignment=.34
Font=Cantarell 12
TitleFont=Cantarell Light 30
MessageBelowAnimation=true

[boot-up]
UseEndAnimation=false
UseProgressBar=true

[shutdown]
UseEndAnimation=false
"""
    with open(plymouth_dir / "onyxos.plymouth", "w", encoding="utf-8", newline="\n") as f:
        f.write(conf)
    generate_plymouth_background(plymouth_dir / "background.png")
    generate_plymouth_watermark(plymouth_dir / "watermark.png")
    generate_plymouth_throbber(plymouth_dir)
    print(f"[OK] Thème Plymouth : {plymouth_dir}")

# ---------------------------------------------------------------------------
# Thème SDDM (OnyxSDDM - Épuré, sans flou)
# ---------------------------------------------------------------------------

def generate_sddm_theme(output_dir: Path):
    sddm_dir = output_dir / "sddm" / "onyxos"
    sddm_dir.mkdir(parents=True, exist_ok=True)
    metadata = """[SddmGreeterTheme]
Name=OnyxSDDM
Description=OnyxOS 3.1 Obsidian Matte Login Theme
Author=OnyxOS Team
Theme-Id=onyxos
Theme-API=2.0
Website=https://github.com/Gael66666/Onyxos
License=GPL
Type=sddm-theme
ConfigFile=theme.conf
MainScript=Main.qml
"""
    with open(sddm_dir / "metadata.desktop", "w", encoding="utf-8", newline="\n") as f:
        f.write(metadata)
    conf = """[General]
background=sddm-background.png
type=image
color=#0B0A10
fontSize=10
font=JetBrains Mono
headerColor=#8B5CF6
accentColor=#A855F7
"""
    with open(sddm_dir / "theme.conf", "w", encoding="utf-8", newline="\n") as f:
        f.write(conf)
    generate_wallpaper(sddm_dir / "sddm-background.png", 1920, 1080)
    print(f"[OK] Thème SDDM sans flou : {sddm_dir}")

# ---------------------------------------------------------------------------
# Thème Aurorae (OnyxAurorae - Décoration de fenêtres moderne sans bordures)
# ---------------------------------------------------------------------------

def generate_aurorae_theme(output_dir: Path):
    aurorae_dir = output_dir / "aurorae" / "OnyxAurorae"
    aurorae_dir.mkdir(parents=True, exist_ok=True)

    themerc = """[General]
TitleAlignment=Center
Buttons=Close,Maximize,Minimize
ButtonSize=18
TitleEdgeTop=8
TitleEdgeBottom=8
TitleEdgeLeft=14
TitleEdgeRight=14
TitleBorder=0
ActiveTextColor=237,233,254
InactiveTextColor=148,163,184
ActiveTitleShadow=false
InactiveTitleShadow=false
AnimationTime=150

[Window]
ActiveColor=15,13,24
InactiveColor=11,10,16
ActiveBorderColor=139,92,246
InactiveBorderColor=30,27,46
CornerRadius=10
BorderSize=0
BorderBottom=0
BorderLeft=0
BorderRight=0
"""
    (aurorae_dir / "themerc").write_text(themerc, encoding="utf-8", newline="\n")

    metadata = """[Desktop Entry]
Name=OnyxAurorae
Comment=OnyxOS Obsidian Matte Window Decoration (No blur, sleek borders)
X-KDE-PluginInfo-Author=OnyxOS Team
X-KDE-PluginInfo-Email=noreply@onyxos
X-KDE-PluginInfo-Name=OnyxAurorae
X-KDE-PluginInfo-Version=3.1
X-KDE-PluginInfo-Category=Window Decoration
X-KDE-PluginInfo-License=GPL
Type=Service
"""
    (aurorae_dir / "metadata.desktop").write_text(metadata, encoding="utf-8", newline="\n")

    # Boutons SVG minimalistes modernes
    close_svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18" width="18" height="18">
  <circle cx="9" cy="9" r="7.5" fill="#241B2E" stroke="#8B5CF6" stroke-width="1.2"/>
  <path d="M6.5 6.5 L11.5 11.5 M11.5 6.5 L6.5 11.5" stroke="#EDE9FE" stroke-width="1.4" stroke-linecap="round"/>
</svg>"""

    max_svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18" width="18" height="18">
  <circle cx="9" cy="9" r="7.5" fill="#1C182B" stroke="#6D28D9" stroke-width="1.2"/>
  <rect x="6" y="6" width="6" height="6" rx="1" fill="none" stroke="#EDE9FE" stroke-width="1.3"/>
</svg>"""

    min_svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18" width="18" height="18">
  <circle cx="9" cy="9" r="7.5" fill="#1C182B" stroke="#6D28D9" stroke-width="1.2"/>
  <line x1="5.5" y1="9" x2="12.5" y2="9" stroke="#EDE9FE" stroke-width="1.4" stroke-linecap="round"/>
</svg>"""

    (aurorae_dir / "close.svg").write_text(close_svg, encoding="utf-8")
    (aurorae_dir / "maximize.svg").write_text(max_svg, encoding="utf-8")
    (aurorae_dir / "minimize.svg").write_text(min_svg, encoding="utf-8")
    (aurorae_dir / "restore.svg").write_text(max_svg, encoding="utf-8")
    print(f"[OK] Thème Aurorae généré : {aurorae_dir}")

# ---------------------------------------------------------------------------
# Thème Plasma Desktop (OnyxTheme - Obsidian Matte, zéro flou)
# ---------------------------------------------------------------------------

def generate_plasma_theme(output_dir: Path):
    theme_dir = output_dir / "plasma" / "desktoptheme" / "OnyxTheme"
    widgets_dir = theme_dir / "widgets"
    widgets_dir.mkdir(parents=True, exist_ok=True)

    metadata = """{
    "KPlugin": {
        "Authors": [{"Name": "OnyxOS Team"}],
        "Description": "OnyxOS Obsidian Matte Plasma Theme — Net, moderne et sans flou",
        "Id": "OnyxTheme",
        "License": "GPLv2+",
        "Name": "OnyxTheme",
        "Version": "3.1"
    }
}"""
    (theme_dir / "metadata.json").write_text(metadata, encoding="utf-8", newline="\n")

    colors = """[Colors:Window]
BackgroundNormal=15,13,24
BackgroundAlternate=21,19,32
ForegroundNormal=237,233,254
ForegroundInactive=148,163,184

[Colors:Button]
BackgroundNormal=30,27,46
ForegroundNormal=237,233,254

[Colors:Selection]
BackgroundNormal=139,92,246
ForegroundNormal=255,255,255

[Colors:Tooltip]
BackgroundNormal=15,13,24
ForegroundNormal=237,233,254

[Colors:Complementary]
BackgroundNormal=15,13,24
ForegroundNormal=237,233,254
"""
    (theme_dir / "colors").write_text(colors, encoding="utf-8", newline="\n")

    # SVG de fond de panel / dock sans flou (noir opaque #0F0D18, bordure violette)
    panel_svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">
  <rect id="center" x="8" y="8" width="84" height="84" rx="10" fill="#0F0D18" fill-opacity="0.96" stroke="#8B5CF6" stroke-width="1.2"/>
</svg>"""
    (widgets_dir / "panel-background.svg").write_text(panel_svg, encoding="utf-8")
    (widgets_dir / "background.svg").write_text(panel_svg, encoding="utf-8")
    print(f"[OK] Thème Plasma OnyxTheme généré : {theme_dir}")

# ---------------------------------------------------------------------------
# OnyxIcons
# ---------------------------------------------------------------------------

def _svg_folder(color_fill: str, color_accent: str) -> str:
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">
  <defs>
    <linearGradient id="fg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="{color_accent}"/>
      <stop offset="100%" stop-color="{color_fill}"/>
    </linearGradient>
  </defs>
  <rect x="2" y="12" width="44" height="32" rx="4" fill="#0F0D18" stroke="{color_accent}" stroke-width="1.5"/>
  <path d="M2 12 Q2 8 6 8 L18 8 Q22 8 24 12 Z" fill="url(#fg)"/>
  <rect x="2" y="12" width="44" height="32" rx="4" fill="url(#fg)" fill-opacity="0.9"/>
  <rect x="4" y="14" width="40" height="8" rx="2" fill="white" fill-opacity="0.08"/>
  <rect x="2" y="12" width="44" height="32" rx="4" fill="none" stroke="{color_accent}" stroke-width="1.2"/>
</svg>"""

def _svg_app_icon(shape: str, color: str, bg: str = "#0F0D18") -> str:
    shapes = {
        "terminal": '<rect x="12" y="16" width="24" height="16" rx="2" fill="none" stroke="{c}" stroke-width="2"/><text x="24" y="27" text-anchor="middle" font-family="monospace" font-size="9" fill="{c}">$_</text>',
        "files":    '<path d="M14 10 h12 l6 6 v22 H14 Z" fill="none" stroke="{c}" stroke-width="2"/><line x1="18" y1="20" x2="30" y2="20" stroke="{c}" stroke-width="1.5"/><line x1="18" y1="25" x2="30" y2="25" stroke="{c}" stroke-width="1.5"/><line x1="18" y1="30" x2="26" y2="30" stroke="{c}" stroke-width="1.5"/>',
        "settings": '<circle cx="24" cy="24" r="6" fill="none" stroke="{c}" stroke-width="2"/><path d="M24 10 v4 M24 34 v4 M10 24 h4 M34 24 h4 M14.1 14.1 l2.8 2.8 M31.1 31.1 l2.8 2.8 M31.1 14.1 l-2.8 2.8 M14.1 31.1 l-2.8 2.8" stroke="{c}" stroke-width="2"/>',
        "browser":  '<circle cx="24" cy="24" r="12" fill="none" stroke="{c}" stroke-width="2"/><path d="M12 24 h24 M24 12 Q18 24 24 36 Q30 24 24 12" stroke="{c}" stroke-width="1.5" fill="none"/>',
    }
    s = shapes.get(shape, shapes["files"]).replace("{c}", color)
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">
  <rect width="48" height="48" rx="10" fill="{bg}"/>
  {s}
</svg>"""

def generate_onyxicons(base_dir: Path):
    icons_dir = base_dir / "icons"
    sizes = [16, 22, 32, 48, 64, 128]
    folder_configs = [
        ("folder",           COLOR_VIOLET_2, "#8B5CF6"),
        ("folder-open",      COLOR_VIOLET_1, "#A855F7"),
        ("folder-home",      (100, 60, 200), "#8B5CF6"),
        ("folder-download",  (80,  40, 180), "#6D28D9"),
        ("folder-music",     (120, 80, 220), "#9333EA"),
        ("folder-pictures",  (140, 90, 240), "#7C3AED"),
        ("folder-videos",    (90,  50, 190), "#7C3AED"),
        ("folder-documents", (110, 70, 210), "#8B5CF6"),
    ]
    app_icons = [
        ("utilities-terminal",   "terminal"),
        ("system-file-manager",  "files"),
        ("preferences-system",   "settings"),
        ("internet-web-browser", "browser"),
    ]

    for size in sizes:
        places_dir = icons_dir / f"{size}x{size}" / "places"
        places_dir.mkdir(parents=True, exist_ok=True)
        for name, fc, fa in folder_configs:
            rgb_fill = fc if isinstance(fc, str) else "#{:02X}{:02X}{:02X}".format(*fc)
            svg = _svg_folder(rgb_fill, fa)
            (places_dir / f"{name}.svg").write_text(svg, encoding="utf-8")

        apps_dir = icons_dir / f"{size}x{size}" / "apps"
        apps_dir.mkdir(parents=True, exist_ok=True)
        for name, shape in app_icons:
            svg = _svg_app_icon(shape, "#8B5CF6")
            (apps_dir / f"{name}.svg").write_text(svg, encoding="utf-8")

        status_dir = icons_dir / f"{size}x{size}" / "status"
        status_dir.mkdir(parents=True, exist_ok=True)

    print(f"[OK] OnyxIcons SVG générées dans {icons_dir}")

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main():
    parser = argparse.ArgumentParser(description="OnyxOS Asset Generator v3.1")
    parser.add_argument("--icons-only", action="store_true",
                        help="Générer uniquement le pack d'icônes OnyxIcons")
    args = parser.parse_args()

    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    THEME_DIR.mkdir(parents=True, exist_ok=True)

    if args.icons_only:
        generate_onyxicons(ASSETS_DIR)
        return

    print("=== OnyxOS Asset Pipeline v3.1 (Obsidian Matte) ===")

    # 1. Logos
    create_svg_logo(ASSETS_DIR / "onyxos-logo.svg")
    generate_logo_png(ASSETS_DIR / "onyxos-logo.png", size=512)
    generate_transparent_logo_png(ASSETS_DIR / "onyxos-logo-transparent.png", size=256)
    generate_transparent_logo_png(ASSETS_DIR / "onyxos-plymouth-logo.png", size=128)

    # 2. Wallpapers
    generate_wallpaper(ASSETS_DIR / "wallpaper-1920x1080.png", 1920, 1080)
    generate_wallpaper(ASSETS_DIR / "wallpaper-3840x2160.png", 3840, 2160)

    # 3. Plymouth
    generate_plymouth_theme(ASSETS_DIR)

    # 4. SDDM
    generate_sddm_theme(ASSETS_DIR)

    # 5. Aurorae & Plasma Theme
    generate_aurorae_theme(ASSETS_DIR)
    generate_plasma_theme(ASSETS_DIR)

    # 6. OnyxIcons
    generate_onyxicons(ASSETS_DIR)

    print("=== Tous les assets OnyxOS v3.1 générés avec succès ===")

if __name__ == "__main__":
    main()
