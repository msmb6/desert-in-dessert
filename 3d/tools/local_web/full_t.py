"""스테이지 1에서 통이 가득 차 못 파는 시간. python3 full_t.py <빌드> <포트> <정책 sell|mix> <붓기를 먼저 사는가 0/1>"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0"); src=open('/home/claude/repo/tools/bot.js').read()
        if sys.argv[4]!='0': src=src.replace("for (const k of ['shovel', 'radius'","for (const k of ["+''.join("'%s', "%k for k in sys.argv[4].split(',') if k!='1')+"'shovel', 'radius'")
        await pg.evaluate("s=>{(0,eval)(s)}",src); await pg.evaluate("ddDo('start');ddSpeed(4);ddHold(true);0")
        st={}; mach={}; lp=0; r0=time.time(); full0=None; spells=[]
        while time.time()-r0<540:
            await asyncio.sleep(.25); i=await info(pg); d=(i['play']-lp)/60; lp=i['play']
            if i['stage']>1: break
            f=i['bin']>=i['cap']*.995; k='막힘' if i['blocked'] else ('통 가득·붓는 중' if f and i['mach'] else '통 가득·기계 안 염' if f else ('파면서 붓기' if i['mach'] else '파기')); st[k]=st.get(k,0)+d
            if f and full0 is None: full0=i['play']
            if not f and full0 is not None: spells.append(round(i['play']-full0)); full0=None
        print(sys.argv[4],f'{lp/60:.1f}분',{k:round(v,1) for k,v in st.items()},'가득 찬 횟수',len(spells),'한 번에 초',sorted(spells)[-6:],{k:v for k,v in i['lv'].items() if v},flush=True); await b.close()
asyncio.run(main())
