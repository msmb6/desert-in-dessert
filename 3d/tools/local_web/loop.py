import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270)
        await pg.evaluate("ddSpeed(4)")
        for k in range(3):
            await pg.evaluate("ddDo('stage:4')"); await asyncio.sleep(4); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(2); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(2); await pg.evaluate("ddDo('pyrwin')")
            for _ in range(10): await asyncio.sleep(2); await pg.evaluate("ddDo('skip')")
            i=await info(pg); print('after win',i['loop'],'nodes',i['perf'][4],'draws',i['perf'][1]); 
            if k==1: await pg.screenshot(path='/tmp/gd/v.png')
            await pg.evaluate("ddDo('first')"); await asyncio.sleep(8); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); await pg.evaluate("ddDo('ok')"); await asyncio.sleep(1)
            i=await info(pg); print('next',i['loop'],i['stage'],'nodes',i['perf'][4],'draws',i['perf'][1])
        print([l for l in pg.logs if 'GPU' not in l][-3:]); await b.close()
asyncio.run(main())
