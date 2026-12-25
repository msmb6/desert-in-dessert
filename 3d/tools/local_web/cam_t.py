"""카메라가 모래 속에 들어가는 각도, 고양이가 뜨거나 묻히는 순간. python3 cam_t.py <빌드> <포트>"""
# 전체 시험: 카메라·고양이 높이
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def calm():
            for _ in range(50):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.35)
        async def scan(): await do('camscan'); return await pg.evaluate('ddOut')
        await do('ok'); await do('stage:3'); await Z(2); await calm(); a=await scan(); ok('안 판 산: 모래 속에 들어가는 각도 0',a[2]==0,f'본 각도 {a[0]}, 고치기 전 {a[1]}, 지금 {a[2]}')
        await do('lv:vacuum:3'); await do('lv:radius:6'); await do('lv:partner:8'); await do('lv:bin:20'); await do('tool:vacuum')
        for _ in range(26): await pg.evaluate("for(let k=0;k<12;k++)ddDo('digc');0"); await Z(.1)
        await Z(3); await calm(); i=await info(pg); a=await scan(); ok('가운데를 깊게 판 산도 0',a[2]==0,f"판 만큼 {i['prog']:.2f}, 본 각도 {a[0]}, 고치기 전 {a[1]}, 지금 {a[2]}")
        # 가까이서 구덩이 비탈 쪽을 볼 때의 실제 화면
        await do('cam:0:4:5:180'); await Z(2.5); await pg.screenshot(path='/tmp/cam1.png'); await do('cam:4:0:6.5:90'); await Z(2.5); await pg.screenshot(path='/tmp/cam2.png')
        # 고양이: 파고 무너지는 동안
        import time; t0=time.time(); worst=0; long=0; prev={}; n=0
        while time.time()-t0<60:
            await pg.evaluate("ddDo('digc');ddInfo()"); c=json.loads(await pg.evaluate('ddOut'))['catoff']; n+=1; now=time.time()
            for k,v in enumerate(c):
                worst=max(worst,abs(v))
                if abs(v)>.5: prev.setdefault(k,now); long=max(long,now-prev[k])
                else: prev.pop(k,None)
            await Z(.08)
        ok('고양이가 0.5m 넘게 뜨거나 묻힌 채 0.5초 넘게 있지 않음',long<.5,f'{n}번 재서 가장 크게 어긋남 {worst:.2f}m, 가장 길게 {long:.2f}초')
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
