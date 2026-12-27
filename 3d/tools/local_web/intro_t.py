"""산 시작 연출 중 누르기: 초반에 누른 채 있으면 바로 파고, 끝 무렵 건물 클릭은 창이 열림. python3 intro_t.py <빌드> <포트>"""
# 전체 시험: 시작 연출 클릭
import sys; from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); do=lambda c:pg.evaluate("c=>ddDo(c)",c); ok=0
        await do('ok'); await do('allgoods'); await do('build:kiln'); await asyncio.sleep(8); await do('skip'); await do('ok')
        async def intro(lim,st=2):
            await do(f'stage:{st}'); await do('skip')
            for _ in range(200):
                i=await info(pg)
                if i['intro']>lim: return i
                await asyncio.sleep(.02)
            return i
        i=await intro(0); print('연출',round(i['intro'],2)); s=i['st']['sand']; await pg.mouse.move(320,150); await pg.mouse.down(); await asyncio.sleep(3); i=await info(pg); await pg.mouse.up(); c=i['intro']<0 and i['st']['sand']>s; ok+=c; print('통과' if c else '실패','누른 채로 → 바로 파기',s,'→',i['st']['sand'])
        await asyncio.sleep(1); i=await info(pg); s=i['st']['shovel_digs'] if 'shovel_digs' in i['st'] else 0
        for k in range(3): await do('ok')
        i=await intro(.82); x=[k for k,q in enumerate(i['pads']) if q[0]=='kiln'][0]; await pg.mouse.click(320+(x-2)*42,288); await asyncio.sleep(1.5); i=await info(pg); c=any('kiln' in w for w in i['wins']); ok+=c; print('통과' if c else '실패','끝 무렵 용광로 클릭',i['wins']); 
        # 연출 중에 고른 도구 글쇠도 듣는지 (연출만 끝나고 도구는 그대로였음 — 자동 작업 208)
        await do('closewin'); await do('stage:3'); await asyncio.sleep(1); await do('skip'); await do('goods:drill'); await asyncio.sleep(1); await do('ok'); i=await intro(0,3); t0=i['tool']; await pg.keyboard.press('c'); await asyncio.sleep(.6); i=await info(pg); c=t0!='drill' and i['tool']=='drill' and i['intro']<0; ok+=c; print('통과' if c else '실패','연출 중 C → 드릴',t0,i['tool'],round(i['intro'],2)); print('결과',ok,'/ 3'); await b.close()
asyncio.run(main())
