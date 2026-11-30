"""디저트 모드 배경(과 예전 임시 캐릭터)을 그리는 스크립트.
실제 그림이 생기면 3d/assets/character/heroine.png, 3d/assets/dessert/room.png 를 덮어쓰면 됩니다.
사용: python3 tools/make_heroine.py 3d/assets
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
S = 2
OL = (70, 38, 28)

SKIN = (196, 138, 96)
SKIN_SH = (170, 112, 76)
HAIR = (48, 30, 30)
HAIR_HI = (92, 60, 55)
GOLD = (236, 190, 80)
GOLD_SH = (190, 140, 50)
LAPIS = (40, 90, 170)
LINEN = (250, 246, 236)
LINEN_SH = (222, 212, 196)
EYE = (210, 150, 40)


def heroine():
    W, H = 600 * S, 900 * S
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = S
    cx = 300 * s
    w = 3 * s

    # 뒷머리 (길게)
    d.polygon([(cx - 170 * s, 220 * s), (cx + 170 * s, 220 * s), (cx + 200 * s, 700 * s), (cx + 120 * s, 760 * s),
               (cx - 120 * s, 760 * s), (cx - 200 * s, 700 * s)], fill=HAIR, outline=OL)

    # 몸 (흰 리넨 옷)
    d.polygon([(cx - 95 * s, 430 * s), (cx + 95 * s, 430 * s), (cx + 215 * s, 900 * s), (cx - 215 * s, 900 * s)],
              fill=LINEN, outline=OL, width=w)
    d.polygon([(cx + 10 * s, 470 * s), (cx + 95 * s, 430 * s), (cx + 215 * s, 900 * s), (cx + 120 * s, 900 * s)], fill=LINEN_SH)
    # 어깨 피부
    d.ellipse([cx - 165 * s, 420 * s, cx - 60 * s, 520 * s], fill=SKIN, outline=OL, width=w)
    d.ellipse([cx + 60 * s, 420 * s, cx + 165 * s, 520 * s], fill=SKIN, outline=OL, width=w)
    # 목
    d.rectangle([cx - 32 * s, 360 * s, cx + 32 * s, 450 * s], fill=SKIN_SH)
    # 넓은 목걸이 (이집트 우세크)
    for k, col in enumerate([GOLD, LAPIS, GOLD, (200, 80, 60), GOLD]):
        r = 150 - k * 18
        d.pieslice([cx - r * s, (385 - r * 0.15) * s, cx + r * s, (385 + r * 1.2) * s], 20, 160, fill=col, outline=OL)
    d.pieslice([cx - 55 * s, 405 * s, cx + 55 * s, 500 * s], 0, 180, fill=SKIN)
    # 허리띠
    d.rectangle([cx - 140 * s, 700 * s, cx + 140 * s, 730 * s], fill=GOLD, outline=OL, width=w)
    d.polygon([(cx - 25 * s, 730 * s), (cx + 25 * s, 730 * s), (cx + 15 * s, 900 * s), (cx - 15 * s, 900 * s)], fill=LAPIS, outline=OL)

    # 얼굴
    face = [cx - 120 * s, 150 * s, cx + 120 * s, 400 * s]
    d.ellipse(face, fill=SKIN, outline=OL, width=w)
    d.ellipse([cx - 100 * s, 250 * s, cx + 100 * s, 405 * s], fill=SKIN)
    d.arc([cx - 100 * s, 250 * s, cx + 100 * s, 405 * s], 25, 155, fill=OL, width=w)
    # 앞머리
    for k in range(7):
        x0 = cx - 130 * s + k * 38 * s
        d.polygon([(x0, 150 * s), (x0 + 50 * s, 150 * s), (x0 + 30 * s + (k % 2) * 8 * s, (255 + (k % 3) * 18) * s)], fill=HAIR)
    d.chord([cx - 135 * s, 95 * s, cx + 135 * s, 290 * s], 180, 360, fill=HAIR, outline=OL)
    d.arc([cx - 80 * s, 115 * s, cx + 40 * s, 200 * s], 200, 300, fill=HAIR_HI, width=6 * s)
    # 옆머리
    for sgn in (-1, 1):
        d.polygon([(cx + sgn * 118 * s, 200 * s), (cx + sgn * 140 * s, 200 * s), (cx + sgn * 150 * s, 520 * s), (cx + sgn * 110 * s, 470 * s)],
                  fill=HAIR, outline=OL)
        # 금 머리장식(옆머리 고리)
        for k in range(3):
            y = (330 + k * 50) * s
            d.rectangle([cx + sgn * 112 * s - 2 * s if sgn > 0 else cx + sgn * 150 * s, y, cx + sgn * 150 * s if sgn > 0 else cx + sgn * 112 * s, y + 14 * s],
                        fill=GOLD, outline=OL)

    # 머리띠(서클릿) + 청금석
    d.arc([cx - 128 * s, 130 * s, cx + 128 * s, 260 * s], 195, 345, fill=GOLD, width=12 * s)
    d.ellipse([cx - 16 * s, 132 * s, cx + 16 * s, 164 * s], fill=LAPIS, outline=GOLD, width=4 * s)

    # 눈 (아몬드형, 아이라인)
    for sgn in (-1, 1):
        ex = cx + sgn * 52 * s
        ey = 285 * s
        d.ellipse([ex - 30 * s, ey - 26 * s, ex + 30 * s, ey + 26 * s], fill=(255, 250, 245))
        d.ellipse([ex - 20 * s, ey - 24 * s, ex + 20 * s, ey + 24 * s], fill=EYE)
        d.ellipse([ex - 10 * s, ey - 12 * s, ex + 10 * s, ey + 12 * s], fill=(70, 40, 20))
        d.ellipse([ex - 14 * s, ey - 18 * s, ex - 2 * s, ey - 6 * s], fill=(255, 255, 255))
        d.ellipse([ex + 5 * s, ey + 6 * s, ex + 11 * s, ey + 12 * s], fill=(255, 245, 220))
        # 윗 아이라인 (이집트풍 꼬리)
        d.arc([ex - 34 * s, ey - 30 * s, ex + 34 * s, ey + 30 * s], 190, 350, fill=OL, width=6 * s)
        tail = (ex + sgn * 44 * s, ey - 10 * s)
        d.line([(ex + sgn * 30 * s, ey - 12 * s), tail], fill=OL, width=6 * s)
        # 눈썹
        d.arc([ex - 30 * s, ey - 70 * s, ex + 30 * s, ey - 30 * s], 200, 340, fill=HAIR, width=5 * s)
    # 볼 홍조
    for sgn in (-1, 1):
        d.ellipse([cx + sgn * 70 * s - 22 * s, 318 * s, cx + sgn * 70 * s + 22 * s, 336 * s], fill=(220, 120, 100))
    # 코 · 미소
    d.line([(cx + 2 * s, 315 * s), (cx - 4 * s, 335 * s)], fill=SKIN_SH, width=4 * s)
    d.arc([cx - 26 * s, 330 * s, cx + 26 * s, 365 * s], 20, 160, fill=OL, width=5 * s)
    d.pieslice([cx - 18 * s, 340 * s, cx + 18 * s, 366 * s], 0, 180, fill=(190, 80, 80))
    # 귀걸이
    for sgn in (-1, 1):
        x = cx + sgn * 118 * s
        d.ellipse([x - 12 * s, 330 * s, x + 12 * s, 354 * s], outline=GOLD, width=5 * s)
        d.polygon([(x - 10 * s, 352 * s), (x + 10 * s, 352 * s), (x, 384 * s)], fill=LAPIS, outline=GOLD)
    # 팔찌 (어깨 아래)
    for sgn in (-1, 1):
        d.rectangle([cx + sgn * 112 * s - 30 * s, 505 * s, cx + sgn * 112 * s + 30 * s, 522 * s], fill=GOLD, outline=OL)

    im = im.resize((600, 900), Image.LANCZOS)
    os.makedirs(f"{OUT}/character", exist_ok=True)
    im.save(f"{OUT}/character/heroine.png")
    print("wrote heroine")


def room():
    W, H = 1280 * S, 720 * S
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(H):
        t = y / H
        d.line([0, y, W, y], fill=(int(250 - 30 * t), int(222 - 40 * t), int(200 - 50 * t)))
    # 창 (사막과 하늘)
    wx0, wy0, wx1, wy1 = 120 * S, 110 * S, 520 * S, 470 * S
    d.rectangle([wx0, wy0, wx1, wy1], fill=(150, 205, 240))
    d.polygon([(wx0, 380 * S), (wx0 + 150 * S, 340 * S), (wx0 + 300 * S, 370 * S), (wx1, 330 * S), (wx1, wy1), (wx0, wy1)], fill=(236, 196, 130))
    d.ellipse([400 * S, 150 * S, 470 * S, 220 * S], fill=(255, 238, 160))
    d.rectangle([wx0, wy0, wx1, wy1], outline=(150, 100, 60), width=14 * S)
    d.line([((wx0 + wx1) // 2, wy0), ((wx0 + wx1) // 2, wy1)], fill=(150, 100, 60), width=10 * S)
    # 기둥
    for x in (40 * S, 600 * S, 1220 * S):
        d.rectangle([x - 30 * S, 0, x + 30 * S, H], fill=(225, 190, 140), outline=(150, 110, 70), width=4 * S)
        for k in range(6):
            d.line([(x - 30 * S, (80 + k * 120) * S), (x + 30 * S, (80 + k * 120) * S)], fill=(190, 150, 100), width=3 * S)
        d.rectangle([x - 40 * S, 0, x + 40 * S, 40 * S], fill=(60, 110, 170))
    # 벽 장식 띠
    d.rectangle([0, 40 * S, W, 60 * S], fill=(60, 110, 170))
    for k in range(0, W, 60 * S):
        d.polygon([(k, 60 * S), (k + 30 * S, 80 * S), (k + 60 * S, 60 * S)], fill=(235, 190, 80))
    # 바닥 + 러그
    d.rectangle([0, 560 * S, W, H], fill=(200, 160, 120))
    d.ellipse([200 * S, 590 * S, 1100 * S, 760 * S], fill=(170, 60, 60))
    d.ellipse([260 * S, 610 * S, 1040 * S, 740 * S], outline=(235, 190, 80), width=6 * S)
    # 낮은 탁자 위 디저트 (설탕/케이크 반전 복선)
    d.rectangle([700 * S, 500 * S, 1000 * S, 520 * S], fill=(140, 90, 50))
    d.rectangle([720 * S, 520 * S, 740 * S, 590 * S], fill=(120, 75, 40))
    d.rectangle([960 * S, 520 * S, 980 * S, 590 * S], fill=(120, 75, 40))
    d.polygon([(760 * S, 500 * S), (860 * S, 500 * S), (860 * S, 450 * S), (760 * S, 470 * S)], fill=(250, 225, 170), outline=(120, 70, 40))
    d.polygon([(760 * S, 470 * S), (860 * S, 450 * S), (860 * S, 460 * S), (760 * S, 480 * S)], fill=(255, 150, 170))
    d.ellipse([900 * S, 470 * S, 960 * S, 500 * S], fill=(240, 240, 250), outline=(120, 120, 140))
    # 걸린 천
    d.polygon([(560 * S, 60 * S), (660 * S, 60 * S), (640 * S, 300 * S), (580 * S, 300 * S)], fill=(250, 240, 220, 200))
    im = im.resize((1280, 720), Image.LANCZOS)
    os.makedirs(f"{OUT}/dessert", exist_ok=True)
    im.save(f"{OUT}/dessert/room.png")
    print("wrote room")


# heroine()   # 지금 캐릭터 그림은 tools/compose_heroine.py (sutemo 스프라이트 기반)로 만듦
room()
