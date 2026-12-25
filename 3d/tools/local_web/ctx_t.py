"""그래픽 장치가 끊겼을 때(절전·드라이버 재시작). python3 ctx_t.py <빌드> <포트> [restore]"""
# 전체 시험: 그래픽 끊김
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':1280,'height':720}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:160])); pg.on('dialog',lambda d:(logs.append('DIALOG '+d.message),asyncio.ensure_future(d.accept())))
        await pg.add_init_script("const g=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(...a){const c=g.apply(this,a);if(this.id==='canvas'&&c)window.__gl=c;return c}")
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(90):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(2); await pg.evaluate("ddDo('start')"); await asyncio.sleep(4)
        for _ in range(2): await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(1)
        await pg.evaluate("ddDo('buy:bin')"); lv=(await info(pg))['lv']['bin']; await asyncio.sleep(2); n0=len(logs)
        await pg.evaluate("window.__x=__gl.getExtension('WEBGL_lose_context');__x.loseContext();0"); await asyncio.sleep(6); print('끊긴 뒤',logs[n0:n0+6])
        await pg.screenshot(path='/tmp/c.png'); t=await pg.evaluate("(document.getElementById('dd-gl')||{}).innerText||null"); print('안내',repr(t))
        ok=['WebGL context lost' not in ' '.join(logs) and bool(t)]
        if t:
            await pg.click('#dd-gl button')
            for _ in range(60):
                await asyncio.sleep(.5)
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(2); await pg.evaluate("ddDo('start')"); await asyncio.sleep(4); i=await info(pg); ok.append(i['lv']['bin']==lv and lv>0); print('다시 켠 뒤 모래 통 Lv',i['lv']['bin'],lv)
        print('통과' if all(ok) and len(ok)==2 else '실패','그래픽 끊김'); print('결과',sum(ok),'/ 2'); await b.close()
asyncio.run(main())
