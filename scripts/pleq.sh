#!/bin/bash
# after ucompare: n-gram table precision test (IQ4_XS with Q8_0 / BF16 table vs IQ4_NL)
cd ~/qgguf; until grep -q ALLDONE ucompare.log; do sleep 60; done
for N in IQ4_XS-ple8 IQ4_XS-ple16; do ./eval.sh $N; done
echo PLEDONE
