"""손으로 하는 것처럼 놀아 보기 (켜 두고 다른 창에서 lv.py로 명령을 보냄)
켜기: python3 live.py <빌드> <포트> '<주소 뒤, 예: trial&reset>' 1280 720
명령: python3 lv.py "click 640 300" "rub 640 300 120 5" "wait 2" "shot 이름" "info coins depth"
  click x y / move x y / down / up / rub x y 반지름 초(누른 채 문지르기) / key 글쇠 / wheel 양 / wait 초
  shot 이름(<임시 폴더>/dd/lv_이름.png) / info [칸 이름…](게임 상태) / js 코드 / load 파일 / logs(콘솔) / quit
  mark 이름: marks.py가 남긴 자리에서 이어 하기
화면 그림카드가 없는 곳에서는 4~5fps라 느림. 좌표는 창 크기(가로×세로) 기준"""
import sys,asyncio,os,json; from run import *
async def main():
    async with async_playwright() as p:
        W,H=int(sys.argv[4]),int(sys.argv[5]); serve(sys.argv[1],int(sys.argv[2]),fast=False); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':W,'height':H})
        logs=[]; pg.on('console',lambda m:logs.append(m.text)); pg.on('pageerror',lambda e:logs.append('PAGE '+str(e)))
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?{sys.argv[3]}')
        async def h(r,w):
            out=''
            try:
                for l in (await r.read()).decode().split('\n'):
                    a=l.split()
                    if not a: continue
                    c=a[0]
                    if c=='shot': await pg.screenshot(path=dd_out(f'lv_{a[1]}.png'))
                    elif c=='click': await pg.mouse.move(float(a[1]),float(a[2])); await asyncio.sleep(.25); await pg.mouse.down(); await asyncio.sleep(.12); await pg.mouse.up()
                    elif c=='move': await pg.mouse.move(float(a[1]),float(a[2]),steps=int(a[3]) if len(a)>3 else 6)
                    elif c=='down': await pg.mouse.down()
                    elif c=='up': await pg.mouse.up()
                    elif c=='key': await pg.keyboard.press(a[1])
                    elif c=='wheel': await pg.mouse.wheel(0,float(a[1]))
                    elif c=='wait': await asyncio.sleep(float(a[1]))
                    elif c=='rub':      # 누른 채로 원을 그리며 문지르기: rub x y 반지름 초
                        import math,time; x,y,R,t=map(float,a[1:5]); await pg.mouse.move(x,y); await pg.mouse.down(); t0=time.time(); k=0
                        while time.time()-t0<t: k+=.5; await pg.mouse.move(x+math.cos(k)*R,y+math.sin(k)*R*.5); await asyncio.sleep(.1)
                        await pg.mouse.up()
                    elif c=='info':
                        i=await info(pg); out+=json.dumps({k:i.get(k,'(없는 칸)') for k in (a[1:] or i)},ensure_ascii=False)[:3000]+'\n'
                    elif c=='js': out+=str(await pg.evaluate(l[3:]))[:2000]+'\n'
                    elif c=='load': await pg.evaluate("s=>{(0,eval)(s)}",open(a[1]).read())
                    elif c=='mark': await pg.evaluate("c=>ddDo('imp:'+c)",open(dd_out('marks/'+a[1]+'.txt')).read()); out+=str(await pg.evaluate('window.ddOut'))[:200]+'\n'
                    elif c=='logs': out+='\n'.join(x for x in logs if 'GPU' not in x)[-1500:]+'\n'
                    elif c=='quit': out+='bye'; w.write(out.encode()); await w.drain(); w.close(); await b.close(); os._exit(0)
            except Exception as e: out+='!! '+repr(e)[:500]
            w.write((out or 'ok').encode()); await w.drain(); w.close()
        s=await asyncio.start_server(h,'127.0.0.1',0); open(dd_out('live.port'),'w').write(str(s.sockets[0].getsockname()[1])); print('ready',flush=True); await s.serve_forever()
asyncio.run(main())
