"""저장 코드 칸: 밖에서 복사한 글이 Ctrl+V 한 번에 들어가는지, 칸을 쓴 뒤에도 단축키가 먹는지. python3 paste_t.py <빌드> <포트>"""
# 전체 시험: 붙여 넣기
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=960,h=540); Z=asyncio.sleep; I=lambda:info(pg)
        await pg.context.grant_permissions(['clipboard-read','clipboard-write'])
        await pg.evaluate("window.nt=0;const si=window.setInterval,ci=window.clearInterval,L=new Set();window.setInterval=(...a)=>{const i=si(...a);L.add(i);nt=L.size;return i};window.clearInterval=i=>{L.delete(i);nt=L.size;ci(i)}")
        await pg.evaluate("ddDo('ok')"); await pg.mouse.click(600,120); await Z(.5); await pg.evaluate("ddDo('close');ddDo('ok')")
        T=lambda:pg.evaluate("ddDo('codetext'),ddOut")
        async def op(): await pg.evaluate("ddDo('pause')"); await Z(.8); await pg.evaluate("ddDo('set')"); await Z(1)
        for r in range(3):
            await op(); await pg.evaluate("t=>navigator.clipboard.writeText(t)",f'OUTSIDE-{r}'); pos=None
            for y in range(300,520,10):
                await pg.mouse.move(420,y); await Z(.25)
                if 'LineEdit' in (await I())['hov']: pos=(420,y); break
            if not pos: chk('칸을 찾음',False); break
            await pg.mouse.click(*pos); await Z(.6); await pg.keyboard.press('Control+a'); await Z(.4); await pg.keyboard.press('Control+v'); await Z(1); t=await T(); chk(f'{r+1}번째: Ctrl+V 한 번',t==f'OUTSIDE-{r}',t)
            await pg.keyboard.type('zv',delay=200); await Z(.8); t=await T(); chk('이어서 글자 치기',t==f'OUTSIDE-{r}zv',t)
            await pg.keyboard.press('Control+a'); await Z(.4); await pg.keyboard.press('Control+c'); await Z(.6); c=await pg.evaluate("navigator.clipboard.readText()"); chk('Ctrl+A·C로 복사',c==f'OUTSIDE-{r}zv',c)
            for _ in range(4):
                if (await I())['wins']==[]: break
                await pg.keyboard.press('Escape'); await Z(.7)
            chk('ESC로 닫힘',(await I())['wins']==[]); print('  초점',await pg.evaluate("document.activeElement.id||document.activeElement.className||document.activeElement.tagName"),'타이머',await pg.evaluate("nt"))
            await pg.keyboard.press('j'); await Z(.8); chk('닫은 뒤 J',(await I())['wins']==['업적'],(await I())['wins']); await pg.keyboard.press('Escape'); await Z(.6)
            await pg.evaluate("ddDo('cam:0:0:12:0')"); a=await I(); await pg.keyboard.down('d'); await Z(.8); await pg.keyboard.up('d'); z=await I(); chk('닫은 뒤 D 이동',z['cam'][2]>a['cam'][2])
        chk('초점 타이머가 안 쌓임',await pg.evaluate("nt")==0,await pg.evaluate("nt"))
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
