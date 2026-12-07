#!/bin/bash
# stage6.sh: Cruz-style calibration (879 two-turn chats written by our model, 1.24M output tokens, multilingual-heavy).
# imatrix on it alone and combined with the first set, then IQ4_XS from each and the usual eval.
cd ~/qgguf; B=llama.cpp/build/bin
until grep -q PLEDONE pleq.log; do sleep 60; done
$B/llama-imatrix -m work/be-bf16.gguf -f calib/own-calib2.txt -c 2048 -b 2048 -ub 2048 --parse-special -ngl 99 -fa on --save-frequency 100 --nextn --process-output -o work/imatrix-calib2.gguf > logs/imatrix-calib2.log 2>&1 || exit 1
$B/llama-imatrix --in-file work/imatrix-own-full.gguf --in-file work/imatrix-calib2.gguf -o work/imatrix-both.gguf > logs/imatrix-both.log 2>&1
for X in calib2 both; do
  nice -n 10 $B/llama-quantize --imatrix work/imatrix-$X.gguf --exclude-weights ple_conv1d --tensor-type-file mixes/IQ4_XS.txt work/be-bf16.gguf q/IQ4_XS-$X.gguf Q4_K_M 16 > logs/q-IQ4_XS-$X.log 2>&1 && ./eval.sh IQ4_XS-$X
done
echo S6DONE
