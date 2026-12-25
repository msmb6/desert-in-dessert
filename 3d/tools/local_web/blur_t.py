"""키·마우스를 누른 채 다른 창으로 갔다 올 때 (뗀 신호가 안 옴). python3 blur_t.py <빌드> <포트>"""
# 전체 시험: 누른 채 나가기
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
EV="([t,o])=>{const c=document.querySelector('#canvas');(t=='mousemove'||t=='mouseup'?window:c).dispatchEvent(new (t[0]=='k'?KeyboardEvent:MouseEvent)(t,Object.assign({bubbles:true,cancelable:true},o)))}"
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep
        E=lambda t,**o:pg.evaluate(EV,[t,o]); I=lambda:info(pg)
        async def leave(): await pg.evaluate("window.dispatchEvent(new Event('blur'))"); await Z(.8); await pg.evaluate("window.dispatchEvent(new Event('focus'));document.querySelector('#canvas').focus()"); await Z(.5)
        await do('ok'); await pg.mouse.click(300,60); await Z(.5); await do('close'); await do('ok')
        await do('cam:-30:0:8:0'); await Z(.5)
        await E('keydown',code='KeyD',key='d'); await Z(1); a=await I(); await Z(.6); m=await I(); chk('누르는 동안 이동',m['cam'][2]>a['cam'][2],(a['cam'][2],m['cam'][2]))
        await leave(); a=await I(); await Z(1.2); z=await I(); chk('D 누른 채 나갔다 오면 멈춤',z['cam'][2]==a['cam'][2],(a['cam'][2],z['cam'][2])); chk('시험: 아직 끝에 안 닿음',z['cam'][2]<31,z['cam'][2]); await E('keyup',code='KeyD',key='d')
        await do('cam:0:0:30:0'); await Z(.5)
        pt=dict(clientX=240,clientY=150)
        await E('mousemove',buttons=0,**pt); await Z(.4); await E('mousedown',button=0,buttons=1,**pt); await Z(1.5); m=await I(); chk('누르는 동안 파기',m['idle']<.5,m['idle'])
        await leave(); await Z(1.5); z=await I(); chk('파던 중 나갔다 오면 멈춤',z['idle']>.5,z['idle'])
        await E('mousemove',clientX=244,clientY=150,buttons=0); await Z(1.2); z=await I(); chk('돌아와 마우스만 움직여도 안 파짐',z['idle']>.5,z['idle']); await E('mouseup',button=0,**pt); await Z(.4)
        await E('mousedown',button=2,buttons=2,**pt); await Z(.3)
        for x in (250,260,270): await E('mousemove',clientX=x,clientY=150,movementX=10,buttons=2); await Z(.3)
        m=await I(); chk('오른쪽 끌기로 회전',m['cam'][1]!=z['cam'][1],m['cam'][1])
        await leave(); a=await I()
        for x in (280,290,300): await E('mousemove',clientX=x,clientY=150,movementX=10,buttons=0); await Z(.3)
        z=await I(); chk('회전 중 나갔다 오면 멈춤',z['cam'][1]==a['cam'][1],(a['cam'][1],z['cam'][1])); await E('mouseup',button=2,**pt)
        # 단추를 누른 채 나가면 눌린 것으로 되지 않게: blur 없이 뗀 신호만 없는 경우도
        await E('mousemove',buttons=0,**pt); await Z(.3); await E('mousedown',button=0,buttons=1,**pt); await Z(1); await E('mousemove',clientX=242,clientY=150,buttons=0); await Z(1.2); z=await I(); chk('뗀 신호만 없어도 멈춤',z['idle']>.5,z['idle'])
        # 뗀 뒤 다시 정상
        await E('mousedown',button=0,buttons=1,**pt); await Z(1.2); m=await I(); chk('다시 누르면 파기',m['idle']<.5,m['idle']); await E('mouseup',button=0,buttons=0,**pt); await Z(1); m=await I(); chk('떼면 멈춤',m['idle']>.3,m['idle'])
        # 안내 상자(HTML) 단추를 누른 뒤에도 키가 먹는지
        await pg.evaluate("ddSaveState(false);ddSaveState(true);(()=>{const b=document.querySelector('#dd-nosave button');b.focus();b.click()})()"); await Z(.6); print('포커스',await pg.evaluate("document.activeElement.id||document.activeElement.tagName"))
        await pg.keyboard.press('j'); await Z(.8); m=await I(); chk('안내 상자를 닫은 뒤 J',m['wins']!=[],m['wins'])
        # 단추를 누른 채 나가면 그 단추가 눌린 것으로 되면 안 됨
        await pg.keyboard.press('Escape'); await Z(.6); got=None
        for y in (255,240,225,20,40):
            for x in range(20,470,30):
                q=dict(clientX=x,clientY=y); await E('mousemove',buttons=0,**q); await Z(.25)
                if 'utton' not in (await I())['hov']: continue
                await E('mousedown',button=0,buttons=1,**q); await Z(.3); await E('mouseup',button=0,buttons=0,**q); await Z(.6)
                if (await I())['wins']!=[]: got=q; break
            if got: break
        for _ in range(3):
            if (await I())['wins']==[]: break
            await pg.keyboard.press('Escape'); await Z(.6)
        print('창 여는 단추',got)
        if got:
            await E('mousemove',buttons=0,**got); await Z(.3); await E('mousedown',button=0,buttons=1,**got); await Z(.4); await leave(); w=(await I())['wins']; chk('단추를 누른 채 나가면 안 눌림',w==[],w)
        chk('창 여는 단추를 찾음',got is not None)
        # 소리 막대를 끌던 중 나가도 값이 튀지 않게
        for _ in range(4):
            if (await I())['wins']==[]: break
            await pg.keyboard.press('Escape'); await Z(.6)
        await do('pause'); await Z(.6); await do('set'); await Z(.8); got=None
        for y in range(40,240,8):
            for x in (300,330,270,240):
                await E('mousemove',buttons=0,clientX=x,clientY=y); await Z(.2)
                if 'lider' in (await I())['hov']: got=(x,y); break
            if got: break
        chk('소리 막대를 찾음',got is not None,got)
        if got:
            await E('mousedown',button=0,buttons=1,clientX=got[0],clientY=got[1]); await Z(.6); a=(await I())['set']; await leave(); z=(await I())['set']; await E('mousemove',buttons=0,clientX=got[0]-30,clientY=got[1]); await Z(.5); y=(await I())['set']
            vs=lambda d:[d.get(k) for k in('volume','music','sfx','cam_sens')]; chk('끌던 막대 값이 그대로',vs(a)==vs(z)==vs(y),(vs(a),vs(z),vs(y)))
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
