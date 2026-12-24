"""전체 시험 한 벌: python3 suite.py <빌드 폴더> <포트>   (오류까지 보려면 buildD.sh 로 만든 디버그 빌드로)
데이터 검사 → 저장 → 저장 코드 → 핵심 흐름(엔딩·무한 모드까지) → 용광로·선물·이벤트(진짜 클릭)"""
import subprocess,sys,time,os
B,port=sys.argv[1],int(sys.argv[2]); H=os.path.dirname(os.path.abspath(__file__)); res=[]
CK=[os.path.join(H,'../check/run.sh'),'/home/claude/repo/3d/tools/check/run.sh']; ck=[c for c in CK if os.path.exists(c)][0]
for k,(n,cmd) in enumerate([('흔들림 끄기',['calm_t.py']),('두 창',['two_t.py','full']),('그래픽 끊김',['ctx_t.py']),('저장 막힘',['nosave.py','open','6']),('저장 실패',['nosave.py','write','50']),('저장 정상',['nosave.py','ok','30']),('데이터 검사',['bash',ck]),('저장',['save_test.py']),('저장 코드',['imp_test.py']),('핵심 흐름',['core_test.py']),('ESC·단축키',['keys_test.py']),('한글 자판',['ime_t.py']),('누른 채 나가기',['blur_t.py']),('브라우저 단축키',['brow_t.py']),('붙여 넣기',['paste_t.py']),('바로 F5',['f5_t.py','1']),('시계 바뀜',['clock_t.py']),('터치패드',['pad_t.py']),('확대·축소',['zoom_t.py']),('전체 화면 안내',['fs_t.py']),('불러오기 화면',['shell_test.py']),('시작 연출 클릭',['intro_t.py']),('선물·이벤트 클릭',['gift.py']),('처음부터',['reset_t.py']),('창 겹침 1',['overlap_t.py']),('창 겹침 2',['overlap_t.py','2']),('만화 전 새로고침',['reload_t.py','1']),('엔딩 중 새로고침',['reload_t.py','2']),('환경설정',['set_t.py']),('첫 만남',['meet_t.py']),('탭 숨김',['hide_t.py'])]):
    c=cmd if cmd[0]=='bash' else [sys.executable,os.path.join(H,cmd[0]),B,str(port+k),*cmd[1:]]
    t=time.time(); r=subprocess.run(c,capture_output=True,text=True,timeout=900); out=r.stdout+r.stderr
    last=[l for l in out.split('\n') if l.startswith('결과')]
    good=r.returncode==0 and '실패 ' not in out and 'Traceback' not in out and 'SCRIPT ERROR' not in out
    res.append(good); print('통과' if good else '실패',n,'%d초'%(time.time()-t),last[-1] if last else '',flush=True)
    if not good: print(out[-1500:],flush=True)
print('전체',sum(res),'/',len(res)); sys.exit(0 if all(res) else 1)
