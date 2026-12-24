"""산 조각이 어긋나 틈이 보이는지. 게임 시간을 늦춰 초당 fps장인 컴퓨터를 흉내. python3 seam.py <빌드> <포트> <fps> <나감.png>"""
import sys,io; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await do('ok'); await asyncio.sleep(1); await do('late:10'); await asyncio.sleep(4)
        for _ in range(4): await do('skip'); await asyncio.sleep(1); await do('ok'); await asyncio.sleep(1)
        for c in ('build:research','build:lodge'): await do(c); await asyncio.sleep(1)
        await pg.evaluate("window.__n=0;(function f(){window.__n++;requestAnimationFrame(f)})()"); await asyncio.sleep(4); real=await pg.evaluate("window.__n")/4
        want=float(sys.argv[3]); s=min(1.0,real/want) if want>0 else 1.0; await pg.evaluate(f"ddSpeed({s})"); i0=(await info(pg))['play']; await asyncio.sleep(max(8,min(60,4/s))); ims=[]
        for k in range(4):
            ims.append(Image.open(io.BytesIO(await pg.screenshot())).convert('RGB').crop((380,120,980,560))); await asyncio.sleep(1.5/s if s>.05 else 20)
        print('여기 초당',round(real,1),'장 · 흉내',want,'· 배속',round(s,3),'· 지난 게임 시간',round((await info(pg))['play']-i0,1)); await b.close()
        o=Image.new('RGB',(1200,880))
        for k,im in enumerate(ims): o.paste(im,(k%2*600,k//2*440))
        o.save(sys.argv[4])
asyncio.run(main())
