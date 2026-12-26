"""브라우저가 저장을 막았을 때. python3 nosave.py <빌드> <포트> <open|write|ok>  (open = 저장소를 못 엶, write = 쓰기가 계속 실패)"""
# 전체 시험: 저장 막힘 | open 6
# 전체 시험: 저장 실패 | write 50
# 전체 시험: 저장 정상 | ok 30
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
KNOWN.append('PE full')      # 일부러 망가뜨린 것
SHIM={'ok':'','open':"Object.defineProperty(window,'indexedDB',{get(){return {open(){const r={};setTimeout(()=>{r.error=new DOMException('denied','InvalidStateError');r.onerror&&r.onerror({target:r,preventDefault(){}})},5);return r}}}});",
'write':"const o=IDBDatabase.prototype.transaction;IDBDatabase.prototype.transaction=function(...a){if(a[1]==='readwrite')throw new DOMException('full','QuotaExceededError');return o.apply(this,a)};"}
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':1280,'height':720}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:160])); pg.on('pageerror',lambda e:logs.append('PE '+str(e)[:200]))
        await pg.add_init_script(SHIM[sys.argv[3]]); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(60):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        print('켜짐',await pg.evaluate("typeof window.ddDo"))
        await asyncio.sleep(2); await pg.evaluate("window.ddDo&&ddDo('start')"); await asyncio.sleep(4)
        for _ in range(2): await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(1)
        await pg.evaluate("ddDo('buy:bin')"); await asyncio.sleep(float(sys.argv[4]) if len(sys.argv)>4 else 25); await pg.screenshot(path='/tmp/c.png'); m=await pg.evaluate("(document.getElementById('dd-nosave')||{}).innerText||null"); good=bool(m)!=(sys.argv[3]=='ok'); print('통과' if good else '실패',sys.argv[3],'안내',repr(m)); print('결과',int(good),'/ 1'); print([l for l in logs if 'GPU' not in l][-8:]); await b.close()
asyncio.run(main())
