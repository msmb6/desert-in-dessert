"""행동마다 게임 스크립트가 한 번에 막은 시간(ms)을 잼: 그 행동을 부르는 데 걸린 시간 + 뒤 2초 안에서 가장 긴 프레임. python3 spike.py <빌드> <포트>"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
if len(sys.argv)>3: ACT=sys.argv[3].split(',')
else: ACT=['win:merchant','closewin','win:build:4','closewin','win:kiln:2','closewin','win:workbench','closewin','tree','tree','ach','achtab:dex','achtab:clothes','achtab:stats','ach','gal:네페르','close','gal:고양이들','close','talk:nefer','close','talk:sekhmet','close','machine','comic:ev_all_1','skip','help','ok','pause','k','event','skip','close','stage:3','skip','stage:4','skip','ok']
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=320,h=180,fast=False)
        await pg.evaluate("ddDo('ok');ddDo('allgoods');window.__f=[];(()=>{let l=performance.now();const g=()=>{const n=performance.now();__f.push(n-l);l=n;requestAnimationFrame(g)};requestAnimationFrame(g)})();0"); await asyncio.sleep(3)
        for t in('research','priest','kiln','lion'): await pg.evaluate("c=>ddDo(c)",'build:'+t); await asyncio.sleep(.5); await pg.evaluate("ddDo('skip')"); await pg.evaluate("ddDo('ok')")
        await asyncio.sleep(3); r=[]
        for rnd in (1,2):
            base=sorted(await pg.evaluate("__f.splice(0)"))
            for a in ACT:
                await pg.evaluate("__f.splice(0);0")
                if a=='k': await pg.keyboard.press('Escape'); d=0
                else: d=await pg.evaluate("c=>{const t=performance.now();ddDo(c);return performance.now()-t}",a)
                await asyncio.sleep(1.6); f=await pg.evaluate("__f.splice(0)"); r.append((rnd,a,round(d),round(max(f or [0])),round(sorted(f)[len(f)//2]) if f else 0))
        for x in sorted(r,key=lambda e:-max(e[2],e[3]-e[4]))[:26]: print('%d회 %-16s 부르기 %4dms  가장 긴 프레임 %4dms  보통 %3dms'%x)
        await b.close()
asyncio.run(main())
