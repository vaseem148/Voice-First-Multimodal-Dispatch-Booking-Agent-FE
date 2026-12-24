"""Fetches the fonts for what the typeface of Nida does not have: emoji, Hindi, Bengali, Malayalam, Tamil, Russian, Greek.

    python tool/assets/web_fonts.py <folder of the Flutter SDK>

On phones the system has them. On the web the engine of Flutter asks for a font as soon as such a character is on the screen, normally at Google;
web/flutter_bootstrap.js sends it to web/fonts instead. The names contain versions that belong to the engine: run this again after an update of
Flutter. test/web/fonts_test.dart says when that is needed.
"""

import re
import shutil
import sys
import urllib.request
from pathlib import Path

FAMILIES = r"Noto Color Emoji \d+|Noto Sans(?: Bengali| Devanagari| Malayalam| Tamil)?"

root = Path(__file__).resolve().parents[2]
engine = Path(sys.argv[1], "bin/cache/flutter_web_sdk/lib/ui/src/engine/font_fallback_data.dart").read_text(encoding="utf-8")
folder = root / "web/fonts"
shutil.rmtree(folder, ignore_errors=True)
for name, path in re.findall(rf"NotoFont\(\s*'({FAMILIES})',\s*'([^']+)'", engine):
    file = folder / path
    file.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(f"https://fonts.gstatic.com/s/{path}") as answer:
        file.write_bytes(answer.read())
    print(f"{name}: {file.stat().st_size / 1024:.0f} KB")
