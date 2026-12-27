#!/bin/bash
# 로컬 웹 빌드: bash 3d/tools/local_web/build.sh <출력 폴더> [debug]
# debug를 붙이면 스크립트 오류가 브라우저 콘솔에 보임 (전체 시험은 debug로 만든 것으로). 저장소는 건드리지 않고 복사본에서 만듦
. "$(dirname "${BASH_SOURCE[0]}")/env.sh"
[ -n "$1" ] || { echo "쓰는 법: bash build.sh <출력 폴더> [debug]" >&2; exit 1; }
mkdir -p "$1" "$WORK"; OUT="$(cd "$1" && pwd)"; how=--export-release; [ "$2" = debug ] && how=--export-debug
if ! [ -s "$EXPORT_TEMPLATES/web_nothreads_release.zip" ]; then echo "웹 내보내기 틀이 없어요: $EXPORT_TEMPLATES  → 'bash 3d/tools/local_web/setup.sh'" >&2; exit 1; fi
(cd "$WORK" && find . -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +); cp -r "$DD_REPO/3d/." "$WORK/"; cd "$WORK" || exit 1
: > "$DD_TMP/imp.log"; [ -d .godot ] || timeout 900 "$GODOT" --headless --import > "$DD_TMP/imp.log" 2>&1
timeout 600 "$GODOT" --headless $how Web "$OUT/index.html" > "$DD_TMP/exp.log" 2>&1
bash "$DD_REPO/3d/tools/patch_web.sh" "$OUT"; ok=$?
if grep -h -A2 "SCRIPT ERROR\|Parse Error" "$DD_TMP/imp.log" "$DD_TMP/exp.log" | head -20 | grep . ; then echo "스크립트 오류가 있어요 (위). 파일은 만들어졌지만 제대로 안 돎" >&2; exit 1; fi
if [ $ok = 0 ] && [ -s "$OUT/index.pck" ] && [ -s "$OUT/index.wasm" ]; then echo "빌드 됨: $OUT"; else echo "빌드 실패. 기록: $DD_TMP/exp.log" >&2; exit 1; fi
