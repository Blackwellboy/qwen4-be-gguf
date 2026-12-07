#!/bin/bash
# imatrix on our own output (experts included) + KL base logits from BF16. Runs after prep.
cd ~/qgguf; B=llama.cpp/build/bin; M=work/be-bf16.gguf
until grep -q PREP_DONE logs/prep.log; do sleep 20; done
while nvidia-smi --query-compute-apps=pid --format=csv,noheader | grep -q .; do sleep 20; done; echo "GPU free $(date)"
grep -q "BUILD rc=0" logs/prep.log && grep -q "COPY rc=0" logs/prep.log || { echo PREP FAILED; exit 1; }
echo "IMATRIX START $(date)"
$B/llama-imatrix -m $M -f calib/own-calib.txt -c 2048 -b 2048 -ub 2048 --parse-special -ngl 99 -fa on --save-frequency 100 --nextn --process-output -o work/imatrix-own-full.gguf > logs/imatrix.log 2>&1
echo "IMATRIX rc=$? $(date)"
echo "BASE START $(date)"
$B/llama-perplexity -m $M -f calib/own-holdout.txt -c 2048 --chunks 16 -ngl 99 -fa on --parse-special --kl-divergence-base work/base-own16.kld > logs/base-own.log 2>&1; echo "BASE own rc=$?"
$B/llama-perplexity -m $M -f wiki/wiki.test.raw -c 512 --chunks 32 -ngl 99 -fa on --kl-divergence-base work/base-wiki32.kld > logs/base-wiki.log 2>&1; echo "BASE wiki rc=$? $(date)"
echo STAGE1_DONE
