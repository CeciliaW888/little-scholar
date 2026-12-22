#!/bin/bash
export HOME=/tmp/h SDL_VIDEODRIVER=x11 EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_READER_DPI=300 KO_HOME=/tmp/h/ko
mkdir -p $KO_HOME/patches /tmp/books; cp /patches/*.lua $KO_HOME/patches/
cp -r /plugin /usr/lib/koreader/plugins/littlescholar.koplugin
Xvfb :9 -screen 0 1072x1448x24 >/dev/null 2>&1 & export DISPLAY=:9; sleep 1
cd /usr/lib/koreader && timeout 900 koreader /tmp/books 2>&1 | grep -vE 'ffi.load|DEBUG|^\s*$' | tail -${LINES_OUT:-60}
