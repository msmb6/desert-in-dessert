"""코드 어디에서도 이름이 안 나오는 그림·소리·모델 목록 (지우지는 않음). python3 3d/tools/check/unused.py"""
import os,re,glob
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'); os.chdir(R)
src=''.join(open(f,errors='ignore').read() for f in glob.glob('scripts/*.gd')+glob.glob('*.tscn')+glob.glob('scenes/**/*.tscn',recursive=True)+['project.godot']+glob.glob('assets/**/*.tres',recursive=True)+glob.glob('assets/**/*.gltf',recursive=True))
pats=[re.compile('^'+re.escape(m).replace('%s','(.+)').replace('%d',r'\d+')+'$') for m in set(re.findall(r'"res://([^"]*%[sd][^"]*)"',src))]
words=set(re.findall(r'[A-Za-z0-9_]+',src)); out=[]
for f in glob.glob('assets/**/*.*',recursive=True):
    if not f.endswith(('.png','.jpg','.ogg','.wav','.mp3','.glb','.gltf','.ttf','.otf','.bin')): continue
    b=os.path.splitext(os.path.basename(f))[0]
    if f in src or os.path.basename(f) in src: continue
    if b in words: continue                                                        # "%s" 자리에 넣는 이름
    if '/outfits/' in f or '/customer_' in f: continue                              # 옷_표정, 손님_번호는 코드에서 이어 붙여 부름
    # "…/%s_%s.png" 처럼 조각을 끼워 부르는 것: 끼운 조각이 모두 코드에 나오면 쓰는 것으로 봄
    def fits(p):
        m=p.match(f)
        return m and all(w in words or w.isdigit() for g in m.groups() for w in re.split(r'[_/]',re.sub(r'\d+[a-z]?$','',g)) if w)
    if any(fits(p) for p in pats): continue
    out.append((os.path.getsize(f),f))
out.sort(reverse=True); print('안 쓰는 것으로 보이는 파일 %d개, %.1f MB'%(len(out),sum(s for s,_ in out)/1e6))
for s,f in out: print('%7.0f KB  %s'%(s/1e3,f))
