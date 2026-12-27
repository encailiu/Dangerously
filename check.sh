#!/bin/sh
# 全ての曲ファイル（*.rb）の構文チェックのみを行う（音の検証には Sonic Pi が必要）
set -eu
cd "$(dirname "$0")"
for f in *.rb; do
  echo "$f"
  ruby -c "$f"
done
