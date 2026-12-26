"""두 번 누르는 버릇(더블 클릭)인 사람: 창이 열리자마자 닫히거나, 줄이 바뀌어 다른 것이 사지거나, 첫마디를 못 읽지 않는지. python3 dbl_t.py <빌드> <포트>"""
# 전체 시험: 더블 클릭
import sys,math; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); Z=asyncio.sleep
        pg=await b.new_page(viewport={'width':1280,'height':720}); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'); await ready(pg); await Z(1); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def calm():
            for _ in range(60):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.25)
        await do('start'); await Z(1.5); await calm()
        async def out(c): await do(c); return await pg.evaluate('ddOut')
        # 상점: 설계도를 사면 아랫줄이, 주문을 내면 새 주문이 같은 자리로 옴 (186). 대화는 첫마디를 읽을 수 있게 (185)
        async def dbl(pred):
            r=[x for x in await out('uiaudit') if x['t']=='Button' and pred(x)][0]['r']; x,y=r[0]+r[2]/2,r[1]+r[3]/2; await pg.mouse.click(x,y); await Z(.2); await pg.mouse.click(x,y); await Z(1)
        await do('stage:3'); await Z(1.5); await calm(); await do('win:merchant'); await Z(1); m=(await info(pg))['money']; await dbl(lambda x:x['s']=='80' and x['r'][0]<500); u=round(m-(await info(pg))['money']); ok('설계도를 두 번 눌러도 하나만 사짐',u==80,u)
        # 두 번 누르는 버릇(더블 클릭): 열리자마자 닫히면 안 됨 (181)
        await do('stage:2'); await Z(1.2); await calm(); await do('allgoods'); await Z(.6); a=await out('uiaudit'); pos={x['s']:(x['r'][0]+x['r'][2]/2,x['r'][1]+x['r'][3]/2) for x in a if x['t']=='Button' and x['s'] in('상점','건설','업적')}; pos['모래 통']=(100,590); want={'상점':'창:merchant','건설':'창:build','업적':'업적','모래 통':'기계'}; bad=[]
        for gap in(.08,.2):
            for n,(x,y) in pos.items():
                await calm(); await pg.keyboard.press('Escape') if '업적' in str((await info(pg))['wins']) else None; await do('fillbin'); await Z(.5); await pg.mouse.click(x,y); await Z(gap); await pg.mouse.click(x,y); await Z(.5); w=(await info(pg))['wins']
                if want[n] not in w: bad.append((gap,n,w))
                if n=='업적': await pg.keyboard.press('Escape'); await Z(.4)
        ok('두 번 눌러도 상점·건설·업적·모래 통이 열려 있음',len(pos)==4 and not bad,bad); await calm()
        await pg.mouse.click(*pos['상점']); await Z(.8); await pg.mouse.click(*pos['상점']); await Z(.5); w=(await info(pg))['wins']; ok('천천히 다시 누르면 닫힘',w==[],w)
        # 오른쪽 업그레이드 칸: 빠르게 두 번 누르면 같은 것이 두 번 (183), 값 단추 말고 줄을 눌러도 사짐 (184)
        await do('stage:2'); await Z(1.2); await calm(); await Z(.8); L=[]
        for x in(1212,1212,1212,1060):
            d=await out('dockinfo'); a=(await info(pg))['lv']; await pg.mouse.click(x,137); await Z(.2); await pg.mouse.click(x,137); await Z(1.4); c=(await info(pg))['lv']; L.append((x,d[0][0],{k:c[k]-a[k] for k in c if c[k]!=a[k]}))
        ok('빠르게 두 번 눌러도 같은 업그레이드만 사짐',all(list(z)==[k] for _,k,z in L[:3]),L[:3]); ok('업그레이드 줄 아무 데나 눌러도 사짐',list(L[3][2])==[L[3][1]],L[3])
        await do('allgoods'); await calm(); await do('win:merchant'); await Z(1); a=(await info(pg))['sacks']; r=[int(re.search(r'포대 (\d+)개',x['s'])[1]) for x in await out('uiaudit') if re.match(r'포대 \d+개  ?→',x['s'])]; await dbl(lambda x:x['s']=='납품'); u=a-(await info(pg))['sacks']; ok('주문을 두 번 눌러도 하나만 냄',u in r,(u,r))
        await calm(); await pg.keyboard.press('q'); await until(pg,lambda i:'디저트' in str(i['wins']),4); await Z(1); n=lambda a:int((re.search(r'새 화제 (\d+)',' '.join(x['s'] for x in a)) or [0,0])[1]); a=n(await out('uiaudit')); await dbl(lambda x:x['s'].startswith('대화하기')); c=n(await out('uiaudit')); ok('대화를 두 번 눌러도 화제는 하나만 씀',a-c==1,(a,c))
        print('결과',sum(T),'/',len(T),errs()[:3]); await b.close()
import re
asyncio.run(main())
