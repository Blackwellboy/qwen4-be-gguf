#!/bin/bash
# kvprobe.sh MODEL CTX CTK : start llama-server, print memory breakdown lines, stop.
cd ~/qgguf; B=llama.cpp/build/bin
$B/llama-server -m q/$1.gguf -ngl 99 -fa on -c $2 -np 1 -ctk $3 -ctv $3 --port 18991 --host 127.0.0.1 --no-warmup -lv 4 > kl/probe-$1-$2-$3.log 2>&1 &
P=$!; for i in $(seq 120); do curl -sf 127.0.0.1:18991/health >/dev/null && break; sleep 2; done
kill $P; wait $P 2>/dev/null
grep -i -E "KV buffer|RS buffer|compute buffer|model buffer|kv_size|n_ctx|cache_k|memory_breakdown|self " kl/probe-$1-$2-$3.log | head -30
