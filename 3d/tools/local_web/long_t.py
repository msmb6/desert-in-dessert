"""오래 켜 뒀을 때 메모리·자원이 느는지. python3 long_t.py <빌드> <포트> <cats|dig|rest|dessert> <실제 초> [배속]"""
import sys,time; sys.path.insert(0,'/tmp/gd'); from run import *
SHIM="""(()=>{for(const f of ['instantiate','instantiateStreaming']){const o=WebAssembly[f];WebAssembly[f]=async(...a)=>{const r=await o.apply(WebAssembly,a);const e=(r.instance||r).exports;for(const k in e)if(e[k] instanceof WebAssembly.Memory)window.__mem=e[k];return r}}
window.__gl={};const P=WebGL2RenderingContext.prototype;for(const k of ['Buffer','Texture','VertexArray','Framebuffer','Renderbuffer','Query','Program','Shader']){__gl[k]=0;const c=P['create'+k],d=P['delete'+k];P['create'+k]=function(...a){__gl[k]++;return c.apply(this,a)};P['delete'+k]=function(x){if(x)__gl[k]--;return d.call(this,x)}}
const R=requestAnimationFrame.bind(window);window.__n=0;window.requestAnimationFrame=f=>R(t=>{__n++;f(t)})})()"""
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio','--js-flags=--expose-gc']); pg=await b.new_page(viewport={'width':160,'height':90}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:200])); await pg.add_init_script(SHIM); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(2); await do('start'); await asyncio.sleep(3)
        async def clear():
            for _ in range(3): await do('skip'); await asyncio.sleep(.7); await do('ok'); await asyncio.sleep(.7)
        await clear(); await do('late:3'); await asyncio.sleep(5); await clear(); m=sys.argv[3]; sp=float(sys.argv[5]) if len(sys.argv)>5 else 1
        if m=='rest': await do('rest'); await asyncio.sleep(3); await clear()
        if m=='dessert': await do('hearts:3'); await do('talk:nefer')
        if m=='dig': await pg.evaluate("ddHold(true)")
        await pg.evaluate(f"ddSpeed({sp})"); t0=time.time(); H=[]
        import itertools
        for k in range(9):
            i=await info(pg); j=json.loads(await pg.evaluate("(()=>{gc();gc();return JSON.stringify({n:__n,js:performance.memory.usedJSHeapSize/1e6,wasm:window.__mem?__mem.buffer.byteLength/1e6:0,gl:__gl})})()")); H.append((j,i))
            print(m,f"{time.time()-t0:4.0f}초 프레임 {j['n']:6d} 게임 {i['play']/60:6.1f}분 JS {j['js']:.1f}MB wasm {j['wasm']:.0f}MB 객체 {i['objs']:.0f} 노드 {i['perf'][4]:.0f} 고아 {i['orph']:.0f} 영상 {i['vmem']/1e6:.1f}MB GL",{a:c for a,c in j['gl'].items() if c},f"산 {i['stage']} {i['prog']:.2f}",flush=True)
            if k==8: break
            t1=time.time()+float(sys.argv[4])/8
            while time.time()<t1:
                await asyncio.sleep(4)
                if m in('cats','dig'):
                    i=await info(pg)
                    if i['prog']>.6: await do('stage:1'); await asyncio.sleep(1)
                    await do('skip'); await do('ok'); await do('fillbin') if False else None
        print([l for l in logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
