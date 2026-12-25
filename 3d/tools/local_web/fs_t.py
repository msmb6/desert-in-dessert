"""전체 화면에서도 안내 상자가 보이고 눌리는지. python3 fs_t.py <빌드> <포트>"""
# 전체 시험: 전체 화면 안내
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=960,h=540); Z=asyncio.sleep; I=lambda:info(pg); S=[]
        await pg.evaluate("ddDo('ok')"); await pg.mouse.click(480,90); await Z(.5); await pg.evaluate("ddDo('close');ddDo('ok')")
        FS=lambda:pg.evaluate("document.fullscreenElement&&document.fullscreenElement.tagName")
        async def full(): 
            await pg.evaluate("ddDo('pause')"); await Z(.8); await pg.evaluate("ddDo('set')"); await Z(1); await pg.mouse.click(447,211); await Z(2)      # 진짜 스위치
            for _ in range(4):
                if (await I())['wins']==[]: break
                await pg.keyboard.press('Escape'); await Z(.7)
        # 화면에 정말 보이는지 = 상자 자리의 맨 위 요소가 그 상자인지
        TOP="s=>{const e=document.querySelector(s);if(!e)return null;const r=e.getBoundingClientRect(),t=document.elementFromPoint(r.left+r.width/2,r.top+r.height/2);return [!!t&&(t===e||e.contains(t)),Math.round(r.left),Math.round(r.top),Math.round(r.width),Math.round(r.height)]}"
        async def shot(): await pg.screenshot(path='/tmp/a.png'); S.append(Image.open('/tmp/a.png').convert('RGB').resize((480,270)))
        SHOW="ddSaveState(false);ddSaveState(true)"
        await pg.evaluate(SHOW); await Z(.3); n0=await pg.evaluate(TOP,'#dd-nosave button'); await shot(); chk('보통 창: 저장 안내',n0 and n0[0],n0); await pg.evaluate("ddSaveState(false)")
        await full(); chk('전체 화면이 됨',await FS()=='HTML' and (await I())['applied'][1],await FS()); r=await pg.evaluate("(()=>{const r=document.querySelector('#canvas').getBoundingClientRect();return [r.left,r.top,r.width,r.height,innerWidth,innerHeight]})()"); chk('그림판이 꽉 참',r[:2]==[0,0] and r[2:4]==r[4:],r)
        await pg.evaluate(SHOW); await Z(.3); t=await pg.evaluate(TOP,'#dd-nosave button'); await shot(); chk('전체 화면: 저장 안내',t and t[0],t); chk('자리가 같음',t and n0[1:]==t[1:],(n0,t))
        if t and t[0]: await pg.evaluate(SHOW); await pg.mouse.click(t[1]+t[3]/2,t[2]+t[4]/2); await Z(.4); chk('눌러서 닫힘',await pg.evaluate("!document.querySelector('#dd-nosave')")); chk('전체 화면 그대로',await FS()=='HTML')
        # 안내가 뜬 뒤에 전체 화면으로
        await pg.evaluate("document.exitFullscreen()"); await Z(1); await pg.evaluate(SHOW); await full(); await pg.evaluate("document.querySelector('#dd-nosave')||(ddSaveState(false),ddSaveState(true))"); t=await pg.evaluate(TOP,'#dd-nosave button'); chk('안내가 뜬 뒤 전체 화면으로 가도 보임',t and t[0],t); await pg.evaluate("ddSaveState(false)")
        await pg.evaluate("ddStop('dd-other','다른 창에서 게임을 열었어요','저장이 엉키지 않게 이 창은 멈췄어요.<br>여기까지 한 것은 저장해 뒀어요.','이 창에서 계속하기',()=>{})"); await Z(1.5); t=await pg.evaluate(TOP,'#dd-other button'); await shot(); chk('전체 화면: 다른 창 안내',t and t[0],t)
        o=Image.new('RGB',(970,550)); [o.paste(s,(k%2*490,k//2*280)) for k,s in enumerate(S)]; o.save('/tmp/c.png')
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
