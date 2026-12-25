"""브라우저 단축키(F5·Ctrl+R 등)를 게임이 가로채지 않고, 게임 단축키로도 먹지 않는지. python3 brow_t.py <빌드> <포트>"""
# 전체 시험: 브라우저 단축키
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
J="""([t,o])=>{const c=document.querySelector('#canvas');c.focus();const e=new KeyboardEvent(t,Object.assign({bubbles:true,cancelable:true},o));c.dispatchEvent(e);return e.defaultPrevented}"""
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); Z=asyncio.sleep; I=lambda:info(pg)
        await pg.evaluate("ddDo('ok')"); await pg.mouse.click(300,60); await Z(.5); await pg.evaluate("ddDo('close');ddDo('ok');ddDo('allgoods');ddDo('build:research');ddDo('skip')"); await Z(1); await pg.evaluate("ddDo('ok')"); await Z(.5)
        async def K(code,key,**m):
            r=await pg.evaluate(J,['keydown',dict(code=code,key=key,**m)]); await Z(.35); await pg.evaluate(J,['keyup',dict(code=code,key=key,**m)]); await Z(.5); return r
        async def clean():
            for _ in range(4):
                if (await I())['wins']==[]: break
                await pg.keyboard.press('Escape'); await Z(.5)
        C=dict(ctrlKey=True); M=dict(metaKey=True); A=dict(altKey=True)
        for n,code,key,m in [('F5','F5','F5',{}),('Ctrl+R','KeyR','r',C),('F11','F11','F11',{}),('F12','F12','F12',{}),('Ctrl+=','Equal','=',C),('Ctrl+-','Minus','-',C),('Ctrl+0','Digit0','0',C),('Ctrl+L','KeyL','l',C),('Ctrl+J','KeyJ','j',C),('Ctrl+K','KeyK','k',C),('Cmd+J','KeyJ','j',M),('Ctrl+1','Digit1','1',C),('Alt+←','ArrowLeft','ArrowLeft',A),('Ctrl+V','KeyV','v',C)]:
            await clean(); a=await I(); r=await K(code,key,**m); z=await I()
            chk(n,(not r) and z['wins']==a['wins'] and z['cam'][4]==a['cam'][4] and z['cam'][2:4]==a['cam'][2:4],f"가로챔={r} 창={z['wins']} 따라가기 {a['cam'][4]}→{z['cam'][4]}")
        await clean()
        for n,code,key in [('J','KeyJ','j'),('Space','Space',' '),('Tab','Tab','Tab'),('ArrowDown','ArrowDown','ArrowDown'),('F1','F1','F1')]:
            r=await K(code,key); chk(f'게임 글쇠 {n}는 그대로',r,f'가로챔={r}'); 
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
