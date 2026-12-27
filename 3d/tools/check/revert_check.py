"""자동 작업 항목을 하나만 되돌릴 수 있는지 복사본에서 하나씩 해 봄 → REVERT.md. python3 3d/tools/check/revert_check.py [복사본 폴더]
커밋 제목이 "[auto n]"(여러 개면 "[auto n·m]")인 것을 항목으로 봄. 지금 작업 폴더는 건드리지 않음"""
import subprocess,sys,os,re,collections,tempfile,glob
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..')); T=os.environ.get('DD_TMP') or os.path.join(tempfile.gettempdir(),'dd'); W=sys.argv[1] if len(sys.argv)>1 else T+'/rv/clone'; CK=T+'/rv/check'; WK=os.environ.get('WORK') or T+'/w'
GODOT=os.environ.get('GODOT') or next(iter(glob.glob(T+'/Godot_v4.3-stable_*64')),'')      # 없으면 문법은 안 봄 (setup.sh로 받을 수 있음)
def git(*a,ok=False):
    r=subprocess.run(['git','-C',W,'-c','user.name=t','-c','user.email=t@t',*a],capture_output=True,text=True)
    if ok and r.returncode: raise SystemExit(r.stderr)
    return r
if not os.path.isdir(W): subprocess.run(['git','clone','-q','--no-hardlinks',R,W],check=True)
br=subprocess.run(['git','-C',R,'rev-parse','HEAD'],capture_output=True,text=True).stdout.strip(); git('fetch','-q',R,'HEAD',ok=True); git('checkout','-q','-f','--detach','FETCH_HEAD',ok=True); git('reset','-q','--hard',ok=True)
items=collections.OrderedDict(); name={}; subj={}
for l in git('log','--reverse','--format=%h%x09%s').stdout.split('\n'):
    if '\t' not in l: continue
    h,s=l.split('\t',1); subj[h]=s; m=re.match(r'\[auto ([\d·~,]+)\] (.*)',s)
    if not m: continue
    ns=[]
    for p in re.split('[·,]',m[1]):
        a=p.split('~'); ns+=list(range(int(a[0]),int(a[-1])+1))
    for n in ns:
        if n: items.setdefault(n,[]).append(h); name.setdefault(n,m[2])
def num(h): m=re.match(r'\[auto ([\d·~,]+)\]',subj.get(h,'')); return m[1] if m else None
made=[]
def syntax():      # 되돌린 글이 문법에 맞는지 (Godot가 있을 때만)
    if not GODOT or not os.path.exists(GODOT) or not os.path.isdir(WK+'/.godot'): return None      # build.sh를 한 번 돌리면 WK가 생김
    if not made: subprocess.run(['rm','-rf',CK],check=True); subprocess.run(['cp','-r',WK,CK],check=True); made.append(1)      # 새로 생긴 클래스·그림을 알도록 돌릴 때마다 새로 (예전 것을 그대로 쓰면 모두 '문법 오류'로 나옴)
    subprocess.run(f'rm -rf {CK}/scripts && cp -r {W}/3d/scripts {CK}/scripts && cp {W}/3d/project.godot {CK}/ && mkdir -p {CK}/_c',shell=True,check=True)
    open(CK+'/_c/c.gd','w').write('extends Node\nfunc _ready():\n\tvar b := []\n\tfor f in DirAccess.get_files_at("res://scripts"):\n\t\tif f.ends_with(".gd"):\n\t\t\tvar s = load("res://scripts/" + f)\n\t\t\tif s == null or not s.can_instantiate(): b.append(f)\n\tprint("나쁨 ", b)\n\tget_tree().quit()\n')
    open(CK+'/_c/c.tscn','w').write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://_c/c.gd" id="1"]\n\n[node name="C" type="Node"]\nscript = ExtResource("1")\n')
    o=subprocess.run([GODOT,'--headless','--path',CK,'res://_c/c.tscn'],capture_output=True,text=True,timeout=120); o=o.stdout+o.stderr; return '나쁨 []' in o and 'SCRIPT ERROR' not in o
res={}
for n,hs in sorted(items.items()):
    with_=sorted({k for k,v in items.items() if k!=n and set(v)&set(hs)}); r=git('revert','--no-commit',*reversed(hs)); bad=git('diff','--name-only','--diff-filter=U').stdout.split()
    if r.returncode==0 and not bad: res[n]=('ok' if syntax() is not False else 'syntax',with_,[])
    else:
        later=set()
        for f in bad:
            t=git('show','HEAD:'+f).stdout.split('\n'); bl=[x.split(' ',1)[0].lstrip('^')[:7] for x in git('blame','-s','HEAD','--',f).stdout.split('\n')]
            try: cur=open(os.path.join(W,f)).read()
            except Exception: continue
            for c in re.findall(r'<<<<<<< [^\n]*\n(.*?)=======',cur,re.S):
                for line in c.split('\n'):
                    if len(line.strip())<6: continue
                    for i,x in enumerate(t):
                        if x==line and i<len(bl):
                            k=num(next((h for h in subj if h.startswith(bl[i])),''))
                            if k and k!=str(n): later.add(k)
        res[n]=('conflict',with_,sorted(later,key=lambda s:int(re.match(r'\d+',s)[0])))
    git('revert','--abort'); git('reset','-q','--hard','HEAD'); git('clean','-fdq')
ok=[n for n in res if res[n][0]=='ok']; cf=[n for n in res if res[n][0]=='conflict']; sx=[n for n in res if res[n][0]=='syntax']
o=['# 하나만 되돌리기 표','',f'기준: 커밋 {br[:7]}. 다시 만들기: `python3 3d/tools/check/revert_check.py` (복사본에서 항목을 하나씩 되돌려 보고, 되돌린 뒤 문법이 맞는지까지 확인)','',
 f'- **한 줄로 되돌릴 수 있음 ({len(ok)}개)**: '+', '.join(map(str,ok)),f'- **뒤에 고친 항목과 같은 줄이라 손으로 되돌려야 함 ({len(cf)}개)**: '+', '.join(map(str,cf)),f'- **되돌리면 다른 곳이 그 코드를 쓰고 있어 함께 고쳐야 함 ({len(sx)}개)**: '+(', '.join(map(str,sx)) or '없음'),'',
 "채팅에 \"3번만 되돌려\"라고 하면 어느 경우든 Claude가 지금 상태를 백업한 뒤 되돌림. 아래 명령은 직접 할 때만 필요.",'','| 번호 | 바꾼 것 | 되돌리기 |','|---|---|---|']
for n in sorted(res):
    k,w,l=res[n]; h=' '.join(reversed(items[n])); note=f' ({", ".join(map(str,w))}번도 같은 커밋이라 함께 되돌아감)' if w else ''
    o.append(f'| {n} | {name[n].replace("|","/")[:70]} | '+({'ok':f'`git revert {h}`','conflict':'손으로 — '+(f'{", ".join(l)}번과 같은 곳' if l else '뒤에 고친 곳과 겹침'),'syntax':f'`git revert {h}` 뒤에 남은 곳을 고쳐야 함'}[k])+note+' |')
open(os.path.join(R,'REVERT.md'),'w').write('\n'.join(o)+'\n'); print('한 줄로',len(ok),'겹침',len(cf),'문법',len(sx),sx)
