---
license: apache-2.0
base_model: Qwen/Qwen4-35B-A3B
tags:
- qwen4
- uncensored
- heretic
- gguf
- llama.cpp
- imatrix
pipeline_tag: text-generation
---

<p align="center"><img src="assets/banner-8-16gb.png" alt="Qwen4-35B-A3B Blackwell Edition GGUF for 8-16 GB cards" width="100%"></p>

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


<p align="center"><b>Have a 32 GB card?</b> <a href="https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE">Qwen4-35B-A3B-BE</a> · <b>On a DGX Spark?</b> <a href="https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-Spark">Qwen4-35B-A3B-BE-Spark</a></p>

---

The uncensored Qwen4-35B-A3B "Blackwell Edition" as one GGUF for **8, 12 and 16 GB graphics cards**.

**You don't need a 32 GB card for a 35B model.** Only 3B of its 35B parameters work on each token. So your card holds the parts
that run on every token (attention, the context, and as many experts as fit), a little PC RAM holds the rest of the experts, and the
model's 11 GB n-gram table is read straight from your SSD. You keep a proper 4-bit model and long context instead of squeezing a
2-bit file onto the card.

| Your card | PC RAM | Fastest setting | Longest context |
|---|---|---:|---:|
| **16 GB** | 32 GB | **75 tok/s** at 128K | **256K** at 53 tok/s |
| **12 GB** | 32 GB | **67 tok/s** at 64K | **128K** at 55 tok/s |
| **8 GB** | 32 GB | **47 tok/s** at 32K | **64K** at 35 tok/s |

Only 16 GB of PC RAM? A 16 GB card still writes at 54 tok/s and a 12 GB card at 50 tok/s. Quality matches Unsloth's 4-bit on the
same tests (KL 0.064 vs 0.063, GSM8K 195 vs 194, MMLU 294 vs 292; full table below).

All speeds measured on one PC: an RTX 5090 held to each card's memory, Ryzen 7 9800X3D, DDR5, one user.

One file, one command; only two numbers change with your card and RAM (see below).

## At a glance

| | Details |
|---|---|
| **Base** | [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B): 35B parameters, 3B active per token |
| **File** | `Qwen4-35B-A3B-BE-IQ4_XS.gguf`, 31.8 GB |
| **Format** | GGUF, experts IQ4_XS; attention, shared expert and DeltaNet layers kept at 6-8 bits; importance data from the model's own answers |
| **Context** | up to **256K on a 16 GB card, 128K on 12 GB, 64K on 8 GB** (measured with the prompt filled) |
| **Engine** | [llama.cpp](https://github.com/ggml-org/llama.cpp), a build from 6 Dec 2026 or newer; OpenAI-compatible API |

## Pick your setup

With 32 GB of PC RAM, put all experts in RAM (`-cmoe`) and give the card's spare memory to llama.cpp's expert cache
(`--moe-cache-mib`), which keeps the most used experts on the card. With 16 GB of PC RAM, keep some experts on the card (`-ncmoe`).

| Your card | PC RAM | Flags | Context | Card memory used | PC RAM the model uses | Writing speed | Prompt reading |
|---|---|---|---:|---:|---:|---:|---:|
| **16 GB** | 32 GB | `-cmoe --moe-cache-mib 7900` | 131,072 | 14.9 GiB | 16.7 GiB | **73-76 tok/s** | 1,160 tok/s |
| 16 GB | 16 GB | `-ncmoe 21` | 131,072 | 14.7 GiB | 8.8 GiB | 54 tok/s | 1,780 tok/s |
| **12 GB** | 32 GB | `-cmoe --moe-cache-mib 5700` | 65,536 | 10.9 GiB | 16.7 GiB | **67 tok/s** | 1,140 tok/s |
| 12 GB | 16 GB | `-ncmoe 26` | 65,536 | 10.7 GiB | 10.8 GiB | 50 tok/s | 1,750 tok/s |
| **8 GB** | 32 GB | `-cmoe --moe-cache-mib 2800` | 32,768 | 7.1 GiB | 16.7 GiB | **47 tok/s** | 1,040 tok/s |
| 8 GB | 32 GB | `-ncmoe 33` | 32,768 | 7.0 GiB | 13.5 GiB | 43 tok/s | 1,500 tok/s |

The context column is the recommended size for each card: it is what fits next to the model at that card memory (the context cache
takes 13.3 KB per token at q8, so 32K = 0.4 GiB, 64K = 0.85 GiB, 128K = 1.7 GiB). "PC RAM the model uses" is the experts the
layout keeps in RAM (exactly 408 MiB per layer from the file) plus the 0.4 GiB token table; leave a few GB more for Windows or Linux.

The cache trades prompt reading for writing speed: pick the `-ncmoe` line if you mostly paste long documents.
If your card also drives your monitors, lower `--moe-cache-mib` by 500-1000 or raise `-ncmoe` by 1-2.

### Want more context?

Shrink the expert cache and the freed card memory holds a much longer context. Measured the same way, but with each prompt filled
close to the limit (a filled prompt raises peak card memory by 1-2 GB, so the cache is smaller than in the table above).
PC RAM the model uses is 16.7 GiB on all of these.

| Your card | PC RAM | Flags | Context | Card memory (peak, prompt filled) | Writing, short chat | Writing deep in the context | Reading a long prompt |
|---|---|---|---:|---:|---:|---:|---:|
| **16 GB** | 32 GB | `-cmoe --moe-cache-mib 3900` | **262,144** | 14.7 GiB | 53 tok/s | 40 tok/s at 228K | 1,490 tok/s |
| **12 GB** | 32 GB | `-cmoe --moe-cache-mib 3500` | **131,072** | 10.6 GiB | 55 tok/s | 35 tok/s at 110K | 1,560 tok/s |
| **8 GB** | 32 GB | `-cmoe --moe-cache-mib 1500` | **65,536** | 6.8 GiB | 35 tok/s | 31 tok/s at 55K | 1,490 tok/s |
| 8 GB | 32 GB | `-cmoe --moe-cache-mib 300` | 131,072 | 7.5 GiB | 21 tok/s | 19 tok/s at 110K | 1,460 tok/s |

The 8 GB card at 128K works but is slow; 64K is the sweet spot there.

<details>
<summary>How we measured</summary>

- Speed: an RTX 5090 running each layout at the card memory shown (all in-use memory per `nvidia-smi`, CUDA runtime included), Ryzen 7 9800X3D, DDR5, `-t 6`, one user, 300-token answers to fresh prompts, thinking off; prompt reading on a 6,700-token prompt (long-context table: a wikitext prompt filled near the limit, then a 200-token answer).
  A slower card or CPU will be somewhat lower; most of the time goes to the experts on the CPU, so RAM speed matters most.
- RAM: on the `-ncmoe 26` layout the model kept 39-49 tok/s with its RAM capped at 10-14 GB. The 11 GB n-gram table in the file is
  read from disk as needed and is not counted above, so **keep the file on an SSD**; spare RAM caches it and helps a little.
- Card memory: everything the process uses on the card per `nvidia-smi`, about 1.4 GiB more than llama.cpp's own buffer report.

</details>

## Quick start

```sh
# 1. Download (31.8 GB)
hf download BlackwellBoy/Qwen4-35B-A3B-BE-GGUF Qwen4-35B-A3B-BE-IQ4_XS.gguf --local-dir models

# 2. Serve an OpenAI-compatible API at http://127.0.0.1:8080/v1  (12 GB card + 32 GB RAM shown; see the table for yours)
llama-server -m models/Qwen4-35B-A3B-BE-IQ4_XS.gguf --jinja \
  -ngl 99 -cmoe --moe-cache-mib 5700 -c 65536 -fa on -ctk q8_0 -ctv q8_0 \
  -ub 2048 -b 2048 -t 6 --host 127.0.0.1 --port 8080
```

- `-t`: your CPU's physical core count or a little below (6 was fastest on an 8-core 9800X3D; using every thread was slower).
- `-ub 2048 -b 2048`: reads long prompts about 2.5x faster when experts sit in RAM.
- Drafting (`--spec-type draft-mtp`) is not worth it on these cards: at the same card memory the expert cache is faster. It only helps code when your card has memory to spare.

## Quality

Against our own full-precision (BF16) model: KL divergence and same-top-token rate on held-out text the model wrote itself,
plus GSM8K maths and MMLU knowledge (greedy, thinking off, same llama.cpp build for all).

| Build | Size | KL vs BF16 | Same top token | GSM8K, of 200 | MMLU, of 400 |
|---|---:|---:|---:|---:|---:|
| Q8_0 (reference, not uploaded) | 60.0 GB | 0.027 | 94.9% | 195 | 287 |
| **IQ4_XS (this file)** | 31.8 GB | **0.064** | **92.4%** | **195** | **294** |
| IQ3_XXS (not uploaded) | 26.9 GB | 0.155 | 88.1% | 195 | 259 |
| IQ2_M (not uploaded) | 25.0 GB | 0.232 | 84.6% | 195 | 268 |

The 3-bit and 2-bit builds lose 2.5-4x more and don't save card memory you need once experts can sit in RAM, so only IQ4_XS is
offered. MMLU on 400 questions moves by about ±9 from run to run.

### Why 4-bit with RAM offload instead of a smaller file

The usual advice for a 16 GB card is a 2- or 3-bit file that fits in card memory. With this model that trade is poor: the experts
can sit in PC RAM at 43-76 tok/s, and our 3-bit and 2-bit builds lost 2.5-4x more against full precision (table above) while still
not fitting on an 8 or 12 GB card without offload anyway.

### Compared with Unsloth's and ISTA's GGUFs

Unsloth's [Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF) and ISTA-DASLab's GSQ-RCO GGUFs quantize the original Qwen model. We ran their
files through exactly the same tests as ours, each against its own full-precision model (theirs against the original BF16, ours against
our BF16), same text, same llama.cpp build:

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

## How it was made

1. **Uncensored** with [Heretic](https://github.com/p-e-w/heretic) 2.1.0 (ARA), starting from [davetha's published trials](https://huggingface.co/davetha/Qwen4-35B-A3B-Heretic).
2. **Importance data from the model's own answers:** 1.56M tokens of chat, prose, code and multilingual answers written by this
   uncensored model (30% with thinking), run through `llama-imatrix` on the BF16 model, experts and MTP layer included.
   The file is included: `Qwen4-35B-A3B-BE.imatrix.gguf`.
3. **Mixed precision:** routed experts IQ4_XS; full-attention layers Q8_0, DeltaNet input projections Q6_K, shared expert and
   hyper-connection weights Q8_0, output head Q6_K, n-gram table IQ4_NL (a 2-bit table saved 5 GB but doubled the KL, so it stays 4-bit).

## Credits

[Qwen](https://huggingface.co/Qwen) for the model · [p-e-w](https://github.com/p-e-w/heretic) for Heretic ·
[davetha](https://huggingface.co/davetha) for the published trials · [ggml-org](https://github.com/ggml-org/llama.cpp) and the llama.cpp contributors for the engine and quantizers.

<sub>Blackwell Edition is BlackwellBoy's own build name, not an NVIDIA or Qwen release.</sub>
