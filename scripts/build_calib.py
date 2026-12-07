# Own-output calibration + held-out text for the GGUF imatrix, from the 5090's generations of our uncensored model.
import json, random, sys
from transformers import AutoTokenizer
tok = AutoTokenizer.from_pretrained('/mnt/wsl/models-store/qwen4-exl3/models/Ours-Heretic-BF16')
recs = [json.loads(l) for l in open('/home/lagzilla/drafter-ft2-5090/gen_5090.jsonl')]
recs = [r for r in recs if r.get('out_text') and r.get('finish') in ('stop', 'length', None)]
random.seed(149); random.shuffle(recs)
target = {'prose': 560_000, 'chat': 480_000, 'code': 360_000, 'multi': 160_000}   # calib tokens per category (~1.56M)
hold_target = {k: v // 12 for k, v in target.items()}                            # ~130k held-out tokens
got = {k: 0 for k in target}; hgot = {k: 0 for k in target}
calib, hold = [], []
for r in recs:
    c = r['cat']
    if c not in target: continue
    txt = tok.decode(r['prompt_ids']) + r['out_text'] + '<|im_end|>\n'
    n = len(r['prompt_ids']) + r.get('n', 0)
    if hgot[c] < hold_target[c]: hold.append(txt); hgot[c] += n
    elif got[c] < target[c]: calib.append(txt); got[c] += n
open('/mnt/wsl/models-store/qwen4-gguf/calib/own-calib.txt', 'w').write(''.join(calib))
open('/mnt/wsl/models-store/qwen4-gguf/calib/own-holdout.txt', 'w').write(''.join(hold))
print('calib', got, sum(got.values()), len(calib)); print('hold', hgot, sum(hgot.values()), len(hold))
print('think share', sum(1 for r in recs if r.get('think'))/len(recs))
