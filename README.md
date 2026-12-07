# Qwen4-35B-A3B BE: small-card GGUF recipe (private)

How the llama.cpp GGUF builds of our uncensored Qwen4-35B-A3B (Heretic s6t149, "Blackwell Edition") for 8 / 12 / 16 GB cards were made
and measured. Findings and the running log: [FINDINGS.md](FINDINGS.md) (mirrors `gguf/GGUF.md` in qwen4-dense-weight-quant, branch findings).

## Steps

1. **llama.cpp** master `845648f8a`, CUDA build. Local converter fix for the DFlash2 drafter (see FINDINGS.md, 03:11).
2. **BF16 GGUF:** `convert_hf_to_gguf.py <Ours-Heretic-BF16> --outtype bf16` with transformers 5.x.
3. **Calibration on our own output:** `scripts/build_calib.py` -> 1.56M tokens of the model's own answers (chat template, 30% thinking) + 133K held out.
4. **imatrix:** `scripts/stage1.sh` (`llama-imatrix -c 2048 --parse-special --nextn --process-output`, 764 chunks, ~74 min on one GB10).
5. **Mixes:** `scripts/mkmix.py` writes `mixes/*.txt` (first regex wins). Attention (QSA) Q8_0, GDN in-proj Q6_K, shared expert Q8_0, hyper-connection
   tensors Q8_0, head Q6_K; routed experts set the size. Quantize with `--imatrix ... --exclude-weights ple_conv1d --tensor-type-file mixes/X.txt BF16 OUT Q4_K_M`.
6. **Measure:** `scripts/eval.sh NAME` (KL/top-1 vs BF16 on own held-out text and wikitext, then GSM8K 200 + MMLU 400), `scripts/score.py` to tabulate,
   `scripts/spd.py` for speed through llama-server.

Big files live on headchef `~/qgguf` (local disk). Never write them into a WSL vhdx without checking the host drive's free space.
