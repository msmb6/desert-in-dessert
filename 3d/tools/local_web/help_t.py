"""도움말(F1)에 적힌 것을 한 줄씩 실제로 해 봄: 적힌 대로 안 되는 줄이 있으면 실패. python3 help_t.py <빌드> <포트>"""
# 전체 시험: 도움말대로
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; I=lambda:info(pg); K=lambda k:pg.keyboard.press(k)
        for c in ('ok','stage:3'): await do(c); await Z(2)
        for _ in range(5): await do('skip'); await Z(.4)
        for c in ('close','sp:9','goods:vacuum','goods:drill','goods:bp_research','goods:bp_priest','goods:bp_kiln','goods:bp_lion','build:research','build:priest','build:kiln','build:lion','skill:ult_storm'): await do(c); await Z(.25)
        async def calm():
            for _ in range(10):
                i=await I()
                if not [w for w in i['wins'] if w!='기계'] and i['intro']<0: return i
                await do('ok'); await do('skip'); await do('closewin'); await do('close'); await Z(.4)
            return i
        async def audit(): return json.loads(await pg.evaluate("ddDo('uiaudit'),typeof ddOut==='string'?ddOut:JSON.stringify(ddOut)"))
        await calm(); await Z(6); await calm(); H=await pg.evaluate("ddDo('help'),0"); await Z(1); W=await audit(); t=max((x['s'] for x in W),key=len); print(t[:60].replace('\n',' '),'…'); await pg.screenshot(path=dd_out('help.png')); await calm()
        # 화면
        await do('fillbin'); await Z(.3); await pg.mouse.click(98,590); i=await until(pg,lambda i:'기계' in i['wins'],3); ok('모래 통 = 누르면 판매 기계','기계' in i['wins']); await Z(5); await K('Escape'); await Z(.8)      # 첫 판매 뒤라야 위쪽 숫자로 팔 수 있음
        r=[x for x in await audit() if '모두 팔기' in x['tip'] and x['r'][1]<60]; s0=(await I())['sacks']; m0=(await I())['money']; q=r[0]['r'] if r else [0,0,0,0]; await pg.mouse.click(q[0]+q[2]/2,q[1]+q[3]/2); await Z(1); i=await I(); ok('위쪽 포대 숫자 = 누르면 바로 팔기',i['sacks']<s0 and i['money']>m0,(s0,i['sacks'],[x['tip'] for x in r][:2])); await calm()
        x=[k for k,q in enumerate(i['pads']) if q[0]=='kiln'][0]; await K('Home'); await Z(1.5); await pg.mouse.click(440+x*100,585); i=await until(pg,lambda i:any('kiln' in w for w in i['wins']),3); ok('용광로 건물을 누르면 열림',any('kiln' in w for w in i['wins']),i['wins']); await calm()
        # 고양이 쓰다듬기
        await do('catcam:0:8'); await Z(.6); b0=(await I())['cats']; hit=False
        for dy in (0,-30,30,-60,60):
            await do('catcam:0:8'); await Z(.25); await pg.mouse.click(640,360+dy); await Z(.8); i=await I()
            if i['cats']!=b0: hit=True; break
        ok('고양이 = 누르면 쓰다듬기',hit,(b0,i['cats'])); await K('Home'); await Z(1.2)
        # 조작
        await do('lv:bin:9'); await Z(.4); s=(await I())['st']['sand']; await pg.mouse.move(640,330); await K('Space'); await Z(2.5); i=await I(); a=i['st']['sand']>s; await K('Space'); await Z(1); s1=(await I())['st']['sand']; ok('Space = 손 떼도 계속',a,(s,i['st']['sand']))
        for n,f in (('W',lambda:pg.keyboard.down('w')),('휠',lambda:pg.mouse.wheel(0,-300))):
            c0=(await I())['cam']; await f(); await Z(.8)
            if n=='W': await pg.keyboard.up('w')
            i=await I(); ok(f'{n} = 카메라' if n=='W' else '휠 = 확대',i['cam']!=c0,(c0,i['cam']))
        c0=(await I())['cam']; await pg.mouse.move(640,330); await pg.mouse.down(button='right'); await pg.mouse.move(800,330,steps=4); await Z(.3); await pg.mouse.up(button='right'); await Z(.4); i=await I(); ok('오른쪽 드래그 = 회전',i['cam']!=c0,(c0,i['cam']))
        await K('Home'); await Z(1.5)
        for k,t in (('z','vacuum'),('x','shovel'),('c','drill')): await K(k); await Z(.3); i=await I(); ok(f'{k.upper()} = {t}',i['tool']==t)
        l0=sum((await I())['lv'].values()); await K('u'); await Z(.6); i=await I(); ok('U = 맨 위 업그레이드 사기',sum(i['lv'].values())>l0,(l0,sum(i['lv'].values())))
        for k,n,w in (('k','스킬트리','스킬'),('j','업적','업적'),('q','디저트','디저트')):
            for _ in range(3):
                if not [w for w in (await I())['wins'] if w!='기계']: break
                await K('Escape'); await Z(.6)
            await K(k); i=await until(pg,lambda i:any(w in v for v in i['wins']),3); ok(f'{k.upper()} = {n}',any(w in v for v in i['wins']),i['wins'])
        for _ in range(3):
            if not [w for w in (await I())['wins'] if w!='기계']: break
            await K('Escape'); await Z(.6)
        await do('gauge') ; await Z(.2); i=await I(); await K('r'); await Z(.8); j=await I(); ok('R = 필살기 (게이지가 차면)',j['st']['ults']>i['st']['ults'],(i['st']['ults'],j['st']['ults'],j['ult']))
        f0=(await I())['cam'][4]; await K('v'); await Z(.5); f1=(await I())['cam'][4]; ok('V = 도구 따라가기',f0!=f1,(f0,f1)); await K('v'); await Z(.4); w0=(await I())['wins']
        await K('Escape'); i=await until(pg,lambda i:'메뉴:pause' in i['wins'],3); ok('ESC = 메뉴','메뉴:pause' in i['wins'],(w0,i['wins']))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
