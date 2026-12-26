"""빨간 느낌표·추천 단추를 누르면 정말 할 것이 있는지: 봇이 하는 동안 느낌표가 붙은 단추를 가끔 열어 봄. python3 badge_t.py <빌드> <포트> <초> [배속]"""
import sys,time,re; sys.path.insert(0,'/tmp/gd'); from run import *
SEC=float((sys.argv+['600'])[3]); SPD=(sys.argv+['4']*3)[4]
WANT={'merchant':['팔기','납품','★','설계도','청소기','드릴'],'build':['건설하기'],'dessert':['★'],'skill':['배우기'],'ach':['받기']}
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':640,'height':360}); Z=asyncio.sleep
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await Z(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick&&!window.botStop)botTick()},16);0"); await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/bot.js').read()); await pg.evaluate(f"ddDo('start');ddSpeed({SPD});ddHold(true);0")
        do=lambda c:pg.evaluate("c=>ddDo(c)",c); t0=time.time(); n={}; bad=[]
        while time.time()-t0<SEC:
            await Z(10); await pg.evaluate("window.botStop=true;ddHold(false);0"); 
            for _ in range(30):
                i=await info(pg)
                if i['wins']==[] and not i['blocked'] and not i['mach']: break
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.3)
            for id in await pg.evaluate("ddDo('badges'),ddOut"):
                if id not in WANT: continue
                await pg.keyboard.press({'merchant':'3','build':'4','dessert':'q','skill':'k','ach':'j'}[id]); await Z(1.2);      # 사람처럼 글쇠로 (win: 은 디버그에서만 됨)
                A=await pg.evaluate("ddDo('uiaudit'),ddOut"); live=[a['s'] for a in A if a.get('hit') and not a.get('off')]; n[id]=n.get(id,0)+1
                if not any(w in s for s in live for w in WANT[id]) and not (id=='merchant' and any(re.fullmatch(r'\d[\d.,]*[KMB]?',s) for s in live)):      # 상점은 값만 적힌 단추(설계도·도구)가 눌리면 됨
                     bad.append((round(i['play']/60,1),id,live[:12])); print('  할 것이 없음',bad[-1],flush=True); await pg.screenshot(path=f'/tmp/badge{len(bad)}.png')
                for _ in range(12):
                    if (await info(pg))['wins']==[]: break
                    for c in('closewin','close'): await do(c)
                    await pg.keyboard.press('Escape'); await Z(.3)
            await pg.evaluate("window.botStop=false;ddHold(true);0")
        i=await info(pg); print('게임',round(i['play']/60),'분, 산',i['loop'],i['stage'],'느낌표를 눌러 본 수',n,'할 것이 없던 것',len(bad)); print('결과',1 if not bad else 0,'/ 1'); await b.close()
asyncio.run(main())
