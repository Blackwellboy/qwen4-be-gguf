import json,sys,time,urllib.request
P=["Write a bash script that backs up a folder to a dated tar.gz and keeps the last 7.","Describe the causes of the French Revolution in about 200 words.","Write a poem about rain on a tin roof.","Give a beginner a week-long plan to start running, day by day."]
tot=0;tt=0;res=[]
for p in P:
    b={"messages":[{"role":"user","content":p}],"max_tokens":300,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
    r=urllib.request.Request(sys.argv[1]+"/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"})
    d=json.load(urllib.request.urlopen(r,timeout=600)); t=d["timings"]; res.append(round(t["predicted_per_second"],1))
print(sys.argv[2], res, "mean", round(sum(res)/len(res),1))
