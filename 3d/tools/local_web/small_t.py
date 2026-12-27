"""저절로 뜬 작은 판매 기계가 창을 덮지 않는지, 그동안에도 ESC 한 번에 메뉴가 열리는지, 메뉴를 닫으면 도구 단추가 돌아오는지. python3 small_t.py <빌드> <포트>"""
# 전체 시험: 작은 기계와 메뉴
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; I=lambda:info(pg)
        for c in ('ok','stage:3'): await do(c); await Z(2)
        for _ in range(5): await do('skip'); await Z(.5)
        await do('close'); await do('sp:9'); await do('goods:bp_research'); await do('build:research'); await Z(.5); await do('skill:compress'); await do('skill:auto_pour'); await do('goods:vacuum'); await do('goods:drill'); await Z(2)
        for _ in range(4): await do('closewin'); await Z(.3)
        # 1) 메뉴를 열었다 닫아도 도구 단추(Z·X·C)가 그대로
        i=await I(); a=i['tbar']; await pg.keyboard.press('Escape'); i=await until(pg,lambda i:'메뉴:pause' in i['wins'],3); mid=i['tbar']; await pg.keyboard.press('Escape'); i=await until(pg,lambda i:i['wins']==[],3); await Z(.4); i=await I(); ok('메뉴를 닫으면 도구 단추가 돌아옴',a and not mid and i['tbar'],(a,mid,i['tbar']))
        await pg.mouse.click(1242,32); await until(pg,lambda i:'메뉴:pause' in i['wins'],3); await pg.mouse.click(640,398); await Z(1.2); await pg.keyboard.press('Escape'); await Z(1); await pg.keyboard.press('Escape'); await until(pg,lambda i:i['wins']==[],3); await Z(.4); i=await I(); ok('환경설정까지 다녀와도',i['tbar'],i['wins'])
        # 2) 통이 차면 작은 기계가 뜸 → 창을 열면 창 뒤로
        async def small():
            for _ in range(20):
                await do('fillbin'); i=await until(pg,lambda i:i['mwin'][0] and i['mwin'][1],1.5)
                if i['mwin'][0] and i['mwin'][1]: return i
            return i
        i=await small(); ok('통이 차면 작은 기계가 뜸',i['mwin'][:2]==[True,True] and i['mwin'][2]==60,i['mwin'])
        for n,x,name in (('상점',400,'창:merchant'),('건설',520,'창:build'),('스킬',640,'스킬')):
            await pg.mouse.click(x,673); await until(pg,lambda i:any(name in w for w in i['wins']),2)
            i=await small(); await pg.screenshot(path=dd_out(f'small_{n}.png')); ok(f'{n} 창 뒤에서 부음',i['mwin'][0] and i['mwin'][1] and i['mwin'][2]==0,(i['mwin'],i['wins']))
            await pg.keyboard.press('Escape'); await Z(.5)
        # 3) 작은 기계가 떠 있어도 ESC 한 번에 메뉴
        i=await small(); w=i['wins']; await pg.keyboard.press('Escape'); i=await until(pg,lambda i:'메뉴:pause' in i['wins'],2); ok('작은 기계가 떠 있어도 ESC 한 번에 메뉴','메뉴:pause' in i['wins'],(w,i['wins'])); await pg.screenshot(path=dd_out('small_menu.png'))
        await pg.keyboard.press('Escape'); await Z(1)
        # 4) 직접 연 큰 기계는 예전처럼 ESC로 닫힘
        await do('fillbin'); await Z(.2); await pg.mouse.click(98,590); i=await until(pg,lambda i:i['mwin'][0] and not i['mwin'][1],3); big=i['mwin']; await Z(.6); await pg.keyboard.press('Escape'); await Z(.3); i=await I(); ok('큰 기계는 ESC로 닫힘',big[:2]==[True,False] and not (i['mwin'][0] and not i['mwin'][1]) and '메뉴:pause' not in i['wins'],(big,i['mwin'],i['wins']))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
