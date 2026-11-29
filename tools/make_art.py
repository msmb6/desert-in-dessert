import math, random, sys, os
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]
S = 2  # supersample
OL = (60, 35, 25)

def cat(d, cx, cy, s, look=0):
    """Draw a sitting orange cat centred at (cx,cy) with scale s (≈ body radius)."""
    w = int(max(2, s*0.06))
    org = (240, 150, 60); white = (255, 244, 230); pink = (255, 160, 170)
    # tail
    d.arc([cx+s*0.3, cy-s*0.2, cx+s*1.3, cy+s*0.9], 200, 330, fill=OL, width=int(s*0.28)+2*w)
    d.arc([cx+s*0.3, cy-s*0.2, cx+s*1.3, cy+s*0.9], 200, 330, fill=org, width=int(s*0.28))
    # body
    d.ellipse([cx-s*0.75, cy-s*0.1, cx+s*0.75, cy+s*0.95], fill=org, outline=OL, width=w)
    d.ellipse([cx-s*0.38, cy+s*0.15, cx+s*0.38, cy+s*0.9], fill=white)
    # paws
    for px in (-0.32, 0.32):
        d.ellipse([cx+s*(px-0.2), cy+s*0.75, cx+s*(px+0.2), cy+s*1.0], fill=white, outline=OL, width=w)
    hx, hy = cx + look*s*0.08, cy - s*0.45
    # ears
    for sgn in (-1, 1):
        e = [(hx+sgn*s*0.62, hy-s*0.1), (hx+sgn*s*0.55, hy-s*0.85), (hx+sgn*s*0.12, hy-s*0.45)]
        d.polygon(e, fill=org, outline=OL, width=w)
        ei = [(hx+sgn*s*0.52, hy-s*0.2), (hx+sgn*s*0.5, hy-s*0.65), (hx+sgn*s*0.25, hy-s*0.42)]
        d.polygon(ei, fill=pink)
    # head
    d.ellipse([hx-s*0.7, hy-s*0.6, hx+s*0.7, hy+s*0.5], fill=org, outline=OL, width=w)
    # stripes
    for i in (-1, 0, 1):
        d.line([hx+i*s*0.18, hy-s*0.58, hx+i*s*0.14, hy-s*0.36], fill=(205, 110, 40), width=int(s*0.07))
    d.ellipse([hx-s*0.32, hy+s*0.0, hx+s*0.32, hy+s*0.42], fill=white)
    # eyes
    for sgn in (-1, 1):
        ex = hx+sgn*s*0.28 + look*s*0.05
        d.ellipse([ex-s*0.11, hy-s*0.2, ex+s*0.11, hy+s*0.06], fill=OL)
        d.ellipse([ex-s*0.05, hy-s*0.16, ex+s*0.01, hy-s*0.09], fill=(255,255,255))
    # nose & mouth
    d.polygon([(hx-s*0.07, hy+s*0.08), (hx+s*0.07, hy+s*0.08), (hx, hy+s*0.15)], fill=pink, outline=OL)
    d.arc([hx-s*0.14, hy+s*0.1, hx, hy+s*0.24], 0, 180, fill=OL, width=w)
    d.arc([hx, hy+s*0.1, hx+s*0.14, hy+s*0.24], 0, 180, fill=OL, width=w)
    for sgn in (-1, 1):
        for k in (-1, 1):
            d.line([hx+sgn*s*0.3, hy+s*0.16, hx+sgn*s*0.85, hy+s*(0.1+k*0.08)], fill=OL, width=max(1, w//2))
    # cheeks
    for sgn in (-1, 1):
        d.ellipse([hx+sgn*s*0.45-s*0.09, hy+s*0.08, hx+sgn*s*0.45+s*0.09, hy+s*0.2], fill=(255, 170, 150))

def finish(img, path, size):
    img = img.resize(size, Image.LANCZOS)
    img.save(path)
    print("wrote", path)

# ---------- partner ----------
os.makedirs(f"{OUT}/partner", exist_ok=True)
im = Image.new("RGBA", (256*S, 256*S), (0,0,0,0)); d = ImageDraw.Draw(im)
cat(d, 118*S, 150*S, 92*S)
finish(im, f"{OUT}/partner/partner.png", (256, 256))

# ---------- comics ----------
os.makedirs(f"{OUT}/comics", exist_ok=True)
W, H = 960*S, 540*S

def sky(d, top, bot):
    for y in range(H):
        t = y / H
        d.line([0, y, W, y], fill=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3)))

def dunes(d, cols, base=0.62, seed=1):
    rnd = random.Random(seed)
    for k, col in enumerate(cols):
        y0 = H*(base + k*0.12)
        ph = rnd.random()*6; amp = H*0.05; fr = 2 + rnd.random()*2
        pts = [(0, H)] + [(x, y0 + math.sin(x/W*fr*math.pi + ph)*amp) for x in range(0, W+20, 20)] + [(W, H)]
        d.polygon(pts, fill=col, outline=OL, width=3*S)

def sun(d, x, y, r, col=(255, 230, 120)):
    d.ellipse([x-r, y-r, x+r, y+r], fill=col, outline=OL, width=3*S)

def needle(d, x, y, L, ang, col=(220, 230, 240), glow=True):
    dx, dy = math.cos(ang)*L/2, math.sin(ang)*L/2
    if glow:
        for g in range(6, 0, -1):
            r = L*0.12*g
            d.ellipse([x-r, y-r, x+r, y+r], fill=(255, 250, 200, 25))
    d.line([x-dx, y-dy, x+dx, y+dy], fill=OL, width=int(L*0.07)+4*S)
    d.line([x-dx, y-dy, x+dx, y+dy], fill=col, width=int(L*0.07))
    ex, ey = x-dx*0.85, y-dy*0.85
    d.ellipse([ex-L*0.03, ey-L*0.03, ex+L*0.03, ey+L*0.03], fill=OL)

def bricks(d, x0, y0, cols, rows, bw, bh):
    for r in range(rows):
        off = (bw/2) if r % 2 else 0
        for c in range(cols):
            x = x0 + c*bw + off; y = y0 + r*bh
            d.rectangle([x, y, x+bw, y+bh], fill=(178, 78, 52), outline=(90, 40, 30), width=3*S)

def pyramid(d, cx, by, half, h, col=(222, 180, 100), dark=(180, 140, 70)):
    d.polygon([(cx-half, by), (cx, by-h), (cx+half, by)], fill=col, outline=OL, width=4*S)
    d.polygon([(cx, by-h), (cx+half, by), (cx+half*0.25, by)], fill=dark)
    n = 9
    for i in range(1, n):
        y = by - h*i/n; hw = half*(1-i/n)
        d.line([cx-hw, y, cx+hw, y], fill=(150, 110, 60), width=2*S)

def new():
    im = Image.new("RGB", (W, H)); return im, ImageDraw.Draw(im, "RGBA")

SAND = [(238, 205, 140), (225, 185, 115), (210, 165, 95)]

# stage_1 -----
im, d = new(); sky(d, (120, 190, 240), (255, 220, 170)); sun(d, W*0.8, H*0.22, 70*S); dunes(d, SAND, seed=3)
finish(im, f"{OUT}/comics/stage1_1.png", (960, 540))

im, d = new(); sky(d, (40, 30, 80), (150, 80, 120))
for i in range(60):
    rx, ry = random.random()*W, random.random()*H*0.6; d.ellipse([rx-2*S, ry-2*S, rx+2*S, ry+2*S], fill=(255, 255, 220))
needle(d, W*0.5, H*0.38, 260*S, -0.6)
for i in range(7):
    a = i/7*math.tau; needle(d, W*0.5+math.cos(a)*300*S, H*0.4+math.sin(a)*150*S, 60*S, a, glow=False)
dunes(d, [(150, 110, 90), (120, 85, 70)], base=0.75, seed=5)
finish(im, f"{OUT}/comics/stage1_2.png", (960, 540))

im, d = new(); sky(d, (255, 200, 140), (255, 235, 190)); dunes(d, SAND, base=0.7, seed=8)
cat(d, W*0.5, H*0.5, 150*S, look=1)
finish(im, f"{OUT}/comics/stage1_3.png", (960, 540))

# stage_4 -----
im, d = new(); sky(d, (120, 190, 240), (255, 220, 170)); dunes(d, SAND[:2], base=0.7, seed=11)
bricks(d, W*0.1, H*0.35, 6, 5, 90*S, 45*S)
cat(d, W*0.78, H*0.6, 110*S, look=-1)
finish(im, f"{OUT}/comics/stage4_1.png", (960, 540))

im, d = new(); sky(d, (255, 230, 200), (255, 210, 160))
bricks(d, W*0.05, H*0.1, 10, 9, 100*S, 50*S)
d.polygon([(W*0.45, H*0.3), (W*0.55, H*0.45), (W*0.48, H*0.55), (W*0.6, H*0.75)], outline=OL, width=8*S)
finish(im, f"{OUT}/comics/stage4_2.png", (960, 540))

# stage_7 -----
im, d = new(); sky(d, (90, 70, 60), (200, 150, 100))
for i in range(40):
    y = random.random()*H; x = random.random()*W
    d.arc([x-200*S, y-30*S, x+200*S, y+30*S], 190, 340, fill=(240, 210, 160, 160), width=4*S)
dunes(d, [(190, 150, 100), (160, 120, 80)], base=0.72, seed=21)
cat(d, W*0.3, H*0.62, 90*S, look=1)
finish(im, f"{OUT}/comics/stage7_1.png", (960, 540))

# stage_10 -----
im, d = new(); sky(d, (50, 20, 60), (230, 120, 80)); sun(d, W*0.5, H*0.55, 120*S, (255, 140, 80))
pyramid(d, W*0.5, H*0.8, 360*S, 380*S); dunes(d, [(200, 150, 90)], base=0.8, seed=31)
finish(im, f"{OUT}/comics/stage10_1.png", (960, 540))

im, d = new(); sky(d, (230, 120, 80), (255, 200, 150))
pyramid(d, W*0.7, H*1.2, 600*S, 900*S)
cat(d, W*0.22, H*0.62, 130*S, look=1)
finish(im, f"{OUT}/comics/stage10_2.png", (960, 540))

# ending -----
im, d = new(); sky(d, (255, 240, 200), (255, 200, 140))
for i in range(24):
    a = i/24*math.tau; d.line([W*0.5, H*0.45, W*0.5+math.cos(a)*900*S, H*0.45+math.sin(a)*900*S], fill=(255, 255, 230, 120), width=18*S)
needle(d, W*0.5, H*0.45, 360*S, -0.5)
dunes(d, SAND, base=0.78, seed=41)
finish(im, f"{OUT}/comics/ending_1.png", (960, 540))

im, d = new(); sky(d, (255, 220, 230), (255, 240, 220))
# giant slice of cake ("dessert")
d.polygon([(W*0.15, H*0.85), (W*0.85, H*0.85), (W*0.85, H*0.45), (W*0.15, H*0.6)], fill=(250, 225, 170), outline=OL, width=4*S)
d.polygon([(W*0.15, H*0.6), (W*0.85, H*0.45), (W*0.85, H*0.52), (W*0.15, H*0.67)], fill=(140, 80, 50))
d.polygon([(W*0.15, H*0.72), (W*0.85, H*0.62), (W*0.85, H*0.67), (W*0.15, H*0.77)], fill=(255, 150, 170))
for i in range(6):
    x = W*(0.25+i*0.1); d.ellipse([x-22*S, H*(0.53-i*0.017)-22*S, x+22*S, H*(0.53-i*0.017)+22*S], fill=(230, 40, 60), outline=OL, width=3*S)
cat(d, W*0.55, H*0.32, 90*S, look=0)
finish(im, f"{OUT}/comics/ending_2.png", (960, 540))
