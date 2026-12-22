import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]))
        await pg.evaluate("ddDo('stage:3')"); await asyncio.sleep(4); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(2); await pg.evaluate("ddDo('ok')")
        i=await info(pg); print('fps',i['perf'][0],'objs',i['objs'],i['stage'],i['tool'])
        for m in ['idle','drill','vacuum','shovel']:
            if m!='idle': await pg.evaluate(f"ddDo('tool:{m}');ddHold(true)")
            a=await info(pg); await asyncio.sleep(12); z=await info(pg); print(m,'play',round(z['play']-a['play'],1),'objs +',z['objs']-a['objs'],'nodes',z['perf'][4],'fps',z['perf'][0])
        print(pg.logs[-4:]); await pg.screenshot(path='/tmp/gd/shot.png'); await b.close()
asyncio.run(main())
