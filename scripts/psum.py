import sys,re,collections
sys.path.insert(0,'/home/lagzilla/qwen4-gguf/llama.cpp/gguf-py')
from gguf import GGUFReader
r=GGUFReader(sys.argv[1]); g=collections.Counter(); shapes={}
for t in r.tensors:
    n=re.sub(r'blk\.\d+\.','blk.N.',t.name); g[n]+=int(t.n_elements); shapes[n]=list(t.shape)
for n,c in sorted(g.items(),key=lambda x:-x[1]): print(f"{c/1e9:8.4f}B {n} {shapes[n]}")
print('total',sum(g.values())/1e9)
