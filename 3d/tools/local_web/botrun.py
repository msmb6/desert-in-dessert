"""봇으로 처음부터: python3 botrun.py <빌드> <포트> <실제 초> [배속]. 1분마다 /tmp/bot.json"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:300]) if any(k in m.text for k in('ERROR','retry','IDB','rror')) else None); pg.on('pageerror',lambda e:logs.append('PE'+str(e.stack)[:500]))
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0")      # 여기선 창이 안 숨으니 봇의 rAF 대용은 끔 (소프트웨어 그래픽이 밀려 멈춤)
        await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/bot.js').read()); await pg.evaluate(f"ddDo('start');ddSpeed({sys.argv[4] if len(sys.argv)>4 else 8});ddHold(true);0")
        t0=time.time()
        while time.time()-t0<float(sys.argv[3]):
            await asyncio.sleep(20)
            d=await pg.evaluate("(()=>{const o=INF();return {play:o.play,st:[o.loop,o.stage],guide:o.guide,money:o.money,prog:o.prog,fps:o.perf[0],n:bot.n,log,hearts,story,gave,objs:o.objs}})()"); d['errs']=logs; d['real']=time.time()-t0; json.dump(d,open('/tmp/bot.json','w'),ensure_ascii=False)
            if d['st'][0]>1: break
        await b.close()
asyncio.run(main())
