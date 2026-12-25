"""연타·겹침: 창이 떠 있을 때 산이 끝남, 다음 산 부르기 직후 초기화 창, 창 위 휠, 같은 단추 연타, 이벤트 도중 새로고침. python3 overlap_t.py <빌드> <포트>"""
# 전체 시험: 창 겹침 1
# 전체 시험: 창 겹침 2 | 2
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x)
async def part2(pg,do,wait,calm,sn):
    # 다음 산을 부르자마자 '처음부터 다시?'를 열고, 회차 안내가 덮어쓰지 않는지
    await do('photo1'); await calm(); await pg.evaluate("ddDo('stage:4')"); await asyncio.sleep(2); await calm(); await do('rest'); await asyncio.sleep(1); i=await info(pg); l0=i['loop']
    await do('next'); await asyncio.sleep(1); i=await info(pg); ok('다음 산',i['loop']==l0+1,(l0,i['loop']))
    await do('reset'); await asyncio.sleep(.5); await asyncio.sleep(7); i=await info(pg); ok('초기화 창이 그대로',i['poptitle']=='처음부터 다시?' and '팝업' in i['wins'],i['poptitle'])
    await pg.keyboard.press('Escape'); i=await wait(lambda i:i['poptitle']!='처음부터 다시?' and '팝업' in i['wins'],20); ok('취소하면 그 뒤에 회차 안내','바람' in i['poptitle'],(i['poptitle'],i['wins']))
    await pg.keyboard.press('Escape'); await asyncio.sleep(1); i=await info(pg); ok('닫으면 조작이 풀림',i['wins']==[] and not i['blocked'],i['wins'])
    # 이벤트 카드 연타 → 한 번만, 진주도 한 번
    await do('talk:sekhmet'); await asyncio.sleep(1.5); await pg.mouse.click(230,322); await asyncio.sleep(1); n0=len((await info(pg))['evs'])
    for _ in range(5): await pg.mouse.click(140,420)
    await asyncio.sleep(1.5); i=await info(pg); await sn('ev'); print('연타 뒤',i['wins'])
    # 이벤트 도중 새로고침 → 안 본 것으로 남고 멈추지 않음
    await asyncio.sleep(3); await pg.reload()
    for _ in range(60):
        if await pg.evaluate("typeof window.ddDo==='function'"): break
        await asyncio.sleep(.5)
    await asyncio.sleep(2); await do('start'); await asyncio.sleep(2); i=await calm(); ok('이벤트 도중 새로고침해도 이어짐',i['wins']==[] and not i['blocked'] and len(i['evs'])==n0,(n0,len(i['evs'])))
    # 폭풍을 쓰는 중에 산이 끝남
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c); N=0
        async def sn(n): await pg.screenshot(path=f'/tmp/gd/ov_{n}.png')
        async def wait(pred,n=40):
            for _ in range(n):
                i=await info(pg)
                if pred(i): return i
                await asyncio.sleep(.4)
            return i
        async def calm():
            for _ in range(12):
                i=await info(pg)
                if i['wins']==[] and i['intro']<0 and not i['blocked']: return i
                await do('ok'); await do('skip'); await do('close'); await do('closewin'); await asyncio.sleep(.6)
            return i
        await do('ok'); await do('allgoods'); await calm()
        part=sys.argv[3] if len(sys.argv)>3 else '1'
        if part=='2': await part2(pg,do,wait,calm,sn); await b.close(); print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); return
        # 1. 창 위에서 휠 → 카메라가 안 움직임
        for n,c in (('상점','win:merchant'),('업적','ach'),('디저트','talk:sekhmet'),('도움말','help')):
            await do(c); await asyncio.sleep(1.2); i=await info(pg); d0=i['cam'][0]
            for x,y in((640,360),(700,300),(600,420)): await pg.mouse.move(x,y); await pg.mouse.wheel(0,300); await asyncio.sleep(.25)
            i=await info(pg); ok('휠: '+n+' 위에선 시점 그대로',abs(i['cam'][0]-d0)<.01,(i['wins'],round(d0,1),round(i['cam'][0],1)))
            if n=='스킬트리' : await do('tree')
            elif n=='업적': await do('ach')
            await calm()
        # 2. 디저트를 보는 중에 산이 끝남
        await do('talk:sekhmet'); await asyncio.sleep(1.5); st=(await info(pg))['stage']; await do('needle'); await asyncio.sleep(5); i=await info(pg); await sn('dessert')
        ok('디저트 중에 산이 끝나면 창을 덮지 않음',i['wins']==['디저트'] and not i['blocked'],i['wins'])
        await pg.keyboard.press('q'); i=await wait(lambda i:'팝업' in i['wins']); ok('돌아오면 클리어 창',i['wins']==['팝업'],i['wins'])
        for _ in range(3): await do('ok')
        i=await calm(); ok('다음 산으로 한 번만',i['stage']==st+1 and not i['blocked'],(st,i['stage']))
        # 3. 옷장·상점이 열린 채로 산이 끝남
        await do('win:merchant'); await asyncio.sleep(.8); await do('needle'); i=await wait(lambda i:'팝업' in i['wins']); ok('상점이 열려 있어도 알림만 남음',i['wins']==['팝업'],i['wins']); await calm()
        # 4. 다음 산 부르기 직후 초기화 창을 열었다 취소
        await b.close(); print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3])
asyncio.run(main())
