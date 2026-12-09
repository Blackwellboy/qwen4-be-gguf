<p align="center"><img src="assets/banner-8-16gb.png" alt="Qwen4-35B-A3B Blackwell Edition GGUF for 8-16 GB cards" width="100%"></p>

# Qwen4-35B-A3B BE: small-card GGUF recipe

Model files: [BlackwellBoy/Qwen4-35B-A3B-BE-GGUF](https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF).

## Quick start: install and run in one step

> **Windows 10/11:** download **[install.bat](https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.bat?download=true)** and double-click it.
> (Windows may warn about a downloaded file: click "More info", then "Run anyway".)
>
> **Linux or WSL2:** paste this in a terminal:
> ```bash
> curl -fsSL https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.sh | bash
> ```
> **Windows, from PowerShell instead of the .bat:**
> ```powershell
> powershell -ExecutionPolicy Bypass -c "irm https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.ps1 | iex"
> ```

**What you need:**
1. An NVIDIA card with **8 GB or more** and a recent driver (**570 or newer**; on WSL2 the Windows driver is all you need).
2. **32 GB of PC RAM** (16 GB also works with a 12 or 16 GB card, a bit slower; see the table below).
3. **35 GB free on an SSD** (the model reads part of itself from disk while it runs, so a hard drive will be slow).
4. Nothing else: the installer brings its own llama.cpp and CUDA runtime.

**What the installer does:** it reads your card's memory and your RAM, then downloads a tested llama.cpp build and the model
(31.8 GB, and it resumes if the download stops) into a `qwen4-be` folder in your home folder. It picks the measured setting for your
card from the tables below, starts the model, and opens a chat page at http://127.0.0.1:8080 (an OpenAI-compatible API is at
`http://127.0.0.1:8080/v1`). On Windows it also adds a **"Qwen4 BE" desktop shortcut** to start it next time; on Linux run
`~/qwen4-be/start.sh`. For the longest context instead of the fastest speed, run it with `QWEN_MODE=long` (Linux:
`curl -fsSL https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.sh | QWEN_MODE=long bash`; Windows: `set QWEN_MODE=long` before running install.bat).

> [!WARNING]
> **LM Studio, Ollama and Hugging Face's "Use this model" buttons will skip our settings.** They load the model without the
> expert-offload settings measured here, so expect it to be much slower than the numbers on this page, or not to fit on your card
> at all. To get these speeds, use the installer above or the `llama-server` commands in the tables below.


> **Taking over this project?** See [HANDOFF.md](HANDOFF.md) ("Handoff for Aaron's agent").


How the llama.cpp GGUF builds of our uncensored Qwen4-35B-A3B (Heretic s6t149, "Blackwell Edition") for 8 / 12 / 16 GB cards were made
and measured. The model: [BlackwellBoy/Qwen4-35B-A3B-BE-GGUF](https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF) (its card is
[hf-README.md](hf-README.md)). Findings and the full running log: [FINDINGS.md](FINDINGS.md).

## Which setup for your card

One file (`Qwen4-35B-A3B-BE-IQ4_XS.gguf`, 31.8 GB). Measured on an RTX 5090 held to each card's memory, Ryzen 7 9800X3D, DDR5:

| Your card | PC RAM | Flags | Context | Card memory used | PC RAM the model uses | Writing speed | Prompt reading |
|---|---|---|---:|---:|---:|---:|---:|
| 16 GB | 32 GB | `-cmoe --moe-cache-mib 7900` | 131,072 | 14.9 GiB | 16.7 GiB | 73-76 tok/s | 1,160 tok/s |
| 16 GB | 16 GB | `-ncmoe 21` | 131,072 | 14.7 GiB | 8.8 GiB | 54 tok/s | 1,780 tok/s |
| 12 GB | 32 GB | `-cmoe --moe-cache-mib 5700` | 65,536 | 10.9 GiB | 16.7 GiB | 67 tok/s | 1,140 tok/s |
| 12 GB | 16 GB | `-ncmoe 26` | 65,536 | 10.7 GiB | 10.8 GiB | 50 tok/s | 1,750 tok/s |
| 8 GB | 32 GB | `-cmoe --moe-cache-mib 2800` | 32,768 | 7.1 GiB | 16.7 GiB | 47 tok/s | 1,040 tok/s |
| 8 GB | 32 GB | `-ncmoe 33` | 32,768 | 7.0 GiB | 13.5 GiB | 43 tok/s | 1,500 tok/s |

Common flags: `--jinja -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 2048 -t <physical cores>`. Keep the file on an SSD: its 11 GB
n-gram table is read from disk as needed and is not counted in the RAM column.

**More context:** shrink the expert cache. Measured with the prompt filled close to the limit:

| Your card | PC RAM | Flags | Context | Card memory (peak, prompt filled) | Writing, short chat | Writing deep in the context | Reading a long prompt |
|---|---|---|---:|---:|---:|---:|---:|
| **16 GB** | 32 GB | `-cmoe --moe-cache-mib 3900` | **262,144** | 14.7 GiB | 53 tok/s | 40 tok/s at 228K | 1,490 tok/s |
| **12 GB** | 32 GB | `-cmoe --moe-cache-mib 3500` | **131,072** | 10.6 GiB | 55 tok/s | 35 tok/s at 110K | 1,560 tok/s |
| **8 GB** | 32 GB | `-cmoe --moe-cache-mib 1500` | **65,536** | 6.8 GiB | 35 tok/s | 31 tok/s at 55K | 1,490 tok/s |
| 8 GB | 32 GB | `-cmoe --moe-cache-mib 300` | 131,072 | 7.5 GiB | 21 tok/s | 19 tok/s at 110K | 1,460 tok/s |

128K on an 8 GB card works but is slow; 64K is the sweet spot there. A filled prompt raises peak card memory by 1-2 GB, which is why
these caches are smaller than in the fast table. PC RAM the model uses is 16.7 GiB on all of these.

## Quality (same tests for every file)

Each file against its own full-precision BF16 model, same text, same llama.cpp build, greedy, thinking off.

| File | Size | KL, held-out chat text | KL, wikitext | Same top token | GSM8K, of 200 | MMLU, of 400 |
|---|---:|---:|---:|---:|---:|---:|
| **This file, IQ4_XS** | 31.8 GB | **0.064** | **0.066** | 92.4% | 195 | 294 |
| Unsloth UD-IQ4_XS | 32.0 GB | 0.063 | 0.066 | 92.6% | 194 | 292 |
| Unsloth UD-Q3_K_XL | 30.9 GB | 0.069 | 0.071 | 91.5% | 196 | 284 |
| Unsloth UD-IQ3_XXS | 28.7 GB | 0.094 | 0.096 | 90.2% | 197 | 286 |
| ISTA-DASLab GSQ-RCO IQ3_S | 16.6 GB + 21.8 GB table | 0.108 | 0.122 | 89.7% | 196 | 289 |
| ISTA-DASLab GSQ-RCO IQ3_XXS | 15.5 GB + 21.8 GB table | 0.136 | 0.152 | 88.4% | 194 | 288 |

At the same size the two IQ4_XS files are level (the differences are inside the error bars). With experts in PC RAM, the smaller
3-bit files don't buy you anything on these cards, so 4-bit is the one to run. ISTA's files ship their n-gram table separately at Q8_0;
their "100% recovery" claim is on thinking-on task scores, not KL. MMLU on 400 questions moves by about ±9 from run to run.

Full detail and the other comparisons (Cruz EXL3, drafting, n-gram table precision) are in [FINDINGS.md](FINDINGS.md).

## Steps

1. **llama.cpp** master `845648f8a`, CUDA build. Local converter fix for the DFlash2 drafter (see FINDINGS.md, 03:11).
2. **BF16 GGUF:** `convert_hf_to_gguf.py <Ours-Heretic-BF16> --outtype bf16` with transformers 5.x.
3. **Calibration on our own output:** `scripts/build_calib.py` -> 1.56M tokens of the model's own answers (chat template, 30% thinking) + 133K held out.
4. **imatrix:** `scripts/stage1.sh` (`llama-imatrix -c 2048 --parse-special --nextn --process-output`, 764 chunks, ~74 min on one GB10).
5. **Mixes:** `scripts/mkmix.py` writes `mixes/*.txt` (first regex wins). Attention (QSA) Q8_0, GDN in-proj Q6_K, shared expert Q8_0, hyper-connection
   tensors Q8_0, head Q6_K; routed experts set the size. Quantize with `--imatrix ... --exclude-weights ple_conv1d --tensor-type-file mixes/X.txt BF16 OUT Q4_K_M`.
6. **Measure:** `scripts/eval.sh NAME` (KL/top-1 vs BF16 on own held-out text and wikitext, then GSM8K 200 + MMLU 400), `scripts/score.py` to tabulate,
   `scripts/spd.py` / `mc.sh` for speed through llama-server. Comparisons (Unsloth, ISTA GSQ-RCO, Cruz EXL3): `ucompare.sh`, `stage7.sh`, `runkl.sh`.

Big files (BF16 GGUF ~113 GB, quants, KL base logits) need a few hundred GB of local disk.
