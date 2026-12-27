#!/bin/bash
# 디버그 빌드 (스크립트 오류가 콘솔에 보임): bash 3d/tools/local_web/buildD.sh <출력 폴더>
bash "$(dirname "${BASH_SOURCE[0]}")/build.sh" "$1" debug
