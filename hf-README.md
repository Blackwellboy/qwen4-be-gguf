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

<p align="center"><img src="assets/banner.png" alt="Qwen4-35B-A3B Blackwell Edition GGUF" width="100%"></p>

<p align="center"><b>Have a 32 GB card?</b> <a href="https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE">Qwen4-35B-A3B-BE</a> · <b>On a DGX Spark?</b> <a href="https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-Spark">Qwen4-35B-A3B-BE-Spark</a></p>

---

The uncensored Qwen4-35B-A3B "Blackwell Edition" as one GGUF for **8, 12 and 16 GB graphics cards**. Only 3B of its 35B parameters
work on each token, so the card holds the attention layers, the context and as many experts as fit, and the rest of the experts
run from PC RAM at usable speed.

## At a glance

| | Details |
|---|---|
| **Base** | [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B): 35B parameters, 3B active per token |
| **File** | `Qwen4-35B-A3B-BE-IQ4_XS.gguf`, 31.8 GB |
| **Format** | GGUF, experts IQ4_XS; attention, shared expert and DeltaNet layers kept at 6-8 bits; importance data from the model's own answers |
| **Context** | up to 128K on a 12-16 GB card (the context is cheap: 128K takes 1.7 GB) |
| **Engine** | [llama.cpp](https://github.com/ggml-org/llama.cpp), a build from 6 Dec 2026 or newer; OpenAI-compatible API |

## Pick your setup

| Your card | PC RAM | `-ncmoe` | Context | Card memory used | Speed, one user |
|---|---|---:|---:|---:|---:|
| **16 GB** | 16 GB or more | 17 | 131,072 | 14.4 GiB | **66 tok/s** (57 after 32K tokens) |
| **12 GB** | 16 GB or more | 26 | 65,536 | 9.5 GiB | **44-52 tok/s** (42 after 32K tokens) |
| **8 GB** | 32 GB | 33 | 32,768 | 6.0 GiB | **40 tok/s** (27 after 32K tokens) |

`-ncmoe N` keeps the experts of the first N layers in PC RAM. If your card also drives your monitors and runs short of memory,
add 1-2 to N. A 12 GB card that drives no display can use `-c 131072` (10.8 GiB).

Reading your prompt runs at about 2,500 tok/s with the batch settings below.

<details>
<summary>How we measured</summary>

- Speed: an RTX 5090 limited to each layout's card memory, Ryzen 7 9800X3D, DDR5, `-t 6`, one user, 300-token answers, thinking off.
  A slower card or CPU will be somewhat lower; most of the time goes to the experts on the CPU, so RAM speed matters most.
- RAM: on the 12 GB layout the model kept 39-49 tok/s with its RAM capped at 10-14 GB. The 11 GB n-gram table in the file is read
  from disk as needed, so **keep the file on an SSD**. You need roughly the CPU-side experts (0.4 GB per layer in `-ncmoe`) plus 2 GB.
- Card memory: llama.cpp's own buffer report with `-ub 2048` and q8 context cache, plus about 0.3 GB for the CUDA runtime.

</details>

## Quick start

```sh
# 1. Download (31.8 GB)
hf download BlackwellBoy/Qwen4-35B-A3B-BE-GGUF Qwen4-35B-A3B-BE-IQ4_XS.gguf --local-dir models

# 2. Serve an OpenAI-compatible API at http://127.0.0.1:8080/v1  (12 GB card shown; see the table for yours)
llama-server -m models/Qwen4-35B-A3B-BE-IQ4_XS.gguf --jinja \
  -ngl 99 -ncmoe 26 -c 65536 -fa on -ctk q8_0 -ctv q8_0 \
  -ub 2048 -b 2048 -t 6 --host 127.0.0.1 --port 8080
```

- `-t`: your CPU's physical core count or a little below (6 was fastest on an 8-core 9800X3D; using every thread was slower).
- `-ub 2048 -b 2048`: reads long prompts about 2.5x faster when experts sit in RAM.
- Optional: `--spec-type draft-mtp` uses the model's built-in drafter. It sped code up by about a third but prose not at all.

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
