"""자주 하는 행동에서 화면이 눈에 띄게(2픽셀 넘게) 흔들리는 가장 긴 시간. python3 shake_t.py <빌드> <포트>"""
# 전체 시험: 화면 흔들림
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=320,h=180); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def calm():
            for _ in range(50):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.35)
        async def rec(name,act,secs,lim=.3):
            # 눈에 띔 = 0.7m × 세기² × 0.5(노이즈) 가 2픽셀(0.088m)을 넘음 → 세기 0.5
            t0=time.time(); on=None; long=0; top=0; tot=0; last=t0
            while time.time()-t0<secs:
                await act(); await pg.evaluate("ddInfo()"); v=json.loads(await pg.evaluate('ddOut'))['trauma']; now=time.time(); top=max(top,v)
                if v>.5: on=on or last; long=max(long,now-on); tot+=now-last
                else: on=None
                last=now; await Z(.05)
            ok(name,long<=lim,f'가장 셀 때 {top:.2f}, 눈에 띄게 흔들린 가장 긴 시간 {long:.2f}초, 모두 {tot:.1f}초 / {secs}초')
        async def hold(): pass
        await do('ok'); await do('stage:3'); await Z(2); await calm(); await do('lv:bin:20')
        await do('lv:shovel:8'); await do('tool:shovel'); await pg.evaluate("ddHold(true);0"); await rec('삽으로 파기',hold,20); await calm()
        await do('lv:vacuum:3'); await do('lv:speed:8'); await do('tool:vacuum'); await rec('청소기 (터보)',hold,20); await calm()
        await pg.evaluate("ddHold(false);0"); await do('lv:drill:12'); await do('lv:radius:8'); await do('tool:vacuum')
        for _ in range(40): await pg.evaluate("for(let k=0;k<12;k++)ddDo('digc');0"); await Z(.05)
        await do('tool:drill'); await calm(); await do('cam:0:0:14:0'); await Z(2); b0=(await info(pg))['st']['bricks']; n=[0]
        async def drill():      # 마우스를 누른 채 가운데를 문지름
            n[0]+=1; await pg.mouse.move(160+(n[0]*7%60)-30,95+(n[0]*5%40)-20)
        await pg.mouse.move(160,95); await pg.mouse.down(); await rec('드릴로 벽돌 깨기 (누른 채)',drill,25); await pg.mouse.up(); await pg.screenshot(path='/tmp/shake.png'); print('  깬 벽돌',(await info(pg))['st']['bricks']-b0)
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
