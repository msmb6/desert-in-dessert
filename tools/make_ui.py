"""UI 스킨 텍스처 생성기 (9-slice 용 PNG) — 사막/이집트 테마
  python3 tools/make_ui.py 3d/assets/ui
모두 이 스크립트로 만든 오리지널 그림. 색/모양을 바꾸고 싶으면 여기서 고치고 다시 실행.
"""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
SS = 4  # 슈퍼샘플링
rng = np.random.default_rng(3)


def save(img, name, size):
    img = img.resize(size, Image.LANCZOS)
    img.save(os.path.join(OUT, name))


def rgba(c, a=255):
    return tuple(int(x) for x in c) + (a,)


def noise(w, h, scale=1.0, amt=10):
    n = rng.normal(0, 1, (h // 8 + 2, w // 8 + 2))
    n = np.array(Image.fromarray(((n - n.min()) / (np.ptp(n) + 1e-9) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 - 0.5
    f = rng.normal(0, 0.35, (h, w))
    return (n * 0.8 + f * 0.2) * amt * 2


def grain_layer(w, h, base, amt=10, streak=False):
    arr = np.zeros((h, w, 4))
    arr[..., :3] = base
    n = noise(w, h, amt=amt)
    if streak:   # 나뭇결 (가로 줄)
        y = np.arange(h)[:, None]
        x = np.arange(w)[None, :]
        n += np.sin(y * 0.09 + np.sin(x * 0.006) * 3 + rng.normal(0, .1, (h, 1))) * amt * 0.5
    arr[..., :3] += n[..., None]
    arr[..., 3] = 255
    return arr


def to_img(arr):
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def rounded_mask(w, h, r, inset=0):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([inset, inset, w - 1 - inset, h - 1 - inset], r, fill=255)
    return m


def bevel(img, mask, light=60, dark=60, width=6):
    """마스크 안쪽 가장자리에 위쪽 밝게/아래쪽 어둡게."""
    a = np.array(mask, float) / 255
    blur = np.array(mask.filter(ImageFilter.GaussianBlur(width)), float) / 255
    up = np.roll(blur, width, axis=0)
    down = np.roll(blur, -width, axis=0)
    arr = np.array(img, float)
    hi = np.clip(a - up, 0, 1)
    lo = np.clip(a - down, 0, 1)
    arr[..., :3] += (hi * light - lo * dark)[..., None]
    return to_img(arr)


def compose(*layers):
    base = layers[0]
    for l in layers[1:]:
        base = Image.alpha_composite(base, l)
    return base


def stud(d, cx, cy, r, col_hi=(255, 226, 140), col=(196, 140, 52), col_lo=(110, 70, 25)):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=rgba(col_lo))
    d.ellipse([cx - r * .8, cy - r * .85, cx + r * .8, cy + r * .7], fill=rgba(col))
    d.ellipse([cx - r * .45, cy - r * .6, cx + r * .15, cy - r * .05], fill=rgba(col_hi, 220))


def diamond(d, cx, cy, r, col):
    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=rgba(col))


# ── 큰 창: 짙은 호두나무 + 금빛 테두리 + 모서리 장식 ─────────────
def window_frame(name, wood=(46, 30, 20), trim=(201, 150, 66), size=96, shadow=True):
    S = size * SS
    pad = 6 * SS if shadow else 0
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    if shadow:
        sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([pad, pad + 3 * SS, S - 1 - pad // 2, S - 1], 14 * SS, fill=(0, 0, 0, 120))
        img = compose(img, sh.filter(ImageFilter.GaussianBlur(4 * SS)))
    inner = [pad, pad, S - 1 - pad, S - 1 - pad]
    w = S
    # 바깥 어두운 선
    m_out = rounded_mask(S, S, 12 * SS, pad)
    dark = Image.new("RGBA", (S, S), rgba((40, 22, 10)))
    img = Image.composite(dark, img, m_out)
    # 금빛 테두리
    m_trim = rounded_mask(S, S, 11 * SS, pad + 2 * SS)
    tr = to_img(grain_layer(S, S, trim, 8))
    tr = bevel(tr, m_trim, 70, 70, 2 * SS)
    img = Image.composite(tr, img, m_trim)
    # 안쪽 어두운 선
    m_line = rounded_mask(S, S, 8 * SS, pad + 6 * SS)
    img = Image.composite(Image.new("RGBA", (S, S), rgba((52, 30, 14))), img, m_line)
    # 나무 판
    m_wood = rounded_mask(S, S, 7 * SS, pad + 7 * SS)
    wd = to_img(grain_layer(S, S, wood, 7, streak=True))
    # 안쪽 그림자 (위쪽)
    arr = np.array(wd, float)
    yy = np.arange(S)[:, None] - (pad + 7 * SS)
    arr[..., :3] -= np.clip(18 - yy / SS * 1.8, 0, 18)[..., None]
    wd = to_img(arr)
    img = Image.composite(wd, img, m_wood)
    d = ImageDraw.Draw(img)
    # 모서리 장식: 금 징 + 작은 마름모
    c = pad + 4 * SS
    for (x, y) in [(c, c), (S - 1 - c, c), (c, S - 1 - c), (S - 1 - c, S - 1 - c)]:
        stud(d, x, y, 4.2 * SS)
    for x in (S // 2,):
        diamond(d, x, pad + 4 * SS, 3 * SS, (120, 190, 220))   # 청금석
        diamond(d, x, S - 1 - pad - 4 * SS, 3 * SS, (120, 190, 220))
    save(img, name, (size, size))


# ── 작은 판(카드/줄): 안으로 파인 홈 ─────────────────────────
def inset(name, base=(58, 39, 26), size=48, r=8, border=(30, 18, 10), glow=None):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    m = rounded_mask(S, S, r * SS, 0)
    img = Image.composite(Image.new("RGBA", (S, S), rgba(border)), img, m)
    m2 = rounded_mask(S, S, (r - 1) * SS, int(1.5 * SS))
    lay = to_img(grain_layer(S, S, base, 5))
    arr = np.array(lay, float)
    yy = np.arange(S)[:, None] / SS
    arr[..., :3] -= np.clip(14 - yy * 2.2, 0, 14)[..., None]     # 위쪽 안 그림자
    arr[..., :3] += np.clip((yy - (size - 4)) * 6, 0, 18)[..., None]  # 아래 밝은 선
    img = Image.composite(to_img(arr), img, m2)
    if glow:
        g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(g).rounded_rectangle([SS, SS, S - 1 - SS, S - 1 - SS], (r - 1) * SS, outline=rgba(glow), width=int(2 * SS))
        img = compose(img, g)
    save(img, name, (size, size))


# ── 버튼: 아래 '턱'이 있는 입체 버튼 ──────────────────────────
def button(name, face, lip, size=(64, 48), pressed=False, hover=False, flat=False):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    lip_h = 0 if (pressed or flat) else 5 * SS
    top = 5 * SS if pressed else 0
    if flat:
        top = 2 * SS
    r = 9 * SS
    d = ImageDraw.Draw(img)
    # 아래 그림자
    d.rounded_rectangle([0, top + 2 * SS, W - 1, H - 1], r, fill=(0, 0, 0, 90))
    # 테두리 (진한 갈색)
    d.rounded_rectangle([0, top, W - 1, H - 1 - 1 * SS], r, fill=rgba((44, 24, 10)))
    # 턱
    d.rounded_rectangle([int(1.5 * SS), top + int(1.5 * SS), W - 1 - int(1.5 * SS), H - 1 - int(2.5 * SS)], r - 2 * SS, fill=rgba(lip))
    # 면
    fc = tuple(min(255, c + (14 if hover else 0)) for c in face)
    m = rounded_mask(W, H, r - 2 * SS, 0)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([int(1.5 * SS), top + int(1.5 * SS), W - 1 - int(1.5 * SS), H - 1 - int(2.5 * SS) - lip_h], r - 2 * SS, fill=255)
    lay = to_img(grain_layer(W, H, fc, 4))
    arr = np.array(lay, float)
    yy = (np.arange(H)[:, None] - top) / (H - top - lip_h)
    arr[..., :3] += (np.clip(0.45 - yy, 0, 1) * 70)[..., None]   # 위쪽 광택
    arr[..., :3] -= (np.clip(yy - 0.7, 0, 1) * 40)[..., None]
    img = Image.composite(to_img(arr), img, m)
    # 위쪽 하이라이트 선
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([int(4 * SS), top + int(3 * SS), W - 1 - int(4 * SS), top + int(6 * SS)], 2 * SS, fill=(255, 255, 255, 70 if not flat else 30))
    save(img, name, size)


# ── 진행 막대 ──────────────────────────────────────────────
def bar_track(name, size=(48, 20)):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, W - 1, H - 1], H // 2, fill=rgba((28, 16, 8)))
    d.rounded_rectangle([SS, SS, W - 1 - SS, H - 1 - SS], H // 2 - SS, fill=rgba((62, 42, 28)))
    d.rounded_rectangle([2 * SS, 2 * SS, W - 1 - 2 * SS, 6 * SS], 3 * SS, fill=rgba((20, 12, 6), 120))
    save(img, name, size)


def bar_fill(name, size=(48, 20)):
    # 흰빛 바탕 → modulate 로 색을 입힘
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([2 * SS, 2 * SS, W - 1 - 2 * SS, H - 1 - 2 * SS], H // 2 - 2 * SS, fill=255)
    arr = np.zeros((H, W, 4))
    yy = np.arange(H)[:, None] / H
    v = 205 + 50 * np.clip(1 - np.abs(yy - 0.32) * 4, 0, 1) - 60 * np.clip(yy - 0.6, 0, 1) * 2
    arr[..., 0] = v; arr[..., 1] = v; arr[..., 2] = v; arr[..., 3] = 255
    # 비스듬한 줄무늬
    xx = np.arange(W)[None, :]
    arr[..., :3] -= (((xx + np.arange(H)[:, None]) // (5 * SS)) % 2 * 14)[..., None]
    img = Image.composite(to_img(arr), img, m)
    save(img, name, size)


# ── 상단바 알약(돈 등) ─────────────────────────────────────
def pill(name, size=(64, 40)):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 2 * SS, W - 1, H - 1], H // 2, fill=(0, 0, 0, 90))
    d.rounded_rectangle([0, 0, W - 1, H - 1 - 2 * SS], H // 2, fill=rgba((36, 20, 8), 235))
    d.rounded_rectangle([int(2 * SS), int(2 * SS), W - 1 - int(2 * SS), H - 1 - int(4 * SS)], H // 2 - 2 * SS, fill=rgba((70, 46, 28), 235))
    d.rounded_rectangle([int(6 * SS), int(4 * SS), W - 1 - int(6 * SS), int(8 * SS)], 2 * SS, fill=(255, 230, 180, 40))
    save(img, name, size)


# ── 아이콘 동그라미 / 배지 ──────────────────────────────────
def circle(name, col, size=40, ring=(44, 24, 10)):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, S - 1, S - 1], fill=rgba(ring))
    d.ellipse([2 * SS, 2 * SS, S - 1 - 2 * SS, S - 1 - 2 * SS], fill=rgba(col))
    d.ellipse([6 * SS, 4 * SS, S - 1 - 6 * SS, S // 2], fill=(255, 255, 255, 60))
    save(img, name, (size, size))


# ── 탭 ────────────────────────────────────────────────────
def tab(name, face, size=(64, 44), active=False):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    top = 0 if active else 5 * SS
    d.rounded_rectangle([0, top, W - 1, H + 20 * SS], 10 * SS, fill=rgba((40, 22, 10)))
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([2 * SS, top + 2 * SS, W - 1 - 2 * SS, H + 20 * SS], 8 * SS, fill=255)
    lay = to_img(grain_layer(W, H, face, 5))
    arr = np.array(lay, float)
    yy = (np.arange(H)[:, None] - top) / H
    arr[..., :3] += (np.clip(0.4 - yy, 0, 1) * 60)[..., None]
    img = Image.composite(to_img(arr), img, m)
    save(img, name, size)


# 만들기
window_frame("window.png")
window_frame("window_light.png", wood=(236, 214, 170), trim=(176, 120, 50))   # 파피루스 (팝업)
window_frame("window_pink.png", wood=(255, 240, 238), trim=(214, 130, 150))    # 디저트
inset("card.png")
inset("card_gold.png", base=(78, 56, 28), glow=(240, 196, 90))
inset("card_green.png", base=(48, 62, 32), glow=(150, 210, 100))
inset("card_dim.png", base=(40, 32, 26))
inset("card_red.png", base=(74, 34, 38), glow=(240, 130, 140))
inset("card_light.png", base=(226, 200, 152), border=(120, 80, 40))
inset("hud.png", base=(44, 28, 18), size=48, r=12)
for kind, face, lip in [("gold", (232, 168, 64), (150, 92, 30)), ("green", (118, 184, 76), (62, 110, 38)),
                        ("pink", (240, 160, 182), (178, 92, 118)), ("blue", (96, 160, 214), (46, 92, 140)),
                        ("red", (214, 96, 84), (130, 46, 40))]:
    button(f"btn_{kind}.png", face, lip)
    button(f"btn_{kind}_hover.png", face, lip, hover=True)
    button(f"btn_{kind}_pressed.png", face, lip, pressed=True)
button("btn_off.png", (92, 78, 66), (60, 50, 42), flat=True)
bar_track("bar_track.png")
bar_fill("bar_fill.png")
pill("pill.png")
circle("badge.png", (220, 60, 50), 24)
circle("icon_bg.png", (232, 168, 64), 40)
tab("tab_on.png", (232, 168, 64), active=True)
tab("tab_off.png", (120, 88, 58))
print("ok", sorted(os.listdir(OUT)))


# ── 아이콘: Kenney Game Icons(CC0, 흰 실루엣)에 색 + 진한 외곽선, 없는 건 직접 그림 ──
ICON_SRC = os.environ.get("ICON_SRC", "/tmp/kmir/gameicons/PNG/White/2x")
ICON_SRC2 = os.environ.get("ICON_SRC2", "/tmp/kmir/gameicons-expansion/PNG/White/2x")


def outlined(sil, fill, size=48, outline=(44, 24, 10), ow=3, hi=True):
    """sil: L 마스크 (아무 크기). 색을 채우고 외곽선·위쪽 광택을 넣어 size 로."""
    S = size * SS
    m = sil.resize((S - 2 * ow * SS - 4 * SS, S - 2 * ow * SS - 4 * SS), Image.LANCZOS)
    base = Image.new("L", (S, S), 0)
    base.paste(m, (ow * SS + 2 * SS, ow * SS + 2 * SS))
    o = base.filter(ImageFilter.MaxFilter(ow * 2 * SS + 1))
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    img = Image.composite(Image.new("RGBA", (S, S), rgba(outline)), img, o)
    arr = np.zeros((S, S, 4)); arr[..., :3] = fill; arr[..., 3] = 255
    if hi:
        yy = np.arange(S)[:, None] / S
        arr[..., :3] += (np.clip(0.5 - yy, 0, 1) * 70)[..., None]
        arr[..., :3] -= (np.clip(yy - 0.6, 0, 1) * 70)[..., None]
    img = Image.composite(to_img(arr), img, base)
    return img.resize((size, size), Image.LANCZOS)


def from_kenney(fname):
    for d in (ICON_SRC, ICON_SRC2):
        p = os.path.join(d, fname)
        if os.path.exists(p):
            return Image.open(p).convert("RGBA").split()[3]
    raise FileNotFoundError(fname)


def draw_sil(fn, n=400):
    m = Image.new("L", (n, n), 0)
    fn(ImageDraw.Draw(m), n)
    return m


def sack(d, n):
    d.ellipse([n * .12, n * .32, n * .88, n * .98], fill=255)
    d.polygon([(n * .34, n * .38), (n * .66, n * .38), (n * .6, n * .2), (n * .4, n * .2)], fill=255)
    d.polygon([(n * .3, n * .2), (n * .5, n * .02), (n * .7, n * .2)], fill=255)
    d.rectangle([n * .33, n * .25, n * .67, n * .3], fill=0)


def cake(d, n):
    d.rounded_rectangle([n * .1, n * .5, n * .9, n * .95], n * .06, fill=255)
    d.rounded_rectangle([n * .2, n * .25, n * .8, n * .52], n * .06, fill=255)
    for k in range(5):
        x = n * (.18 + k * .16)
        d.ellipse([x - n * .08, n * .44, x + n * .08, n * .6], fill=255)
    d.rectangle([n * .46, n * .05, n * .54, n * .24], fill=255)
    d.ellipse([n * .43, n * .0, n * .57, n * .1], fill=255)


def sand(d, n):
    d.polygon([(n * .02, n * .95), (n * .4, n * .25), (n * .55, n * .45), (n * .68, n * .32), (n * .98, n * .95)], fill=255)


def needle(d, n):
    d.polygon([(n * .9, n * .08), (n * .96, n * .14), (n * .18, n * .92), (n * .1, n * .9), (n * .08, n * .84)], fill=255)
    d.ellipse([n * .74, n * .1, n * .9, n * .26], fill=0)


def build(d, n):   # 망치
    d.rounded_rectangle([n * .15, n * .1, n * .75, n * .38], n * .05, fill=255)
    d.polygon([(n * .4, n * .35), (n * .55, n * .35), (n * .62, n * .95), (n * .48, n * .95)], fill=255)


def glass_i(d, n):   # 유리병
    d.rounded_rectangle([n * .38, n * .05, n * .62, n * .3], n * .04, fill=255)
    d.rounded_rectangle([n * .2, n * .28, n * .8, n * .95], n * .16, fill=255)


def paw(d, n):
    d.ellipse([n * .25, n * .45, n * .75, n * .92], fill=255)
    for (x, y) in ((.18, .3), (.38, .12), (.62, .12), (.82, .3)):
        d.ellipse([n * (x - .11), n * (y - .12), n * (x + .11), n * (y + .12)], fill=255)


def bolt(d, n):
    d.polygon([(n * .58, n * .02), (n * .18, n * .56), (n * .46, n * .56), (n * .36, n * .98), (n * .82, n * .4), (n * .52, n * .4)], fill=255)


GOLD, CREAM, LAPIS, PEARL, GREEN, PINK, RED = (240, 182, 60), (250, 236, 206), (90, 150, 220), (190, 236, 248), (130, 200, 90), (246, 160, 186), (230, 90, 80)
ICONS = {
    "coin": ("coin.png", GOLD), "pearl": ("diamond.png", PEARL), "workbench": ("wrench.png", CREAM),
    "merchant": ("shoppingCart.png", CREAM), "ach": ("trophy.png", GOLD), "skill": ("star.png", GOLD),
    "settings": ("gear.png", CREAM), "save": ("save.png", CREAM), "exit": ("exit.png", CREAM),
    "lock": ("locked.png", (170, 150, 130)), "medal": ("medal1.png", GOLD), "info": ("information.png", LAPIS),
    "music": ("musicOn.png", CREAM), "sound": ("audioOn.png", CREAM), "check": ("checkmark.png", GREEN),
    "plus": ("plus.png", GREEN), "flag": ("flag.png", RED), "home": ("home.png", CREAM), "cross": ("cross.png", RED),
    "trash": ("trashcan.png", CREAM), "arrow_up": ("arrowUp.png", GREEN), "play": ("next.png", GREEN),
    "sack": (sack, (214, 170, 110)), "dessert": (cake, PINK), "sand": (sand, (232, 196, 130)), "needle": (needle, (220, 230, 240)),
    "build": (build, CREAM), "glass": (glass_i, (150, 220, 230)), "cat": (paw, (250, 210, 150)), "ult": (bolt, (255, 140, 110)),
}
os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
for k, (src, col) in ICONS.items():
    sil = from_kenney(src) if isinstance(src, str) else draw_sil(src)
    outlined(sil, col).save(os.path.join(OUT, "icons", k + ".png"))
print("icons", len(ICONS))


# ── 슬라이더 손잡이 / 토글 스위치 ──────────────────────────
def knob(name, size=26):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 2 * SS, S - 1, S - 1], fill=(0, 0, 0, 90))
    d.ellipse([0, 0, S - 1, S - 1 - 2 * SS], fill=rgba((44, 24, 10)))
    d.ellipse([2 * SS, 2 * SS, S - 1 - 2 * SS, S - 1 - 4 * SS], fill=rgba((232, 168, 64)))
    d.ellipse([6 * SS, 4 * SS, S - 1 - 6 * SS, S // 2], fill=(255, 245, 200, 110))
    save(img, name, (size, size))


def switch(name, on, size=(52, 28)):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, W - 1, H - 1], H // 2, fill=rgba((40, 22, 10)))
    d.rounded_rectangle([2 * SS, 2 * SS, W - 1 - 2 * SS, H - 1 - 2 * SS], H // 2 - 2 * SS, fill=rgba((110, 180, 70) if on else (78, 60, 46)))
    d.rounded_rectangle([4 * SS, 3 * SS, W - 1 - 4 * SS, 7 * SS], 2 * SS, fill=(0, 0, 0, 50))
    r = H // 2 - 3 * SS
    cx = W - H // 2 if on else H // 2
    cy = H // 2
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=rgba((44, 24, 10)))
    d.ellipse([cx - r + 2 * SS, cy - r + 2 * SS, cx + r - 2 * SS, cy + r - 2 * SS], fill=rgba((250, 236, 206)))
    d.ellipse([cx - r * .5, cy - r * .7, cx + r * .3, cy - r * .1], fill=(255, 255, 255, 120))
    save(img, name, size)


knob("knob.png")
switch("switch_on.png", True)
switch("switch_off.png", False)
print("extras ok")


# ── 알림 리본 (배너 뒤) ─────────────────────────────────────
def ribbon(name, size=(160, 56)):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    n = 16 * SS
    body = [(0, 4 * SS), (W - 1, 4 * SS), (W - 1 - n, H // 2), (W - 1, H - 1 - 4 * SS), (0, H - 1 - 4 * SS), (n, H // 2)]
    sh = [(x, y + 3 * SS) for x, y in body]
    d.polygon(sh, fill=(0, 0, 0, 90))
    d.polygon(body, fill=rgba((52, 28, 12), 235))
    inner = [(4 * SS, 8 * SS), (W - 1 - 4 * SS, 8 * SS), (W - 1 - n - 3 * SS, H // 2), (W - 1 - 4 * SS, H - 1 - 8 * SS), (4 * SS, H - 1 - 8 * SS), (n + 3 * SS, H // 2)]
    d.polygon(inner, fill=rgba((150, 52, 40), 240))
    d.line([(n + 6 * SS, 11 * SS), (W - 1 - n - 6 * SS, 11 * SS)], fill=(255, 210, 150, 90), width=2 * SS)
    d.line([(n + 6 * SS, H - 12 * SS), (W - 1 - n - 6 * SS, H - 12 * SS)], fill=(240, 182, 60, 200), width=int(1.5 * SS))
    d.line([(n + 6 * SS, 12 * SS + 2 * SS), (W - 1 - n - 6 * SS, 12 * SS + 2 * SS)], fill=(240, 182, 60, 200), width=int(1.5 * SS))
    save(img, name, size)


ribbon("ribbon.png")
print("ribbon ok")
