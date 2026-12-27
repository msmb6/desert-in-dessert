#!/bin/bash
# 내보낸 index.js 고치기: bash patch_web.sh <내보낸 폴더>
# Godot 4.3 웹판은 화면 배율이 125%·150%일 때 창 크기 × 배율이 소수가 되면(573×1.5=859.5)
# '크기가 바뀌었다'고 매번 착각해서 화면 버퍼를 초당 60번 새로 만듦 → 정수로 맞춤 (12/23 검수에서 찾음)
set -e
F="$1/index.js"
# 창이 16:9가 아니면 엔진이 남는 자리를 새까맣게 칠함 → 그림판을 16:9로만 만들고 남는 자리는 페이지 바탕이 보이게 (web/shell.html의 ddFit — 자동 작업 164)
sed -i 's/width=window\.innerWidth\*scale;height=window\.innerHeight\*scale}/const fit=window.ddFit();width=Math.floor(fit[0]*scale);height=Math.floor(fit[1]*scale)}/' "$F"
sed -i 's/const csw=`${width\/scale}px`;const csh=`${height\/scale}px`;/const full=isFullscreen||wantsFullWindow;const csw=full?`${window.ddFit()[0]}px`:`${width\/scale}px`;const csh=full?`${window.ddFit()[1]}px`:`${height\/scale}px`;/' "$F"
grep -q 'const fit=window.ddFit();width=Math.floor(fit\[0\]\*scale)' "$F" && grep -q 'const csw=full?`${window.ddFit()\[0\]}px`' "$F" || { echo "patch_web: 고칠 곳을 못 찾음 (Godot 버전이 바뀌었나요?)"; exit 1; }
# Emscripten은 지운 그래픽 자원의 번호를 다시 안 써서 장부(GL.buffers 등)가 끝없이 커짐 → 분당 5~7MB 메모리 증가.
# 8192칸을 넘으면 빈 번호를 앞에서부터 다시 씀 (데스크톱 OpenGL도 번호를 다시 씀)
sed -i 's/getNewId:table=>{var ret=GL\.counter++;for(var i=table\.length;i<ret;i++){table\[i\]=null}return ret}/getNewId:table=>{var n=table.length,i=table.ddNext||1;while(i<n\&\&table[i])i++;if(i>=n\&\&n>=(table.ddLimit||8192)){i=1;while(i<n\&\&table[i])i++;if(i>=n)table.ddLimit=n*2}for(var k=table.length;k<=i;k++)table[k]=null;table.ddNext=i+1;if(GL.counter<=i)GL.counter=i+1;return i}/' "$F"
grep -q 'table.ddNext=i+1' "$F" || { echo "patch_web: getNewId를 못 찾음"; exit 1; }
# 저장 파일 동기화: 쓰는 중에 또 저장하면 그건 통째로 버려졌고("Already syncing!"), 실패하면 다시 안 했음
# → 겹치면 끝난 뒤 한 번 더, 실패하면 1.5초 뒤 다시 (최대 5번) (12/23 자동 작업 1·2)
# 그리고 저장소 연결이 끊겨 답이 아예 안 오면 영영 "쓰는 중"에 갇히던 것 → 20초(아주 느린 컴퓨터는 정상인데도 몇 초 걸림) 기다린 뒤 연결을 새로 열고 다시
# (배포 서버에 파이썬이 없어서 bash만 씀)
NEW=$(cat <<'JS'
sync:function(){if(window.ddLock)return Promise.resolve();if(GodotFS._syncing){GodotFS._again=true;return Promise.resolve()}GodotFS._syncing=true;return new Promise(function(resolve){
let over=false;const finish=function(error){if(over)return;over=true;clearTimeout(timer);GodotFS._syncing=false;resolve(error);
if(error){Object.keys(IDBFS.dbs).forEach(function(k){try{IDBFS.dbs[k].close()}catch(e){}delete IDBFS.dbs[k]});
GodotFS._bad=(GodotFS._bad||0)+1;if(GodotFS._bad>=2&&window.ddSaveState)window.ddSaveState(true);GodotFS._fails=(GodotFS._fails||0)+1;if(GodotFS._fails<=5){console.warn("save retry "+GodotFS._fails+": "+(error.message||error.name||error));setTimeout(function(){GodotFS.sync()},1500)}else{GodotFS._fails=0;GodotRuntime.error("Failed to save IDB file system: "+(error.message||error.name||error))}}
else{GodotFS._fails=0;GodotFS._bad=0;if(window.ddSaveState&&GodotFS._idbfs)window.ddSaveState(false);if(GodotFS._again){GodotFS._again=false;GodotFS.sync()}}};
const timer=setTimeout(function(){if(!over){FS.syncFSRequests=Math.max(0,FS.syncFSRequests-1);finish({message:"no answer"})}},20000);
try{FS.syncfs(false,finish)}catch(e){finish(e)}})
JS
)
# 저장 상태를 페이지에서도 볼 수 있게 (다른 창이 열리면 마지막 저장이 끝난 뒤 멈추게 — 자동 작업 99)
NEW="$NEW},_dd:{on:(window.ddSync=function(){return GodotFS.sync()},window.ddSyncing=function(){return GodotFS._syncing},0)"
S=$(<"$F"); A='sync:function(){if(GodotFS._syncing){'; B='},copy_to_fs:function'
HEAD="${S%%"$A"*}"; REST="${S#*"$A"}"; TAIL="${REST#*"$B"}"
[ "$HEAD" != "$S" ] && [ "$TAIL" != "$REST" ] || { echo "patch_web: 저장 동기화를 못 찾음"; exit 1; }
printf '%s\n' "$HEAD$NEW$B$TAIL" > "$F"
grep -q 'save retry' "$F" || { echo "patch_web: 저장 동기화를 못 바꿈"; exit 1; }
# 저장소로 옮기는 중에 파일이 지워지면(초기화·다음 산) 그 파일만 건너뜀. 예전엔 나머지까지 통째로 실패했음 (자동 작업 68)
sed -i 's/IDBFS\.loadLocalEntry(path,(err,entry)=>{if(err)return done(err);/IDBFS.loadLocalEntry(path,(err,entry)=>{if(err)return err.errno===44?undefined:done(err);/' "$F"
grep -q 'err.errno===44?undefined' "$F" || { echo "patch_web: loadLocalEntry를 못 찾음"; exit 1; }
# 그래픽 연결이 끊기면 영어 경고창 대신 한국어 안내와 다시 켜는 단추 (web/shell.html — 자동 작업 101)
sed -i 's/alert("WebGL context lost, please reload the page")/window.ddGlLost?window.ddGlLost():alert("WebGL context lost, please reload the page")/' "$F"
grep -q 'window.ddGlLost?' "$F" || { echo "patch_web: 그래픽 끊김 안내를 못 찾음"; exit 1; }
# 한글 입력 상태에서는 글쇠 이름이 'ㅏ'나 'Process'로 와서 단축키가 하나도 안 먹었음 → 자판 위치(KeyK 등)로 받기 (자동 작업 103)
sed -i 's/GodotRuntime\.stringToHeap(evt\.key,key,32);func(pressed/GodotRuntime.stringToHeap(window.ddKey?window.ddKey(evt):evt.key,key,32);func(pressed/' "$F"
grep -q 'window.ddKey(evt)' "$F" || { echo "patch_web: 글쇠 받는 곳을 못 찾음"; exit 1; }
# 브라우저 단축키(F5·F11·Ctrl+R 등)는 브라우저에 돌려주고, 붙여 넣기는 첫 번에 되게 (web/shell.html의 ddKeyTo — 자동 작업 106·107)
sed -i 's/function key_cb(pressed,evt){const modifiers=GodotInput\.getModifiers(evt);/function key_cb(pressed,evt){const to=pressed\&\&window.ddKeyTo?window.ddKeyTo(evt):"game";if(to==="browser")return;if(to==="none"){evt.preventDefault();return}const modifiers=GodotInput.getModifiers(evt);/; s/func(pressed,evt\.repeat,modifiers);evt\.preventDefault()}GodotEventListeners\.add(GodotConfig\.canvas,"keydown"/func(pressed,evt.repeat,modifiers);if(to!=="both")evt.preventDefault()}GodotEventListeners.add(GodotConfig.canvas,"keydown"/' "$F"
grep -q 'window.ddKeyTo(evt)' "$F" && grep -q 'if(to!=="both")evt.preventDefault()}GodotEventListeners' "$F" || { echo "patch_web: 글쇠 돌려주는 곳을 못 찾음"; exit 1; }
# 저장 코드 칸(글 칸)도 같은 규칙. 그리고 칸을 누를 때마다 0.1초마다 도는 타이머가 하나씩 쌓이고 안 꺼지던 것 → 하나만 쓰고 끔 (자동 작업 107·108)
sed -i 's/function key_event_cb(pressed,evt){const modifiers=GodotIME\.getModifiers(evt);/function key_event_cb(pressed,evt){const to=pressed\&\&window.ddKeyTo?window.ddKeyTo(evt):"game";if(to==="browser")return;if(to==="none"){evt.preventDefault();return}const modifiers=GodotIME.getModifiers(evt);/; s/key_cb(pressed,evt\.repeat,modifiers);evt\.preventDefault()}function ime_event_cb/key_cb(pressed,evt.repeat,modifiers);if(to!=="both")evt.preventDefault()}function ime_event_cb/; s/GodotIME\.ime\.style\.display="block";setInterval(focus_timer,100)}else{/GodotIME.ime.style.display="block";clearInterval(GodotIME.ddT);GodotIME.ddT=setInterval(focus_timer,100)}else{clearInterval(GodotIME.ddT);/; s/ime\.onblur=function(){this/ime.onpaste=function(e){e.preventDefault()};ime.onblur=function(){clearInterval(GodotIME.ddT);this/' "$F"
grep -q 'function key_event_cb(pressed,evt){const to=' "$F" && grep -q 'if(to!=="both")evt.preventDefault()}function ime_event_cb' "$F" && grep -q 'GodotIME.ddT=setInterval' "$F" && grep -q 'ime.onpaste=' "$F" || { echo "patch_web: 글 칸을 못 찾음"; exit 1; }
# F5·탭 닫기: 브라우저 저장소(IndexedDB)는 답을 기다려 주지 않아 마지막 저장이 버려짐 → 나가는 순간 localStorage에 바로 적어 두고 다음에 켤 때 되살림 (web/shell.html의 ddKeep — 자동 작업 109)
sed -i 's/else{GodotFS\._idbfs=true}resolve(err)})})}/else{GodotFS._idbfs=true;window.ddFS=FS;if(window.ddRestore)window.ddRestore()}resolve(err)})})}/; s/^let over=false;const finish=function(error){/let over=false;const began=performance.now();const finish=function(error){/; s/^else{GodotFS\._fails=0;GodotFS\._bad=0;/else{GodotFS._fails=0;GodotFS._bad=0;if(window.ddKept)window.ddKept(began);/' "$F"
grep -q 'window.ddFS=FS;if(window.ddRestore)' "$F" && grep -q 'const began=performance.now()' "$F" && grep -q 'window.ddKept(began)' "$F" || { echo "patch_web: 나갈 때 저장을 못 넣음"; exit 1; }
# 전체 화면은 그림판만 키워서 그 위의 안내 상자(저장 안 됨·다른 창·그래픽 끊김)가 안 보였음 → 페이지 전체를 키움 (자동 작업 110)
sed -i 's/const canvas=GodotConfig\.canvas;try{const promise=(canvas\.requestFullscreen/const canvas=document.documentElement;try{const promise=(canvas.requestFullscreen/; s/return elem===GodotConfig\.canvas/return elem===document.documentElement/; s/if(evt\.target===canvas){func(GodotDisplayScreen\.isFullscreen())}/if(evt.target===document.documentElement){func(GodotDisplayScreen.isFullscreen())}/' "$F"
grep -q 'const canvas=document.documentElement;try{const promise=' "$F" && grep -q 'return elem===document.documentElement' "$F" && grep -q 'if(evt.target===document.documentElement){func' "$F" || { echo "patch_web: 전체 화면을 못 찾음"; exit 1; }
# 노트북 터치패드는 살짝 밀어도 휠 신호를 수십 번 보내서 화면이 끝까지 확대·축소됐음 → 모아서 넘김 (web/shell.html의 ddWheel — 자동 작업 112)
sed -i 's/function wheel_cb(evt){if(func(/function wheel_cb(evt){if(window.ddWheel){const y=window.ddWheel(evt);if(y===null){evt.preventDefault();return}if(func(y===0?evt["deltaX"]||0:0,y))evt.preventDefault();return}if(func(/' "$F"
grep -q 'window.ddWheel(evt)' "$F" || { echo "patch_web: 휠을 못 찾음"; exit 1; }
# 소리를 낼 때마다 소리 데이터를 통째로 새로 복사하던 것(음악은 한 번에 28MB) → 원본을 그대로 씀 (한 AudioBuffer를 여럿이 함께 틀 수 있음).
# 크롬은 복사본을 치우지만 WebKit(사파리 엔진)은 안 치워서 분당 11MB, Q로 음악이 바뀔 때마다 28MB씩 쌓였음 (자동 작업 227)
sed -i 's/getAudioBuffer(){return this\._duplicateAudioBuffer()}/getAudioBuffer(){if(this._audioBuffer==null)throw new Error("null audioBuffer");return this._audioBuffer}/' "$F"
grep -q 'throw new Error("null audioBuffer");return this._audioBuffer}' "$F" || { echo "patch_web: 소리 복사하는 곳을 못 찾음"; exit 1; }
# 불러오는 화면의 히로인 그림 (web/shell.html)
cp -r "$(dirname "$0")/../web/loading" "$1/"
# 고친 js의 문법 확인 (node가 있을 때만)
if command -v node >/dev/null; then node --check "$F" 2>/dev/null || { echo "patch_web: 고친 index.js의 문법이 틀림"; exit 1; }; fi
echo "patch_web: ok"
