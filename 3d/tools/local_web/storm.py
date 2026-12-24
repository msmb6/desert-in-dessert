"""모래 폭풍 중 산 조각을 다시 그리는 데 드는 시간. python3 storm.py <빌드> <포트> <배속> [필살기 0/1]"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=320,h=180); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await do('ok'); await do('late:2'); await asyncio.sleep(4)
        for _ in range(3): await do('skip'); await asyncio.sleep(1); await do('ok'); await asyncio.sleep(1)
        await pg.evaluate(f"window.__n=0;(function f(){{window.__n++;requestAnimationFrame(f)}})();ddSpeed({sys.argv[3]})")
        if sys.argv[4]=='1': await do('ultnow:ult_storm')
        await pg.evaluate("ddHold(true)"); await asyncio.sleep(2); await info(pg); n0=await pg.evaluate("window.__n"); await asyncio.sleep(10); i=await info(pg); n=await pg.evaluate("window.__n")-n0
        print(sys.argv[1],'프레임',n,'| ',{k:v for k,v in i['prof'].items() if 'field' in k}); await b.close()
asyncio.run(main())
