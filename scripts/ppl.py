# ppl.py URL TAG NCHARS : one long prompt (wikitext) then 200 tokens; prints prompt size, reading and writing speed
import json,sys,urllib.request
txt=open('wiki.test.raw').read()
n=int(sys.argv[3]); txt=(txt*4)[:n]
b={"messages":[{"role":"user","content":"Here is a long document:\n"+txt+"\n\nIn three sentences, what is the last article about?"}],"max_tokens":200,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
t=json.load(urllib.request.urlopen(urllib.request.Request(sys.argv[1]+"/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"}),timeout=3600))["timings"]
print(sys.argv[2],"prompt",t["prompt_n"],"tok read at",round(t["prompt_per_second"]),"tok/s; writing at that depth",round(t["predicted_per_second"],1),"tok/s")
