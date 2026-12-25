"""옛 버전 저장을 새 버전이 이어받는지, 캐시 때문에 파일이 섞여도 켜지는지. python3 mig.py <옛 빌드> <새 빌드> <포트>"""
import sys,os; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
O,N,port=sys.argv[1],sys.argv[2],int(sys.argv[3]); src={}
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
    def translate_path(self,p):
        f=p.split('?')[0].lstrip('/') or 'index.html'; return os.path.join(src.get(f,src['*']),f)
    def end_headers(self): self.send_header('Cache-Control','no-store'); super().end_headers()
IDB='''async()=>{const db=await new Promise((r,j)=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>r(q.result);q.onerror=j});const st=db.transaction('FILE_DATA','readonly').objectStore('FILE_DATA');const keys=await new Promise(r=>{const q=st.getAllKeys();q.onsuccess=()=>r(q.result)});const k=keys.find(x=>x.endsWith('trial_save.json'));const v=await new Promise(r=>{const q=st.get(k);q.onsuccess=()=>r(q.result)});db.close();return [JSON.parse(new TextDecoder().decode(v.contents)).money,(Date.now()-v.timestamp)/1000]}'''
KEYS=['money','sacks','sp','stage','loop','lv','crafts','owned','cats','catchat','aff','evs','gal','pearls','achn','gifts','set','pads','ult']
async def main():
    s=http.server.ThreadingHTTPServer(('127.0.0.1',port),H); threading.Thread(target=s.serve_forever,daemon=True).start()
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':480,'height':270}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:200])); pg.on('pageerror',lambda e:logs.append('PE '+str(e)[:200])); Z=asyncio.sleep
        async def go():
            logs.clear(); await pg.goto(f'http://127.0.0.1:{port}/index.html?trial')
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): return True
                await Z(.5)
            return False
        bad=lambda:[l for l in logs if 'SCRIPT ERROR' in l or l.startswith('PE') or 'ERROR' in l][:3]
        src['*']=O; await go(); await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0")
        for f in('bot.js','bot_gallery.js'): await pg.evaluate("s=>{(0,eval)(s)}",open('/home/claude/repo/tools/'+f).read())
        await pg.evaluate("ddDo('start');ddSpeed(8);ddHold(true);0")
        for _ in range(60):
            await Z(5); i=await info(pg)
            if i['stage']>=2: break
        await pg.evaluate("window.botTick=null;ddHold(false);ddSpeed(1);0"); await Z(2); await pg.evaluate("ddDo('skip');ddDo('close');ddDo('ok')"); await Z(25)
        a=await info(pg); print('옛 버전: 단계',a['stage'],'플레이',round(a['play']/60),'분 산',a['prog'],'사건',len(a.get('evs',[])),'갤러리',len(a.get('gal',[]))); await pg.goto('about:blank'); await Z(1)
        def cmp(a,z): return [k for k in KEYS if k in a and a[k]!=z.get(k)]
        for n,m in (('새 버전',{'*':N}),('새 페이지 + 옛 나머지',{'*':O,'index.html':N}),('새 페이지·js + 옛 게임',{'*':N,'index.pck':O}),('옛 페이지 + 새 나머지',{'*':N,'index.html':O}),('옛 버전으로 되돌림',{'*':O}),('다시 새 버전',{'*':N})):
            src.clear(); src.update(m); T0=await pg.evaluate('1'); up=await go(); print('   되살림' if any('나갈 때' in l for l in logs) else '   저장소에서 읽음'); z=await info(pg) if up else {}
            d=cmp(a,z); d2={k:(a[k],z.get(k)) for k in d if k not in('money','sacks')}
            chk(f'{n}: 켜지고 저장이 그대로',up and not d2 and z['money']>=a['money'] and z['sacks']>=a['sacks']-1 and not bad(),(d2,a['money'],z.get('money'),bad()))
            if up: await pg.evaluate("ddDo('start')"); await Z(3); await pg.evaluate("ddDo('skip')"); await Z(1); y=await info(pg); chk('   산이 그대로',abs(y['prog']-a['prog'])<.06 and y['stage']==a['stage'],(a['prog'],y['prog'])); await Z(18); a=await info(pg); idb=await pg.evaluate(IDB); print('   나갈 때 돈',a['money'],'저장소의 돈',idb)
            await pg.goto('about:blank'); await Z(1)
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
