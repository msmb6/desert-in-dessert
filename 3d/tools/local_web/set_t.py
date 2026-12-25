"""환경설정을 진짜 클릭으로 하나씩: 듣는지, 새로고침 뒤에 남는지, 전체 화면을 ESC로 나온 뒤. python3 set_t.py <빌드> <포트>"""
# 전체 시험: 환경설정
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
SET="""async()=>{const db=await new Promise(r=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>r(q.result)});const o=await new Promise(r=>{const c=db.transaction('FILE_DATA').objectStore('FILE_DATA').openCursor();c.onsuccess=()=>{const k=c.result;if(!k)return r(null);if(k.key.endsWith('settings.json')){r(JSON.parse(new TextDecoder().decode(k.value.contents)))}else k.continue()}});db.close();return o}"""
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio','--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':1280,'height':720}); pg.logs=[]; pg.on('console',lambda m:pg.logs.append(m.text[:200]))
        async def up():
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
            await asyncio.sleep(3)
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'); await up()
        cl=lambda x,y:pg.mouse.click(x,y)
        st=lambda:pg.evaluate("JSON.stringify([ddOut])")
        async def S(): return (await info(pg))['set']
        await cl(640,480)
        await asyncio.sleep(1.5); await pg.screenshot(path='/tmp/c.png')
        i=await info(pg); print(i['wins'],i['set'])
        if len(sys.argv)>3: await b.close(); return
        W=lambda:info(pg)
        for n,x,y,f in (('시작 연출',596,189,lambda i:i['set']['intro']==False),('그림자',596,235,lambda i:i['set']['shadows']==False and i['applied'][0]==False),('흔들림',596,327,lambda i:i['set']['shake']==False),('단계 안내',596,373,lambda i:i['set']['tutorial']==False),
            ('전체 음량',871,189,lambda i:abs(i['set']['volume']-.2)<.06),('배경 음악',871,235,lambda i:abs(i['set']['music']-.2)<.06),('효과음',871,281,lambda i:abs(i['set']['sfx']-.2)<.06),('카메라',950,327,lambda i:1.5<i['set']['cam_sens']<2.3),('숫자 표기',992,372,lambda i:i['set']['notation']=='sci' and i['applied'][3]=='sci'),('초당 화면',992,418,lambda i:i['applied'][2]==0)):
            await cl(x,y); await asyncio.sleep(1); i=await W(); ok(n,f(i))
        # 전체 화면: 켜기 → 브라우저에서 ESC로 나옴 → 다른 설정을 만져도 다시 커지면 안 됨
        fs=lambda:pg.evaluate("!!document.fullscreenElement")
        await cl(596,281); await asyncio.sleep(2); ok('전체 화면 켜짐',await fs(),(await W())['applied'][1])
        await pg.evaluate("document.exitFullscreen()"); await asyncio.sleep(2.5); i=await W(); ok('빠져나오면 스위치도 꺼짐',not await fs() and i['set']['fullscreen']==False,(await fs(),i['set']['fullscreen']))
        await cl(596,235); await asyncio.sleep(2); ok('그 뒤 다른 설정을 만져도 안 커짐',not await fs()); 
        await pg.screenshot(path='/tmp/c.png'); await asyncio.sleep(12)
        d=await pg.evaluate(SET); await pg.reload(); await up(); i=await W(); ok('새로고침해도 남음',all(i['set'][k]==d[k] for k in d) and i['set']['notation']=='sci' and i['set']['fullscreen']==False,(d,))
        ok('새로고침해도 적용됨',i['applied']==[True,False,0,'sci'],i['applied'])
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l or 'ullscreen' in l][:4]); await b.close()
asyncio.run(main())
