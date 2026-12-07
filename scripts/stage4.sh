#!/bin/bash
# Skip Q5_K_M (24 GB tier dropped); build + eval IQ4_XS with the n-gram table at Q2_0 (saves ~5 GB of RAM).
cd ~/qgguf; B=llama.cpp/build/bin
until [ -f logs/q-Q5_K_M.log ]; do sleep 10; done
sleep 2; pkill -f "mixes/Q5_K_M.txt"; sleep 2; rm -f q/Q5_K_M.gguf; touch q/Q5_K_M.done
sed 's/^per_layer_token_embd\\.weight=.*/per_layer_token_embd\\.weight=q2_0/' mixes/IQ4_XS.txt > mixes/IQ4_XS-ple2.txt
head -1 mixes/IQ4_XS-ple2.txt
nice -n 10 $B/llama-quantize --imatrix work/imatrix-own-full.gguf --exclude-weights ple_conv1d --tensor-type-file mixes/IQ4_XS-ple2.txt work/be-bf16.gguf q/IQ4_XS-ple2.gguf Q4_K_M 16 > logs/q-IQ4_XS-ple2.log 2>&1; echo "QUANT ple2 rc=$? $(stat -c %s q/IQ4_XS-ple2.gguf)"
until grep -q EVALS_DONE logs/evals3.log; do sleep 20; done
./eval.sh IQ4_XS-ple2 > kl/IQ4_XS-ple2-eval.out 2>&1; echo "STAGE4_DONE $(date)"
