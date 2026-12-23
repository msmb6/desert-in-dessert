# 로컬 웹 빌드: bash build.sh <출력폴더>
mkdir -p /tmp/gd/w; (cd /tmp/gd/w && find . -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +); cp -r /home/claude/repo/3d/. /tmp/gd/w/; cd /tmp/gd/w; mkdir -p $1
[ -d .godot ] || (timeout 280 ../Godot_v4.3-stable_linux.x86_64 --headless --import > /tmp/imp.log 2>&1)
timeout 60 ../Godot_v4.3-stable_linux.x86_64 --headless --export-release Web $1/index.html > /tmp/exp.log 2>&1; bash /home/claude/repo/3d/tools/patch_web.sh $1; grep "SCRIPT ERROR\|Parse Error" /tmp/imp.log /tmp/exp.log | head; ls -la $1 | head -12
