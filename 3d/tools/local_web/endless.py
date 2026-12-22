import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
shots=[]
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720)
        async def sh(n): shots.append(n); await pg.screenshot(path=f'/tmp/gd/{n}.png')
        async def do(c,t=1): await pg.evaluate(f"ddDo('{c}')"); await asyncio.sleep(t)
        await pg.evaluate("ddSpeed(3)")
        await do('gal:story',0.1); 
        await do('close'); await do('stage:4',4); await do('skip',2); await do('ok',2); await do('pyrwin',2)
        for _ in range(14): await do('skip',1.5)
        await sh('u1'); await do('first',4); await sh('u2'); await asyncio.sleep(6); await sh('u3')
        i=await info(pg); print('rest',i['loop'],i['stage'],i['guide'],i['mach'],i['money'])
        await pg.evaluate("ddHold(true)"); await asyncio.sleep(5); await pg.evaluate("ddHold(false)"); i=await info(pg); print('dig',i['st']['sand'])
        await asyncio.sleep(5)
        # 다시 열기
        await pg.reload(); 
        for _ in range(100):
            if await pg.evaluate("typeof window.ddDo==='function'"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(4); await do('start',6); i=await info(pg); print('reload',i['loop'],i['stage'],i['guide']); await sh('u4')
        await pg.evaluate("ddHold(true)"); await asyncio.sleep(5); await pg.evaluate("ddHold(false)"); i=await info(pg); print('after dig',i['guide'],i['st']['sand'])
        await do('next',10); await sh('u5'); await do('ok',2); i=await info(pg); print('next',i['loop'],i['stage'],i['guide']); await sh('u6')
        print(*[l for l in pg.logs if 'field' in l or 'rror' in l or 'DBG' in l][-14:],sep='\n'); await b.close()
asyncio.run(main())
from PIL import Image
o=Image.new('RGB',(1600,450*((len(shots)+1)//2)))
for k,n in enumerate(shots): o.paste(Image.open(f'/tmp/gd/{n}.png').resize((800,450)),(800*(k%2),450*(k//2)))
o.save('/tmp/gd/o.png')
