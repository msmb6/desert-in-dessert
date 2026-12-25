"""시작·판매·업그레이드·건설·선물·이벤트·갤러리·엔딩·무한 모드. python3 core_test.py <빌드 폴더> <포트>"""
# 전체 시험: 핵심 흐름
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); do=lambda c:pg.evaluate("c=>ddDo(c)",c); I=lambda:info(pg); Z=asyncio.sleep
        async def until(f,t=20,act=None):
            for _ in range(int(t*2)):
                i=await I()
                if f(i): return True,i
                if act: await do(act)
                await Z(.5)
            return False,await I()
        await do('ok'); i=await I(); chk('시작',i['stage']>=1 and i['sacks']>0,(i['stage'],i['sacks']))
        await do('allgoods')
        n0=len([x for x in i['pads'] if x[0]])
        for t in('research','priest','kiln','lion'): await do('build:'+t); await Z(.4); await do('skip'); await do('ok')
        i=await I(); chk('건설 4채',len([x for x in i['pads'] if x[0]])-n0==4,[x[0] for x in i['pads']])
        await Z(1); await do('skip'); await do('bake:flower'); i=await I(); chk('선물 주문',[x for x in i['pads'] if x[0]=='kiln'][0][1]>0)
        await do('talk:nefer'); await Z(.5); i=await I(); a=i['aff'][0]; f=i['crafts']['flower']; await do('give:flower'); i=await I(); chk('선물 주기',i['crafts']['flower']==f-1 and i['aff'][0]>a,(a,i['aff'][0]))
        for _ in range(3): await do('give:amulet')
        n=len(i['evs']); await do('event'); await Z(1.5); await do('skip'); await Z(1); i=await I(); chk('이벤트 보기',len(i['evs'])==n+1,i['evs'])
        await do('close')
        m=i['money']; s=i['sacks']; await do('sell'); i=await I(); chk('포대 팔기',i['sacks']==0 and i['money']>m,(s,m,i['money']))
        await do('fillbin'); await do('machine'); await do('mode:sack'); r,i=await until(lambda i:i['bin']<i['cap'] and i['sacks']>0,40); chk('기계: 모래 → 포대',r,(i['bin'],i['sacks']))
        await do('mode:money'); m=i['money']; await do('fillbin'); r,i=await until(lambda i:i['money']>m,40); chk('기계: 모래 → 돈',r,(m,i['money']))
        l=i['lv']['bin']; await do('buy:bin'); i=await I(); chk('업그레이드',i['lv']['bin']==l+1)
        await do('close'); await do('gal:네페르'); await Z(1); await do('close')
        await do('stage:4'); await Z(4)
        for _ in range(3): await do('skip'); await do('ok'); await Z(.7)
        i=await I(); chk('4장 피라미드',i['stage']==4 and len(i['pyr'])>0,i['pyr']); await do('pyrwin')
        r,i=await until(lambda i:i['prog']>=1 or i['loop']>1,60); r=i['loop']>1
        for _ in range(60):
            if r: break
            await do('skip'); await do('first'); await do('next'); await Z(1); i=await I(); r=i['loop']>1
        chk('엔딩 → 무한 모드',r,i['loop']); await Z(4)
        for _ in range(4): await do('skip'); await do('first'); await Z(1)
        i=await I(); chk('무한 모드 산이 있음',i['prog']<0.5 and i['tool']!='',(i['prog'],i['stage']))
        bad=[l for l in pg.logs if 'SCRIPT ERROR' in l or l.startswith('PE') or 'IDB' in l]; chk('콘솔 오류 없음',not bad,bad[:3])
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
