# gen_calib2.py OUT CONC : Cruz-style calibration set from OUR model (qwengine on the 5090): two-turn chats,
# multilingual-heavy, many topics. Turn 1 = unused prompts2 chat/multi prompt; turn 2 = a follow-up; both answered by our model.
import json,sys,random,time,urllib.request,threading,os,re
from concurrent.futures import ThreadPoolExecutor
out,conc=sys.argv[1],int(sys.argv[2]); R=random.Random(7)
SRC='/home/lagzilla/drafter-ft2-5090/'
used=set(json.loads(l)['i'] for l in open(SRC+'gen_5090.jsonl'))
ps=[json.loads(l) for l in open(SRC+'prompts2.jsonl')]; ps=[p for p in ps if p['i'] not in used]
pick=lambda cat,multi,n:R.sample([p for p in ps if p['cat']==cat and (p['turns']>1)==multi],n)
sel=pick('multi',False,420)+pick('chat',False,220)+pick('chat',True,160)+pick('prose',False,60)+pick('code',False,40)
R.shuffle(sel)
FU=["Can you go deeper on the most important point? Keep answering in the same language as before.",
"Give me a concrete example of that, in the same language you used.",
"What are the common mistakes or misconceptions here? Answer in the same language.",
"Summarise that in a few bullet points, then add one thing you left out. Same language, please.",
"Explain it again as if I were 12 years old, in the same language.",
"What would someone who disagrees say? Reply in the same language.",
"Turn that into a short step-by-step plan. Keep the same language.",
"Thanks. Now write a short follow-up question I should ask next and answer it yourself, same language."]
done=set()
if os.path.exists(out): done={json.loads(l)['i'] for l in open(out)}
lock=threading.Lock(); f=open(out,'a'); tot=[0,0]; t0=time.time()
def msgs_of(pt):
    ms=[]
    for blk in pt.split('<|im_start|>')[1:]:
        role,_,body=blk.partition('\n'); body=body.split('<|im_end|>')[0]
        body=re.sub(r'<think>.*?</think>\s*','',body,flags=re.S).replace('<think>','').strip()
        if body or role!='assistant': ms.append({"role":role,"content":body})
    if ms and ms[-1]["role"]=="assistant" and not ms[-1]["content"]: ms.pop()
    return ms
def gen(ms,mx,think):
    b={"model":"qwen4-35b-a3b-heretic-exl3-4.5","messages":ms,"max_tokens":mx,"temperature":0.7,"top_p":0.9,"top_k":20,"chat_template_kwargs":{"enable_thinking":think}}
    j=json.load(urllib.request.urlopen(urllib.request.Request("http://127.0.0.1:18951/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"}),timeout=3600))
    m=j["choices"][0]["message"]; return m.get("reasoning_content") or "", m.get("content") or "", j["usage"]["completion_tokens"]
def render(ms,last_r):
    t=""
    for k,m in enumerate(ms):
        t+="<|im_start|>"+m["role"]+"\n"
        if m["role"]=="assistant": t+=("<think>\n"+last_r.strip()+"\n</think>\n\n" if (k==len(ms)-1 and last_r) else "<think></think>\n")
        t+=m["content"]+"<|im_end|>\n"
    return t
def one(p):
    i=p['i']
    if i in done: return
    mx=2048 if p['think'] else 1024; th=p['think']
    try:
        ms=[m for m in msgs_of(p["ptext"]) if m["role"]!="system" and (m["role"]!="assistant" or m["content"])]
        r1,a1,n1=gen(ms,mx,th)
        ms=ms+[{"role":"assistant","content":a1.strip()},{"role":"user","content":FU[i%len(FU)]}]
        r2,a2,n2=gen(ms,mx,th)
        if not a2.strip(): raise RuntimeError("empty")
    except Exception as e: print("ERR",i,repr(e)[:200],flush=True); return
    text=render(ms+[{"role":"assistant","content":a2.strip()}],r2)
    with lock:
        f.write(json.dumps(dict(i=i,cat=p['cat'],think=p['think'],turns=p['turns']+1,n_out=n1+n2,text=text))+"\n"); f.flush()
        tot[0]+=1; tot[1]+=n1+n2
        if tot[0]%25==0: print(time.strftime("%H:%M:%S"),tot[0],tot[1],f"{tot[1]/(time.time()-t0):.0f} tok/s",flush=True)
with ThreadPoolExecutor(conc) as ex: list(ex.map(one,sel))
print("DONE",tot,flush=True)
