"""게임을 다른 쪽(소개 페이지)으로 떠났다가 돌아오기: 돌아온 게임이 켜지고, 진행이 남고, 다시 저장되는지. python3 leave_t.py <빌드> <포트> [bare = 저장소 잠금 검사 빼고 사람처럼]
사파리는 떠난 쪽을 얼려서 보관하는데, 그때 저장소에 쓰던 것이 잠긴 채 남아 다음 저장이 모두 멈췄음 (자동 작업 219) → DD_BROWSER=webkit으로 꼭 돌릴 것"""
# 전체 시험: 떠났다 돌아오기
import sys,time; from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
LV="""(f)=>new Promise(r=>{const q=indexedDB.open('/userfs');q.onerror=()=>r(null);q.onsuccess=()=>{const st=q.result.transaction('FILE_DATA','readonly').objectStore('FILE_DATA'),k=st.getAllKeys();k.onsuccess=()=>{const n=k.result.find(x=>x.endsWith(f));if(!n){q.result.close();return r(null)}const g=st.get(n);g.onsuccess=()=>{q.result.close();r(JSON.parse(new TextDecoder().decode(g.result.contents)).levels)}}}})"""
LOCK="""()=>new Promise(r=>{const t=performance.now();setTimeout(()=>r(-1),9000);const q=indexedDB.open('/userfs');q.onsuccess=()=>{const x=q.result.transaction('FILE_DATA','readwrite');x.objectStore('FILE_DATA').put({timestamp:new Date(),mode:33206,contents:new Uint8Array(3)},'/userfs/zz');x.oncomplete=()=>{q.result.close();r(Math.round(performance.now()-t))}}})"""
async def main():
    async with async_playwright() as p:
        port=int(sys.argv[2]); b,pg=await boot(p,sys.argv[1],port,w=640,h=360); Z=asyncio.sleep; U=f'http://127.0.0.1:{port}/'; E=pg.evaluate; do=lambda c:E("c=>ddDo(c)",c); await do('ok'); await Z(1); await do('money:900000'); F='debug_save.json'
        lv=lambda: info(pg)
        async def saved(k,n,sec=60):      # 저장소에 정말 옮겨졌는지
            t=time.time()
            while time.time()-t<sec:
                d=await E(LV,F)
                if d and d.get(k)==n: return round(time.time()-t,1)
                await Z(.5)
            return None
        async def here():
            try: return await E("typeof window.ddDo==='function'&&!document.getElementById('status')")
            except Exception: return False      # 쪽이 바뀌는 중
        async def up(sec=60):
            t=time.time()
            while time.time()-t<sec:
                if await here(): await do('start'); await Z(2); await do('skip'); await Z(1); await do('ok'); return round(time.time()-t,1)
                await Z(.5)
            return None
        await do('buy:shovel'); n=(await lv())['lv']['shovel']; s=await saved('shovel',n); chk('처음 저장',s is not None,s)
        await do('buy:shovel'); n=(await lv())['lv']['shovel']; await pg.goto(U+'index.icon.png'); w=0 if 'bare' in sys.argv else await E(LOCK); chk('떠난 뒤 저장소가 잠겨 있지 않음 (ms)',w>=0,w)
        await pg.goto(U+'index.html?debug'); s=await up(); chk('돌아오면 게임이 켜짐 (초)',s is not None,s)
        if s is not None:
            i=await lv(); chk('떠나기 직전에 산 것이 남음',i['lv']['shovel']==n,(i['lv']['shovel'],n)); await do('buy:bin'); m=(await lv())['lv']['bin']; s=await saved('bin',m); chk('돌아온 뒤에도 저장됨 (초)',s is not None,s)
            await do('buy:bin'); m=(await lv())['lv']['bin']; await pg.goto(U+'index.icon.png'); await Z(1); await E("history.back()"); await Z(2)
            how='얼려 둔 쪽' if await here() else '새로 켬'; s=await up(); chk('뒤로 가기로 돌아와도 켜짐',s is not None,(how,s))
            i=await lv(); chk('뒤로 가기: 산 것이 남음',i['lv']['bin']==m,(i['lv']['bin'],m)); await do('buy:pour'); m=(await lv())['lv']['pour']; s=await saved('pour',m); chk('뒤로 가기: 다시 저장됨 (초)',s is not None,s)
        print('결과',sum(ok),'/',len(ok),[l[:80] for l in pg.logs if 'save' in l or 'SCRIPT' in l][-6:]); await b.close()
asyncio.run(main())
