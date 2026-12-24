"""Makes lib/design/icons.g.dart from Phosphor Icons 2.1.1 (MIT) and three pictograms drawn for Nida.

    npm pack @phosphor-icons/core@2.1.1      (then unpack it)
    python tool/assets/icons.py package/assets

Every icon lives on a grid of 256: `tint` and `line` are the two tones, `bold` is for small sizes, `fill` for coloured buttons.
Signs without a body (arrows, a cross) have the bold cut only.
"""

import re
import sys
from pathlib import Path

ASSETS = Path(sys.argv[1])

# name in Nida: name in Phosphor
ICONS = {
    # talking
    "mic": "microphone", "micOff": "microphone-slash", "stop": "stop", "keyboard": "keyboard", "camera": "camera", "photo": "image",
    "pin": "map-pin", "send": "arrow-up", "sound": "speaker-high", "soundOff": "speaker-slash", "phone": "phone", "phoneCall": "phone-call",
    "waves": "waveform", "chat": "chat-teardrop-text", "chats": "chats-teardrop", "takeover": "headset", "handBack": "arrow-u-up-left",
    # services and vehicles
    "plumbing": "drop", "electrical": "plug", "handyman": "hammer", "battery": "car-battery", "tyre": "tire", "fuel": "gas-can",
    "lockout": "key", "van": "van", "truck": "truck", "wrench": "wrench", "home": "house-simple", "door": "door-open", "parts": "package",
    # finding one's way
    "menu": "list", "more": "dots-three", "back": "caret-left", "forward": "caret-right", "down": "caret-down", "up": "caret-up",
    "sort": "caret-up-down", "arrowBack": "arrow-left", "arrowForward": "arrow-right", "external": "arrow-up-right", "search": "magnifying-glass",
    "filter": "funnel-simple", "close": "x", "plus": "plus", "minus": "minus", "check": "check", "edit": "pencil-simple", "delete": "trash",
    "copy": "copy", "refresh": "arrows-clockwise", "swap": "swap", "target": "crosshair-simple", "navigate": "navigation-arrow", "route": "path",
    "map": "map-trifold", "layers": "stack", "list": "list-bullets", "table": "table",
    # time and money
    "calendar": "calendar-blank", "clock": "clock", "timer": "timer", "history": "clock-counter-clockwise", "hurry": "fast-forward",
    "price": "tag", "receipt": "receipt", "note": "note-pencil", "trendUp": "trend-up", "trendDown": "trend-down", "chart": "chart-bar",
    # states
    "info": "info", "question": "question", "warning": "warning", "fire": "fire", "medical": "first-aid", "police": "siren", "gas": "cloud-warning",
    "shield": "shield-check", "offline": "wifi-slash", "online": "broadcast", "prohibit": "prohibit", "power": "power", "lock": "lock-simple",
    "eye": "eye", "eyeOff": "eye-slash", "bell": "bell",
    # people and settings
    "user": "user", "users": "users-three", "signOut": "sign-out", "settings": "gear-six", "language": "translate", "sun": "sun",
    "moon": "moon-stars", "device": "device-mobile", "building": "buildings", "robot": "sparkle",
}

# There is nothing inside them that could be tinted or filled.
SIGNS = {"arrowBack", "arrowForward", "back", "check", "close", "down", "external", "filter", "forward", "handBack", "list", "menu", "minus", "more",
         "plus", "refresh", "send", "sort", "trendDown", "trendUp", "up", "waves"}

# These point somewhere and are mirrored on Arabic pages.
FLIP = {"arrowBack", "arrowForward", "back", "chat", "chats", "external", "forward", "handBack", "list", "menu", "note", "signOut", "sound",
        "soundOff", "tow", "truck", "van"}

# Drawn for Nida as strokes with round ends: 16 wide in two tones, 24 in bold.
OWN = {
    "ac": ("M40 48h176a16 16 0 0 1 16 16v64a16 16 0 0 1-16 16H40a16 16 0 0 1-16-16V64a16 16 0 0 1 16-16Z",
           "M40 48h176a16 16 0 0 1 16 16v64a16 16 0 0 1-16 16H40a16 16 0 0 1-16-16V64a16 16 0 0 1 16-16ZM64 112h128M184 80h8M72 176c10 10-10 22 0 34"
           "M128 176c10 12-10 28 0 42M184 176c10 10-10 22 0 34"),
    "tow": ("M152 88h52l36 44v52H152Z",
            "M96 192h72M48 192H24a8 8 0 0 1-8-8v-32h136M216 192h16a8 8 0 0 0 8-8v-52l-34-41a8 8 0 0 0-6-3h-40a8 8 0 0 0-8 8v88M152 132h88M120 152 44 60"
            "M44 60v36a14 14 0 1 1-14 14M96 192a24 24 0 1 1-48 0a24 24 0 1 1 48 0M216 192a24 24 0 1 1-48 0a24 24 0 1 1 48 0"),
}


def paths(style: str, name: str) -> list[tuple[str, bool]]:
    file = ASSETS / style / (name + ("" if style == "regular" else f"-{style}") + ".svg")
    return [(d, "opacity" in rest) for d, rest in re.findall(r'<path d="([^"]+)"([^>]*)/>', file.read_text(encoding="utf-8"))]


out = [
    "// Made by tool/assets/icons.py from Phosphor Icons 2.1.1 (MIT, (c) Phosphor Icons). Do not edit.",
    "// dart format off",
    "import 'package:nida_app/design/icons.dart';",
    "",
    "abstract final class NIcons {",
]
for name, source in ICONS.items():
    flip = ", flip: true" if name in FLIP else ""
    bold = "".join(d for d, _ in paths("bold", source))
    if name in SIGNS:
        out.append(f"  static const {name} = NIconData.sign('{name}', bold: '{bold}'{flip});")
        continue
    duotone = paths("duotone", source)
    parts = {
        "tint": "".join(d for d, faint in duotone if faint),
        "line": "".join(d for d, faint in duotone if not faint),
        "bold": bold,
        "fill": "".join(d for d, _ in paths("fill", source)),
    }
    out.append(f"  static const {name} = NIconData('{name}', " + ", ".join(f"{k}: '{v}'" for k, v in parts.items()) + f"{flip});")
for name, (tint, stroke) in OWN.items():
    flip = ", flip: true" if name in FLIP else ""
    out.append(f"  static const {name} = NIconData.drawn('{name}', tint: '{tint}', stroke: '{stroke}'{flip});")
names = [*ICONS, *OWN]
out += ["", "  /// For the gallery.", f"  static const List<NIconData> all = [{', '.join(names)}];", "}", ""]
Path("lib/design/icons.g.dart").write_text("\n".join(out), encoding="utf-8", newline="\n")
print(len(names), "icons,", sum(map(len, out)), "characters")
