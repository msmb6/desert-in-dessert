#!/bin/bash
# 게임 데이터 검사: bash 3d/tools/check/run.sh   (GODOT=실행 파일로 바꿀 수 있음)
# 검사 파일은 게임에 안 들어가게(.gdignore) 복사본에서만 돌림
H="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; . "$H/tools/local_web/env.sh"; W="$WORK"
mkdir -p "$W"; cp -r "$H/." "$W/"; mkdir -p "$W/_check"; cp "$H/tools/check/check_data.gd" "$W/_check/"
printf '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://_check/check_data.gd" id="1"]\n\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n' > "$W/_check/check.tscn"
cd "$W"; [ -d .godot ] || timeout 280 "$GODOT" --headless --import > "$DD_TMP/imp.log" 2>&1
timeout 60 "$GODOT" --headless --path "$W" res://_check/check.tscn 2>&1 | grep "문제\|참고\|검사 끝\|SCRIPT ERROR\|Parse Error\|at:"; r=${PIPESTATUS[0]}
rm -rf "$W/_check"; exit $r
