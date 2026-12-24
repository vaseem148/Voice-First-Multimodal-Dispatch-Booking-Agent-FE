"""Draws the icon of the app in every size that browsers, Android and iOS ask for.

    python tool/assets/app_icons.py        needs Pillow

The icon is the letter of the logo on the indigo of the evening, above the waves of its voice.
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
INK, SHEET, SUN = "#171C4A", "#FFF8F1", "#FA5B24"
EVENING, EVENING_SUN = "#F5F2FF", "#FF7D4B"
WAVES = ["#262C63", "#1F2557"]
FINE = 8  # drawn this many times larger, then made smaller

# The letter on its grid of 28, as in lib/design/widgets/mark.dart.
BOWL_X, BOWL_Y, RADIUS, STROKE = 14.0, 11.8, 10.6, 5.0
DOT_Y, DOT = 8.2, 4.7


def bowl(draw, x, y, radius, stroke, color):
    outer = radius + stroke / 2
    draw.arc([x - outer, y - outer, x + outer, y + outer], 0, 180, fill=color, width=round(stroke))
    for end in (x - radius, x + radius):
        draw.ellipse([end - stroke / 2, y - stroke / 2, end + stroke / 2, y + stroke / 2], fill=color)


def icon(size, *, letter, corner=0.0, ground=INK, pen=SHEET, sun=SUN):
    """A square of `size`; `letter` is the share of the width that the letter takes, `corner` the radius of the tile."""
    big = size * FINE
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    unit = big * letter / 26.2
    x, y = big / 2, big / 2 - 2.4 * unit
    if ground:
        draw.rectangle([0, 0, big, big], fill=ground)
        for reach, width, color in ((29.4, 6.6, WAVES[1]), (20.2, 6.6, WAVES[0])):
            bowl(draw, x, y, reach * unit, width * unit, color)
    bowl(draw, x, y, RADIUS * unit, STROKE * unit, pen)
    dot = y + (DOT_Y - BOWL_Y) * unit
    draw.ellipse([x - DOT * unit, dot - DOT * unit, x + DOT * unit, dot + DOT * unit], fill=sun)
    if corner:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=big * corner, fill=255)
        image.putalpha(mask)
    return image.reduce(FINE)


def save(image, path, *, opaque=False):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    (image.convert("RGB") if opaque else image).save(target, optimize=True)


def arc(x, y, radius):
    return f"M{x - radius:g},{y:g} A{radius:g},{radius:g} 0 0 0 {x + radius:g},{y:g}"


def circle(x, y, radius):
    return f"M{x - radius:g},{y:g} a{radius:g},{radius:g} 0 1 0 {2 * radius:g},0 a{radius:g},{radius:g} 0 1 0 {-2 * radius:g},0 Z"


def svg():
    k = 64 * 0.56 / 26.2
    x, y = 32, 32 - 2.4 * k
    lines = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">', '  <clipPath id="tile"><rect width="64" height="64" rx="15"/></clipPath>']
    lines.append(f'  <g clip-path="url(#tile)" fill="none" stroke-linecap="round"><path fill="{INK}" d="M0 0h64v64H0z"/>')
    for reach, width, color in ((29.4, 6.6, WAVES[1]), (20.2, 6.6, WAVES[0]), (RADIUS, STROKE, SHEET)):
        lines.append(f'    <path stroke="{color}" stroke-width="{width * k:.2f}" d="{arc(x, round(y, 2), round(reach * k, 2))}"/>')
    lines.append(f'    <circle cx="{x}" cy="{y + (DOT_Y - BOWL_Y) * k:.2f}" r="{DOT * k:.2f}" fill="{SUN}"/></g>')
    lines.append("</svg>")
    return "\n".join(lines) + "\n"


def vector(size, width, *, x, y, letter, mono=False, tint=None):
    """A drawing for Android: `letter` is the width of the letter in the units of the drawing."""
    k = letter / 26.2
    pen, dot = ("#FFFFFFFF", "#FFFFFFFF") if mono else (tint or "#FFFFF8F1", "#FFFA5B24")
    top = y - 2.4 * k
    return f"""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{width}dp"
    android:height="{width}dp"
    android:viewportWidth="{size}"
    android:viewportHeight="{size}">
    <path
        android:pathData="{arc(x, round(top, 3), round(RADIUS * k, 3))}"
        android:strokeColor="{pen}"
        android:strokeLineCap="round"
        android:strokeWidth="{STROKE * k:.3f}" />
    <path
        android:fillColor="{dot}"
        android:pathData="{circle(x, round(top + (DOT_Y - BOWL_Y) * k, 3), round(DOT * k, 3))}" />
</vector>
"""


def write(path, text):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text, encoding="utf-8", newline="\n")


def main():
    # Browsers
    write("web/favicon.svg", svg())
    save(icon(48, letter=0.62, corner=0.22), "web/favicon.png")
    for size in (192, 512):
        save(icon(size, letter=0.52, corner=0.225), f"web/icons/icon-{size}.png")
        save(icon(size, letter=0.44), f"web/icons/maskable-{size}.png", opaque=True)
    save(icon(180, letter=0.52), "web/icons/apple-touch-icon.png", opaque=True)

    # Android: one drawing for all sizes, and pictures for launchers before Android 8
    res = "android/app/src/main/res"
    for name, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        save(icon(size, letter=0.52, corner=0.225), f"{res}/mipmap-{name}/ic_launcher.png")
    write(f"{res}/drawable/ic_launcher_foreground.xml", vector(108, 108, x=54, y=54, letter=44))
    write(f"{res}/drawable/ic_launcher_monochrome.xml", vector(108, 108, x=54, y=54, letter=44, mono=True))
    # The first picture of the app: the letter on the land of the coast, in ink by day and light by night
    write(f"{res}/drawable/letter.xml", vector(288, 288, x=144, y=144, letter=96, tint="@color/letter"))

    # iOS rounds the corners by itself and allows no transparency
    icons = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for file in sorted(icons.glob("Icon-App-*.png")):
        points, scale = file.stem.removeprefix("Icon-App-").split("@")
        size = round(float(points.split("x")[0]) * int(scale.rstrip("x")))
        save(icon(size, letter=0.52), file.relative_to(ROOT), opaque=True)
    launch = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for scale, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        save(icon(96 * scale, letter=1, ground=None, pen=INK), f"{launch}/LaunchImage{suffix}.png")
        save(icon(96 * scale, letter=1, ground=None, pen=EVENING, sun=EVENING_SUN), f"{launch}/LaunchImageEvening{suffix}.png")


if __name__ == "__main__":
    main()
