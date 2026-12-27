#!/bin/bash
# 빌드와 시험에 필요한 것을 받음 (리눅스): bash 3d/tools/local_web/setup.sh
# 윈도우·맥은 README.md의 '다른 컴퓨터에서'를 볼 것
R="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"; T="${DD_TMP:-${TMPDIR:-/tmp}/dd}"; mkdir -p "$T"
U=https://github.com/godotengine/godot/releases/download/4.3-stable; G="$T/Godot_v4.3-stable_linux.x86_64"
E="$HOME/.local/share/godot/export_templates/4.3.stable"; mkdir -p "$E"
if [ ! -x "$G" ]; then echo "Godot 4.3 받는 중"; curl -fL -o "$T/godot.zip" "$U/Godot_v4.3-stable_linux.x86_64.zip" && unzip -oq "$T/godot.zip" -d "$T" && chmod +x "$G" || exit 1; fi
if [ ! -s "$E/web_nothreads_release.zip" ] || [ ! -s "$E/web_nothreads_debug.zip" ]; then
	if [ -s "$R/handoff/godot_web_templates/web_nothreads_release.zip" ]; then echo "내보내기 틀: handoff 폴더의 것을 씀"; cp "$R"/handoff/godot_web_templates/* "$E/"
	else echo "내보내기 틀 받는 중 (1GB쯤)"; curl -fL -o "$T/t.tpz" "$U/Godot_v4.3-stable_export_templates.tpz" && unzip -ojq "$T/t.tpz" templates/version.txt templates/web_nothreads_release.zip templates/web_nothreads_debug.zip -d "$E" && rm -f "$T/t.tpz" || exit 1; fi
fi
python3 -c "import playwright,PIL,numpy,scipy" 2>/dev/null || python3 -m pip install -q playwright pillow numpy scipy || python3 -m pip install -q --break-system-packages playwright pillow numpy scipy || exit 1
python3 - <<'P' || python3 -m playwright install chromium || exit 1
import os,sys
from playwright.sync_api import sync_playwright
with sync_playwright() as p: sys.exit(0 if os.path.exists(p.chromium.executable_path) else 1)
P
echo "준비 끝. 다음: bash 3d/tools/local_web/build.sh $T/web debug && python3 3d/tools/local_web/suite.py $T/web 21800"
