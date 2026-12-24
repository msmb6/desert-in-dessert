import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c); fs=[]
        await do('ok'); await asyncio.sleep(1)
        for who in('nefer','sekhmet'):
            await do('talk:'+who); await asyncio.sleep(1.5)
            for k,(x,y) in enumerate(((607,260),(710,260),(503,387),(607,387),(503,260))):
                await pg.mouse.click(230,378); await asyncio.sleep(1); await pg.mouse.click(x,y); await asyncio.sleep(1.6); f=f'/tmp/gd/dr{len(fs)}.png'; await pg.screenshot(path=f); fs.append(f)
            await do('close'); await asyncio.sleep(.6)
        await b.close(); o=Image.new('RGB',(5*384,2*432))
        for i,f in enumerate(fs): o.paste(Image.open(f).convert('RGB').crop((560,0,1200,720)).resize((382,430)),(i%5*384,i//5*432))
        o.save('/tmp/c.png'); print([l for l in pg.logs if 'ERROR' in l][:3])
asyncio.run(main())
