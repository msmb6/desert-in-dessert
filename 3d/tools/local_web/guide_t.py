"""할 일 카드가 가리키는 것이 그 순간 정말 있고, '▶' 단추를 누르면 그 일을 할 수 있는 창이 열리는지, 부탁 전부. python3 guide_t.py <빌드> <포트>"""
# 전체 시험: 부탁이 가리키는 곳
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]; GOODS={'research':'연구 책상','priest':'제사장의 집','kiln':'용광로','lion':'사자 제단','lodge':'탐험대 숙소','vacuum':'청소기','drill':'드릴'}
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=960,h=540); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def out(c): await do(c); return await pg.evaluate('ddOut')
        async def calm():
            for _ in range(50):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                if '스킬' in str(i['wins']) or '업적' in str(i['wins']): await pg.keyboard.press('Escape')
                await Z(.25)
        async def texts(): return ' | '.join(a['s'] for a in await out('uiaudit'))
        await do('ok'); await calm(); ids=[q for st in (await out('guideinfo'))['ids'] for q in st]; stage=2
        async def one(tag,q,after=None):
            st,qid,text,kind,key,target=q; await do('questto:'+qid)
            if after: await after()
            await Z(.7); await calm(); await Z(.6); g=await out('guideinfo'); t=g['target']; msg=f"{g['text'][:44]!r} → {t or '-'} {[x[0] for x in g['go']]}"
            if t=='': ok(tag+qid,g['text']!='',msg); return
            if t.startswith('dock:'): ok(tag+qid,t[5:] in g['dock'],msg+f" 오른쪽 칸 {g['dock']}"); return
            if not g['go'] or not g['go'][0][0].startswith('▶'): ok(tag+qid,False,msg+' 단추 없음'); return
            await pg.mouse.click(g['go'][0][1],g['go'][0][2]); w=(await until(pg,lambda i:i['wins']!=[],1.6))['wins']; await Z(.4); s=await texts()
            want={'merchant':'창:merchant','build':'창:build','kiln':'창:kiln','skill':'스킬','dessert':'디저트'}[t]; name=GOODS.get(key,'') if kind in('goods','build') else ('선물' if t=='kiln' else '')
            if qid=='s1_gift' and t!='kiln': name='용광로'
            ok(tag+qid,any(want in x for x in w) and name in s,msg+f' → {w} '+('' if name in s else f"'{name}' 없음")); await calm()
        for q in ids:
            if q[0]!=stage: stage=q[0]; await do(f'stage:{stage}'); await Z(2); await calm()
            await one('',q)
            if q[3]=='build': await one('설계도를 산 뒤 ',q,lambda k=q[4]:do('goods:bp_'+k))
            if q[1]=='s1_gift':
                async def kiln(): await do('goods:bp_kiln'); await Z(.4); await do('build:kiln')
                await one('용광로를 지은 뒤 ',q,kiln)
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
