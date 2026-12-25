"""건설 창에 쓰는 건물 그림을 게임 속 실제 건물로 다시 찍기 (건물 모양을 바꾸면 다시 돌릴 것)
  python3 building_photos.py <빌드 폴더> <포트> [lion,lodge]      # 3d/assets/ui/buildings/*.png 를 바꿈 (하나에 40초쯤)
건물마다 새 게임에서 하나만 지어 찍어서 옆 건물이 안 들어감. 그림은 128px, 둥근 모서리에 갈색 테두리"""
import sys, io, os; sys.path.insert(0, '/tmp/gd'); from run import *
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.realpath(__file__)), '../../assets/ui/buildings')
SHOT = {'research': (6.4, 20), 'priest': (7.4, 22), 'kiln': (7.0, 22), 'lion': (6.8, 22), 'lodge': (8.6, 24)}      # 거리, 돌림(도)
BOX = {'research': (510, 200, 560), 'priest': (505, 110, 590), 'kiln': (515, 120, 570), 'lion': (500, 110, 600), 'lodge': (505, 90, 590)}      # 잘라 낼 네모 (왼쪽, 위, 한 변)

async def main():
    async with async_playwright() as p:
        port = int(sys.argv[2]); pick = sys.argv[3].split(',') if len(sys.argv) > 3 else list(SHOT)
        for k, (dist, yaw) in SHOT.items():
            if k not in pick: continue
            port += 1; serve(sys.argv[1], port, fast=False)
            b = await p.chromium.launch(args=['--mute-audio']); pg = await b.new_page(viewport={'width': 1600, 'height': 900}); do = lambda c: pg.evaluate("c=>ddDo(c)", c)
            await pg.goto(f'http://127.0.0.1:{port}/index.html?debug')
            for _ in range(200):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.3)
            await asyncio.sleep(2); await do('start'); await asyncio.sleep(1)
            for _ in range(50):
                i = await info(pg)
                if i['intro'] < 0 and i['wins'] == []: break
                for c in ('skip', 'ok', 'closewin', 'close'): await do(c)
                await asyncio.sleep(.3)
            await do('stage:2'); await asyncio.sleep(2); await do('allgoods'); await do('build:' + k); await asyncio.sleep(1.5)
            for _ in range(50):
                i = await info(pg)
                if i['intro'] < 0 and i['wins'] == []: break
                for c in ('skip', 'ok', 'closewin', 'close'): await do(c)
                await asyncio.sleep(.3)
            x = [-7.6, -3.8, 0.0, 3.8, 7.6][[q[0] for q in i['pads']].index(k)]
            await do('photo'); await pg.mouse.move(5, 895); await do(f'cam:{x}:17.8:{dist}:{yaw}'); await asyncio.sleep(3)
            im = Image.open(io.BytesIO(await pg.screenshot())).convert('RGB'); await b.close()
            x0, y0, s = BOX[k]; im = im.crop((x0, y0, x0 + s, y0 + s)); im.save(f'/tmp/ph_{k}.png')
            im = im.resize((122, 122), Image.LANCZOS); card = Image.new('RGBA', (128, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(card)
            m = Image.new('L', (512, 512), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, 511, 511), 40, fill=255); m = m.resize((128, 128), Image.LANCZOS)
            face = Image.new('RGB', (128, 128), (74, 44, 22)); mi = Image.new('L', (488, 488), 0); ImageDraw.Draw(mi).rounded_rectangle((0, 0, 487, 487), 30, fill=255); face.paste(im, (3, 3), mi.resize((122, 122), Image.LANCZOS))
            card.paste(face, (0, 0)); card.putalpha(m); card.save(os.path.join(OUT, k + '.png')); print(k, 'ok', flush=True)
asyncio.run(main())
