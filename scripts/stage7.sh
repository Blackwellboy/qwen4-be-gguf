#!/bin/bash
# stage7.sh: ISTA GSQ-RCO (gradient-searched per-tensor types). (a) their files (stock model, Q8_0 n-gram table) vs stock BF16;
# (b) their allocation applied to OUR model with our own-output imatrix and IQ4_NL table, vs our BF16.
cd ~/qgguf; B=llama.cpp/build/bin
for X in IQ3_XXS IQ3_S; do
  nice -n 10 $B/llama-quantize --imatrix work/imatrix-own-full.gguf --exclude-weights ple_conv1d --tensor-type-file mixes/rco-$X.txt work/be-bf16.gguf q/RCO-$X.gguf Q4_K_M 16 > logs/q-RCO-$X.log 2>&1 && ./eval.sh RCO-$X
done
until grep -q "Downloaded" ista/dl.log; do sleep 60; done
qa(){ N=$1; M=$2
  $B/llama-server -m $M -ngl 99 -fa on -c 65536 -np 8 --jinja --port 18990 --host 127.0.0.1 --alias $N > qa/$N-server.log 2>&1 & SP=$!
  until curl -sf 127.0.0.1:18990/health >/dev/null; do sleep 3; kill -0 $SP 2>/dev/null || { echo "server died $N"; return 1; }; done
  python3 quality.py $N http://127.0.0.1:18990 8 > qa/$N-quality.log 2>&1; kill $SP; wait $SP 2>/dev/null; }
for X in IQ3_XXS IQ3_S Q2_K_XL; do
  ln -sf ../ngram/Qwen4-35B-A3B-ngram-Q8_0.gguf ista/Qwen4-35B-A3B-GSQ-RCO-$X-00002-of-00002.gguf 2>/dev/null
  ( cd ista && ln -sf ngram/Qwen4-35B-A3B-ngram-Q8_0.gguf Qwen4-35B-A3B-GSQ-RCO-$X-00002-of-00002.gguf )
  M=ista/Qwen4-35B-A3B-GSQ-RCO-$X-00001-of-00002.gguf; Q=ISTA-$X
  $B/llama-perplexity -m $M -f calib/own-holdout.txt -c 2048 --chunks 16 -ngl 99 -fa on --kl-divergence-base work/base-stock-own16.kld --kl-divergence > kl/$Q-own.log 2>&1
  $B/llama-perplexity -m $M -f wiki/wiki.test.raw -c 512 --chunks 32 -ngl 99 -fa on --kl-divergence-base work/base-stock-wiki32.kld --kl-divergence > kl/$Q-wiki.log 2>&1
  qa $Q $M
  echo "== $Q"; for f in kl/$Q-own.log kl/$Q-wiki.log; do grep -E "^Mean +KLD|^Same top p" $f | tr -s " " | tr "\n" " "; echo; done; tail -3 qa/$Q-quality.log
done
echo S7DONE
