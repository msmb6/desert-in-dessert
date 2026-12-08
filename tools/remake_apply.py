# arca-dot 레시피(2026-12-09)로 다시 뽑은 캐릭터 그림을 게임 에셋 자리에 맞춰 넣는다.
# 사용: python3 tools/remake_apply.py <ComfyUI 출력 desert-in-dessert/remake 폴더를 복사한 경로>
# 기준 그림 (사용자 선택): 네페르 = v_nefer_robe_00001, 세크메트 = v_sek_veil_00001, 레일라 = cand_leila_00001
# ComfyUI 파일 이름: n2_* = 네페르·세크메트 새 기준에서 파생, leila_* / ev_leila_* = 레일라
import os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from compose_event import compose

R = sys.argv[1]
ROOT = os.path.join(os.path.dirname(__file__), '..', '3d', 'assets')
FACE = {'nefer': (355, 280, 185, 170), 'sek': (345, 290, 235, 175), 'leila': (320, 235, 210, 165)}


def src(name):
    """<name>_00001_.png 처럼 ComfyUI가 붙인 번호 중 가장 마지막 파일."""
    cands = sorted(f for f in os.listdir(R) if f.startswith(name + '_') and f.endswith('.png')
                   and f[len(name) + 1:-5].strip('_').isdigit())
    if not cands:
        raise FileNotFoundError(name)
    return os.path.join(R, cands[-1])


def out(rel):
    p = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def copy(name, rel):
    Image.open(src(name)).convert('RGB').save(out(rel))


def face_round(path, who, rel):
    """동그란 얼굴 아이콘 128px: 진갈색 테두리 + 금테 + 얼굴."""
    im = Image.open(path).convert('RGB')
    x, y, w, h = FACE[who]
    cx, cy = x + w // 2, y + h // 2 - 10
    half = 150
    crop = im.crop((cx - half, cy - half, cx + half, cy + half)).resize((112, 112), Image.NEAREST)
    icon = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(icon)
    d.ellipse((0, 0, 127, 127), fill=(44, 24, 10, 255))
    d.ellipse((4, 4, 123, 123), fill=(232, 168, 64, 255))
    mask = Image.new('L', (112, 112), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, 111, 111), fill=255)
    icon.paste(crop, (8, 8), mask)
    icon.save(out(rel))


def merchant_crop(path, rel):
    """상점 대화용 260px 정사각: 귀부터 가슴까지."""
    im = Image.open(path).convert('RGB')
    x, y, w, h = FACE['leila']
    cx = x + w // 2
    side = 660
    left = max(0, min(832 - side, cx - side // 2))
    top = max(0, y + h // 2 - 330)
    im.crop((left, top, left + side, top + side)).resize((260, 260), Image.NEAREST).save(out(rel))


if __name__ == '__main__':
    # 네페르
    base_nefer = src('n2_base_nefer')
    Image.open(base_nefer).convert('RGB').save(out('character/heroine.png'))
    copy('n2_nefer_happy', 'character/heroine_happy.png')
    for e in ['grin', 'shy', 'spin', 'wink']:
        copy('n2_nefer_' + e, f'character/nefer/{e}.png')
    face_round(base_nefer, 'nefer', 'character/face_round.png')
    for o in ['swim', 'modern', 'sleep', 'festival']:
        copy('n2_hero_' + o, f'character/outfits/hero_{o}.png')
        for e in ['grin', 'spin', 'wink']:
            copy(f'n2_hero_{o}_{e}', f'character/outfits/hero_{o}_{e}.png')
    compose(base_nefer, out('events/nefer_main.png'))
    compose(src('n2_nefer_happy'), out('comics/nefer_meet.png'))
    for ev in ['robe', 'casual', 'armor', 'throne']:
        compose(src('n2_ev_' + ev), out(f'events/nefer_{ev}.png'))

    # 세크메트
    for e in ['grin', 'shy', 'spin', 'wink']:
        copy('n2_sek_' + e, f'character/sekhmet/{e}.png')
    for e in ['shy', 'spin', 'grin']:
        compose(src(f'n2_ev_sek_{e}_x'), out(f'events/sek_{e}.png'))
    compose(src('n2_sek_wink'), out('events/sek_wink.png'))  # 기준 그림(베일 무희) + 윙크
    for o in ['swim', 'modern', 'sleep', 'festival']:
        copy('n2_sek_' + o, f'character/sekhmet/outfits/sek_{o}.png')
        for e in ['grin', 'spin', 'wink']:
            copy(f'n2_sek_{o}_{e}', f'character/sekhmet/outfits/sek_{o}_{e}.png')

    # 레일라
    base_leila = src('cand_leila')  # cand_leila_00001 하나만 남겨서 씀
    Image.open(base_leila).convert('RGB').save(out('art/leila_full.png'))
    merchant_crop(base_leila, 'character/merchant/smile.png')
    for e in ['laugh', 'think', 'wow']:
        merchant_crop(src('leila_' + e), f'character/merchant/{e}.png')
    face_round(base_leila, 'leila', 'character/merchant/face_round.png')
    for n in range(1, 5):
        compose(src(f'ev_leila_{n}'), out(f'events/leila_{n}.png'))
    print('done')
