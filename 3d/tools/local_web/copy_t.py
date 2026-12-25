"""저장 코드 '내보내기': 복사됐을 때만 '복사했어요', 브라우저가 막으면 '복사하기' 단추가 뜨고 그걸로 복사되는지. python3 copy_t.py <빌드> <포트>"""
# 전체 시험: 복사하기
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=960,h=540); Z=asyncio.sleep; I=lambda:info(pg); E=pg.evaluate
        await pg.context.grant_permissions(['clipboard-read','clipboard-write']); await E("ddDo('ok')"); await Z(1)
        msg=lambda:E("ddDo('codemsg'),ddOut"); code=lambda:E("ddDo('codetext'),ddOut"); clip=lambda:E("navigator.clipboard.readText()"); box=lambda:E("!!document.getElementById('dd-copy')")
        async def op():
            await E("ddDo('pause')"); await Z(.8); await E("ddDo('set')"); await Z(1)
        await op(); row=None
        for y in range(300,520,10):
            await pg.mouse.move(420,y); await Z(.25)
            if 'LineEdit' in (await I())['hov']: row=y; break
        ok('저장 코드 칸을 찾음',row,row); ex=None
        for x in range(560,900,20):
            await pg.mouse.move(x,row+6); await Z(.2); h=(await I())['hov']
            if h and 'LineEdit' not in h and 'Button' in h: ex=(x+30,row+6); break
        ok('내보내기 단추를 찾음',ex,ex)
        await E("navigator.clipboard.writeText('BEFORE')"); await pg.mouse.click(*ex); await Z(1.5); c=await code(); ok('보통: 복사됨',c.startswith('DD2.') and await clip()==c,len(c)); ok('보통: 알림',(await msg()).startswith('저장 코드를 복사했어요') and not await box(),await msg())
        # 사파리처럼: 진짜 단추를 누른 바로 그 순간에만 허락
        await E("window._w=navigator.clipboard.writeText.bind(navigator.clipboard);window._bad=1;Object.defineProperty(navigator.clipboard,'writeText',{configurable:true,value:t=>(_bad&&!(window.event&&event.isTrusted&&event.type==='click'))?Promise.reject(new DOMException('no','NotAllowedError')):_w(t)})")
        await E("_w('BEFORE')"); await pg.mouse.click(420,row); await Z(.5); await pg.mouse.click(*ex); await Z(1.5); ok('막힘: 복사했다고 하지 않음','아직 복사되지 않았어요' in await msg() and await box() and await clip()=='BEFORE',await msg()); await pg.screenshot(path='/tmp/cp1.png')
        await Z(1); ok('막힘: 글쇠가 창에 있음',await E("document.activeElement.textContent")=='복사하기',await E("document.activeElement.tagName+' '+document.activeElement.id")); await pg.click('#dd-copy button >> nth=0'); await Z(1); c=await code(); ok('한 번 더 눌러 복사됨',await clip()==c and not await box() and (await msg()).startswith('저장 코드를 복사했어요'),await msg())
        # 아예 막아 둔 브라우저: 글을 골라 두고 Ctrl+C
        await E("Object.defineProperty(navigator.clipboard,'writeText',{configurable:true,value:t=>Promise.reject(new DOMException('no','NotAllowedError'))});_w('BEFORE')"); await pg.mouse.click(*ex); await Z(1.5); await pg.click('#dd-copy button >> nth=0'); await Z(1.2); await pg.screenshot(path='/tmp/cp2.png'); await pg.keyboard.press('Control+c'); await Z(1); c=await code(); ok('아예 막힘: Ctrl+C로 복사됨',await clip()==c and not await box(),(await clip())[:12]); ok('아예 막힘: 알림',(await msg()).startswith('저장 코드를 복사했어요'),await msg())
        await pg.mouse.click(*ex); await Z(1.2); await pg.keyboard.press('Escape'); await Z(.6); w=(await I())['wins']; ok('ESC는 그 창만 닫음',not await box() and w!=[],w); ok('닫기: 알림은 그대로 사실대로','아직 복사되지 않았어요' in await msg(),await msg())
        for _ in range(4):
            if (await I())['wins']==[]: break
            await pg.keyboard.press('Escape'); await Z(.7)
        await pg.keyboard.press('j'); await Z(.8); ok('닫은 뒤 게임이 글쇠를 받음',(await I())['wins']==['업적'],(await I())['wins']); await pg.keyboard.press('Escape'); await Z(.6)
        # 복사 창이 떠 있을 때 다른 창에서 게임을 열어도 이 창은 멈춤 (99)
        await op(); await pg.mouse.click(*ex); await Z(1.2); had=await box(); await E("new BroadcastChannel('desert-in-dessert').postMessage('open');0"); await Z(2); ok('복사 창이 떠 있어도 두 창 막기가 됨',had and await E("!!document.getElementById('dd-other')"))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
