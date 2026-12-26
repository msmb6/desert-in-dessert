"""산을 연타하던 손이 갑자기 뜬 클리어 창·만화를 읽기도 전에 넘기지 않는지, 보통 손은 바로 되는지. python3 click_t.py <빌드> <포트>"""
# 전체 시험: 연타하던 손
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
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
        print('결과',sum(T),'/',len(T),errs()[:3]); await b.close()
asyncio.run(main())
