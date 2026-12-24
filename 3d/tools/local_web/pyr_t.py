"""피라미드 하나에 걸리는 게임 시간. python3 pyr_t.py <빌드> <포트> <드릴 Lv> <human|old> [회차]"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        dl,pol=int(sys.argv[3]),sys.argv[4]; loop=int(sys.argv[5]) if len(sys.argv)>5 else 3; pt=int(sys.argv[6]) if len(sys.argv)>6 else 8
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(1); await do('start'); await asyncio.sleep(1); await do('skip'); await do('ok'); await do(f'late:{loop}'); await asyncio.sleep(1)
        for k,v in dict(bin=9,drill=dl,partner=pt,pour=11,price=7,radius=9,shovel=10,speed=8,sack=0,vacuum=1).items(): await do(f'lv:{k}:{v}')
        for t in ('research','priest','kiln','lion','lodge'): await do('build:'+t)
        await asyncio.sleep(.5); await do('skip'); await asyncio.sleep(.5); await do('skip'); await do('stage:4'); await asyncio.sleep(1.5)
        for _ in range(6): await do('skip'); await do('ok'); await asyncio.sleep(.4)
        await pg.evaluate("ddHold(true);ddSpeed(8);0"); await do('aim:0.62' if pol=='human' else 'aim:1')
        i=await info(pg); t0=i['play']; r0=time.time(); tool=''; n=0; tm={'drill':0,'vacuum':0}; lp=t0; tr=[]
        while time.time()-r0<float(540):
            i=await info(pg); n+=1
            if i['pyr']==[] or i['pyr'][0]<=0: break
            if '팝업' in i['wins']: await do('ok')
            if tool: tm[tool]+=i['play']-lp
            lp=i['play']
            if pol=='human': t='drill' if i['pyr'][4]>(40 if tool=='drill' else 160) else 'vacuum'
            else: t='drill' if n%50>25 else 'vacuum'
            if i['tool']!=t: await do('tool:'+t)
            tool=t
            if n%40==0: tr.append((round((i['play']-t0)/60,1),round(1-i['pyr'][0]/max(1,i['pyr'][1]),2)))
            if i['bin']>=i['cap']*.95 and not i['mach']: await do('machine')
            await asyncio.sleep(.12)
        print(f'드릴 Lv{dl} 파트너 Lv{pt} {pol} 회차{loop}: {(i["play"]-t0)/60:.1f}분',('끝' if i['pyr']==[] or i['pyr'][0]<=0 else f"미완 {1-i['pyr'][0]/i['pyr'][1]:.2f}"),{k:round(v/60,1) for k,v in tm.items()},tr[::3],flush=True); await b.close()
asyncio.run(main())
