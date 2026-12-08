# ista2mix.py ALLOC OUT [TABLE_TYPE]: ISTA RCO per-tensor allocation -> llama-quantize --tensor-type-file (exact names), for OUR model.
import sys,re
alloc,out=sys.argv[1],sys.argv[2]; table=sys.argv[3] if len(sys.argv)>3 else "iq4_nl"
L=["per_layer_token_embd\\.weight="+table]
for l in open(alloc):
    if l.startswith("#") or ":" not in l: continue
    n,t=[x.strip() for x in l.split(":",1)]
    if t=="F32": continue
    L.append("^"+re.escape(n)+"$="+t.lower())
open(out,"w").write("\n".join(L)+"\n"); print(out,len(L))
