"""제사장의 집·사자 제단을 진짜 클릭으로 지으면 첫 만남 만화가 나오고 갤러리에 남는지. python3 meet.py <빌드> <포트>"""
# 전체 시험: 첫 만남
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        for c in ('ok','allgoods'): await do(c); await asyncio.sleep(1)
        await do('build:research'); await asyncio.sleep(1)
        for want in('nefer_meet','dessert_unlock'):
            for k in range(6):       # 건설 창의 맨 위부터: 첫 단추를 누름
                i=await info(pg)
                if '만화' in i['wins']: break
                await pg.mouse.click(515,673); await asyncio.sleep(1.3); await pg.screenshot(path='/tmp/gd/meet.png')
                await pg.mouse.click(403,180); await asyncio.sleep(1.8); await do('closewin') if '만화' not in (await info(pg))['wins'] else None
            i=await info(pg); ok(want+' 만화가 나옴','만화' in i['wins'],(i['wins'],i['pads']))
            await asyncio.sleep(24); await pg.reload()
            for _ in range(80):
                if await pg.evaluate("typeof window.ddDo==='function'"): break
                await asyncio.sleep(.5)
            await asyncio.sleep(2); await do('start'); await asyncio.sleep(1.5); i=await info(pg); ok(want+' 보던 중 껐다 켜도 다시 나옴','만화' in i['wins'] and want not in i['gal'],(i['wins'],i['pads'],i['gal'],i['writes'],i['blocked'],i['poptitle']))
            for _ in range(8):
                if '만화' not in (await info(pg))['wins']: break
                await do('skip'); await asyncio.sleep(.5)
            i=await info(pg); ok(want+' 갤러리에 남음',want in i['gal'])
        print('결과',sum(T),'/',len(T)); await b.close()
asyncio.run(main())
