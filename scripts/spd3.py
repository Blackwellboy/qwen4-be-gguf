import json,sys,urllib.request
C=["Write a Python function that parses a CSV file and returns the average of each numeric column.","Write a bash script that backs up a folder to a dated tar.gz and keeps the last 7.","Implement a thread-safe LRU cache class in Java with get and put."]
P=["Explain how a heat pump works to a teenager, in about 200 words.","Write a short story about a lighthouse keeper who finds a message in a bottle.","Describe the causes of the French Revolution in about 200 words."]
def run(ps):
    r=[]
    for p in ps:
        b={"messages":[{"role":"user","content":p}],"max_tokens":300,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
        d=json.load(urllib.request.urlopen(urllib.request.Request(sys.argv[1]+"/v1/chat/completions",json.dumps(b).encode(),{"Content-Type":"application/json"}),timeout=600))
        r.append(round(d["timings"]["predicted_per_second"],1))
    return r
run(C[:1])  # warm-up
c=run(C); p=run(P)
print(sys.argv[2],"code",c,round(sum(c)/3,1),"| prose",p,round(sum(p)/3,1))
