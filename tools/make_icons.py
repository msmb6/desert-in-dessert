"""스킬 그림(ui/skills)과 업적 메달(ui/ach) 만들기 (12/23)
python3 tools/make_icons.py <ComfyUI 출력 desert-in-dessert/scenes 를 복사한 폴더>
ac_*·ic_* 그림(흰 배경)을 오려 내고, 업적은 같은 종류 안의 순서대로 동·은·금 메달 테를 두름"""
import os, sys, re, math
import numpy as np
from PIL import Image, ImageDraw
SRC = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '3d')
UI = ROOT + '/assets/ui/'

def cut(name, small=0.25):
    im = Image.open(f'{SRC}/{name}_00001_.png').convert('RGB')
    im = im.resize((im.width // 2, im.height // 2), Image.NEAREST)
    a = np.asarray(im).astype(int); H, W, _ = a.shape
    close = np.abs(a - 255).sum(2) < 60
    bg = np.zeros((H, W), bool); st = [(y, x) for x in range(W) for y in (0, H-1)] + [(y, x) for y in range(H) for x in (0, W-1)]
    while st:
        y, x = st.pop()
        if 0 <= y < H and 0 <= x < W and not bg[y, x] and close[y, x]:
            bg[y, x] = True; st += [(y+1, x), (y-1, x), (y, x+1), (y, x-1)]
    if name.startswith('up_price'): bg |= close      # 저울 줄 사이 흰 바탕
    fg = ~bg; lab = np.zeros((H, W), int); info = []; n = 0
    for y in range(H):
        for x in range(W):
            if fg[y, x] and not lab[y, x]:
                n += 1; lab[y, x] = n; s = [(y, x)]; c = 0
                while s:
                    cy, cx = s.pop(); c += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            ny, nx = cy+dy, cx+dx
                            if 0 <= ny < H and 0 <= nx < W and fg[ny, nx] and not lab[ny, nx]:
                                lab[ny, nx] = n; s.append((ny, nx))
                info.append((c, n))
    big = max(info)[0]; keep = np.isin(lab, [i for c, i in info if c >= big * small])      # 글자·점은 버림
    out = Image.fromarray(np.dstack([a, keep * 255]).astype(np.uint8), 'RGBA')
    return out.crop(out.getbbox())

def fit(im, size):
    k = min(size / im.width, size / im.height)
    if k >= 1:
        k = max(1, int(k)); return im.resize((im.width * k, im.height * k), Image.NEAREST)
    p = np.asarray(im).astype(float); al = p[..., 3:] / 255
    pm = Image.fromarray(np.dstack([p[..., :3] * al, p[..., 3]]).astype(np.uint8), 'RGBA').resize((max(1, round(im.width*k)), max(1, round(im.height*k))), Image.BOX)
    q = np.asarray(pm).astype(float); a2 = np.maximum(q[..., 3:], 1) / 255
    return Image.fromarray(np.dstack([np.clip(q[..., :3] / a2, 0, 255), (q[..., 3] > 110) * 255]).astype(np.uint8), 'RGBA')

def outline(im, col=(38, 18, 8, 255)):
    o = Image.new('RGBA', (im.width + 2, im.height + 2)); m = Image.new('RGBA', im.size, col); al = im.split()[3]
    for d in ((0, 1), (2, 1), (1, 0), (1, 2)): o.paste(m, d, al)
    o.paste(im, (1, 1), im); return o

def center(im, S):
    c = Image.new('RGBA', (S, S)); c.paste(im, ((S - im.width) // 2, (S - im.height) // 2), im); return c

def bellows():
    c = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(c); K = (44, 22, 10, 255)
    d.polygon([(6, 30), (14, 25), (14, 39), (6, 34)], fill=(214, 158, 60, 255), outline=K); d.rectangle((1, 30, 7, 34), fill=(240, 190, 90, 255), outline=K)          # 놋쇠 주둥이
    for i, (l, col) in enumerate([(14, (120, 62, 34)), (18, (158, 88, 48)), (22, (120, 62, 34)), (26, (158, 88, 48)), (30, (120, 62, 34)), (34, (158, 88, 48)), (38, (120, 62, 34))]):    # 가죽 주름
        h = 8 + i * 2.0; d.polygon([(l, 32 - h), (l + 5, 32 - h - 2), (l + 5, 32 + h + 2), (l, 32 + h)], fill=col + (255,), outline=K)
    d.polygon([(12, 25), (43, 6), (47, 9), (47, 13), (14, 30)], fill=(196, 134, 76, 255), outline=K); d.line([(16, 25), (43, 9)], fill=(236, 184, 122, 255), width=2)   # 위 널
    d.polygon([(12, 39), (43, 58), (47, 55), (47, 51), (14, 34)], fill=(150, 94, 50, 255), outline=K)                                                                    # 아래 널
    d.rounded_rectangle((44, 5, 62, 12), 3, fill=(110, 62, 32, 255), outline=K); d.rounded_rectangle((44, 52, 62, 59), 3, fill=(90, 50, 26, 255), outline=K)
    d.line([(47, 7), (58, 7)], fill=(170, 108, 62, 255))
    return c

def cats():
    c = Image.new('RGBA', (64, 64))
    for n, x, y, s in ((2, 0, 12, 32), (3, 32, 12, 32), (1, 13, 22, 40)):
        f = Image.open(f'{UI}icons/cat_{n}.png').convert('RGBA').resize((s, s), Image.BOX); c.paste(f, (x, y), f)
    return c

os.makedirs(UI + 'skills', exist_ok=True); os.makedirs(UI + 'ach', exist_ok=True)
for k, f in dict(compress='ic_compress_6201', press_pack='ic_press_6202', auto_pour='ic_autopour_6202', big_kiln='ic_kiln_6202', auto_feed='ic2_autofeed_6404', ult_storm='ic_storm_6202', ult_quake='ic_quake_6202').items():
    center(outline(fit(cut(f), 62)), 64).save(f'{UI}skills/{k}.png')
bellows().save(UI + 'skills/bellows.png'); cats().save(UI + 'skills/ult_cats.png')

PIC = dict(sand='ac_sand_6201', needles='ac_needle_6202', sacks='ac_sack_6201', builds='ac_build_6201', crafts='ic_kiln_6202', gifts='ac_gift_6202', affection='ac_love_6201', bricks='ac_brick_6201', ults='ac_ult_6201',
           sales='ac_sales_6202', sparkles='ac_sparkle_6203', orders='ac_order_6203', blessings='ac_bless_6203', events='ac_album_6201', chests='ac_chest_6203', dex='ac_dex_6203', cleared='ac_crown_6201')
RIM = [((122, 70, 36), (206, 132, 78), (92, 52, 34)), ((108, 114, 130), (206, 214, 228), (66, 70, 88)), ((168, 104, 20), (255, 212, 92), (104, 60, 22)), ((90, 60, 150), (190, 150, 255), (56, 34, 96))]
def medal(pic, tier):
    dark, light, inner = RIM[tier]; c = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(c)
    d.ellipse((1, 1, 62, 62), fill=(36, 18, 8, 255)); d.ellipse((3, 3, 60, 60), fill=dark + (255,)); d.ellipse((3, 3, 59, 58), fill=light + (255,)); d.ellipse((6, 6, 58, 58), fill=dark + (255,)); d.ellipse((8, 8, 55, 55), fill=inner + (255,))
    im = outline(fit(pic, 40)); c.paste(im, ((64 - im.width) // 2, (64 - im.height) // 2), im); return c
src = open(ROOT + '/scripts/game_state.gd').read(); block = src[src.index('const ACHIEVEMENTS'):]; block = block[:block.index('\n]')]
seen = {}; count = {}
rows = re.findall(r'"id": "(\w+)".*?"stat": "(\w+)"', block)
for _, s in rows: count[s] = count.get(s, 0) + 1
cache = {}
for i, s in rows:
    r = seen.get(s, 0); seen[s] = r + 1; n = count[s]
    tier = 3 if s in ('cleared', 'loop', 'both_love') else (r if n >= 3 else (0 if r == 0 else 2) if n == 2 else 1)
    tier = min(tier, 3)
    if s == 'pets': pic = Image.open(f'{UI}icons/cat_{1 if r == 0 else 2}.png').convert('RGBA')
    elif s == 'both_love': pic = Image.new('RGBA', (100, 64)); [pic.paste(f, (x, 0), f) for f, x in ((Image.open(UI + 'icons/nefer.png').convert('RGBA').resize((60, 60), Image.BOX), 0), (Image.open(UI + 'icons/sekhmet.png').convert('RGBA').resize((60, 60), Image.BOX), 40))]
    elif s == 'loop': pic = Image.open(UI + 'icons/flag.png').convert('RGBA'); pic = pic.crop(pic.getbbox())
    else: pic = cache.setdefault(s, None) or cut(PIC[s], 0.7 if s == 'ults' else 0.25); cache[s] = pic
    medal(pic, tier).save(f'{UI}ach/{i}.png')
print(len(rows))

# ── 12/23 두 번째: 업그레이드 아이콘(icons/up_*)과 단골 손님 얼굴(icons/customer_*). scenes 옆의 scenes2 폴더
SRC2 = os.path.join(os.path.dirname(SRC.rstrip('/')), 'scenes2')
if os.path.isdir(SRC2):
    ORIG = SRC; SRC = SRC2
    for k, (f, sm) in dict(up_radius=('up_radius_7102', .25), up_speed=('up_speed2_7201', .02), up_bin=('up_bin_7101', .25), up_pour=('up_pour_7101', .02), up_price=('up_price_7102', .25), up_shovel=('up_shovel_7101', .6), up_kiln=('up_kiln_7103', .5)).items():
        center(outline(fit(cut(f, sm), 62)), 64).save(f'{UI}icons/{k}.png')
    def round_pic(im, S=96):
        c = Image.new('RGBA', (S, S)); d = ImageDraw.Draw(c); d.ellipse((0, 0, S-1, S-1), fill=(44, 24, 10, 255)); d.ellipse((2, 2, S-3, S-3), fill=(232, 168, 64, 255))
        m = Image.new('L', (S-10, S-10), 0); ImageDraw.Draw(m).ellipse((0, 0, S-11, S-11), fill=255); c.paste(im.convert('RGB').resize((S-10, S-10), Image.BOX), (5, 5), m); return c
    im = Image.open(f'{SRC}/up_snack_7101_00001_.png'); round_pic(im, 64).save(UI + 'icons/up_snack.png')
    for i, f in enumerate(['cu_1_7101', 'cu_2b_7203', 'cu_3_7101', 'cu_4_7102', 'cu_5_7101', 'cu_6_7102']):
        im = Image.open(f'{SRC}/{f}_00001_.png'); w = im.width; k = int(w * 0.08); round_pic(im.crop((k, k // 2, w - k, w - k - k // 2))).save(f'{UI}icons/customer_{i+1}.png')
    Image.open(UI + 'icons/cat_1.png').save(UI + 'icons/up_partner.png')
    SRC = ORIG; center(outline(fit(cut('ac_order_6203'), 62)), 64).save(UI + 'icons/order.png')
