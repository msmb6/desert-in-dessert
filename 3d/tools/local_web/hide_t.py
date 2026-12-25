"""탭을 숨겼다가 돌아왔을 때와 껐다 켰을 때 비교. 시계를 앞당겨 자리 비운 시간을 흉내. python3 hide_t.py <빌드> <포트>"""
# 전체 시험: 탭 숨김
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
SHIM="""(()=>{const D=Date.now.bind(Date);window.__sk=0;Date.now=()=>D()+window.__sk;const O=Date;let hid=false;Object.defineProperty(document,'hidden',{get:()=>hid});Object.defineProperty(document,'visibilityState',{get:()=>hid?'hidden':'visible'});
const R=window.requestAnimationFrame.bind(window);let q=[];window.requestAnimationFrame=f=>{if(hid){q.push(f);return 0}return R(f)};
window.HIDE=()=>{hid=true;document.dispatchEvent(new Event('visibilitychange'))};window.SHOW=s=>{window.__sk+=s*1000;hid=false;document.dispatchEvent(new Event('visibilitychange'));const c=q;q=[];c.forEach(f=>R(f))}})()"""
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio','--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':1280,'height':720}); pg.logs=[]; pg.on('console',lambda m:pg.logs.append(m.text[:200])); await pg.add_init_script(SHIM)
        do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def up():
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
            await asyncio.sleep(2); await do('start'); await asyncio.sleep(2)
        async def wait(pred,n=30):
            for _ in range(n):
                i=await info(pg)
                if pred(i): return i
                await asyncio.sleep(.4)
            return i
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'); await up(); await do('skip'); await asyncio.sleep(1); await do('ok'); await do('stage:3'); await asyncio.sleep(2); await do('skip'); await asyncio.sleep(1); await do('skip'); await asyncio.sleep(1)
        async def away(sec):
            for _ in range(80):
                if (await info(pg))['intro']<0: break
                await asyncio.sleep(.5)
            print('  연출',(await info(pg))['intro'])
            a=await info(pg); await pg.evaluate('HIDE()'); await asyncio.sleep(2); await pg.evaluate(f'SHOW({sec})'); await asyncio.sleep(2.5); z=await info(pg); return a,z
        a,z=await away(20); ok('20초 숨김: 창 없음',z['wins']==[],(z['wins'],round(z['money']-a['money'])))
        a,z=await away(600); print('10분 숨김',z['wins'],z['poptitle'],'돈 +',round(z['money']-a['money']),'놀이 시간 +',round(z['play']-a['play'],1)); await pg.screenshot(path='/tmp/c.png')
        ok('10분 숨김: 다녀오셨어요',z['poptitle']=='다녀오셨어요!' and '팝업' in z['wins'],(z['poptitle'],z['wins'])); hid=z['money']-a['money']
        await do('ok'); await asyncio.sleep(1.5); z=await info(pg); ok('받으면 조작이 풀림',z['wins']==[] and not z['blocked'],(z['wins'],z['blocked']))
        await do('talk:nefer'); await asyncio.sleep(1.5); a,z=await away(600); ok('디저트를 보는 중엔 창 없이 돈만',z['wins']==['디저트'] and z['money']>a['money'],(z['wins'],round(z['money']-a['money']))); await do('close'); await asyncio.sleep(1)
        a,z=await away(120); ok('2분 숨김: 창 없이 돈만',z['wins']==[] and z['money']>a['money'],(z['wins'],round(z['money']-a['money'])))
        # 껐다 켠 것과 금액 비교
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3],'숨김 보상',round(hid)); await b.close()
asyncio.run(main())
