"""새로고침하거나 저장 코드로 옮길 때 빠지는 것: 붓던 동전, 축복, 기계에서 고른 쪽, 파던 산. python3 keep_t.py <빌드> <포트>"""
# 전체 시험: 옮길 때 빠지는 것
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        port=int(sys.argv[2]); b,pg=await boot(p,sys.argv[1],port,w=640,h=360); Z=asyncio.sleep; logs=pg.logs
        async def up(q,pg):
            for _ in range(120):
                if await q.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            await Z(1.5); a=await info(q); await q.evaluate("ddDo('start')"); await Z(2.5); await q.evaluate("ddDo('skip')"); await Z(1); await q.evaluate("ddDo('ok')"); await Z(.5); return a
        do=lambda c,q=None:(q or pg).evaluate("c=>ddDo(c)",c)
        async def calm(q=None):
            q=q or pg; await q.evaluate("ddSpeed(8)")      # 붓기가 끝나야 기계 창이 닫힘 → 그동안만 빨리
            for _ in range(80):
                i=await info(q)
                if i['intro']<0 and i['wins']==[]: break
                for c in('skip','ok','closewin','close'): await do(c,q)
                await Z(.3)
            await q.evaluate("ddSpeed(1)"); return i
        for c in('ok','stage:3'): await do(c); await Z(1.5)
        await calm(); await do('lv:vacuum:3'); await do('lv:bin:12'); await do('lv:pour:3'); await do('tool:vacuum'); await Z(.5)
        # 1. 붓는 중에 닫기: 같은 순간의 화면 돈 + 떨어지는 중인 동전 = 저장된 돈
        SV="(()=>{ddInfo();const i=JSON.parse(ddOut);ddOnHide();let r=null;(function w(d){for(const n of ddFS.readdir(d)){if(n=='.'||n=='..')continue;const p=d+'/'+n;if(ddFS.isDir(ddFS.stat(p).mode))w(p);else if(n=='debug_save.json')r=JSON.parse(ddFS.readFile(p,{encoding:'utf8'}))}})('/userfs');return [i.money,r.money,i.unpaid,i.cap*i.price,i.sales,r.total_sales]})()"
        big=0
        for r in range(3):
            await do('fillbin'); await Z(.3); await do('machine'); await do('pick:money'); await Z(2+r)
            m,sv,un,one,sl,ssl=await pg.evaluate(SV); big=max(big,un/one); ok(f'붓다가 닫기 {r+1}: 떨어지던 동전도 저장됨',abs(sv-m-un)<one*.002 and abs(ssl-sl-un)<one*.002,f'떨어지던 동전 = 한 통의 {un/one*100:.1f}%, 저장에 더 든 돈 {(sv-m)/one*100:.1f}%'); await calm(); await Z(1)
        ok('시험: 떨어지는 동전이 있을 때 잼',big>.005,round(big,3))
        # 2. 고른 쪽
        await do('fillbin'); await do('machine'); await Z(.6); await do('pick:sack'); await Z(.6); a=(await info(pg))['mpref']; await calm(); await Z(6); await pg.evaluate("ddOnHide();ddKeep()"); 
        # 3. 축복
        await do('bless:nefer:3'); await Z(.5); bl=(await info(pg))['bless']; await pg.reload(); z=await up(pg,pg); ok("기계의 '포대로'를 기억",z['mpref'][0]=='sack',(a,z['mpref'])); ok('축복이 이어짐',z['bless'][0]=='nefer' and abs(z['bless'][1]-bl[1])<20 and abs(z['bless'][2]-bl[2])<.001,(bl,z['bless']))
        # 4. 다른 컴퓨터로 옮기기
        await calm(); await do('pick:money'); await do('lv:radius:6'); await do('lv:bin:20'); await do('tool:vacuum')
        for _ in range(30):
            await pg.evaluate("for(let k=0;k<12;k++)ddDo('digc');0"); i=await info(pg)
            if i['prog']>.08: break
        await Z(3); i=await info(pg); await pg.evaluate("ddDo('exp')"); code=await pg.evaluate('ddOut'); print('  판 만큼',round(i['prog'],3),'코드 길이',len(code)); await pg.screenshot(path='/tmp/k1.png')
        cx=await b.new_context(viewport={'width':640,'height':360}); q=await cx.new_page(); q.logs=[]; q.on('console',lambda m:logs.append(m.text[:300])); await q.goto(f'http://127.0.0.1:{port}/index.html?debug'); await up(q,q)
        await q.evaluate("c=>ddDo('imp:'+c)",code); await Z(4); z=await up(q,q); z=await calm(q); df={k:(i['lv'].get(k),z['lv'].get(k)) for k in {*i['lv'],*z['lv']} if (i['lv'].get(k) or 0)!=(z['lv'].get(k) or 0)}; ok('돈·업그레이드가 옮겨짐',not df and z['stage']==i['stage'] and abs(z['money']-i['money'])<=max(5,i['money']*.02),(i['money'],z['money'],i['stage'],z['stage'],df))
        ok('파던 산도 옮겨짐',abs(z['prog']-i['prog'])<.01,(round(i['prog'],3),round(z['prog'],3))); ok('코드가 너무 길지 않음 (메신저 한 번에)',len(code)<9000,len(code)); await q.screenshot(path='/tmp/k2.png')
        await Z(12); await q.reload(); z=await up(q,q); ok('옮긴 뒤 새로고침해도 그대로',abs(z['prog']-i['prog'])<.03,round(z['prog'],3))
        print('결과',sum(T),'/',len(T),[l for l in logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
