"""며칠 전 버전으로 하던 저장을 지금 버전이 이어받는지. python3 old_t.py <옛 빌드> <새 빌드> <포트> [옛 버전에서 할 초]"""
import sys,os; sys.path.insert(0,'/tmp/gd'); from run import *
O,N,port,SEC=sys.argv[1],sys.argv[2],int(sys.argv[3]),float((sys.argv+['150'])[4]); cur=[O]; T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
    def translate_path(self,p): return os.path.join(cur[0],p.split('?')[0].lstrip('/') or 'index.html')
    def end_headers(self): self.send_header('Cache-Control','no-store'); super().end_headers()
async def main():
    s=http.server.ThreadingHTTPServer(('127.0.0.1',port),H); threading.Thread(target=s.serve_forever,daemon=True).start()
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':640,'height':360}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:200]) if 'ERROR' in m.text else None); pg.on('pageerror',lambda e:logs.append('PE '+str(e)[:200])); Z=asyncio.sleep
        do=lambda c:pg.evaluate("c=>{try{ddDo(c)}catch(e){}}",c)
        async def go(q):
            await pg.goto(f'http://127.0.0.1:{port}/index.html?{q}')
            for _ in range(160):
                if await pg.evaluate("typeof window.ddDo==='function'&&!(document.getElementById('status')&&getComputedStyle(document.getElementById('status')).visibility==='visible'&&getComputedStyle(document.getElementById('status')).opacity!=='0')"): break
                await Z(.5)
            await Z(2)
        await go('trial&reset'); await pg.mouse.click(320,200); await do('start'); await pg.keyboard.press('Enter'); await Z(2)
        async def run():      # 시간이 흐를 때까지 (첫 화면·만화·일시정지 창을 넘김. 옛 버전엔 넘기는 명령이 없음)
            for k in range(25):
                a=(await info(pg))['play']; await Z(1.2)
                if (await info(pg))['play']>a: return True
                for c in('start','skip','ok'): await do(c)
                await pg.mouse.click(320,210) if k%2 else await pg.keyboard.press('Escape')
                await Z(.6)
        ok('옛 버전이 켜져서 시간이 흐름',await run())
        for _ in range(6): await pg.mouse.click(588,20); await do('skip'); await do('ok'); await Z(.5)      # 처음 만화의 '건너뛰기' 단추
        for c in('ok','closewin','close'): await do(c)
        import time; t0=time.time(); n=0
        while time.time()-t0<SEC:      # 마우스로 파고 통을 누름 (어느 버전에서나 되는 방법)
            n+=1; await pg.mouse.move(300+n*13%60,170+n*7%40); await pg.mouse.down(); await pg.evaluate("ddHold(true);for(let k=0;k<6;k++){try{ddDo('dig')}catch(e){}}0"); await Z(2.2); await pg.mouse.up(); await pg.evaluate("ddHold(false);0"); i=await info(pg)
            if i['bin']>=i['cap']*.85:
                for c in('machine','pour'): await do(c)
                await Z(5)
            for c in('sell','buy:shovel','buy:bin','buy:price','buy:pour','buy:radius','buy:speed','goods:bp_research','build:research','skill:compress','ok','skip'): await do(c)
            if n%8==0: await pg.screenshot(path='/tmp/old_a.png'); await run()
        await pg.evaluate("ddHold(false);0"); await run(); await Z(12); a=await info(pg); await pg.screenshot(path='/tmp/old_1.png'); print('  옛 버전: 산',a['stage'],'돈',round(a['money']),'누적 판매',round(a.get('sales',0)),'포대',a['sacks'],'레벨',{k:v for k,v in a['lv'].items() if v},'꼭대기',a.get('peak'),'플레이',round(a['play'])); await pg.goto('about:blank'); await Z(2)
        cur[0]=N; logs.clear(); await go('trial'); z=await info(pg)
        ok('산·업그레이드가 그대로',z['stage']==a['stage'] and all(z['lv'].get(k,0)>=v for k,v in a['lv'].items() if v and k in z['lv']),{k:(v,z['lv'].get(k)) for k,v in a['lv'].items() if v!=z['lv'].get(k,0)})
        ok('돈·포대가 그대로 (자리 비운 몫만큼 늘 수는 있음)',z['money']>=a['money']-1 and z['sacks']>=a['sacks'],(round(a['money']),round(z['money']),a['sacks'],z['sacks'])); ok('한 시간이 그대로',abs(z['play']-a['play'])<15,(round(a['play']),round(z['play'])))
        await do('start'); await Z(3)
        for _ in range(14): await do('skip'); await do('ok'); await do('close'); await Z(.4)
        z=await info(pg); ok('파던 산이 그대로','peak' not in a or a['peak'] is None or abs(z['peak']-a['peak'])<1.3,(a.get('peak'),z.get('peak'),z['prog'])); await pg.screenshot(path='/tmp/old_2.png')
        await pg.evaluate("ddHold(true);0"); await Z(15); y=await info(pg); ok('이어서 파짐',y['bin']>z['bin'] or y['money']>z['money'] or y['mach'],(z['bin'],y['bin'],y['guide'][:40])); ok('오류 없음',not logs,logs[:3])
        print('결과',sum(T),'/',len(T)); await b.close()
asyncio.run(main())
