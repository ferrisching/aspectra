from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path

ROOT = Path('/Users/cheng/WorkSpace/Projects/Display/Aspectra')
OUT = ROOT / 'Resources' / 'InstallBackground.png'
S = 2
W, H = 720 * S, 420 * S
def sc(v): return int(round(v * S))
def font(size, bold=False):
    name = 'Arial Bold.ttf' if bold else 'Arial.ttf'
    return ImageFont.truetype('/System/Library/Fonts/Supplemental/' + name, sc(size))
def chinese(size):
    return ImageFont.truetype('/System/Library/Fonts/STHeiti Medium.ttc', sc(size))

# Quiet, Apple-like neutral background with generous whitespace.
img = Image.new('RGB', (W, H), (245, 245, 247))
draw = ImageDraw.Draw(img)
icon = Image.open(ROOT / 'Resources' / 'AppIcon-1024.png').convert('RGBA').resize((sc(46), sc(46)), Image.Resampling.LANCZOS)
img.paste(icon, (sc(40), sc(32)), icon)

draw.text((sc(100), sc(35)), 'Aspectra', font=font(28, True), fill=(29, 29, 31))
draw.text((sc(100), sc(78)), 'HiDPI virtual displays for headless Macs', font=font(15), fill=(110, 110, 115))
draw.text((sc(40), sc(139)), 'Drag Aspectra to Applications to install', font=font(17, True), fill=(29, 29, 31))
draw.text((sc(40), sc(169)), '拖拽到“应用程序”完成安装', font=chinese(12), fill=(110, 110, 115))
# Brand-matched gradient arrow with rounded caps and a soft shadow.
mask = Image.new('L', (W, H), 0)
md = ImageDraw.Draw(mask)
stroke = sc(3)
md.line((sc(280), sc(238), sc(415), sc(238)), fill=255, width=stroke)
md.ellipse((sc(278.5), sc(236.5), sc(281.5), sc(239.5)), fill=255)
md.ellipse((sc(413.5), sc(236.5), sc(416.5), sc(239.5)), fill=255)
md.line((sc(415), sc(220), sc(440), sc(238), sc(415), sc(256)), fill=255, width=stroke, joint='curve')
for x, y in [(415, 220), (440, 238), (415, 256)]:
    md.ellipse((sc(x - 1.5), sc(y - 1.5), sc(x + 1.5), sc(y + 1.5)), fill=255)
shadow = mask.filter(ImageFilter.GaussianBlur(sc(2)))
shadow_layer = Image.new('RGB', (W, H), (150, 164, 190))
img.paste(shadow_layer, (0, sc(2)), shadow)
gradient = Image.new('RGB', (W, H))
gp = gradient.load()
for x in range(W):
    t = max(0.0, min(1.0, (x / S - 280) / 160))
    c = tuple(int((68, 202, 226)[i] * (1 - t) + (133, 104, 246)[i] * t) for i in range(3))
    for y in range(H): gp[x, y] = c
img.paste(gradient, (0, 0), mask)
draw = ImageDraw.Draw(img)
draw.text((sc(40), sc(383)), 'macOS 14+  ·  Apple Silicon', font=font(12), fill=(134, 134, 139))

img.resize((720, 420), Image.Resampling.LANCZOS).save(OUT, optimize=True)
print(OUT)
