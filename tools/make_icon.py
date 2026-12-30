"""Draw the 1024x1024 opaque app icon for Compile Errors: The Bell Tower."""
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon.png"
FONTS = ROOT / "assets" / "fonts"
W = H = 1024

BG_TOP = (18, 14, 25)
BG_BOT = (36, 27, 50)
img = Image.new("RGB", (W, H), BG_TOP)
d = ImageDraw.Draw(img)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=(
        int(BG_TOP[0] + (BG_BOT[0] - BG_TOP[0]) * t),
        int(BG_TOP[1] + (BG_BOT[1] - BG_TOP[1]) * t),
        int(BG_TOP[2] + (BG_BOT[2] - BG_TOP[2]) * t),
    ))

glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse([W // 2 - 470, 20, W // 2 + 470, 930], fill=(255, 203, 112, 52))
glow = glow.filter(ImageFilter.GaussianBlur(92))
img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
d = ImageDraw.Draw(img)

for x in range(0, W, 86):
    d.line([(x, 0), (x, H)], fill=(62, 47, 78), width=2)
for y in range(0, H, 74):
    off = 43 if (y // 74) % 2 else 0
    d.line([(0, y), (W, y)], fill=(62, 47, 78), width=2)
    for x in range(off, W, 86):
        d.line([(x, y), (x, min(H, y + 74))], fill=(62, 47, 78), width=2)

cx, cy, R = 512, 428, 348
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(sh)
sd.ellipse([cx - R - 18, cy - R + 26, cx + R + 18, cy + R + 44], fill=(0, 0, 0, 205))
sh = sh.filter(ImageFilter.GaussianBlur(30))
img = Image.alpha_composite(img.convert("RGBA"), sh).convert("RGB")
d = ImageDraw.Draw(img)
d.ellipse([cx - R - 12, cy - R - 12, cx + R + 12, cy + R + 12], fill=(92, 56, 25))
d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(198, 132, 58))
d.ellipse([cx - R + 12, cy - R + 12, cx + R - 12, cy + R - 12], fill=(255, 226, 164))
d.ellipse([cx - R + 22, cy - R + 22, cx + R - 22, cy + R - 22], fill=(198, 132, 58))
d.ellipse([cx - R + 38, cy - R + 38, cx + R - 38, cy + R - 38], fill=(23, 17, 30))
d.ellipse([cx - R + 50, cy - R + 50, cx + R - 50, cy + R - 50], outline=(91, 154, 168), width=4)
for k in range(24):
    ang = k * math.tau / 24.0
    r1 = R - 4
    r2 = R + 8
    d.line([(cx + math.cos(ang) * r1, cy + math.sin(ang) * r1),
            (cx + math.cos(ang) * r2, cy + math.sin(ang) * r2)],
           fill=(70, 42, 16), width=3 if k % 3 else 5)

n = 4
cell = 116
gap = 4
demo = [[4, 1, 3, 2], [1, 3, 2, 4], [2, 4, 1, 3], [3, 2, 4, 1]]
total = n * cell
ox = cx - total // 2
oy = cy - total // 2 + 18
f_num = ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 78)
for r in range(n):
    for c in range(n):
        x0 = ox + c * cell + gap
        y0 = oy + r * cell + gap
        x1 = x0 + cell - gap * 2
        y1 = y0 + cell - gap * 2
        g = (r, c) in ((0, 0), (1, 1), (2, 2))
        d.rounded_rectangle([x0, y0, x1, y1], radius=8,
                            fill=(138, 100, 54) if g else (238, 226, 204),
                            outline=(241, 194, 106) if g else (178, 155, 122), width=4)
        d.line([(x0 + 6, y0 + 4), (x1 - 6, y0 + 4)], fill=(255, 244, 220) if not g else (206, 164, 104), width=3)
        val = demo[r][c]
        d.text(((x0 + x1) // 2, (y0 + y1) // 2 - 6), str(val), font=f_num,
               fill=(38, 24, 16) if g else (52, 34, 57), anchor="mm")

f_clue = ImageFont.truetype(str(FONTS / "ShareTechMono-Regular.ttf"), 34)
top_c = [1, 2, 2, 1]
bot_c = [1, 2, 2, 2]
left_c = [1, 3, 2, 2]
right_c = [2, 1, 2, 3]
for c in range(n):
    mx = ox + c * cell + cell // 2
    d.text((mx, oy - 28), str(top_c[c]), font=f_clue, fill=(255, 226, 166), anchor="mm")
    d.polygon([(mx - 9, oy - 12), (mx + 9, oy - 12), (mx, oy - 2)], fill=(241, 194, 106))
    d.text((mx, oy + total + 30), str(bot_c[c]), font=f_clue, fill=(255, 226, 166), anchor="mm")
    d.polygon([(mx - 9, oy + total + 12), (mx + 9, oy + total + 12), (mx, oy + total + 2)], fill=(241, 194, 106))
for r in range(n):
    my = oy + r * cell + cell // 2
    d.text((ox - 27, my), str(left_c[r]), font=f_clue, fill=(255, 226, 166), anchor="mm")
    d.polygon([(ox - 12, my - 9), (ox - 12, my + 9), (ox - 2, my)], fill=(241, 194, 106))
    d.text((ox + total + 27, my), str(right_c[r]), font=f_clue, fill=(255, 226, 166), anchor="mm")
    d.polygon([(ox + total + 12, my - 9), (ox + total + 12, my + 9), (ox + total + 2, my)], fill=(241, 194, 106))

bx0, by0 = cx, 164
d.line([(bx0, by0 - 28), (bx0, by0 - 10)], fill=(200, 142, 70), width=7)
d.polygon([(bx0 - 28, by0 + 34), (bx0 - 21, by0 - 6), (bx0, by0 - 24),
           (bx0 + 21, by0 - 6), (bx0 + 28, by0 + 34)], fill=(241, 194, 106))
d.ellipse([bx0 - 9, by0 + 32, bx0 + 9, by0 + 50], fill=(255, 226, 164))

for k in range(4):
    ang = k * math.pi / 2 + math.pi / 4
    bx = cx + math.cos(ang) * (R - 24)
    by = cy + math.sin(ang) * (R - 24)
    d.ellipse([bx - 10, by - 10, bx + 10, by + 10], fill=(90, 56, 24))
    d.ellipse([bx - 6, by - 6, bx + 6, by + 6], fill=(255, 227, 164))

font_title = ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 86)
font_kick = ImageFont.truetype(str(FONTS / "ShareTechMono-Regular.ttf"), 38)
d.text((W // 2, 900), "THE BELL TOWER", font=font_title, fill=(241, 194, 106), anchor="mm")
d.rectangle([W // 2 - 210, 958, W // 2 + 210, 968], fill=(198, 132, 58))
d.text((W // 2, 54), "COMPILE ERRORS  /  VOLUME II", font=font_kick, fill=(155, 208, 207), anchor="mm")

img.save(OUT, "PNG")
print("wrote", OUT, img.size, img.mode)