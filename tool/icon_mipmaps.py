"""build/icon/*.png dosyalarını Android mipmap klasörlerine boyutlandırıp kopyalar.

Önce: flutter test test/icon_gen_test.dart --dart-define=ICON=1
Sonra: python tool/icon_mipmaps.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "build" / "icon"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
# yoğunluk: (eski kare ikon, uyarlanabilir katman) piksel boyu
SIZES = {"mdpi": (48, 108), "hdpi": (72, 162), "xhdpi": (96, 216),
         "xxhdpi": (144, 324), "xxxhdpi": (192, 432)}

full = Image.open(SRC / "full.png").convert("RGBA")
fg = Image.open(SRC / "foreground.png").convert("RGBA")
bg = Image.open(SRC / "background.png").convert("RGBA")
for d, (legacy, layer) in SIZES.items():
    out = RES / f"mipmap-{d}"
    full.resize((legacy, legacy), Image.LANCZOS).save(out / "ic_launcher.png")
    fg.resize((layer, layer), Image.LANCZOS).save(out / "ic_launcher_foreground.png")
    bg.resize((layer, layer), Image.LANCZOS).save(out / "ic_launcher_background.png")
    print(f"{d}: {legacy}px, {layer}px")
full.resize((512, 512), Image.LANCZOS).save(ROOT / "docs" / "icon_512.png")
print("docs/icon_512.png")
