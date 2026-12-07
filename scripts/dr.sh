#!/bin/bash
# dr.sh TAG ARGS... : drafter on/off speed at small-card layouts (code vs prose), plus VRAM
TAG=$1; shift; B=~/qwen4-gguf/llama.cpp/build/bin
$B/llama-server -m IQ4_XS.gguf --jinja -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 2048 -t 6 --host 127.0.0.1 --port 18995 "$@" > dr-$TAG.log 2>&1 & SP=$!
until curl -sf 127.0.0.1:18995/health >/dev/null; do sleep 2; kill -0 $SP 2>/dev/null || { echo "$TAG server died"; grep -i -E "error|fail" dr-$TAG.log | tail -3; exit 1; }; done
python3 spd3.py http://127.0.0.1:18995 $TAG
echo "$TAG vram $(nvidia-smi --query-gpu=memory.used --format=csv,noheader)"
kill $SP; wait $SP 2>/dev/null
