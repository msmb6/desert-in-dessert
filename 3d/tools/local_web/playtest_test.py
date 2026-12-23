"""?playtest 기록: 보통 주소엔 없음, 켜면 사건이 남고 새로고침해도 이어짐"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),q='?debug'); await pg.evaluate("ddDo('ptlog')"); a=await pg.evaluate('ddOut'); print('통과' if a=='없음' else '실패','보통 주소에 영향 없음',a)
        u=f'http://127.0.0.1:{sys.argv[2]}/index.html?debug&playtest'
        async def go():
            await pg.goto(u)
            for _ in range(90):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
            await pg.evaluate("ddDo('start')"); await asyncio.sleep(3); await pg.evaluate("ddDo('skip')"); await pg.evaluate("ddDo('ok')")
        await go(); await pg.evaluate("ddDo('buy:partner')"); await asyncio.sleep(1); await pg.evaluate("ddDo('allgoods')"); await pg.evaluate("ddDo('build:research')"); await asyncio.sleep(1.5)
        await pg.evaluate("ddDo('win:merchant')"); await asyncio.sleep(4); await pg.evaluate("ddDo('closewin')"); await asyncio.sleep(1.5); await pg.evaluate("ddDo('pause')"); await asyncio.sleep(1); await pg.screenshot(path='/tmp/c.png'); await pg.evaluate("ddDo('ptlog')"); r=await pg.evaluate('ddOut'); print(r)
        for w in('업그레이드','건설','그냥 닫음','할 일'): print('통과' if w in r else '실패',w)
        await asyncio.sleep(12); await go(); await pg.evaluate("ddDo('ptlog')"); r=await pg.evaluate('ddOut'); n=r.count('시작  스테이지'); print('통과' if n==2 else '실패','새로고침해도 이어짐',n); print('결과'); await b.close()
asyncio.run(main())
