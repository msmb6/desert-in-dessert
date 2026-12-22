# bs.sh 폴더 포트 "명령" : 빌드 + 촬영 (끊기지 않게 따로)
rm -f /tmp/gd/o.png; [ "$4" = nobuild ] || bash /tmp/gd/build.sh $1 > /dev/null 2>&1
grep -A2 "SCRIPT ERROR" /tmp/exp.log /tmp/imp.log > /tmp/b.log
timeout 150 python3 /tmp/gd/shots.py $1 $2 "$3" >> /tmp/b.log 2>&1; echo done >> /tmp/b.log
