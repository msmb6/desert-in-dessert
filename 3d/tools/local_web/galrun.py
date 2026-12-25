"""갤러리 64장면을 모두 여는 데까지 봇으로: python3 galrun.py <빌드> <포트> <실제 초> [배속]. 1분마다 /tmp/gal.json"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:300]) if any(k in m.text for k in('ERROR','retry','rror')) else None); pg.on('pageerror',lambda e:logs.append('PE'+str(e.stack)[:500]))
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0")
        for f in('bot.js','bot_gallery.js'): await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/'+f).read())
        await pg.evaluate(f"ddDo('start');ddSpeed({sys.argv[4] if len(sys.argv)>4 else 8});ddHold(true);0"); t0=time.time()
        while time.time()-t0<float(sys.argv[3]):
            await asyncio.sleep(20)
            d=await pg.evaluate("(()=>{const o=INF();return {play:o.play,st:[o.loop,o.stage],guide:o.guide,money:o.money,prog:o.prog,fps:o.perf[0],log,hearts,story,gave,gal,use,pads,done:galDone,n:galSeen.size,pearls:o.pearls,cats:o.cats,owned:o.owned,orders:o.st.orders,aff:o.aff,ach:o.achn,wins:o.wins,lv:o.lv,objs:o.objs,evs:o.evs}})()"); d['achs']=await pg.evaluate("ddDo('achlist'),ddOut"); d['errs']=logs; d['real']=time.time()-t0; json.dump(d,open('/tmp/gal.json','w'),ensure_ascii=False)
            if d['done'] or (len(sys.argv)>5 and '%d-%d'%tuple(d['st'])==sys.argv[5]): break
        await b.close()
asyncio.run(main())
