import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':640,'height':360})
        for r in range(2):
            await pg.goto('about:blank'); t=asyncio.get_event_loop().time(); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
            while not await pg.evaluate("window.ddIsReady||false"): await asyncio.sleep(.05)
            t1=asyncio.get_event_loop().time()-t; i=await info(pg); m=i['boot']; print('준비까지 %.1f초'%t1,'엔진 켜기 전 %.1f초'%(t1-m[-1][1]/1000),[f'{m[k][0]} {m[k][1]-(m[k-1][1] if k else 0)}' for k in range(len(m))])
        await b.close()
asyncio.run(main())
