# Handoff for Aaron's agent

Written 9 Dec 2026, 10:47pm AEDT, when Aaron's Claude usage ran out. The master handoff (private) lives in
Blackwellboy/qwen4-dense-weight-quant, branch `findings`, HANDOFF.md. Read it first if you have access.

## What this repo is
Public small-card GGUF recipe (llama.cpp): one IQ4_XS file (31.8 GB) with MoE-cache offload settings for 8 / 12 / 16 GB cards plus 32 GB PC RAM. Matches Unsloth UD-IQ4_XS on the same test (KL 0.064 vs 0.063); 75/67/47 tok/s at 16/12/8 GB.

## Current state
- main `060832a` (9 Dec): prepared for public (setup table, generic paths).
- **The HF model BlackwellBoy/Qwen4-35B-A3B-BE-GGUF is still private** until Aaron says "make it public".
- The uncensoring edit may switch from our Heretic s6t149 edit to Spellbreaker's (benthecarman, MIT): it passed the MMLU gate, but **nothing is published until a DeepSWE coding check of it holds up** (running overnight 9-10 Dec). If it lands, this repo's packs, credits and numbers get updated.

## Open PRs
None.

## What's running
Nothing.

## Next steps
1. Wait for Aaron's "make it public" before flipping the HF repo.
2. If the Spellbreaker switch lands: rebuild the imatrix from the new model's own answers and requantize all sizes (3-5 h).
3. Lead: ISTA-DASLab GSQ-RCO GGUF and the refreshed GGUF MTP head to test against ours. Aaron dropped 24 GB; sizes are 8/12/16 GB only.

## Rules
- Nothing new goes public (repo changes, Hugging Face uploads, posts) without the owner's explicit yes.
- Quote measured numbers only, and say how they were measured. No refusal figures on public cards.
- No weights, secrets, private hostnames, IPs or home paths in this repo.
- Measure every change the same way: KL / top-1 against our own BF16, and one-user tok/s on held-out prompts (2+ rounds).
- Hardware: stop any job if a Spark goes over 88 °C; keep the 2,000 MHz clock cap until cooling is fixed.
