#!/bin/bash
# bs.sh <빌드 폴더> <포트> "명령" [nobuild] : 빌드 + 촬영. 결과는 임시 폴더의 dd/b.log, dd/o.png
. "$(dirname "${BASH_SOURCE[0]}")/env.sh"; L="$DD_REPO/3d/tools/local_web"
rm -f "$DD_TMP/o.png"; [ "$4" = nobuild ] || bash "$L/build.sh" "$1" > "$DD_TMP/b.log" 2>&1
timeout 150 python3 "$L/shots.py" "$1" "$2" "$3" >> "$DD_TMP/b.log" 2>&1; echo done >> "$DD_TMP/b.log"
