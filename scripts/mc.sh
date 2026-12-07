#!/bin/bash
# mc.sh TAG ARGS... : start llama-server with ARGS, run spd.py twice (2nd = warm), record VRAM
TAG=$1; shift; B=~/qwen4-gguf/llama.cpp/build/bin
$B/llama-server -m IQ4_XS.gguf --jinja -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 2048 -t 6 --host 127.0.0.1 --port 18995 "$@" > mc-$TAG.log 2>&1 & SP=$!
until curl -sf 127.0.0.1:18995/health >/dev/null; do sleep 2; kill -0 $SP 2>/dev/null || { echo "$TAG server died"; tail -5 mc-$TAG.log; return 1 2>/dev/null || exit 1; }; done
python3 spd.py http://127.0.0.1:18995 $TAG-cold
python3 spd.py http://127.0.0.1:18995 $TAG-warm
python3 spd2.py http://127.0.0.1:18995 $TAG-new
python3 pp.py http://127.0.0.1:18995 $TAG-pp
echo "$TAG vram $(nvidia-smi --query-gpu=memory.used --format=csv,noheader)"
kill $SP; wait $SP 2>/dev/null
