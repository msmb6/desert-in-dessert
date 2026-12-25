"""진행의 여러 순간에 새로고침. python3 reload_t.py <빌드> <포트> [부분]"""
# 전체 시험: 만화 전 새로고침 | 1
# 전체 시험: 엔딩 중 새로고침 | 2
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        part=sys.argv[3] if len(sys.argv)>3 else '1'
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2])); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def wait(pred,n=50):
            for _ in range(n):
                i=await info(pg)
                if pred(i): return i
                await asyncio.sleep(.4)
            return i
        async def calm(n=14):
            for _ in range(n):
                i=await info(pg)
                if i['wins']==[] and i['intro']<0 and not i['blocked']: return i
                await do('ok'); await do('skip'); await do('close'); await asyncio.sleep(.6)
            return i
        async def rl():
            await asyncio.sleep(16); await pg.reload()
            for _ in range(80):
                if await pg.evaluate("typeof window.ddDo==='function'"): break
                await asyncio.sleep(.5)
            await asyncio.sleep(2); await do('start'); await asyncio.sleep(1.5); return await info(pg)
        S=lambda i:dict(단계=i['stage'],회차=i['loop'],창=i['wins'],막힘=i['blocked'],포인트=i['sp'],바늘=i['st']['needles'],안내=i['guide'][:30])
        await do('ok'); await calm()
        if part=='1':
            await do('stage:2'); await asyncio.sleep(2); a=await calm(); await do('needle'); i=await wait(lambda i:'팝업' in i['wins']); print('클리어 창',S(i))
            i=await rl(); print(' 새로고침 뒤',S(i)); ok('보상은 한 번, 다음 산으로',i['sp']==a['sp']+2 and i['stage']==3,(a['sp'],i['sp'],i['stage'])); ok('못 본 클리어 만화를 보여 줌',i['wins']==['만화'],i['wins'])
            i=await calm(); ok('만화가 끝나도 산은 그대로',i['stage']==3 and i['wins']==[] and not i['blocked'],S(i))
            i=await rl(); i=await wait(lambda i:i['intro']<0,20); ok('본 뒤에는 다시 안 나옴',i['wins']==[],i['wins'])
        if part=='2':
            await do('stage:4'); await asyncio.sleep(2); await calm(); await do('pyrend'); i=await wait(lambda i:'만화' in i['wins']); print('엔딩 만화',S(i),i['pyr'])
            i=await rl(); ok('엔딩 만화 중 새로고침 → 엔딩부터',i['wins']==['만화'] and i['pyr'][0]==0,(S(i),i['pyr']))
            await do('skip'); i=await wait(lambda i:'팝업' in i['wins']); ok('클리어 창',i['poptitle']=='클리어!',i['poptitle'])
            i=await rl(); i=await wait(lambda i:'팝업' in i['wins']); ok('클리어 창에서 새로고침 → 클리어 창부터',i['poptitle']=='클리어!' and i['pyr'][0]==0 and i['st']['needles']==1,(S(i)))
            await do('ok'); await asyncio.sleep(1.5); i=await info(pg); ok('쉬는 사막으로',i['wins']==[] and not i['blocked'] and i['pyr'][0]==0,S(i))
            i=await rl(); i=await wait(lambda i:i["wins"] or not i["blocked"]); await asyncio.sleep(2); i=await info(pg); ok('쉬는 사막에서 새로고침해도 그대로',i['wins']==[] and not i['blocked'] and i['pyr'][0]==0 and i['stage']==4,S(i))
        await b.close(); print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3])
asyncio.run(main())
