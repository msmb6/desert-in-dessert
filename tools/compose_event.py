# 이벤트 그림 16:9 배치: 흐리고 어둡게 한 배경 + 가운데 세로 원본 (도트 유지)
import sys
from PIL import Image, ImageFilter, ImageEnhance
def compose(src, out, W=960, H=540):
    im=Image.open(src).convert('RGB')
    s=max(W/im.width, H/im.height); bg=im.resize((int(im.width*s),int(im.height*s)),Image.BILINEAR)
    bg=bg.crop(((bg.width-W)//2,(bg.height-H)//2,(bg.width-W)//2+W,(bg.height-H)//2+H)).filter(ImageFilter.GaussianBlur(14))
    bg=ImageEnhance.Brightness(bg).enhance(0.55)
    h=H; w=int(im.width*h/im.height); fg=im.resize((w,h),Image.NEAREST)
    bg.paste(fg,((W-w)//2,0)); bg.save(out)
if __name__=='__main__': compose(sys.argv[1], sys.argv[2])
