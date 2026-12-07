#!/bin/bash
# eval.sh NAME : KL/top-1 vs BF16 on own held-out text and wikitext, then GSM8K-200 + MMLU-400 (thinking off, greedy) via llama-server.
N=$1; cd ~/qgguf; B=llama.cpp/build/bin; M=q/$N.gguf
$B/llama-perplexity -m $M -f calib/own-holdout.txt -c 2048 --chunks 16 -ngl 99 -fa on --kl-divergence-base work/base-own16.kld --kl-divergence > kl/$N-own.log 2>&1
$B/llama-perplexity -m $M -f wiki/wiki.test.raw -c 512 --chunks 32 -ngl 99 -fa on --kl-divergence-base work/base-wiki32.kld --kl-divergence > kl/$N-wiki.log 2>&1
$B/llama-server -m $M -ngl 99 -fa on -c 65536 -np 8 --jinja --port 18990 --host 127.0.0.1 --alias $N > qa/$N-server.log 2>&1 &
SP=$!
until curl -sf 127.0.0.1:18990/health >/dev/null; do sleep 3; kill -0 $SP 2>/dev/null || { echo "server died"; exit 1; }; done
python3 quality.py $N http://127.0.0.1:18990 8 > qa/$N-quality.log 2>&1
kill $SP; wait $SP 2>/dev/null
echo "== $N"; for f in kl/$N-own.log kl/$N-wiki.log; do grep -E "^Mean +KLD|^Same top p|^Mean +PPL\(Q\)" $f | tr -s " " | tr "\n" " "; echo; done; tail -3 qa/$N-quality.log
