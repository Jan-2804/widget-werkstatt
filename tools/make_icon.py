from PIL import Image, ImageDraw, ImageFilter, ImageFont
import math, os

S = 1024
img = Image.new("RGBA", (S, S), (7, 9, 18, 255))

# Hintergrund-Verlauf
bg = Image.new("RGBA", (S, S))
px = bg.load()
for y in range(S):
    for x in range(S):
        t = (x + y) / (2 * S)
        r = int(20 + (7 - 20) * t)
        g = int(16 + (9 - 16) * t)
        b = int(46 + (24 - 46) * t)
        px[x, y] = (r, g, b, 255)
img = bg

# Glows
def glow(cx, cy, rad, color, strength=1.0):
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=color + (int(255 * strength),))
    layer = layer.filter(ImageFilter.GaussianBlur(rad * 0.55))
    return Image.alpha_composite(img, layer)

img = glow(820, 180, 330, (125, 92, 255), 0.55)
img = glow(200, 860, 300, (61, 209, 242), 0.40)

# Ring
cx, cy = S // 2, S // 2 + 10
R = 320
W = 78
start_deg, span_deg = -210, 285

# Track
track = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(track)
d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=(255, 255, 255, 30), width=W)
img = Image.alpha_composite(img, track)

# Farbverlauf-Arc
mask = Image.new("L", (S, S), 0)
md = ImageDraw.Draw(mask)
steps = 360
for i in range(steps):
    a0 = start_deg + span_deg * i / steps
    a1 = start_deg + span_deg * (i + 1) / steps + 0.6
    md.arc([cx - R, cy - R, cx + R, cy + R], start=a0, end=a1, fill=255, width=W)
# runde Enden
for a in (start_deg, start_deg + span_deg):
    ex = cx + (R - W / 2) * math.cos(math.radians(a))
    ey = cy + (R - W / 2) * math.sin(math.radians(a))
    md.ellipse([ex - W / 2, ey - W / 2, ex + W / 2, ey + W / 2], fill=255)

grad = Image.new("RGBA", (S, S))
gp = grad.load()
c1 = (125, 92, 255)
c2 = (61, 209, 242)
for y in range(S):
    for x in range(S):
        t = max(0.0, min(1.0, ((x - (cx - R)) / (2 * R) * 0.55 + (y - (cy - R)) / (2 * R) * 0.45)))
        gp[x, y] = (
            int(c1[0] + (c2[0] - c1[0]) * t),
            int(c1[1] + (c2[1] - c1[1]) * t),
            int(c1[2] + (c2[2] - c1[2]) * t),
            255,
        )
arc_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
arc_layer.paste(grad, (0, 0), mask)
# Glühen unter dem Arc
glow_layer = arc_layer.filter(ImageFilter.GaussianBlur(26))
img = Image.alpha_composite(img, Image.eval(glow_layer, lambda v: v))  # keep alpha
img = Image.alpha_composite(img, arc_layer)

# Leuchtpunkt am Arc-Ende
end_deg = start_deg + span_deg
ex = cx + (R - W / 2) * math.cos(math.radians(end_deg))
ey = cy + (R - W / 2) * math.sin(math.radians(end_deg))
dot = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dd = ImageDraw.Draw(dot)
dd.ellipse([ex - 34, ey - 34, ex + 34, ey + 34], fill=(255, 255, 255, 235))
img = Image.alpha_composite(img, dot.filter(ImageFilter.GaussianBlur(6)))

# Schrift
draw = ImageDraw.Draw(img)
FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "C:/Windows/Fonts/segoeuib.ttf",
    "C:/Windows/Fonts/arialbd.ttf",
]
font_path = next(p for p in FONT_CANDIDATES if os.path.exists(p))
font_big = ImageFont.truetype(font_path, 250)
font_small = ImageFont.truetype(font_path, 52)

def center_text(text, font, y, fill, spacing=0):
    # tracking manuell
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = (S - total) / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill)
        x += w + spacing

center_text("24", font_big, cy - 195, (255, 255, 255, 255), spacing=-6)
center_text("TAGE", font_small, cy + 92, (165, 155, 255, 255), spacing=10)

img = img.convert("RGB")
img.save("WidgetWerkstatt/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png", optimize=True)
img.save("altstore/icon.png", optimize=True)
print("ok", img.size, font_path)
