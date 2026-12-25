"""창마다 ESC로 닫히는지, 창이 열렸을 때 단축키가 뒤에서 먹지 않는지. python3 keys_test.py <빌드> <포트>"""
# 전체 시험: ESC·단축키
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep
        async def W(): return (await info(pg))['wins']
        async def K(k): await pg.keyboard.press(k); await Z(.5)
        await do('ok'); await do('allgoods'); await pg.mouse.click(300,60); await Z(.3)
        for t in('research','priest','kiln','lion'): await do('build:'+t)
        for _ in range(4): await do('skip'); await do('ok'); await Z(.6)
        print('처음',await W())
        for n,c in [('상점','win:merchant'),('건설 고르기','win:build:4'),('용광로','win:kiln:2'),('포대','win:sacks'),('작업대','win:workbench'),('스킬트리','tree'),('업적','ach'),('도움말','help'),('판매 기계','machine'),('갤러리','gal:네페르'),('환경설정','pause;set'),('일시정지','pause'),('디저트','talk:nefer'),('만화','comic:ev_nefer_1')]:
            for q in c.split(';'): await do(q); await Z(.6)
            await Z(.6); w=await W(); n2=0
            for _ in range(3):
                if await W()==[]: break
                await K('Escape'); n2+=1
            e=await W(); chk(f'ESC {n}',w!=[] and e==[] ,f'{w} → ESC {n2}번 → {e}')
            if e: await do('close'); await do('closewin'); await do('ok'); await do('skip'); await K('Escape')
            if await W(): print('  남음',await W())
        # 뒤에서 먹는 단축키
        for n,c,keys in [('도움말','help','kjqzxvr1234'),('환경설정','pause;set','kjq34'),('갤러리','gal:네페르','kjq34'),('만화','comic:ev_nefer_1','kjq34')]:
            for q in c.split(';'): await do(q); await Z(.6)
            await Z(.6); w=await W(); i0=await info(pg)
            for k in keys: await pg.keyboard.press(k); await Z(.15)
            w2=await W(); i1=await info(pg); chk(f'뒤 단축키 {n}',w==w2 and i0['tool']==i1['tool'],f'{w} → {w2} {i0["tool"]}→{i1["tool"]}')
            for _ in range(4):
                if await W()==[]: break
                await K('Escape'); await do('close'); await do('ok')
        await do('talk:nefer'); await Z(.5); await do('comic:ev_nefer_1'); await Z(1); i0=await info(pg)
        for k in 'tge': await pg.keyboard.press(k); await Z(.2)
        i1=await info(pg); chk('디저트 위 만화 중 T·G·E',i0['wins']==i1['wins'] and i0['talkn']==i1['talkn'],f"{i0['wins']} → {i1['wins']}")
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
