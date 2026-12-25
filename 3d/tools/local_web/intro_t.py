"""산 시작 연출 중 누르기: 초반에 누른 채 있으면 바로 파고, 끝 무렵 건물 클릭은 창이 열림. python3 intro_t.py <빌드> <포트>"""
# 전체 시험: 시작 연출 클릭
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); do=lambda c:pg.evaluate("c=>ddDo(c)",c); ok=0
        await do('ok'); await do('allgoods'); await do('build:kiln'); await asyncio.sleep(8); await do('skip'); await do('ok')
        async def intro(lim):
            await do('stage:2'); await do('skip')
            for _ in range(200):
                i=await info(pg)
                if i['intro']>lim: return i
                await asyncio.sleep(.02)
            return i
        i=await intro(0); print('연출',round(i['intro'],2)); s=i['st']['sand']; await pg.mouse.move(320,150); await pg.mouse.down(); await asyncio.sleep(3); i=await info(pg); await pg.mouse.up(); c=i['intro']<0 and i['st']['sand']>s; ok+=c; print('통과' if c else '실패','누른 채로 → 바로 파기',s,'→',i['st']['sand'])
        await asyncio.sleep(1); i=await info(pg); s=i['st']['shovel_digs'] if 'shovel_digs' in i['st'] else 0
        for k in range(3): await do('ok')
        i=await intro(.82); x=[k for k,q in enumerate(i['pads']) if q[0]=='kiln'][0]; await pg.mouse.click(320+(x-2)*42,288); await asyncio.sleep(1.5); i=await info(pg); c=any('kiln' in w for w in i['wins']); ok+=c; print('통과' if c else '실패','끝 무렵 용광로 클릭',i['wins']); print('결과',ok,'/ 2'); await b.close()
asyncio.run(main())
