# 전체 시험: 저장 코드
import sys,base64; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':640,'height':360}); logs=[]; pg.on('console',lambda m:logs.append(m.text)); ok=0;n=0
        async def boot():
            for _ in range(90):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await asyncio.sleep(.5)
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'); await boot(); await pg.evaluate("ddDo('start')"); await asyncio.sleep(3); await pg.evaluate("ddDo('skip')")
        await pg.evaluate("for(let k=0;k<4;k++)ddDo('buy:bin');0"); await pg.evaluate("ddDo('exp')"); good=json.loads(json.dumps(await pg.evaluate('ddOut')))
        await pg.evaluate("for(let k=0;k<2;k++)ddDo('buy:bin');0"); lv=(await info(pg))['lv']['bin']
        for name,c in [('엉뚱한 글','안녕하세요 이건 코드가 아니에요'),('영어 글','hello world'),('잘린 코드',good[:len(good)//2]),('4글자 맞춰 잘림',good[:len(good)//8*4]),('다른 JSON',base64.b64encode(b'{"a":1}').decode()),('숫자',base64.b64encode(b'12345678').decode()),('종류가 다른 값',base64.b64encode(b'{"sacks":"abc","stage":[1],"levels":5}').decode())]:
            await pg.evaluate("c=>ddDo('imp:'+c)",c); m=await pg.evaluate('ddOut'); l=(await info(pg))['lv']['bin']; r=('그대로' in str(m)) and l==lv; n+=1; ok+=r; print('통과' if r else '실패',name,m,l)
        await pg.evaluate("c=>ddDo('imp:'+c)",good[:50]+' \n'+good[50:]); await asyncio.sleep(5); l=(await info(pg))['lv']['bin']; n+=1; ok+=l==4; print('통과' if l==4 else '실패','맞는 코드(줄바꿈 섞임)',lv,'->',l)
        print('결과',ok,'/',n,[x for x in logs if 'ERROR' in x][:4]); await b.close()
asyncio.run(main())
