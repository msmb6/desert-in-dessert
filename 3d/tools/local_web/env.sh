# 빌드·시험 스크립트가 함께 쓰는 자리. 어느 컴퓨터에서나 돌게 고정 경로를 안 씀 (자동 작업 190)
# 바꾸고 싶으면 환경 변수로: GODOT=실행 파일, DD_TMP=임시 폴더, WORK=빌드용 복사본
DD_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export DD_TMP="${DD_TMP:-${TMPDIR:-/tmp}/dd}"; mkdir -p "$DD_TMP"
WORK="${WORK:-$DD_TMP/w}"
if [ -z "$GODOT" ]; then
	for g in "$DD_TMP"/Godot_v4.3-stable_* "$(command -v godot4)" "$(command -v godot)"; do
		if [ -f "$g" ] && [ -x "$g" ]; then GODOT="$g"; break; fi
	done
fi
if [ -z "$GODOT" ] || ! "$GODOT" --version 2>/dev/null | grep -q '^4\.3\.'; then
	echo "Godot 4.3이 없어요. 'bash 3d/tools/local_web/setup.sh'로 받거나, 앞에 GODOT=실행파일 을 붙이세요." >&2; exit 1
fi
export GODOT
EXPORT_TEMPLATES="${EXPORT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.3.stable}"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) EXPORT_TEMPLATES="$(cygpath "$APPDATA")/Godot/export_templates/4.3.stable";; Darwin) EXPORT_TEMPLATES="$HOME/Library/Application Support/Godot/export_templates/4.3.stable";; esac
