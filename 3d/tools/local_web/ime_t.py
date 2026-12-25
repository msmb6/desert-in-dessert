"""한글 입력 상태에서 단축키가 먹는지. python3 ime_t.py <빌드> <포트>  (맥·파폭: key='ㅏ' / 조합 중: key='Process', keyCode 229)"""
# 전체 시험: 한글 자판
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
HAN=dict(zip('qwertyuiopasdfghjklzxcvbnm','ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔㅁㄴㅇㄹㅎㅗㅓㅏㅣㅋㅌㅊㅍㅠㅜㅡ'))
JS="""([t,code,key,kc])=>{const c=document.querySelector('#canvas');c.focus();c.dispatchEvent(new KeyboardEvent(t,{code,key,keyCode:kc,which:kc,bubbles:true,cancelable:true}))}"""
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep
        await do('ok'); await do('allgoods'); await pg.mouse.click(300,60); await Z(.3)
        for t in('research','priest','kiln','lion'): await do('build:'+t)
        for _ in range(4): await do('skip'); await do('ok'); await Z(.6)
        await do('sp:5'); await do('close'); await do('closewin'); await Z(.5)
        i=await info(pg); print(sorted(i.keys()))
        def ev(k,mode): 
            code='Key'+k.upper()
            return {'en':(code,k,ord(k.upper())),'han':(code,HAN[k],229),'proc':(code,'Process',229)}[mode]
        async def K(k,m,hold=.3):
            c,key,kc=ev(k,m); await pg.evaluate(JS,['keydown',c,key,kc]); await Z(hold); await pg.evaluate(JS,['keyup',c,key,kc]); await Z(.6)
        R={}
        for m in('en','han','proc'):
            R[m]={}
            for k in 'qkujrvzxc':
                for q in('close','closewin','ok'): await do(q)
                for _ in range(3):
                    if (await info(pg))['wins']==[]: break
                    await pg.keyboard.press('Escape'); await Z(.5)
                await do('tool:shovel'); await Z(.4); a=await info(pg); await K(k,m); z=await info(pg)
                R[m][k]=(z['wins'],z['tool'],z['cam'][4]!=a['cam'][4],z['ult'][1])
            for q in('close','closewin','ok'): await do(q)
            for _ in range(3):
                if (await info(pg))['wins']==[]: break
                await pg.keyboard.press('Escape'); await Z(.5)
            if (await info(pg))['cam'][4]: await pg.keyboard.press('v')
            await pg.evaluate("ddDo('cam:0:0:30:0')"); await Z(.5)
            for k in 'wdsa':
                a=await info(pg); await K(k,m,1); z=await info(pg); dx=z['cam'][2]-a['cam'][2]; dz=z['cam'][3]-a['cam'][3]
                R[m][k]=(round(dx)and(1 if dx>0 else -1), round(dz)and(1 if dz>0 else -1))
            for q in('close','closewin','ok'): await do(q)
            await Z(.5); await pg.evaluate(JS,['keydown','Digit1','1' if m!='proc' else 'Process',49]); await pg.evaluate(JS,['keyup','Digit1','1' if m!='proc' else 'Process',49]); await Z(.8); R[m]['1']=(await info(pg))['wins']
            print(m,R[m],flush=True)
        for m in('han','proc'):
            for k in 'qkujrvzxcwasd1': chk(f'{m} {k.upper()}',R[m][k]==R['en'][k],f"{R['en'][k]} / {R[m][k]}")
        chk('영문에서 창·이동이 실제로 바뀜',R['en']['k'][0]!=[] and R['en']['v'][2] and all(R['en'][k]!=(0,0) for k in 'wasd') and '메뉴' not in str(R['en']['1']) and R['en']['1']!=[])
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
