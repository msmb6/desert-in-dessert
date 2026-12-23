#!/bin/bash
# 내보낸 index.js 고치기: bash patch_web.sh <내보낸 폴더>
# Godot 4.3 웹판은 화면 배율이 125%·150%일 때 창 크기 × 배율이 소수가 되면(573×1.5=859.5)
# '크기가 바뀌었다'고 매번 착각해서 화면 버퍼를 초당 60번 새로 만듦 → 정수로 맞춤 (12/23 검수에서 찾음)
set -e
F="$1/index.js"
sed -i 's/width=window\.innerWidth\*scale;height=window\.innerHeight\*scale}/width=Math.floor(window.innerWidth*scale);height=Math.floor(window.innerHeight*scale)}/' "$F"
sed -i 's/const csw=`${width\/scale}px`;const csh=`${height\/scale}px`;/const full=isFullscreen||wantsFullWindow;const csw=full?`${window.innerWidth}px`:`${width\/scale}px`;const csh=full?`${window.innerHeight}px`:`${height\/scale}px`;/' "$F"
grep -q 'width=Math.floor(window.innerWidth\*scale)' "$F" && grep -q 'const csw=full?' "$F" || { echo "patch_web: 고칠 곳을 못 찾음 (Godot 버전이 바뀌었나요?)"; exit 1; }
echo "patch_web: ok"
