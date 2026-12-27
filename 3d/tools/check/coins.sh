#!/bin/bash
# 판매 기계 동전 물리 100번 붓기: bash 3d/tools/check/coins.sh [초당 프레임, 기본 60]
H="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; . "$H/tools/local_web/env.sh"; W="$WORK"
mkdir -p "$W/_check"; cp -r "$H/scripts" "$W/"; cp "$H/tools/check/coin_test.gd" "$W/_check/"
printf '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://_check/coin_test.gd" id="1"]\n\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n' > "$W/_check/coins.tscn"
timeout 900 stdbuf -oL "$GODOT" --headless --fixed-fps "${1:-60}" --path "$W" res://_check/coins.tscn 2>&1 | grep "결과\|SCRIPT ERROR\|Parse Error\|_check"; r=${PIPESTATUS[0]}
rm -rf "$W/_check"; exit $r
