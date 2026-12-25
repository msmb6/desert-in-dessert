# 처음 하는 사람 흐름: ?trial&reset, 할 일이 바뀔 때마다 찍기 (6배속)
import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),q='?trial&reset',w=1280,h=720,fast=False)
        await pg.evaluate("ddSpeed(6);ddHold(true)"); last='';n=0;t=0
        while t<150 and n<12:
            i=await info(pg); g=i['guide']; t+=1
            if g!=last: last=g; n+=1; await pg.screenshot(path=f'/tmp/gd/e{n}.png'); print(n,int(i['play']),g.replace('\n',' '),i['money']//1)
            await pg.evaluate("if(JSON.parse(ddOut).bin>=JSON.parse(ddOut).cap*0.95)ddDo('machine')")
            for k in ['shovel','bin']: await pg.evaluate(f"ddDo('buy:{k}')")
            await pg.evaluate("ddDo('goods:bp_research');ddDo('build:research');ddDo('skill:compress')")
            await asyncio.sleep(1)
        await b.close(); return n
n=asyncio.run(main())
from PIL import Image
o=Image.new('RGB',(1600,450*((n+1)//2)))
for k in range(n): o.paste(Image.open(f'/tmp/gd/e{k+1}.png').resize((800,450)),(800*(k%2),450*(k//2)))
o.save('/tmp/gd/o.png')
