"""다른 탭을 보는 동안 소리가 계속 나는지. python3 mute_t.py <빌드> <포트>"""
# 전체 시험: 다른 탭의 소리
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from audio import INIT
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
SHIM="""(()=>{let hid=false;Object.defineProperty(document,'hidden',{get:()=>hid});Object.defineProperty(document,'visibilityState',{get:()=>hid?'hidden':'visible'});
const R=window.requestAnimationFrame.bind(window);let q=[];window.requestAnimationFrame=f=>{if(hid){q.push(f);return 0}return R(f)};
window.HIDE=()=>{window.dispatchEvent(new Event('blur'));hid=true;document.dispatchEvent(new Event('visibilitychange'))};window.SHOW=()=>{hid=false;document.dispatchEvent(new Event('visibilitychange'));window.dispatchEvent(new Event('focus'));const c=q;q=[];c.forEach(f=>R(f))}})()"""
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':640,'height':360}); pg.logs=[]; pg.on('console',lambda m:pg.logs.append(m.text[:200])); await pg.add_init_script(INIT); await pg.add_init_script(SHIM)
        do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
        for _ in range(120):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await Z(.5)
        await Z(2)
        for c,t in(('start',2),('skip',1),('stage:3',3),('skip',1),('skip',1),('ok',.5),('lv:vacuum:3',.5),('lv:bin:25',.5),('tool:vacuum',.5)): await do(c); await Z(t)
        for _ in range(60):
            if (await info(pg))['intro']<0: break
            await Z(.5)
        async def rms(sec=1.5):
            v=[]
            for _ in range(int(sec*10)): v.append((await pg.evaluate("__rms()"))[0]); await Z(.1)
            return sum(v)/len(v)
        await do('mus:0'); await Z(3); q=await rms(); await pg.mouse.move(320,200); await pg.mouse.down(); await Z(4); d=await rms(); print('조용',round(q,5),'파는 중',round(d,5))
        await pg.evaluate('HIDE()'); await Z(3); h=await rms(); ok('파다가 다른 탭: 흡입 소리가 멈춤',h<d*.05+q,(round(h,5),)); await Z(6); h2=await rms(); print('  10초 뒤에도',round(h2,5))
        await pg.evaluate('SHOW()'); await pg.mouse.up(); await Z(3); r=await rms(); print('돌아온 뒤 조용',round(r,5))
        await pg.evaluate("ddHold(true)"); await Z(4); d=await rms(); await pg.evaluate("ddHold(false)"); ok('돌아온 뒤 파면 소리가 남',d>.003,round(d,5)); await Z(3)
        await do('mus:0.5'); await Z(5); m=await rms(); await pg.evaluate('HIDE()'); await Z(3); h=await rms(); ok('다른 탭을 보는 동안 음악도 쉼',h<m*.05,(round(m,5),round(h,5)))
        await pg.evaluate('SHOW()'); await Z(4); m2=await rms(); ok('돌아오면 음악이 이어짐',m2>m*.3,round(m2,5))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
