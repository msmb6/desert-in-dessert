"""보통과 다르게 하는 사람: 봇의 버릇 하나를 바꿔 엔딩까지 막히는 곳이 있는지. python3 odd.py <빌드> <포트> <초> <방식> [배속]
방식: sell(포대를 하나도 안 남기고 팖) shovel(벽돌·돌 말고는 삽만) nodessert(부탁할 때만 디저트) noskill(부탁할 때만 스킬) lazy(업그레이드를 거의 안 삼)"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
B,PORT,SEC,HOW=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]),sys.argv[4]; SPD=(sys.argv+['8'])[5]
RULE={'sell':"if(/^(mode:sack|order)/.test(c))return;if(bot.n%30==0)_do('sell')",
 'shovel':"if(c=='tool:vacuum')c='tool:shovel'",
 'nodessert':"if(/^(talk|give|event|bake)/.test(c)&&!/디저트|선물|네페르|세크메트/.test(G))return",
 'noskill':"if(/^skill/.test(c)&&!/스킬|필살기/.test(G))return",
 'lazy':"if(/^buy/.test(c)&&Math.random()<.93)return"}[HOW]
async def main():
    async with async_playwright() as p:
        serve(B,PORT); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:300]) if 'ERROR' in m.text else None)
        await pg.goto(f'http://127.0.0.1:{PORT}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0"); await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/bot.js').read())
        await pg.evaluate("()=>{const _do=window.ddDo;window.G='';setInterval(()=>{try{G=INF().guide}catch(e){}},700);window.ddDo=function(c){"+RULE+";_do(c)};0}"); await pg.evaluate(f"ddDo('start');ddSpeed({SPD});ddHold(true);0")
        t0=time.time(); last=None; since=0; worst=(0,''); d=None
        while time.time()-t0<SEC:
            await asyncio.sleep(10); d=await pg.evaluate("(()=>{const o=INF();return {play:o.play,loop:o.loop,stage:o.stage,guide:o.guide,prog:o.prog,sacks:o.sacks,money:o.money,log,hearts}})()")
            key=(d['loop'],d['stage'],''.join(ch for ch in d['guide'] if not ch.isdigit()),round(d['prog'],2))
            if key!=last: last=key; since=d['play']
            elif d['play']-since>worst[0]: worst=(d['play']-since,f"{d['loop']}-{d['stage']} {d['guide'][:60]!r} 산 {d['prog']:.2f} 포대 {d['sacks']}")
            json.dump(d,open(f'/tmp/odd_{HOW}.json','w'),ensure_ascii=False)
            if d['loop']>1: break
        st=[(m,s) for m,k,s,*_ in [x+[0]*3 for x in d['log']] if k=='STAGE']; print(f"{HOW}: 게임 {d['play']/60:.0f}분, 산 {d['loop']}-{d['stage']} {'엔딩까지 감' if d['loop']>1 else '시간 끝'}, 산마다 시작 {st}\n  아무 변화 없이 가장 오래: {worst[0]/60:.1f}분 — {worst[1]}\n  오류 {logs[:2]}"); await b.close()
asyncio.run(main())
