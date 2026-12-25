"""느린 화면에서도 같은 속도로 파이는지: 배속으로 한 프레임을 길게 만들어 게임 1초당 흡입 횟수를 잼"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=160,h=90,fast=False); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        await do('ok'); await do('goods:vacuum'); await do('lv:bin:16'); await do('tool:vacuum'); r=[]
        for sp in (1,2,4):
            await do('machine'); await asyncio.sleep(2)
            await pg.evaluate(f"ddSpeed({sp});ddHold(true)"); await asyncio.sleep(1.5); a=await info(pg); await asyncio.sleep(10); z=await info(pg); await pg.evaluate("ddHold(false)")
            t=z['play']-a['play']; r.append((z['st']['sand']-a['st']['sand'])/t); print('배속',sp,'프레임 %.3f초'%(sp/max(1,z['perf'][0])),'게임 1초당 모래 %.0f'%r[-1],'통',round(z['bin']),round(z['cap']))
        print('비율 %.2f %.2f'%(r[1]/r[0],r[2]/r[0])); await b.close()
asyncio.run(main())
