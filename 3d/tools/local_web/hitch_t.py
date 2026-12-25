"""배경음악이 바뀔 때 화면이 멈칫하는 시간. python3 hitch_t.py <빌드> <포트>"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2]),fast=False); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':160,'height':90}); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await pg.add_init_script("window.__g=[];const R=requestAnimationFrame.bind(window);window.requestAnimationFrame=f=>R(t=>{const a=performance.now();f(t);__g.push(Math.round(performance.now()-a))})")
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(2); await do('start'); await asyncio.sleep(3)
        for _ in range(3): await do('skip'); await asyncio.sleep(.7); await do('ok'); await asyncio.sleep(.7)
        for k in range(13):
            await pg.evaluate("__g.splice(0)")
            if k: await do('bgmskip')
            await asyncio.sleep(13); g=await pg.evaluate("__g.splice(0)"); i=await info(pg); s=sorted(g); print(k,i['bgm'][1],'보통',s[len(s)//2],'ms · 가장 긴 프레임',s[-4:],flush=True)
        await b.close()
asyncio.run(main())
