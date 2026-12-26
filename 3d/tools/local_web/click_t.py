"""산을 연타하던 손이 갑자기 뜬 클리어 창·만화를 읽기도 전에 넘기지 않는지, 연타가 누르고 있기보다 빨리 파이지 않는지. python3 click_t.py <빌드> <포트>"""
# 전체 시험: 연타하던 손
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
        async def clear(gap,sec):      # 제단을 찾고, 산 한가운데를 gap초마다 누름 → [창 이름, 보인 시간]
            await do('stage:1'); await Z(1.5); await calm(); await Z(.6); await do('needle'); t0=time.time(); L=[]
            while time.time()-t0<sec:
                w=str((await info(pg))['wins']); t=time.time()-t0
                if not L or L[-1][0]!=w: L.append([w,t])
                if L[-1][0]=='[]' and len(L)>2 and t-L[-1][1]>3: break
                await pg.mouse.click(640,423); await Z(gap)
            return [(w,round((L[k+1][1] if k+1<len(L) else t)-a,1)) for k,(w,a) in enumerate(L)]
        await do('start'); await Z(1.5); await calm()
        r=await clear(.1,40); d=dict(r); pop=sum(v for k,v in r if '팝업' in k); com=sum(v for k,v in r if '만화' in k); ok('연타: 클리어 창이 3초 넘게 남음',pop>3,r); ok('연타: 클리어 만화가 3초 넘게 남음',com>3,round(com,1)); await calm()
        r=await clear(.75,40); pop=sum(v for k,v in r if '팝업' in k); ok('보통 손: 클리어 창이 누르면 바로 넘어감',0<pop<2.2,r); await calm()
        # 연타가 누르고 있기보다 이득이면 안 됨 (삽은 초당 2.4번인데 누른 횟수만큼 파였음 — 178). 대신 짧게 한 번 눌러도 한 번은 꼭 파임
        async def dig(rapid):
            await do('stage:1'); await Z(1.2); await calm(); await do('lv:bin:20'); await do('tool:shovel'); await Z(.6); a=await info(pg); t0=time.time(); k=0; await pg.mouse.move(640,330)
            if not rapid: await pg.mouse.down()
            while time.time()-t0<8:
                k+=.35; await pg.mouse.move(640+math.cos(k)*80,330+math.sin(k)*40)
                if rapid: await pg.mouse.down(); await Z(.02); await pg.mouse.up(); await Z(.04)
                else: await Z(.08)
            await pg.mouse.up(); c=await info(pg); return (c['bin']-a['bin'])/(c['play']-a['play'])
        h=await dig(False); r=await dig(True); ok('삽: 연타해도 누르고 있는 것과 비슷하게 파임',.7<r/h<1.15,(round(h,1),round(r,1)))
        await Z(1); a=(await info(pg))['bin']; n=0
        for _ in range(5): await pg.mouse.click(640,330); await Z(.9); c=(await info(pg))['bin']; n+=c>a; a=c
        ok('짧게 한 번씩 눌러도 그때마다 파임',n==5,f'{n}/5')
        # 두 번 누르는 버릇(더블 클릭): 열리자마자 닫히면 안 됨 (181)
        async def out(c): await do(c); return await pg.evaluate('ddOut')
        await do('stage:2'); await Z(1.2); await calm(); await do('allgoods'); await Z(.6); a=await out('uiaudit'); pos={x['s']:(x['r'][0]+x['r'][2]/2,x['r'][1]+x['r'][3]/2) for x in a if x['t']=='Button' and x['s'] in('상점','건설','업적')}; pos['모래 통']=(100,590); want={'상점':'창:merchant','건설':'창:build','업적':'업적','모래 통':'기계'}; bad=[]
        for gap in(.12,.3):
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
        # 창이 뜨는 첫 장면에 옛 창의 단추가 같이 보이면 안 됨 (182). 게임이 한 장면을 그릴 때마다 가운데 단추들을 적음
        await pg.evaluate("window.rec=[];window.__r=()=>{ddDo('uiaudit');const k=ddOut.filter(x=>x.t=='Button'&&x.r[3]>44&&x.r[1]>300&&x.r[1]<560&&x.r[0]>380&&x.r[0]<800).map(x=>x.s).join('|');if(!rec.length||rec[rec.length-1]!=k)rec.push(k);requestAnimationFrame(__r)};requestAnimationFrame(__r);0")
        await do('reset'); await Z(1); await calm(); await do('stage:1'); await Z(1.5); await calm(); await do('needle'); await until(pg,lambda i:'팝업' in i['wins'],20); await Z(1); r=[x for x in await pg.evaluate('rec') if x]
        ok('창이 뜨는 첫 장면에 옛 단추가 안 보임',r and r[-1]=='계속 ▶' and not any('계속 ▶' in x and '|' in x for x in r),r)
        print('결과',sum(T),'/',len(T),errs()[:3]); await b.close()
asyncio.run(main())
