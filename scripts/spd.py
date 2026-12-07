import json,sys,time,urllib.request
P=["Write a Python function that parses a CSV file and returns the average of each numeric column.","Explain how a heat pump works to a teenager, in about 200 words.","Write a short story about a lighthouse keeper who finds a message in a bottle.","List 10 practical tips for saving money on groceries, with a sentence each."]
tot=0;tt=0;res=[]
for p in P:
    b={"messages":[{"role":"user","content":p}],"max_tokens":300,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
    r=urllib.request.Request(sys.argv[1]+"/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"})
    d=json.load(urllib.request.urlopen(r,timeout=600)); t=d["timings"]; res.append(round(t["predicted_per_second"],1))
print(sys.argv[2], res, "mean", round(sum(res)/len(res),1))
