#!/bin/bash
# lc.sh TAG NCHARS ARGS... : long-context layout: short-prompt speed (spd2), then one long prompt of NCHARS chars, VRAM peak
TAG=$1; NC=$2; shift 2; B=~/qwen4-gguf/llama.cpp/build/bin
$B/llama-server -m IQ4_XS.gguf --jinja -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 2048 -t 6 --host 127.0.0.1 --port 18995 "$@" > lc-$TAG.log 2>&1 & SP=$!
until curl -sf 127.0.0.1:18995/health >/dev/null; do sleep 2; kill -0 $SP 2>/dev/null || { echo "$TAG server died"; grep -a -i -E "error|alloc" lc-$TAG.log | tail -3; exit 1; }; done
(while kill -0 $SP 2>/dev/null; do nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits >> vr-$TAG.txt; sleep 1; done) &
python3 spd2.py http://127.0.0.1:18995 $TAG-short
python3 ppl.py http://127.0.0.1:18995 $TAG-long $NC
echo "$TAG vram peak $(sort -n vr-$TAG.txt | tail -1) MiB; server RSS $(ps -o rss= -p $SP | awk '{printf "%.1f GiB", $1/1048576}')"
kill $SP; wait $SP 2>/dev/null
