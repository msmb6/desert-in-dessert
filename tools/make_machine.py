"""판매 기계 도트 그림 (3d/assets/ui/machine/*.png). scripts/machine.gd 와 좌표를 맞춤 — 원본 1칸 = 게임 4px.
12/23 사용자: 위에서 붓는 통은 빼고, 깔때기 → 유리관 → 돈통이 하나로 이어진 세로로 긴 기계. 동전은 눕혀서 산처럼."""
from PIL import Image, ImageDraw
import os
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../3d/assets/ui/machine/')
for f in os.listdir(O):
    if f.endswith('.png') or f.endswith('.import'): os.remove(O+f)
W,H=128,148          # 게임에서 512x592, 왼쪽 위 = (384, 56)
C=64
K=(43,24,16,255); G1,G2,G3,G4=(255,226,130,255),(232,172,58,255),(178,112,36,255),(112,64,26,255)
B1,B2,B3=(164,98,54,255),(124,68,38,255),(84,44,28,255); GH=(235,252,255,120)
def bar(d,x0,y0,x1,y1):          # 금테 (가로)
    d.rectangle([x0,y0,x1,y1],fill=K); d.rectangle([x0+1,y0+1,x1-1,y1-1],fill=G2); d.line([(x0+1,y0+1),(x1-1,y0+1)],fill=G1); d.line([(x0+1,y1-1),(x1-1,y1-1)],fill=G3)
# ── 뒤판 (모래·동전 뒤)
b=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(b)
d.polygon([(22,5),(105,5),(72,36),(55,36)],fill=(58,32,22,252))
d.rectangle([54,34,73,58],fill=(58,32,22,252))
d.rectangle([8,60,119,134],fill=(48,25,20,252))
for y in range(66,134,8): d.line([(8,y),(119,y)],fill=(62,34,25,252))
for y in range(62,134,8):
    for x in range(12+((y//8)%2)*8,119,16): d.line([(x,y),(x,y+3)],fill=(62,34,25,252))
b.save(O+'back.png')
# ── 앞판 (테두리만, 안쪽은 비움)
f=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(f)
for t,c in ((0,K),(1,G3),(2,G2),(3,K)):      # 깔때기 옆면
    d.line([(19+t,6),(51+t,37)],fill=c,width=1); d.line([(108-t,6),(76-t,37)],fill=c,width=1)
    d.line([(19+t,7),(51+t,38)],fill=c,width=1); d.line([(108-t,7),(76-t,38)],fill=c,width=1)
bar(d,14,0,113,6)
for x in (17,109): d.rectangle([x-1,2,x+1,4],fill=G4)
bar(d,48,36,79,41)
for x0,s in ((50,1),(74,0)):                  # 유리관 양옆 기둥
    d.rectangle([x0,42,x0+3,56],fill=K); d.rectangle([x0+1,42,x0+2,56],fill=G3 if s else G4)
d.line([(56,43),(56,54)],fill=GH); d.line([(57,45),(57,49)],fill=GH)
# 돈통 지붕: 관에서 어깨처럼 넓어짐 (한 덩어리로 이어지게)
d.polygon([(48,55),(79,55),(92,62),(35,62)],fill=K); d.polygon([(49,56),(78,56),(88,61),(39,61)],fill=G2); d.line([(49,56),(78,56)],fill=G1)
d.rectangle([4,61,123,67],fill=K); d.rectangle([5,62,122,66],fill=B2); d.line([(5,62),(122,62)],fill=B1); d.rectangle([5,65,122,66],fill=G3)
d.rectangle([54,62,73,67],fill=(30,15,11,255))      # 동전이 나오는 구멍
d.rectangle([53,61,53,67],fill=G1); d.rectangle([74,61,74,67],fill=G3)
for x in (4,118):                             # 돈통 기둥
    d.rectangle([x,61,x+5,147],fill=K); d.rectangle([x+1,62,x+4,146],fill=G3); d.line([(x+1,62),(x+1,146)],fill=G1); d.line([(x+4,62),(x+4,146)],fill=G4)
d.rectangle([2,133,125,147],fill=K); d.rectangle([3,134,124,146],fill=B2); d.line([(3,134),(124,134)],fill=G1); d.rectangle([3,135,124,135],fill=G2); d.line([(3,136),(124,136)],fill=K); d.line([(3,145),(124,145)],fill=B3)
d.line([(12,70),(12,96)],fill=(235,252,255,46)); d.line([(14,70),(14,84)],fill=(235,252,255,34)); d.line([(113,104),(113,130)],fill=(235,252,255,26))
f.save(O+'front.png')
# ── 눕힌 동전 (게임에서 2배로: 26x9 → 52x18). 윗면 + 옆 테두리
c=Image.new('RGBA',(26,9)); q=ImageDraw.Draw(c)
q.ellipse([0,2,25,8],fill=K); q.rectangle([0,3,25,5],fill=K); q.ellipse([1,2,24,7],fill=G3); q.rectangle([1,3,24,4],fill=G3)
for x in range(3,24,3): q.line([(x,5),(x,6)],fill=G4)
q.ellipse([0,0,25,6],fill=K); q.ellipse([1,0,24,5],fill=G2); q.arc([1,0,24,5],170,330,fill=G1); q.ellipse([7,2,18,3],fill=G1); q.line([(11,3),(14,3)],fill=G3)
c.save(O+'coin_flat.png')
