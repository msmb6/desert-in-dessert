"""'약 n초 후'가 실제와 얼마나 다른지: 봇이 사는 것을 멈추고 기다려서 잼. python3 eta.py <빌드> <포트> <초> [배속]"""
import sys,time,re; sys.path.insert(0,'/tmp/gd'); from run import *
SEC=float(sys.argv[3]); SPD=(sys.argv+['2'])[4]; LOG=[]
def sec(t):
    m=re.match(r'약 (?:(\d+)분 )?(\d+)초 후',t); return (int(m[1] or 0)*60+int(m[2])) if m else None
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':320,'height':180})
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);window._do=ddDo;window.nobuy=false;window.ddDo=c=>{if(window.nobuy&&/^(buy|goods|build|skill|bake|event)/.test(c))return;_do(c)};0")
        await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/bot.js').read()); await pg.evaluate(f"ddDo('start');ddSpeed({SPD});ddHold(true);0"); t0=time.time(); R=[]
        while time.time()-t0<SEC:
            await asyncio.sleep(12); i=await info(pg)
            if i['stage']==1 and i['lv']['shovel']<1: continue
            await pg.evaluate("window.nobuy=true;0"); await asyncio.sleep(.5); i=await info(pg); p0=i['play']; W={}
            for k,t,d,c in await pg.evaluate("ddDo('dockinfo'),ddOut"):
                if d and sec(t): W[k]=sec(t); LOG.append({'k':k,'e':sec(t),'cost':c,'p0':p0,'st':i['stage'],**{x:i[x] for x in('money','sacks','sackv','unpaid','bin','cap','price','rate','mach')}})
            st=(i['loop'],i['stage']); end=time.time()+70
            while W and time.time()<end:
                await asyncio.sleep(.4); q=await pg.evaluate("ddInfo(),ddDo('dockinfo'),ddOut"); i=await info(pg)
                if (i['loop'],i['stage'])!=st: W={}; break
                for k,t,d,_ in q:
                    if k in W and not d: [l.update(a=i['play']-p0) for l in LOG if l['k']==k and l['p0']==p0]; R.append((W[k],i['play']-p0,k,st[1])); print(f'  산 {st[1]} {k}: 약 {W[k]}초 → 실제 {i["play"]-p0:.0f}초',flush=True); del W[k]
            for k in W: R.append((W[k],None,k,st[1]))
            await pg.evaluate("window.nobuy=false;0")
        json.dump(LOG,open('/tmp/eta.json','w')); D=[(e,a) for e,a,_,_ in R if a is not None]; bad=[(e,round(a)) for e,a in D if max(e,3)/max(a,3)>2 or max(a,3)/max(e,3)>2]; print('잰 수',len(D),'기다려도 안 온 것',len(R)-len(D),'| 두 배 넘게 틀림',len(bad),bad[:20]); await b.close()
asyncio.run(main())
