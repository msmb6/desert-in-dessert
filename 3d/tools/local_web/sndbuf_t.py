"""소리를 낼 때마다 소리 데이터를 새로 만들지 않는지 (WebKit은 그걸 안 치워서 메모리가 끝없이 늘었음 — 자동 작업 227). python3 sndbuf_t.py <빌드> <포트>"""
# 전체 시험: 소리 데이터 복사
import sys; from run import *
async def main():
    async with async_playwright() as p:
        port=int(sys.argv[2]); serve(sys.argv[1],port); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':640,'height':360}); E=pg.evaluate; Z=asyncio.sleep
        await pg.add_init_script("window.__b=[0,0];(()=>{const B=BaseAudioContext.prototype,o=B.createBuffer,q=B.createBufferSource;B.createBuffer=function(c,l){__b[0]+=c*l*4/1048576;return o.apply(this,arguments)};B.createBufferSource=function(){__b[1]++;return q.apply(this,arguments)}})()")
        await pg.goto(f'http://127.0.0.1:{port}/index.html?debug'); await ready(pg); await pg.mouse.click(320,20); await Z(1)
        await E("c=>ddDo('imp:'+c)",open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sndbuf_save.txt')).read()); await Z(8); await E("ddDo('start')"); await Z(8); await E("ddDo('ok')"); await Z(1)
        for _ in range(2): await pg.keyboard.press('q'); await Z(6); await pg.keyboard.press('q'); await Z(6)
        a=await E("__b"); 
        for _ in range(3): await pg.keyboard.press('q'); await Z(6); await pg.keyboard.press('q'); await Z(6)
        z=await E("__b"); mb,n=z[0]-a[0],z[1]-a[1]; ok=n>=4 and mb<3; print('통과' if ok else '실패','같은 음악을 다시 틀어도 새로 만든 소리 %.1f MB, 튼 소리 %d번'%(mb,n)); print('결과',int(ok),'/ 1'); await b.close()
asyncio.run(main())
