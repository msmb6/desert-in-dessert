"""돌리고 끌다가 산을 놓쳤을 때 처음 시점으로 돌아오는 길: 가장자리의 '제단 보기'를 누르거나 Home. python3 home_t.py <빌드> <포트>"""
# 전체 시험: 처음 시점으로
import sys,math; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c); cam=lambda i:[round(x,2) if isinstance(x,(int,float)) and not isinstance(x,bool) else x for x in i['cam']]
        async def out(c): await do(c); return await pg.evaluate('ddOut')
        async def calm():
            for _ in range(60):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.25)
        await do('stage:2'); await Z(1.5); await calm(); await Z(1); i=await info(pg); h=cam(i); print('처음',h)
        async def lose():      # 오른쪽 드래그로 반 바퀴, 확대, 옆으로 이동
            await pg.mouse.move(700,300); await pg.mouse.down(button='right')
            for k in range(20): await pg.mouse.move(700+k*24,300); await Z(.02)
            await pg.mouse.up(button='right')
            for _ in range(8): await pg.mouse.wheel(0,-120); await Z(.05)
            await pg.keyboard.down('d'); await Z(1.6); await pg.keyboard.up('d'); await Z(.4)
        near=lambda a,c:all(abs(x-y)<=max(.06,abs(y)*.03) for x,y in zip(a[:2],c[:2]))
        await lose(); m=cam(await info(pg)); a=[x for x in await out('uiaudit') if '제단 보기' in x['s']]; ok('산을 놓치면 누를 수 있는 글이 뜸',a and a[0]['hit'],([x['s'] for x in a],m))
        if a: r=a[0]['r']; await pg.mouse.click(r[0]+r[2]/2,r[1]+r[3]/2); await Z(1.4); c=cam(await info(pg)); ok("'제단 보기'를 누르면 처음 시점",near(c,h),(m,c))
        await lose(); m=cam(await info(pg)); await pg.keyboard.press('Home'); await Z(1.4); c=cam(await info(pg)); ok('Home을 누르면 처음 시점',near(c,h) and not near(m,h),(m,c))
        await lose(); await pg.keyboard.press('Home'); await Z(.1); await pg.mouse.wheel(0,-120); await Z(1.2); c=cam(await info(pg)); ok('돌아가는 중에 휠을 굴리면 그쪽이 먼저',not near(c,h),c)
        print('결과',sum(T),'/',len(T),errs()[:3]); await b.close()
asyncio.run(main())
