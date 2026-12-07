import json,sys,urllib.request
txt=open('/home/lagzilla/qwen4-gguf/llama.cpp/README.md').read()*3
b={"messages":[{"role":"user","content":"Summarise this:\n"+txt[:60000]}],"max_tokens":200,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
r=urllib.request.Request(sys.argv[1]+"/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"})
t=json.load(urllib.request.urlopen(r,timeout=900))["timings"]
print(sys.argv[2],"prompt",t["prompt_n"],"tok at",round(t["prompt_per_second"]),"tok/s; then",round(t["predicted_per_second"],1),"tok/s")
