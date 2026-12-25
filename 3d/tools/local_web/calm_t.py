"""'화면 흔들림·깜빡임'을 끄면 디저트가 번쩍이거나 흔들리지 않는지. 연달아 찍어 앞뒤 그림의 차이를 잼. python3 calm_t.py <빌드> <포트>"""
# 전체 시험: 흔들림 끄기
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        for c in ('ok','stage:3'): await do(c); await asyncio.sleep(2)
        for _ in range(4): await do('skip'); await asyncio.sleep(.6)
        # 게임이 한 장 그린 직후마다 화면을 작게 줄여 평균 밝기를 적음
        await pg.evaluate("""()=>{const c=document.createElement('canvas');c.width=32;c.height=18;const x=c.getContext('2d',{willReadFrequently:true}),g=document.querySelector('canvas'),R=window.requestAnimationFrame.bind(window);window.__v=[];
window.requestAnimationFrame=f=>R(t=>{f(t);if(window.__on){x.drawImage(g,0,0,32,18);const d=x.getImageData(0,0,32,18).data;let s=0;for(let i=0;i<d.length;i+=4)s+=d[i]+d[i+1]+d[i+2];window.__v.push(s/d.length*4/3)}})}""")
        async def peak(cmd):
            await pg.evaluate("window.__v=[];window.__on=true"); await do(cmd); await asyncio.sleep(3); v=await pg.evaluate("(window.__on=false,window.__v)"); print(cmd,len(v),'장',[round(x) for x in v[:14]]); return round(max(v[1:])-v[-1],1)
        r={}
        for on in (True,False):
            i=await info(pg)
            if i['set']['shake']!=on:
                await do('close'); await asyncio.sleep(1); await pg.keyboard.press('Escape'); await asyncio.sleep(1.2); await pg.mouse.click(640,398); await asyncio.sleep(1.2); await pg.mouse.click(596,327); await asyncio.sleep(1); print((await info(pg))['wins'],(await info(pg))['set']['shake'])
                for _ in range(2): await pg.keyboard.press('Escape'); await asyncio.sleep(1)
            await do('close'); await asyncio.sleep(2); r[on]=await peak('talk:nefer'); await asyncio.sleep(1); await pg.screenshot(path=f'/tmp/calm_{on}.png')
        i=await info(pg); print('켬: 순간 밝기 +',r[True],' 끔: +',r[False],i['set']['shake'],i['wins'],[l for l in pg.logs if 'ERROR' in l][:3])
        print('결과',int(r[True]>20)+int(r[False]<2 and i['set']['shake']==False),'/ 2'); await b.close()
asyncio.run(main())
