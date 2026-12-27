"""마구 누르기: 아무 데나 누르고 아무 글쇠나 눌러서 오류·멈춤·이상한 값을 찾음. python3 fuzz.py <빌드> <포트> <분> <씨앗> [산 1~4 | rest | late | late200]"""
import sys,random,time,math; from run import *
B,PORT,MIN,SEED=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]),int(sys.argv[4]); ST=sys.argv[5] if len(sys.argv)>5 else '1'
R=random.Random(SEED); LOG=[]
async def main():
    async with async_playwright() as p:
        serve(B,PORT); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':960,'height':540}); Z=asyncio.sleep; err=[]
        pg.on('console',lambda m:(err.append(m.text[:300]) if 'ERROR' in m.text or 'rror:' in m.text else None)); pg.on('pageerror',lambda e:err.append('PE '+str(e)[:300])); U=f'http://127.0.0.1:{PORT}/index.html?debug'
        do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def up():
            await pg.goto(U,wait_until='commit',timeout=90000)
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            await Z(1.5); await do('start'); await Z(2)
        await up(); await do('skip'); await do('ok'); await Z(1)
        if ST in '234': await do('stage:'+ST); await Z(2)
        if ST.startswith('late'): await do('late:'+(ST[4:] or '9')); await Z(1)
        if ST=='rest': await do('stage:4'); await Z(2); await do('skip'); await do('rest'); await Z(1)
        for c in('skip','skip','ok'): await do(c); await Z(.6)
        await do('hearts:3') if ST!='1' else None
        await pg.evaluate("ddSpeed(3)"); t0=time.time(); n=0; last=[]; stuck=0; resets=0; seen=set(); prev=None
        KEYS='1 2 3 4 5 q k j u r v z x c e f t w a s d Space Escape Tab F1 Enter ArrowLeft ArrowRight'.split()
        while time.time()-t0<MIN*60:
            n+=1; k=R.random(); a=''
            try:
                if k<.45:
                    x,y=R.choice([(R.uniform(0,960),R.uniform(0,540)),(R.uniform(300,680),R.uniform(480,535)),(R.uniform(720,950),R.uniform(60,230)),(R.uniform(10,420),R.uniform(60,520)),(R.uniform(330,630),R.uniform(200,420))]); a=f'click {x:.0f},{y:.0f}'; await pg.mouse.click(x,y)
                elif k<.6: x,y=R.uniform(250,700),R.uniform(180,420); a=f'hold {x:.0f},{y:.0f}'; await pg.mouse.move(x,y); await pg.mouse.down(); await Z(R.uniform(.2,1.2)); await pg.mouse.up()
                elif k<.88: key=R.choice(KEYS); a='key '+key; await pg.keyboard.press(key)
                elif k<.93: a='wheel'; await pg.mouse.wheel(0,R.choice([-300,300]))
                elif k<.97:
                    a='rdrag'; await pg.mouse.down(button='right'); await pg.mouse.move(R.uniform(0,960),R.uniform(0,540)); await pg.mouse.up(button='right')
                else:
                    a='dbl'; x,y=R.uniform(300,680),R.uniform(200,535); await pg.mouse.dblclick(x,y)
            except Exception as e: a+=' '+str(e)[:80]
            last.append(a); last=last[-14:]
            if not pg.url.startswith(U.split('?')[0]) or 'debug' not in pg.url: print('페이지를 떠남',pg.url,last[-3:]); await up(); continue
            if n%12==0:
                try: i=await info(pg)
                except Exception as e: print('응답 없음',str(e)[:100],last); await up(); continue
                for w in i['wins']: seen.add(w)
                bad=[q for q in('money','sacks','sp','pearls') if not (isinstance(i[q],(int,float)) and math.isfinite(i[q]) and i[q]>=0)]
                if bad: print('이상한 값',{q:i[q] for q in bad},last); 
                if i['blocked'] and i['wins']==[] and i['intro']<0: stuck+=1
                else: stuck=0
                if stuck>=6: print('조작이 막힘 (창 없음)',i['poptitle'],last); await pg.screenshot(path=dd_out(f'fz_{SEED}_{n}.png')); stuck=0; await up()
            if err: 
                for e in err: 
                    if e not in LOG: LOG.append(e); print(f'[{n}] 오류',e,'| 직전',last,flush=True)
                err.clear()
            if n%150==0:     # 사람처럼 ESC만으로 평소 화면으로 돌아올 수 있는지
                for q in range(14):
                    i=await info(pg)
                    if i['wins']==[] and not i['blocked']: break
                    if '만화' in i['wins'] or i['wins']==['팝업']: await pg.mouse.click(480,300); await Z(.3)
                    await pg.keyboard.press('Escape'); await Z(.5)
                else:
                    if i['wins']!=[]: print('ESC로 못 돌아옴',i['wins'],i['poptitle'],last); await pg.screenshot(path=dd_out(f'fz_{SEED}_esc{n}.png'))
                # 평소 화면으로 돌아왔으면 늘 있어야 할 것이 다 있는지 (메뉴를 여닫으면 도구 단추가 사라지던 것 — 자동 작업 198)
                if i['wins'] in ([],['기계']) and not i['blocked']:
                    for q in range(14):
                        await Z(.4); i=await info(pg); gone=[k for k,v in i['hudv'].items() if not v]
                        if not gone or i['wins'] not in ([],['기계']): break
                    if gone and i['wins'] in ([],['기계']): print('없어진 것',gone,i['stage'],last); await pg.screenshot(path=dd_out(f'fz_{SEED}_gone{n}.png'))
                print(f'  {n}번, {int(time.time()-t0)}초, 산 {i["stage"]} 회차 {i["loop"]} 돈 {i["money"]:.0f} 창 {sorted(seen)}',flush=True)
        print('끝',n,'번, 서로 다른 오류',len(LOG)); await b.close()
asyncio.run(main())
