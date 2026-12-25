import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2]),fast=False); b=await p.chromium.launch(args=['--mute-audio','--autoplay-policy=no-user-gesture-required']); pg=await b.new_page(viewport={'width':1280,'height':720}); 
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?{sys.argv[3]}')
        for _ in range(90):
            if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
            await asyncio.sleep(.5)
        fs=[]
        for s in sys.argv[4].split(';;'):
            if s.startswith('@'): f=f'/tmp/gd/t_{s[1:]}.png'; await pg.screenshot(path=f); fs.append(f)
            elif s.startswith('#'): x,y=map(int,s[1:].split(',')); await pg.mouse.click(x,y)
            elif s.startswith('k:'): await pg.keyboard.press(s[2:])
            elif s.replace('.','').isdigit(): await asyncio.sleep(float(s))
            elif '(' in s: await pg.evaluate(s)
            else: await pg.evaluate(f"ddDo('{s}')")
        await b.close()
    n=len(fs); o=Image.new('RGB',(2*960,((n+1)//2)*542))
    for i,f in enumerate(fs): o.paste(Image.open(f).resize((958,539),Image.LANCZOS),(i%2*960,i//2*542))
    o.save('/tmp/c.png')
asyncio.run(main())
