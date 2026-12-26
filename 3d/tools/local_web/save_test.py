# 전체 시험: 저장
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
KNOWN.append('PE 시험 실패')      # 일부러 망가뜨린 것
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x)
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); cx=await b.new_context(viewport={'width':640,'height':360}); pg=await cx.new_page(); logs=[]; pg.on('console',lambda m:logs.append(m.text))
        async def go():
            await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
            for _ in range(90):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
            await pg.evaluate("ddDo('start')"); await asyncio.sleep(3); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(1)
        IDB="""async(f)=>{const db=await new Promise((r,j)=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>r(q.result);q.onerror=j});const st=db.transaction('FILE_DATA','readonly').objectStore('FILE_DATA');const g=k=>new Promise(r=>{const q=st.get(k);q.onsuccess=()=>r(q.result)});const keys=await new Promise(r=>{const q=st.getAllKeys();q.onsuccess=()=>r(q.result)});const k=keys.find(x=>x.endsWith(f));if(!k)return null;const v=await g(k);db.close();return new TextDecoder().decode(v.contents)}"""
        PUT="""async([f,t])=>{const db=await new Promise((r,j)=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>r(q.result);q.onerror=j});const st=db.transaction('FILE_DATA','readwrite').objectStore('FILE_DATA');const keys=await new Promise(r=>{const q=st.getAllKeys();q.onsuccess=()=>r(q.result)});const k=keys.find(x=>x.endsWith(f));const v=await new Promise(r=>{const q=st.get(k);q.onsuccess=()=>r(q.result)});v.contents=new TextEncoder().encode(t);v.timestamp=new Date();await new Promise(r=>{const q=st.put(v,k);q.onsuccess=r});db.close()}"""
        await go(); i=await info(pg); w=i['writes']
        await pg.evaluate("for(let k=0;k<20;k++){ddDo('buy:shovel');ddDo('buy:bin')};0")
        i=await info(pg); chk('1 연속 구매 40번에 쓰기 2번 이하',i['writes']-w<=2,i['writes']-w); await asyncio.sleep(6); i=await info(pg); m=i['money']; lv=i['lv']['bin']
        d=json.loads(await pg.evaluate(IDB,'debug_save.json')); chk('1 최신 상태가 저장됨',d['levels']['bin']==lv,(d['levels']['bin'],lv))
        # 실패시키기
        await pg.evaluate("window.__o=IDBDatabase.prototype.transaction;window.__n=0;IDBDatabase.prototype.transaction=function(...a){if(a[1]==='readwrite'&&window.__n<2){window.__n++;if(window.__n==1)throw new Error('시험 실패');const t=window.__o.apply(this,a);setTimeout(()=>{try{t.abort()}catch(e){}},0);return t}return window.__o.apply(this,a)};0")
        await pg.evaluate("ddDo('buy:pour')"); i=await info(pg)
        for _ in range(50):
            d=json.loads(await pg.evaluate(IDB,'debug_save.json'))
            if d['levels']['pour']==i['lv']['pour']: break
            await asyncio.sleep(1)
        chk('2 두 번 실패해도 다시 저장됨',await pg.evaluate('__n')==2 and d['levels']['pour']==i['lv']['pour'],(await pg.evaluate('__n'),d['levels']['pour'],i['lv']['pour']))
        # 숨김
        await asyncio.sleep(1.5); await pg.evaluate("ddDo('buy:partner');Object.defineProperty(document,'hidden',{get:()=>true,configurable:true});document.dispatchEvent(new Event('visibilitychange'));0"); i=await info(pg)
        for _ in range(12):
            d=json.loads(await pg.evaluate(IDB,'debug_save.json'))
            if d['levels']['partner']==i['lv']['partner']: break
            await asyncio.sleep(1)
        d=json.loads(await pg.evaluate(IDB,'debug_save.json')); chk('3 숨기자마자 저장',d['levels']['partner']==i['lv']['partner'],(d['levels']['partner'],i['lv']['partner']))
        bak=await pg.evaluate(IDB,'debug_save.json.bak'); chk('4 직전 저장이 있음',bak is not None)
        full=await pg.evaluate(IDB,'debug_save.json'); await pg.goto('about:blank'); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.icon.png')
        await pg.evaluate(PUT,['debug_save.json',full[:len(full)//2]]); await go(); i=await info(pg); chk('4 깨진 저장이어도 진행이 남음',any('[save]' in l for l in logs) and abs(i['sacks']-json.loads(bak)['sacks'])<30 and json.loads(bak)['sacks']>0,(i['sacks'],json.loads(bak)['sacks'])); print([l for l in logs if '[save]' in l])
        print('결과',sum(ok),'/',len(ok)); print([l for l in logs if 'SCRIPT' in l or 'IDB' in l or 'retry' in l][-4:]); await b.close()
asyncio.run(main())
