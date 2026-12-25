"""'처음부터' 뒤가 정말 처음과 같은지 (제단 보상·단계·도구). python3 reset_t.py <빌드> <포트>"""
# 전체 시험: 처음부터
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),q='?trial'); do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def wait(pred,n=40):
            for _ in range(n):
                i=await info(pg)
                if pred(i): return i
                await asyncio.sleep(.4)
            return i
        await do('ok'); await do('allgoods'); await asyncio.sleep(1)
        async def clear1():
            a=await info(pg)
            if a['mini']: await do('needle'); await wait(lambda i:'팝업' in i['wins']); await do('ok'); await asyncio.sleep(1.5); await do('skip'); await asyncio.sleep(.8); a=await info(pg)
            await do('needle'); z=await wait(lambda i:'팝업' in i['wins']); 
            return a,z
        a,z=await clear1(); print('첫 판: 연습 더미?',a['mini'],'포인트',a['sp'],'→',z['sp'],'돈',a['money'],'→',z['money'])
        await do('ok'); await asyncio.sleep(1); await do('skip'); await asyncio.sleep(1.5); i=await info(pg); print('넘어감 단계',i['stage'],i['wins'])
        await do('tool:drill'); await pg.keyboard.press('Space'); await asyncio.sleep(.5); i=await info(pg); print('도구',i['tool'],'손 떼고 계속',i['lock'])
        # 초기화 창: ESC = 취소
        await do('reset'); await asyncio.sleep(.6); i=await info(pg); ok('초기화 창이 뜸','팝업' in i['wins'],i['wins'])
        await pg.keyboard.press('Escape'); await asyncio.sleep(.6); i=await info(pg); ok('ESC로 취소되고 조작이 풀림',i['wins']==[] and not i['blocked'],(i['wins'],i['blocked']))
        if i['wins']: await do('close'); await pg.keyboard.press('Escape'); await asyncio.sleep(.5)
        i=await info(pg)
        if '팝업' not in i['wins']: await do('reset'); await asyncio.sleep(.6)
        await do('first'); await asyncio.sleep(1.5); await do('skip'); await asyncio.sleep(1); i=await info(pg)
        ok('초기화: 1단계·포인트 0·돈 0',i['stage']==1 and i['sp']==0 and i['money']==0,(i['stage'],i['sp'],i['money'],i['wins']))
        ok('초기화: 도구는 삽',i['tool']=='shovel',i['tool']); ok('초기화: 손 떼고 계속 꺼짐',not i['lock'])
        ok('초기화: 첫 안내는 모래 파기','삽으로 파기' in i['guide'],i['guide'])
        await asyncio.sleep(12); await pg.reload(); 
        for _ in range(60):
            if await pg.evaluate("typeof window.ddDo==='function'"): break
            await asyncio.sleep(.5)
        await asyncio.sleep(2); i=await info(pg); ok('새로고침해도 1단계·돈 0',i['stage']==1 and i['money']==0,(i['stage'],i['money']))
        await do('start'); await asyncio.sleep(1.5); await do('skip'); await asyncio.sleep(1); 
        i=await info(pg)
        if i['mini']: await do('needle'); await wait(lambda i:'팝업' in i['wins']); await do('ok'); await asyncio.sleep(1.5); await do('skip')
        a=await info(pg); await do('needle'); z=await wait(lambda i:'팝업' in i['wins'])
        ok('둘째 판에도 1단계 제단 보상',z['sp']>a['sp'] and z['money']>a['money'],(a['sp'],z['sp'],a['money'],z['money']))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERR' in l or 'save' in l][:6]); await b.close()
asyncio.run(main())
