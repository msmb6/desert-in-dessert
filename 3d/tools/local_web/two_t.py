"""게임을 두 창에서 열었을 때 옛 창이 새 진행을 덮는지. python3 two_t.py <빌드> <포트>"""
# 전체 시험: 두 창 | full
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
IDB="""async(f)=>{const db=await new Promise((r,j)=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>r(q.result);q.onerror=j});const st=db.transaction('FILE_DATA','readonly').objectStore('FILE_DATA');const ks=await new Promise(r=>{const q=st.getAllKeys();q.onsuccess=()=>r(q.result)});const k=ks.find(x=>x.endsWith('/'+f));const v=await new Promise(r=>{const q=st.get(k);q.onsuccess=()=>r(q.result)});db.close();return v?new TextDecoder().decode(v.contents):null}"""
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding']); cx=await b.new_context(viewport={'width':480,'height':270}); U=f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'; logs=[]
        async def go(pg,first=False):
            await pg.goto(U)
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
            await asyncio.sleep(2); await pg.evaluate("ddDo('start')"); await asyncio.sleep(4)
            for _ in range(2): await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(1)
        async def saved(v,sec=22):      # 저장소에 그 값이 적힐 때까지 (자동 저장은 길어야 20초쯤)
            for _ in range(sec*2):
                if await disk()==v: break
                await asyncio.sleep(.5)
        async def disk(): return json.loads(await A.evaluate(IDB,'debug_save.json'))['levels'].get('bin',0)
        A=await cx.new_page(); A.on('console',lambda m:logs.append('A '+m.text[:200])); await go(A); await A.evaluate("ddDo('buy:bin')"); await asyncio.sleep(1); a=(await info(A))['lv']['bin']; await saved(a); print('A창 모래 통 Lv',a,'· 저장',await disk())
        B=await cx.new_page(); B.on('console',lambda m:logs.append('B '+m.text[:200])); await go(B); bl=(await info(B))['lv']['bin']; ok('B창이 A의 진행을 이어받음',bl==a,bl)
        for _ in range(3): await B.evaluate("ddDo('buy:bin')"); await asyncio.sleep(1)
        bl=(await info(B))['lv']['bin']; await saved(bl); d=await disk(); ok('B창의 진행이 저장됨',d==bl,(d,bl))
        await A.evaluate("ddDo('buy:pour')"); await asyncio.sleep(22); d=await disk(); ok('옛 A창이 B의 진행을 덮지 않음',d==bl,('저장',d,'B',bl))
        await A.screenshot(path='/tmp/two_a.png'); await B.screenshot(path='/tmp/two_b.png')
        if len(sys.argv)>3:
            await A.reload(); await go(A); i=await info(A); ok('A창을 새로고침하면 B의 진행으로 이어짐',i['lv']['bin']==bl,(i['lv']['bin'],bl)); await asyncio.sleep(3); await A.evaluate("ddDo('buy:bin')"); await saved(bl+1); ok('그 뒤엔 A가 저장함',await disk()==bl+1,(await disk(),bl+1))
            await A.evaluate("ddDo('buy:pour')"); w=(await info(A))['lv']['pour']; C=await cx.new_page(); await go(C); c=(await info(C))['lv']['pour']; ok('방금 산 것도 새 창이 이어받음',c==w and w>0,(c,w))
            ok('A창에 안내가 뜸',await A.evaluate("!!document.getElementById('dd-other')")); await A.click('#dd-other button'); await asyncio.sleep(14); ok('단추를 누르면 A가 다시 켜지고 C가 멈춤',await C.evaluate("!!document.getElementById('dd-other')&&ddLock===true") and not await A.evaluate("!!document.getElementById('dd-other')"))
        print('결과',sum(T),'/',len(T),[l for l in logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
