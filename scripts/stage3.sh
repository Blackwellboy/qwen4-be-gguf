#!/bin/bash
# Re-run quants (fix: imatrix entry for ple_conv1d has the wrong size, so exclude it) and evaluate each as it lands.
cd ~/qgguf; B=llama.cpp/build/bin
LIST="${@:-IQ4_XS IQ3_XXS IQ2_M Q4_K_M IQ2_XXS IQ3_M Q5_K_M}"
for N in $LIST; do rm -f q/$N.gguf q/$N.done; grep -q ple_conv1d mixes/$N.txt || echo 'ple_conv1d=f16' >> mixes/$N.txt; done
(
 for N in $LIST; do
  until [ -f q/$N.done ]; do sleep 20; done
  ./eval.sh $N > kl/$N-eval.out 2>&1; echo "EVAL $N done $(date)"
 done; echo EVALS_DONE
) > logs/evals3.log 2>&1 &
for N in $LIST; do
  nice -n 10 $B/llama-quantize --imatrix work/imatrix-own-full.gguf --exclude-weights ple_conv1d --tensor-type-file mixes/$N.txt work/be-bf16.gguf q/$N.gguf Q4_K_M 16 > logs/q-$N.log 2>&1 && touch q/$N.done
  echo "QUANT $N rc=$? $(date) $(stat -c %s q/$N.gguf)"
done
wait; echo STAGE3_DONE
