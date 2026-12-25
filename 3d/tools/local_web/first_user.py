import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
fs=[]
async def main():
    async with async_playwright() as p:
        serve('webJ',int(sys.argv[1]),fast=False); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':1280,'height':720}); 
        await pg.goto(f'http://127.0.0.1:{sys.argv[1]}/index.html?trial&reset')
        for _ in range(90):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        do=lambda c:pg.evaluate("c=>ddDo(c)",c); n=0
        async def sn(t):
            nonlocal n; n+=1; f=f'/tmp/gd/r{n:02d}.png'; await pg.screenshot(path=f); fs.append(f); print(n,t,flush=True)
        await do('start'); await asyncio.sleep(2)
        for _ in range(12):
            i=await info(pg)
            if '만화' not in i['wins']: break
            await pg.mouse.click(640,400); await asyncio.sleep(.6)
        await asyncio.sleep(3); await sn('첫 화면 '+(await info(pg))['guide'])
        await pg.evaluate("ddSpeed(3);ddHold(true)"); last='';t0=asyncio.get_event_loop().time(); lastpop=''
        while asyncio.get_event_loop().time()-t0<float(sys.argv[2]) and n<int(sys.argv[3]):
            i=await info(pg); g=i['guide'].split('(')[0][:30]; w=str(i['wins'])
            if g!=last or (w!=lastpop and w!='[]'):
                last=g; lastpop=w; await sn(f"{i['play']:.0f}초 {g} | {w} 돈{i['money']:.0f} 포대{i['sacks']}")
            if '만화' in i['wins'] : await do('skip')
            if '팝업' in i['wins']: await do('first')
            if i['bin']>=i['cap']*.95 and not i['mach']: await do('machine')
            for k in('shovel','bin','radius','speed','pour'): await do('buy:'+k)
            for k in('bp_research','vacuum','bp_priest','bp_kiln','bp_lion'): await do('goods:'+k)
            for k in('research','priest','kiln','lion'): await do('build:'+k)
            await do('skill:compress'); 
            if i['lv']['vacuum']>0 and i['tool']!='vacuum': await do('tool:vacuum')
            if '대화' in g or '네페르' in g: await do('talk:nefer'); await asyncio.sleep(1); await sn('디저트'); await do('close')
            if '선물' in g or '굽' in g: await do('bake:flower'); await do('talk:nefer'); await do('give:flower'); await do('close')
            await asyncio.sleep(.6)
        await b.close()
asyncio.run(main())
o=Image.new('RGB',(3*640,((len(fs)+2)//3)*362))
for k,f in enumerate(fs): o.paste(Image.open(f).resize((638,359),Image.LANCZOS),(k%3*640,k//3*362))
o.save('/tmp/c.png')
