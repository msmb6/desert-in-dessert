"""갤러리의 모든 장면을 열고 끝까지 눌러 닫음. python3 scenes_t.py <빌드> <포트>"""
import sys,re; sys.path.insert(0,'/tmp/gd'); from run import *
src=open('/home/claude/repo/3d/scripts/comics.gd').read(); ids=re.findall(r'(?m)^\t"([a-z_0-9]+)": \[',src); print(len(ids))
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2])); do=lambda c:pg.evaluate("c=>ddDo(c)",c); bad=[]
        await do('ok'); await asyncio.sleep(1); await do('gal:story'); await asyncio.sleep(1)
        for x in ids:
            await do('comic:'+x); await asyncio.sleep(.25); i=await info(pg)
            if '만화' not in i['wins']: bad.append((x,'안 열림',i['wins'])); continue
            for k in range(60):
                await pg.keyboard.press('Space'); await asyncio.sleep(.05)
                if k%4==3 and '만화' not in (await info(pg))['wins']: break
            i=await info(pg)
            if i['wins']!=['갤러리']: bad.append((x,'뒤',i['wins']))
        print('문제',bad,[l for l in pg.logs if 'ERROR' in l][:5]); await do('close'); i=await info(pg); print(i['wins'],i['blocked'],'결과',len(ids)-len(bad),'/',len(ids)); await b.close()
asyncio.run(main())
