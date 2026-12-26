"""실제 플레이처럼 파고·팔며 음량 재기 (K-가중, 0.4초 창). python3 loud.py <빌드> <포트> <초> [drill]   (drill = 3장에서 드릴로 벽돌 부수기)"""
import asyncio,sys,math; sys.path.insert(0,'/tmp/gd'); from run import *
INIT='''(()=>{const o=AudioNode.prototype.connect;window.__an=[];AudioNode.prototype.connect=function(d,...r){if(d instanceof AudioDestinationNode){const c=this.context,h=c.createBiquadFilter(),s=c.createBiquadFilter(),a=c.createAnalyser(),q=c.createAnalyser();h.type='highpass';h.frequency.value=38;h.Q.value=.5;s.type='highshelf';s.frequency.value=1500;s.gain.value=4;a.fftSize=q.fftSize=16384;o.call(this,h);o.call(h,s);o.call(s,a);o.call(this,q);window.__an.push([a,q])}return o.call(this,d,...r)};
window.__l=()=>{let s=0,p=0;for(const [a,q] of window.__an){const b=new Float32Array(16384);a.getFloatTimeDomainData(b);let e=0;for(const x of b)e+=x*x;s+=e/16384*2;q.getFloatTimeDomainData(b);for(const x of b)p=Math.max(p,Math.abs(x))}return [s,p]}})()'''
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':320,'height':180}); await pg.add_init_script(INIT)
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(100):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await do('start'); await asyncio.sleep(3); await do('skip'); await do('ok'); await do('goods:vacuum'); await do('lv:bin:8'); await do('lv:pour:6'); await do('tool:vacuum')
        if 'drill' in sys.argv:
            await do('stage:3'); await asyncio.sleep(2)
            for _ in range(40):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: break
                for c in('skip','ok','closewin','close'): await do(c)
                await asyncio.sleep(.4)
            await do('goods:drill'); await do('lv:drill:6'); await do('tool:drill')
        await asyncio.sleep(1); T=float(sys.argv[3]); v=[]; t0=asyncio.get_event_loop().time(); i0=await info(pg); hold=False; top=[]; k=-1
        while (t:=asyncio.get_event_loop().time()-t0)<T:
            ph=t%40; w=ph<26
            if w!=hold: await pg.evaluate(f"ddHold({'true' if w else 'false'})"); hold=w; 
            if 27<ph<28: await do('fillbin'); await do('machine')
            if 29<ph<29.5 and k!=int(t//40): k=int(t//40); [await do(c) for c in ('sparkle:take','chest','note:알림:업적 달성!:겹치는 소리','petcat:0:15','ultnow:ult_quake')]      # 붓는 소리·동전·음악 위에 축하 소리 여러 개를 한꺼번에 (자동 작업 138)
            s,q=await pg.evaluate('__l()'); L=-0.691+10*math.log10(s+1e-12); v.append((s,L)); top.append((q,round(t),'파기' if ph<26 else '붓기')); await asyncio.sleep(.37)
        g=[s for s,l in v if l>-70]; m=-0.691+10*math.log10(sum(g)/len(g)); g=[s for s,l in v if l>m-10]; m=-0.691+10*math.log10(sum(g)/len(g))
        i=await info(pg); d={k:i['snd'].get(k,0)-i0['snd'].get(k,0) for k in i.get('snd',{})}; mn=(i['play']-i0['play'])/60
        print('통합 %.1f LUFS'%m,'순간 최대 %.1f'%max(l for _,l in v),'최고점 %.2f (%.1f dB)'%(max(top)[0],20*math.log10(max(top)[0]+1e-9)),sorted(top)[-4:]); print('게임 %.1f분, 1분당'%mn,{k:round(x/mn) for k,x in sorted(d.items(),key=lambda e:-e[1])[:10]},'fps',i['perf'][0]); await b.close()
asyncio.run(main())
