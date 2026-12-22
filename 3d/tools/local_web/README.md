# 로컬 웹 시험 (12/23)
배포하지 않고 이 컴퓨터(리눅스)에서 웹판을 만들어 바로 화면을 봄. 42초면 한 판.
1. Godot 4.3 리눅스판을 /tmp/gd 에, 내보내기 틀(web_nothreads_*.zip)을 ~/.local/share/godot/export_templates/4.3.stable 에 둠
2. `bash build.sh /tmp/gd/webC` → `python3 shots.py /tmp/gd/webC 8150 "stage:3;;5;;skip;;3;;ok;;win:merchant;;1;;@이름"`
   - `;;`로 나눔: ddDo 명령 / 숫자=초 기다리기 / `@이름`=스크린샷 / `#x,y`=클릭 / `?`=상태. 다 모아 /tmp/gd/o.png
3. leak.py = 객체 수 증가, loop.py = 회차 반복 때 노드 증가, early.py = 처음 하는 흐름
- 그림 카드가 없어 4~5fps. 시간 재기는 집 컴퓨터 브라우저 봇으로
- 웹판은 스크립트 오류를 콘솔에 안 보여 줌 → `Godot --headless --import` 로그의 SCRIPT ERROR와, xvfb 데스크톱 실행으로 확인
