"""판매 기계 도트 그림 (3d/assets/ui/machine/*.png). 좌표는 scripts/machine.gd 와 맞춤 (원본 150x200, 게임에서 3배)."""
from PIL import Image, ImageDraw
import math, os
O=os.path.join(os.path.dirname(__file__),'../3d/assets/ui/machine/'); os.makedirs(O,exist_ok=True)
W,H=150,200
K=(43,24,16,255); G1,G2,G3,G4=(255,226,130,255),(232,172,58,255),(178,112,36,255),(112,64,26,255)
B1,B2,B3=(164,98,54,255),(124,68,38,255),(84,44,28,255); R1,R2,R3=(236,92,72,255),(190,52,48,255),(120,30,36,255)
GL=(190,232,240,60); GH=(235,252,255,170)
im=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(im)
# ── 깔때기 (안쪽은 비워 둠: 모래가 뒤에 보임)
for t,c in((0,K),(1,G3),(2,G2)): d.line([(33+t,42),(64+t,74)],fill=c,width=1); d.line([(116-t,42),(85-t,74)],fill=c,width=1)
d.polygon([(37,44),(112,44),(82,74),(67,74)],fill=(255,240,200,26))
d.rectangle([29,37,120,43],fill=K); d.rectangle([30,38,119,42],fill=G2); d.line([(31,38),(118,38)],fill=G1); d.line([(30,42),(119,42)],fill=G3)
d.rectangle([62,73,87,81],fill=K); d.rectangle([63,74,86,80],fill=G2); d.line([(64,75),(85,75)],fill=G1); d.line([(63,80),(86,80)],fill=G3)
# ── 몸통
d.rectangle([24,81,125,140],fill=K); d.rectangle([26,83,123,138],fill=B2)
for x in range(26,124,14): d.line([(x,83),(x,138)],fill=B3)
d.line([(26,83),(123,83)],fill=B1); d.line([(26,84),(123,84)],fill=B1); d.rectangle([26,135,123,138],fill=B3)
for y0 in(88,130): d.rectangle([24,y0,125,y0+3],fill=G3); d.line([(24,y0),(125,y0)],fill=G1); d.line([(24,y0+3),(125,y0+3)],fill=G4)
for x,y in((31,89),(118,89),(31,131),(118,131)): d.rectangle([x-1,y-1,x+2,y+2],fill=G1); d.point((x+2,y+2),fill=G4)
# 둥근 창 (안은 비움)
cx,cy=75,111
for r,c in((23,K),(22,G2),(20,G3),(19,K)): d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=c)
d.arc([cx-21,cy-21,cx+21,cy+21],200,300,fill=G1,width=2)
hole=Image.new('L',(W,H),255); ImageDraw.Draw(hole).ellipse([cx-18,cy-18,cx+18,cy+18],fill=0)
im.putalpha(Image.composite(im.getchannel('A'),Image.new('L',(W,H)),hole)); d=ImageDraw.Draw(im)
# 이집트풍 눈 장식 양옆 + 계기판
for sx in(-1,1):
    x=cx+sx*36; d.ellipse([x-7,104,x+7,118],fill=K); d.ellipse([x-6,105,x+6,117],fill=(246,232,196,255)); d.arc([x-5,106,x+5,116],180,360,fill=G3)
d.line([(39,111),(42,107)],fill=R2); d.polygon([(107,111),(111,107),(115,111),(111,115)],fill=(60,150,170,255)); d.point((111,111),fill=K)
# ── 손잡이 (오른쪽)
d.rectangle([125,104,131,109],fill=K); d.rectangle([126,105,130,108],fill=G3)
# 다리
for x in(27,117): d.rectangle([x,140,x+6,178],fill=K); d.rectangle([x+1,141,x+5,177],fill=B2); d.line([(x+1,141),(x+1,177)],fill=B1)
# ── 유리관: (52,140)→(52,150)→(98,150)→(98,160)
def pipe(pts,w):
    for a,b in zip(pts,pts[1:]):
        x0,x1=sorted((a[0],b[0])); y0,y1=sorted((a[1],b[1])); yield x0-w,y0-w,x1+w,y1+w
P=[(52,141),(52,150),(98,150),(98,160)]
pl=Image.new('RGBA',(W,H)); pd=ImageDraw.Draw(pl)
for r in pipe(P,7): pd.rectangle(r,fill=K)
for r in pipe(P,6): pd.rectangle(r,fill=(140,200,214,255))
ins=Image.new('L',(W,H),255); idd=ImageDraw.Draw(ins)
for r in pipe(P,5): idd.rectangle(r,fill=0)
pl.putalpha(Image.composite(pl.getchannel('A'),Image.new('L',(W,H)),ins)); im.alpha_composite(pl); d=ImageDraw.Draw(im)
for a in((48,146,48,153),(56,146,90,146)): d.line(a,fill=GH)
d.rectangle([43,139,61,143],fill=K); d.rectangle([44,140,60,142],fill=G2); d.line([(44,140),(60,140)],fill=G1)
d.rectangle([88,160,108,167],fill=K); d.rectangle([89,161,107,166],fill=G2); d.line([(89,161),(107,161)],fill=G1); d.line([(89,166),(107,166)],fill=G4)
im.save(O+'body.png')
# 유리 반짝임(앞) — 창·깔때기 위에 얹음
fr=Image.new('RGBA',(W,H)); f=ImageDraw.Draw(fr); f.ellipse([cx-18,cy-18,cx+18,cy+18],fill=GL); f.arc([cx-15,cy-15,cx+15,cy+15],195,255,fill=GH,width=2); fr.save(O+'glass.png')
# 돈받이 (앞판: 동전 앞에 겹침 / 뒤판: 동전 뒤)
bk=Image.new('RGBA',(W,H)); b=ImageDraw.Draw(bk); b.rectangle([20,176,129,196],fill=K); b.rectangle([22,178,127,194],fill=(66,32,24,255)); bk.save(O+'tray_back.png')
tf=Image.new('RGBA',(W,H)); t=ImageDraw.Draw(tf); t.rectangle([17,186,132,199],fill=K); t.rectangle([19,188,130,197],fill=B2); t.line([(19,188),(130,188)],fill=B1)
t.rectangle([17,184,132,187],fill=K); t.rectangle([18,185,131,186],fill=G2); t.line([(18,185),(131,185)],fill=G1)
for x in(17,127): t.rectangle([x,174,x+5,199],fill=K); t.rectangle([x+1,175,x+4,198],fill=G3); t.line([(x+1,175),(x+1,198)],fill=G1)
tf.save(O+'tray_front.png')
# 톱니
def gear(R,n,name):
    S=R*2+5; g=Image.new('RGBA',(S,S)); q=ImageDraw.Draw(g); c=S//2
    for y in range(S):
        for x in range(S):
            dx,dy=x-c,y-c; r=math.hypot(dx,dy); a=math.atan2(dy,dx); lim=R if math.cos(a*n)>0 else R-2.6
            if r<=lim: g.putpixel((x,y),K if r>lim-1 else (G1 if dy<-R*0.35 else (G2 if dy<R*0.3 else G3)))
            if r<=R*0.3: g.putpixel((x,y),K if r>R*0.3-1 else (0,0,0,0))
    g.save(O+name)
gear(12,9,'gear_a.png'); gear(8,7,'gear_b.png')
# 동전 (12x12)
c=Image.new('RGBA',(12,12)); q=ImageDraw.Draw(c); q.ellipse([0,0,11,11],fill=K); q.ellipse([1,1,10,10],fill=G2); q.arc([1,1,10,10],150,320,fill=G1); q.rectangle([5,3,6,8],fill=G4); q.point((4,3),fill=G4); c.save(O+'coin.png')
# 모래 붓는 통 (기울어지는 항아리)
j=Image.new('RGBA',(44,34)); q=ImageDraw.Draw(j); q.rounded_rectangle([3,3,38,30],4,fill=K); q.rounded_rectangle([5,5,36,28],3,fill=B2); q.line([(6,6),(34,6)],fill=B1); q.rectangle([5,13,36,16],fill=G2); q.line([(5,13),(36,13)],fill=G1); q.rectangle([36,1,42,32],fill=K); q.rectangle([37,2,41,31],fill=G3); j.save(O+'jar.png')
# 12/23 사용자: 가운데 몸통은 안 보여도 됨 → 위(깔때기)와 아래(주둥이·돈받이)만 크게
im.crop((24,34,126,74)).save(O+'top.png')
sp=Image.new('RGBA',(30,24)); q=ImageDraw.Draw(sp)
q.rectangle([6,0,23,14],fill=K); q.rectangle([7,0,22,13],fill=G3); q.rectangle([9,0,12,13],fill=G1); q.rectangle([13,0,17,13],fill=G2)
q.rectangle([2,13,27,22],fill=K); q.rectangle([3,14,26,21],fill=G2); q.line([(3,14),(26,14)],fill=G1); q.line([(3,21),(26,21)],fill=G4); q.rectangle([6,19,23,22],fill=(40,20,14,255)); sp.save(O+'spout.png')
for n in ('body.png','glass.png','gear_a.png','gear_b.png'): os.remove(O+n)
