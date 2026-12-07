#!/bin/bash
# runkl.sh: same-harness KL for EXL3 packs (exllamav3 fork 63dc3d4, model_diff module-by-module), our held-out text + wikitext.
cd ~/qexl; P=venv/bin/python
until grep -q "Downloaded" dl-stock.log; do sleep 60; done
run(){ TAG=$1 A=$2 B=$3
  TEXTFILE=~/qgguf/calib/own-holdout.txt $P md_own.py -ma $A -mb $B -r 16 -l 2048 > kl-$TAG-own.log 2>&1
  TEXTFILE=~/qgguf/wiki/wiki.test.raw $P md_own.py -ma $A -mb $B -r 32 -l 512 > kl-$TAG-wiki.log 2>&1
  echo "== $TAG"; for f in kl-$TAG-own.log kl-$TAG-wiki.log; do grep -i -E "kl div|top-1|agreement|perplexity" $f | tail -6; done; }
run cruz465 cruz465 stock-bf16
until grep -q RSYNC_DONE rsync2.log; do sleep 60; done
run ours45 ours-exl3-45 ours-bf16
echo KLDONE
