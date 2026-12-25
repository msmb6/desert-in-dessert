import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
INIT='''(()=>{const o=AudioNode.prototype.connect;window.__an=[];AudioNode.prototype.connect=function(d,...r){if(d instanceof AudioDestinationNode){const a=this.context.createAnalyser();a.fftSize=4096;o.call(this,a);window.__an.push(a);}return o.call(this,d,...r)};
window.__rms=()=>{let s=0,hi=0,lo=0;for(const a of window.__an){const b=new Float32Array(4096);a.getFloatTimeDomainData(b);let q=0;for(const x of b)q+=x*x;s+=q/4096;const f=new Float32Array(2048);a.getFloatFrequencyData(f);const hz=a.context.sampleRate/4096;for(let i=0;i<2048;i++){const p=Math.pow(10,f[i]/10);if(!isFinite(p))continue;if(i*hz>2400)hi+=p;else lo+=p}}return [Math.sqrt(s),lo,hi]}})()'''
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':480,'height':270}); await pg.add_init_script(INIT)
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(100):
            if await pg.evaluate("typeof window.ddDo==='function'"): break
            await asyncio.sleep(.5)
        async def do(c,t=1): await pg.evaluate(f"ddDo('{c}')"); await asyncio.sleep(t)
        async def m(name,sec):
            v=[]
            for _ in range(int(sec*8)): v.append(await pg.evaluate("__rms()")); await asyncio.sleep(.125)
            n=len(v); print(name,'rms %.4f max %.4f'%(sum(x[0] for x in v)/n,max(x[0] for x in v)),'저음 %.2e 고음 %.2e'%(sum(x[1] for x in v)/n,sum(x[2] for x in v)/n),flush=True)
        await asyncio.sleep(2); await do('start'); await do('skip'); await do('stage:3',4); await do('skip',2); await do('ok'); await do('lv:shovel:9'); await do('mus:0',.5)
        await m('조용',3); await pg.evaluate("ddHold(true)"); await asyncio.sleep(12); await pg.evaluate("ddHold(false)"); await asyncio.sleep(3); await m('판 뒤 조용',2)
        await do('machine',.1); await m('모래만(첫 0.7초)',.7); await m('붓는 중',4); await m('끝날 때',4)
        await b.close()
if __name__=="__main__": asyncio.run(main())
