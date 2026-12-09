# Small-GPU GGUF quants (12 / 16 / 24 GB cards)

Asked 7 Dec 2026, 02:55 AEDT: good-quality smaller uncensored builds for people with 12, 16 and 24 GB GPUs, with usable context.
Engine: llama.cpp master 845648f8a (qwen4exp support, MTP and DFlash2 speculative types). Newest entries first in the log.

## Facts that set the sizes

- `per_layer_token_embd` (the n-gram table, 160M rows x 128, 20.5B params) is a CPU input tensor read lazily by row
  (`TENSOR_READ_LAZY`, `LLM_TENSOR_LAYER_INPUT`). It costs **system RAM, not VRAM**: 11.0 GiB at IQ4_NL.
  Its rows are 128 wide, so only 32/64/128-block types fit (Q4_0, IQ4_NL, Q5_0, Q8_0, Q2_0, Q1_0); no K-quants.
- Routed experts: 33.0B params (3 x 11.0B). Everything else that sits on the GPU: about 2.35B.
- `token_embd` is also on the CPU. So VRAM for weights = file size - n-gram table - token_embd.

## Mixes (`mkmix.py`, first regex wins)

| Name | gate / up / down experts | dense set | n-gram | file (MiB, dry run) |
|---|---|---|---|---:|
| IQ2_XXS | IQ2_XXS / IQ2_XXS / IQ2_XS | lean | IQ4_NL | 21,557 |
| IQ2_M | IQ2_S / IQ2_S / IQ3_XXS | lean | IQ4_NL | 23,853 |
| IQ3_XXS | IQ3_XXS / IQ3_XXS / IQ3_S | lean | IQ4_NL | 25,657 |
| IQ3_M | IQ3_S / IQ3_S / IQ4_XS | hi | IQ4_NL | 28,168 |
| IQ4_XS | IQ4_XS x3 | hi | IQ4_NL | 30,300 |
| Q4_K_M | Q4_K / Q4_K / Q5_K | hi | IQ4_NL | 32,596 |
| Q5_K_M | Q5_K / Q5_K / Q6_K | hi | Q5_0 | 39,056 |

Dense "hi": GDN in-proj (`attn_qkv_gate`) Q6_K, QSA attention q/k/v/o Q8_0, `ssm_out` Q8_0, hyper-connection tensors Q8_0,
shared expert Q8_0, head Q6_K. "lean": Q5_K / Q6_K / Q6_K / Q6_K / Q6_K / Q5_K. Always Q8_0: `ssm_beta_alpha`, MTP `eh_proj`,
PLE key/value, indexer. QSA kept highest because the dense-mixed work (6 Dec) found the QSA layers are the sensitive ones per byte.

## Calibration (own output)

`build_calib.py`: 1.56M tokens of the 5090's own generations of our uncensored model (`gen_5090.jsonl`: prose 561K, chat 482K,
code 361K, multilingual 160K; 30% with thinking), rendered with the chat template. 133K further tokens held out for KL (`own-holdout.txt`).
imatrix: `llama-imatrix -c 2048 --parse-special --nextn --process-output` on our BF16 GGUF, all 764 chunks, on a DGX Spark (`stage1.sh`).
Note: the older `imatrix-own.gguf` from the dense-mixed work has no expert data (11.8 MB), so it can't drive expert quants.

## Measuring (`eval.sh`)

KL / top-1 / PPL against our BF16 on (a) 16 x 2048 tokens of held-out own output and (b) wikitext-2, 32 x 512 (same set as the
other builds). Then GSM8K 200 + MMLU 400 (`quality.py`, greedy, thinking off) through llama-server.

## Log

### 10 Dec 2026: bigger context on small cards (5090 held to each card's memory)
Each run: wikitext prompt filled near the limit, 200-token answer; peak VRAM sampled every second (nvidia-smi).
- 16 GB @256K, `-cmoe --moe-cache-mib 3900`: peak 15,068 MiB; short 53 tok/s; 228K prompt read 1,491 tok/s, writing there 40 tok/s.
- 12 GB @128K, cache 3500: peak 10,852 MiB; short 54.5; 110K read 1,559, writing 35.
- 8 GB @64K, cache 1500: peak 6,914 MiB; short 35.2; 55K read 1,493, writing 31.
- 8 GB @128K, cache 300: peak 7,652 MiB; short 21; 110K read 1,462, writing 19 (too slow; 64K recommended).
- 8 GB @32K, cache 2800 rechecked with a 29K prompt: peak 7,274 MiB (no rise), short 49, writing at depth 44.
- Over budget: 16 GB@256K cache 6100 peaked 17,268 MiB; 12 GB@128K cache 4800 peaked 12,152 MiB. Filled prompts add 1-2 GB peak.

- 14:10 (8 Dec) ISTA-DASLab GSQ-RCO (gradient-searched per-tensor types, stock Qwen), their files with their Q8_0 n-gram table vs the
  original BF16, our usual tests (`stage7.sh`). KL own / wiki, top-1, GSM8K, MMLU:
  IQ3_XXS (15.5 GB + 21.8 table): 0.136/88.4%, 0.152/85.4%, 194, 288. IQ3_S (16.6 GB): 0.108/89.7%, 0.122/86.9%, 196, 289.
  Q2_K_XL (14.5 GB): 0.182/86.5%, 0.194/83.9%, 194, 286. For scale, Unsloth UD-IQ3_XXS (17.2 GB main) 0.094, UD-Q3_K_XL (19.4) 0.069,
  our IQ4_XS (20.3 GB main) 0.064. Their "100% recovery" is on thinking-on task scores, not KL; per GB Unsloth's 3-bit is a bit better.
  Their allocation applied to OUR model with our imatrix (`ista2mix.py`, IQ4_NL table): RCO-IQ3_XXS 0.181/86.3%, 0.190, 193, 281;
  RCO-IQ3_S 0.145/88.0%, 0.158, 193, 270 - worse than their own files (the search is tied to their weights and rounding), so not reusable.
  The 3-bit class doesn't help our small-card release anyway (experts go to RAM). Their MTP patch is a hash-checked byte patch for their files only.
- 13:40 (8 Dec) Project Maya v1.2.7 (`maya-qwen4moe`, built from source on the PC: cmake -DMAYA_ENABLE_CUDA=ON -DMAYA_QWEN4MOE_ONLY=ON,
  sm_120) loads our IQ4_XS as-is ("Qwen4, MTP block present"). On WSL2 it can't use its RAM expert tier: it pins at most 896 MiB on WSL2
  (`wsl_pin_cap`, q4_os.h:284, "the WSL GPU driver pins about 1 GB"), so at a 16 GB budget it put 5,921 experts in VRAM, 419 in RAM and
  3,900 "read from the drive when picked": 300 tokens in 20.4 s = 14.7 tok/s (llama.cpp on the same PC/budget: 54-75). Not a fair test of
  Maya; a fair one needs its native Windows build (Maya's Windows setup compiles it with VS 2022 + CUDA).
- 02:30 (8 Dec) Cruz (vcruz305) SAGE EXL3 4.65 bpw vs our EXL3 4.5 bpw, same harness: his exllamav3 fork 63dc3d4 (built on a DGX Spark
  in its own venv), `model_diff.py` copy `md_own.py` reading our text (all tokens scored), each pack vs its own BF16 (his vs
  Qwen/Qwen4-35B-A3B from HF, ours vs Ours-Heretic-BF16). KL(A,B) / top-1:
  own held-out 16x2048: Cruz 4.65 (BF16 n-gram table) 0.0342 / 93.9%; ours 4.5 (K=4 table) 0.0403 / 93.3%.
  wikitext 32x512: Cruz 0.0471 / 91.7%; ours 0.0532 / 91.65%.
  So his 0.029 is partly his test set; on ours he is ~15% lower KL at +0.15 bpw and a BF16 table. Our GGUF table test showed Q8 table = -4%,
  so most of the rest is bpw + his per-tensor sensitivity allocation. (llama.cpp's KL scores only the second half of each chunk, so the
  GGUF 0.064 is not directly comparable to these exllamav3 numbers.) Our padded K=4 pack loads fine in his newer fork.
- 02:30 Merged imatrix (first set + Cruz-style set): IQ4_XS-both 0.0642/92.3% own, 0.0676/89.9% wiki, 194/294. calib2 alone 0.0634/92.2%,
  0.0689/90.1%, 195/302. Neither beats the current file (0.0644/0.0655); keep the released imatrix.
- 00:30 (8 Dec) Drafting on small cards (Maya lead), 5090, IQ4_XS, 3 code + 3 prose prompts, 300 tokens, greedy. Card memory matched
  by giving the drafter's memory back from the expert cache (`scripts/dr.sh`, `spd3.py`). Code / prose tok/s:
  16 GB (~15.1 GB): no draft 67 / 75; DFlash2 Q8 72 / 72; MTP 64 / 69. (Over budget at 16.9-17.1 GB: DFlash2 93 / 83, MTP 86 / 80.)
  12 GB (~11 GB): no draft 65 / 66; DFlash2 54 / 57 (11.8 GB); MTP 52 / 55.
  8 GB: no draft (`-ncmoe 33`, 7.2 GB) 43 / 43; MTP (`-ncmoe 35`, 7.7 GB) 49 / 39; DFlash2 (`-ncmoe 36`, 8.6 GB, over) 45 / 35.
  Verdict: at equal card memory drafting does not pay on 8-16 GB cards; the drafter's memory is worth more as expert cache. Only helps code when
  the card has memory to spare. Keep the card's "optional, code only" note. Expert-cache preload (Maya hot profile): llama.cpp has no option;
  cold-vs-warm gap on our runs is ~5% for the first prompt only, so not worth a patch now.
- 23:45 n-gram table precision (IQ4_XS otherwise identical, `splice.py`): IQ4_NL (31.8 GB) 0.0644/92.4% own, 0.0655/90.2% wiki, 195/294;
  Q8_0 (42.0 GB) 0.0615/92.3%, 0.0628/90.3%, 193/290; BF16 (~52 GB) 0.0621/92.5%, 0.0654/90.2%, 196/290.
  Q8 is -4% KL (about 2 standard errors), BF16 no better than Q8 (matches Unsloth: Q8 -6%, BF16 = Q8). Not worth +10 GB of file
  and PC RAM/SSD for the small-card release; keep IQ4_NL.
- 23:00 Unsloth same-test (`ucompare.sh`): their UD quants vs the original BF16 (their BF16 GGUF), our held-out text + wikitext + GSM8K/MMLU, same llama.cpp.
  UD-IQ4_XS 32.0 GB: 0.0626/92.57% own, 0.0665/90.31% wiki, GSM8K 194, MMLU 292 (ours IQ4_XS 0.0644/92.4%, 0.0655/90.2%, 195, 294: level).
  UD-Q3_K_XL 30.9 GB: 0.0686/91.54%, 0.0713/89.46%, 196, 284. UD-IQ3_XXS 28.7 GB: 0.0936/90.23%, 0.0961/88.32%, 197, 286
  (their 3-bit mixes beat ours: our IQ3_XXS 26.9 GB 0.155, IQ3_M 29.5 GB 0.098).
- 23:00 Cruz-style calibration set (`gen_calib2.py`, `calib/own-calib2.txt.gz`): 879 two-turn chats written by our model on the 5090
  (408 multilingual, 374 chat, 59 prose, 38 code; 223 with thinking), 1.24M output tokens; turn 2 is a follow-up in the same language.
  Queued on a DGX Spark (`stage6.sh`): imatrix on it alone and merged with the first set, IQ4_XS from each, usual eval.
  n-gram table precision: IQ4_XS with the table spliced in at Q8_0 (42.0 GB) and BF16 (`splice.py`), eval queued (`pleq.sh`).
- 21:40 MoE GPU cache (`--moe-cache-mib`, in our 6 Dec llama.cpp) on the 5090, IQ4_XS, card memory = nvidia-smi total (about 1.4 GiB above
  llama.cpp's buffer report; the old 16 GB layout `-ncmoe 17` @128K really used 16.2 GiB, too much for a 16 GB card). Decode on fresh prompts / prompt reading (6.7K tokens):
  16 GB (~14.8 GiB): `-ncmoe 21` 54 / 1,778; `-cmoe --moe-cache-mib 7900` 73-76 / 1,160; `-ncmoe 25 + cache 1700` 64 / 1,610.
  12 GB (~10.9 GiB): `-ncmoe 26` 50 / 1,753; `-cmoe + cache 5700` 67 / 1,143; `-ncmoe 33 + cache 2800` 60 / 1,304.
  8 GB (~7.1 GiB): `-ncmoe 33` 43 / 1,501; `-cmoe + cache 2800` 47 / 1,044; `-ncmoe 37 + cache 1400` 38.
  `--moe-cache-cpu-share 0.3` was slower (42 vs 58 at 8 GB). Cache halves prompt reading; `-cmoe` needs ~18 GB RAM for experts, so 32 GB PC.
  Scripts: scripts/mc.sh, spd2.py, pp.py.
- 15:25 RELEASE CHOICE: one file, IQ4_XS (31.8 GB), for 8 / 12 / 16 GB cards with `-ncmoe` 33 / 26 / 17. Uploading privately to
  BlackwellBoy/Qwen4-35B-A3B-BE-GGUF with the imatrix and card (`hf-README.md` in qwen4-be-gguf). Device memory with `-ub 2048`, q8 KV
  (llama.cpp buffer report, + ~0.3 GB CUDA runtime): ncmoe 17 @128K 14,777 MiB, @256K 17,632; ncmoe 26 @64K 9,678, @128K 11,105;
  ncmoe 33 @32K 6,108, @64K 6,822.
- 15:16 Per-layer precision: IQ4_XS-B (experts of layers 0, 1, 38, 39 at Q5_K, +0.5 GB) KL 0.0620/92.5% own, 0.0649/90.6% wiki (IQ4_XS
  0.0644/92.4%, 0.0655/90.2%): -4% KL, about at the noise edge; not worth a second file. llama-quantize `--target-size` at the same size
  (imatrix-driven per-tensor choice, dense/PLE locked) is WORSE: 0.0711/91.9%, 0.0765/89.7% (it drops some expert tensors to IQ3_S).
  n-gram table at Q2_0 (saves 5 GB): 0.1264/89.7%, 0.1646/86.0% - doubles KL, rejected; keep IQ4_NL.
  Also: IQ3_M 0.098/90.5% (29.5 GB), Q5_K_M 0.036/94.2% (41.0 GB), IQ2_XXS 0.397/80.0% (22.6 GB).
- 13:40 Recipe repo: github.com/Blackwellboy/qwen4-be-gguf (scripts, mixes, this log). Queued on a DGX Spark: per-layer expert precision
  (`IQ4_XS-B`: layers 0, 1, 38, 39 experts at Q5_K) and llama-quantize `--target-size` at the same size (imatrix-driven per-tensor choice), both vs IQ4_XS.
  GGUF can't vary precision per expert inside one tensor, so per-layer is the finest split llama.cpp allows. Basalt partial residency vs llama.cpp
  offload not tested: small-card users run llama.cpp/LM Studio on Windows; Basalt has no Windows build. JMNI-Labs' "PLE in host RAM" is what llama.cpp
  already does (`per_layer_token_embd` is a CPU input tensor); their 639K KV in 7 GiB = 11.2 KB/token vs ours 13.3 KB/token at q8 (10 QSA layers + indexer K).
- 03:30 imatrix running on a DGX Spark, 5.5 s per 2048-token chunk once nothing else uses the CPU (a parallel Q8_0 quantize on the
  same box pushed it into swap: kswapd at 100%, 13 s/chunk). Don't run llama-quantize next to a BF16 imatrix on a 128 GB Spark.
- 03:11 DFlash2 drafter converted to GGUF (Q8_0, 431 MB). Upstream converter bug: `DFlash2DraftModel` calls the qwen4exp
  `set_vocab`, which uses zero-arg `super()` on the wrong class (TypeError). Local fix in `conversion/qwen.py`: run it with
  `self.__class__` temporarily set to the target class.
- 03:09 BF16 GGUF converted (112.8 GB). Needs transformers 5.x (4.57 fails on `TokenizersBackend`).
