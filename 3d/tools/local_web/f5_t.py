"""한 일 직후 바로 F5를 누르면 얼마나 되돌아가는지. python3 f5_t.py <빌드> <포트> [되풀이]"""
# 전체 시험: 바로 F5 | 1
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); Z=asyncio.sleep; I=lambda:info(pg)
        async def again():
            await pg.reload()
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            i=await I(); await pg.evaluate("ddDo('start')"); await Z(3); await pg.evaluate("ddDo('skip')"); await Z(1); await pg.evaluate("ddDo('ok')"); await Z(.6); return i,await I()
        await pg.evaluate("ddDo('ok')"); await Z(14)
        for r in range(int(sys.argv[3]) if len(sys.argv)>3 else 2):
            for w in (0,1):
                await pg.evaluate("for(let k=0;k<30;k++)ddDo('digc');ddDo('buy:bin');ddDo('sp:1');0"); await Z(w); a=await I(); _,z=await again()
                f=lambda i:(i['lv']['bin'],i['sp'],round(i['prog'],4),i['altar_left'])
                chk(f'{r+1} 한 일 {w}초 뒤 F5: 산 것',f(a)[:2]==f(z)[:2],(f(a),f(z))); chk('   판 모래',z['prog']>a['prog']-.0005,(a['prog'],z['prog']))
                await Z(8)
        # 처음부터 다시 한 직후 F5: 지운 진행이 되살아나면 안 됨
        await pg.evaluate("ddDo('reset')"); await Z(.8); await pg.evaluate("ddDo('first')"); await Z(1.5); await pg.evaluate("ddDo('skip')"); await Z(1); a=await I(); i,z=await again(); chk('처음부터 직후 F5',z['lv']['bin']==a['lv']['bin']==0 and z['stage']==1 and z['prog']<.01,(a['lv']['bin'],z['lv']['bin'],z['stage'],z['prog']))
        await pg.evaluate("window.dispatchEvent(new Event('pagehide'))"); L="(()=>{const v=localStorage.getItem('desert-in-dessert-last');if(!v)return null;const d=JSON.parse(v);return [v.length,Object.fromEntries(Object.entries(d.files).map(([k,x])=>[k,x.length]))]})()"
        v=await pg.evaluate(L); print('크기',v); chk('5백만 글자의 반보다 작음',v and v[0]<2.5e6)
        for _ in range(50):
            if await pg.evaluate(L) is None: break
            await Z(1)
        chk('저장소에 옮겨지면 지워짐',await pg.evaluate(L) is None)
        print([l for l in pg.logs if '[save]' in l]); print('결과',sum(ok),'/',len(ok),[l for l in pg.logs if 'SCRIPT' in l or 'PE' in l][:3]); await b.close()
asyncio.run(main())
