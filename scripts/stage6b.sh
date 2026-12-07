#!/bin/bash
cd ~/qgguf; B=llama.cpp/build/bin
$B/llama-imatrix -m work/be-bf16.gguf --in-file work/imatrix-own-full.gguf,work/imatrix-calib2.gguf -o work/imatrix-both.gguf > logs/imatrix-both.log 2>&1 || exit 1
nice -n 10 $B/llama-quantize --imatrix work/imatrix-both.gguf --exclude-weights ple_conv1d --tensor-type-file mixes/IQ4_XS.txt work/be-bf16.gguf q/IQ4_XS-both.gguf Q4_K_M 16 > logs/q-IQ4_XS-both.log 2>&1 && ./eval.sh IQ4_XS-both
echo S6BDONE
