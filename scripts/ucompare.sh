#!/bin/bash
# ucompare.sh: same-test comparison of Unsloth GGUFs (stock Qwen4) against stock BF16, with our eval (KL own/wiki + GSM8K/MMLU).
cd ~/qgguf; B=llama.cpp/build/bin; U=unsloth
ready(){ n=$(ls $U/$1/*.gguf 2>/dev/null | wc -l); want=2; [ $1 = BF16 ] && want=3; [ $n -ge $want ] && [ -z "$(ls $U/.cache/huggingface/download/$1/*.incomplete 2>/dev/null)" ]; }
first(){ ls $U/$1/*-00001-of-*.gguf; }
qa(){ N=$1; M=$2
  $B/llama-server -m $M -ngl 99 -fa on -c 65536 -np 8 --jinja --port 18990 --host 127.0.0.1 --alias $N > qa/$N-server.log 2>&1 & SP=$!
  until curl -sf 127.0.0.1:18990/health >/dev/null; do sleep 3; kill -0 $SP 2>/dev/null || { echo "server died $N"; return 1; }; done
  python3 quality.py $N http://127.0.0.1:18990 8 > qa/$N-quality.log 2>&1; kill $SP; wait $SP 2>/dev/null; }
until ready BF16; do sleep 60; done
M=$(first BF16)
[ -s work/base-stock-own16.kld ] || $B/llama-perplexity -m $M -f calib/own-holdout.txt -c 2048 --chunks 16 -ngl 99 -fa on --kl-divergence-base work/base-stock-own16.kld > kl/stockbf16-own.log 2>&1
[ -s work/base-stock-wiki32.kld ] || $B/llama-perplexity -m $M -f wiki/wiki.test.raw -c 512 --chunks 32 -ngl 99 -fa on --kl-divergence-base work/base-stock-wiki32.kld > kl/stockbf16-wiki.log 2>&1
for Q in UD-IQ4_XS UD-Q3_K_XL UD-IQ3_XXS; do
  until ready $Q; do sleep 60; done; M=$(first $Q)
  $B/llama-perplexity -m $M -f calib/own-holdout.txt -c 2048 --chunks 16 -ngl 99 -fa on --kl-divergence-base work/base-stock-own16.kld --kl-divergence > kl/$Q-own.log 2>&1
  $B/llama-perplexity -m $M -f wiki/wiki.test.raw -c 512 --chunks 32 -ngl 99 -fa on --kl-divergence-base work/base-stock-wiki32.kld --kl-divergence > kl/$Q-wiki.log 2>&1
  qa $Q $M
  echo "== $Q"; for f in kl/$Q-own.log kl/$Q-wiki.log; do grep -E "^Mean +KLD|^Same top p" $f | tr -s " " | tr "\n" " "; echo; done; tail -3 qa/$Q-quality.log
done
qa stock-BF16 $(first BF16); echo "== stock-BF16"; tail -3 qa/stock-BF16-quality.log
echo ALLDONE
