"""Generate Android launcher icons from the approved in-app wordmark.

The source is the shared transparent 3D mark embedded in brand_logo.dart.
"""
import base64
from io import BytesIO
from pathlib import Path
import re
from PIL import Image

root = Path(__file__).resolve().parents[1]
source = (root / "lib/brand_logo.dart").read_text()
match = re.search(r"base64Decode\('([^']+)'\)", source)
if not match:
    raise RuntimeError("Missing approved logo source")
im = Image.open(BytesIO(base64.b64decode(match.group(1), validate=True))).convert("RGBA")
symbol = im
bbox = symbol.getchannel("A").getbbox()
if not bbox:
    raise RuntimeError("Logo mark is empty")
symbol = symbol.crop(bbox)
for density, px in {"mdpi":48, "hdpi":72, "xhdpi":96, "xxhdpi":144, "xxxhdpi":192}.items():
    tile = Image.new("RGBA", (px, px), "#EAF5F2")
    mark = symbol.copy()
    mark.thumbnail((round(px * 0.70), round(px * 0.70)), Image.Resampling.LANCZOS)
    tile.alpha_composite(mark, ((px-mark.width)//2, (px-mark.height)//2))
    target = root / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    tile.convert("RGB").save(target)
manifest = root / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text()
text, count = re.subn(r'android:label="[^"]*"', 'android:label="Dot Tailor"', text, count=1)
if count != 1:
    raise RuntimeError("Application label not found")
manifest.write_text(text)
print("Dot Tailor launcher icons and label generated.")
