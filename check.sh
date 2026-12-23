#!/bin/sh
# song.rb の構文チェックのみを行う（音の検証には Sonic Pi が必要）
set -eu
cd "$(dirname "$0")"
ruby -c song.rb
