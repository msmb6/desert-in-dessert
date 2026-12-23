"""여럿이 나오는 그림 합성 (12/23): AI가 여러 명을 한 번에 그리면 생김새가 섞여서, 한 명씩 그려 배경 위에 붙임
python3 tools/compose_group.py <scenes3 복사 폴더> 출력.png 배경 '이름:x:바닥y:키[:flip]' ...   (304x208 도트 기준)"""
import sys
import numpy as np
from collections import deque
from PIL import Image

def cut(path, tol=42):
    im = Image.open(path).convert('RGBA')
    a = np.asarray(im).astype(int)
    if a[0, 0, 3] == 0:                      # 이미 투명한 그림(고양이)
        return im.crop(im.getbbox())
    im = im.resize((im.width // 2, im.height // 2), 0)
    a = np.asarray(im).astype(int)[..., :3]
    H, W, _ = a.shape
    edge = np.concatenate([a[0], a[:H // 2, 0], a[:H // 2, -1]])
    bg = np.median(edge, 0)
    near = np.abs(a - bg).sum(2) < tol
    seen = np.zeros((H, W), bool)
    q = deque([(y, x) for x in range(W) for y in (0, H - 1)] + [(y, x) for y in range(H) for x in (0, W - 1)])
    while q:
        y, x = q.popleft()
        if 0 <= y < H and 0 <= x < W and not seen[y, x] and near[y, x]:
            seen[y, x] = True
            q.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
    # 팔·머리카락 사이에 갇힌 배경: 배경색과 거의 같은 6칸 이상 덩어리
    tight = (np.abs(a - bg).sum(2) < 14) & ~seen
    done = np.zeros((H, W), bool)
    for y in range(H):
        for x in range(W):
            if tight[y, x] and not done[y, x]:
                s, part = [(y, x)], []
                done[y, x] = True
                while s:
                    cy, cx = s.pop(); part.append((cy, cx))
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < H and 0 <= nx < W and tight[ny, nx] and not done[ny, nx]:
                            done[ny, nx] = True; s.append((ny, nx))
                if len(part) >= 6:
                    for c in part: seen[c] = True
    out = Image.fromarray(np.dstack([a, (~seen) * 255]).astype(np.uint8), 'RGBA')
    return out.crop(out.getbbox())

def main():
    src, dst, bgn, *who = sys.argv[1:]
    bg = Image.open(f'{src}/{bgn}').convert('RGBA')
    if bg.width > 304: bg = bg.resize((304, 208), 0)
    for w in who:
        n, x, y, h, *opt = w.split(':')
        im = cut(n if n.startswith('/') else f'{src}/{n}')
        k = int(h) / im.height
        im = im.resize((max(1, round(im.width * k)), int(h)), Image.NEAREST if k in (0.5, 1.0) else Image.BOX)
        al = im.getchannel('A').point(lambda v: 255 if v > 110 else 0); im.putalpha(al)
        if 'flip' in opt: im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if 'warm' in opt:                    # 모닥불 앞: 살짝 어둡고 따뜻하게
            r, g, b, a2 = im.split()
            im = Image.merge('RGBA', (r.point(lambda v: int(v * .92)), g.point(lambda v: int(v * .8)), b.point(lambda v: int(v * .72)), a2))
        sh = Image.new('RGBA', bg.size); d = np.zeros((208, 304, 4), np.uint8)
        yy, xx = np.mgrid[:208, :304]; rx = im.width * .42
        d[((xx - int(x)) / rx) ** 2 + ((yy - int(y) + 1) / 4.5) ** 2 < 1] = (20, 10, 20, 90)
        bg.alpha_composite(Image.fromarray(d, 'RGBA'))
        L = Image.new('RGBA', bg.size); L.paste(im, (int(x) - im.width // 2, int(y) - im.height)); bg.alpha_composite(L)
    bg.convert('RGB').save(dst)
if __name__ == '__main__': main()
