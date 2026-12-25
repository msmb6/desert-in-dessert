"""처음부터 봇이 하는 동안 뜬 알림 전부: 몰리는 곳, 읽을 시간이 모자란 것. python3 notes.py <빌드> <포트> <초> [배속] [주소 뒤] [먼저 할 명령,…]"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
A=sys.argv+['']*9; SEC=float(A[3]); SPD=A[4] or '1'; Q=A[5] or 'trial&reset'; PRE=[c for c in A[6].split(',') if c]
async def main():
    async with async_playwright() as p:
        serve(A[1],int(A[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':320,'height':180}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:300]) if 'ERROR' in m.text else None)
        await pg.goto(f'http://127.0.0.1:{A[2]}/index.html?{Q}')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0"); await pg.evaluate("ddDo('start');0")
        for c in PRE: await pg.evaluate("c=>{ddDo(c);0}",c); await asyncio.sleep(1.5)
        await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/bot.js').read()); await pg.evaluate(f"ddSpeed({SPD});ddHold(true);0"); t0=time.time()
        while time.time()-t0<SEC: await asyncio.sleep(10)
        N=await pg.evaluate("ddDo('notes'),ddOut"); i=await info(pg); L=await pg.evaluate('log'); await b.close()
        json.dump([N,L],open(f'/tmp/notes_{A[2]}.json','w'),ensure_ascii=False)
        T=N[-1][0] if N else 0; print(f'게임 {T/60:.1f}분, 알림 {len(N)}개 (1분에 {len(N)/max(T/60,.1):.1f}개), 산 {i["loop"]}-{i["stage"]} 오류 {logs[:2]}')
        short=[r for r in N[:-3] if r[3]<r[4]-.35 and '바뀜' not in r[1]]; print('읽을 시간이 모자란 것',len(short)); [print('  ',f'{r[0]:.0f}초',r[1],r[2][:40],f'보임 {r[3]:.1f} / 필요 {r[4]:.1f}') for r in short[:25]]
        best=max((sum(1 for q in N if r[0]<=q[0]<r[0]+10) for r in N),default=0); print('10초 안에 가장 많이 뜬 수',best); last=-99
        for r in N:
            W=[q for q in N if r[0]<=q[0]<r[0]+10]
            if len(W)>=4 and r[0]>last+10: last=r[0]; print(f'  {r[0]:.0f}초부터 {len(W)}개:',' / '.join(q[1]+':'+q[2][:22] for q in W))
asyncio.run(main())
