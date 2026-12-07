import json,glob,os,re
for f in sorted(glob.glob(os.path.expanduser('~/qgguf/qa/out-*.jsonl'))):
    seen={}
    for l in open(f):
        r=json.loads(l); seen.setdefault(r['id'],r)
    m=[r for r in seen.values() if r['kind']=='maths']; k=[r for r in seen.values() if r['kind']=='knowledge']
    n=os.path.basename(f)[4:-6]
    def kl(t):
        p=os.path.expanduser(f'~/qgguf/kl/{n}-{t}.log')
        try:
            s=open(p).read(); a=re.findall(r'Mean +KLD: +([\d.]+)',s); b=re.findall(r'Same top p: +([\d.]+)',s); return f"{float(a[-1]):.4f}/{float(b[-1]):.1f}%"
        except Exception: return '-'
    print(f"{n:14s} GSM8K {sum(r['ok'] for r in m)}/{len(m)}  MMLU {sum(r['ok'] for r in k)}/{len(k)}  KL/top1 own {kl('own')}  wiki {kl('wiki')}")
