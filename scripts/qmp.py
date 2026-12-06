#!/usr/bin/env python3
# usage: qmp.py SOCK screendump FILE.ppm | qmp.py SOCK quit | qmp.py SOCK sendkey KEY
import socket, json, sys
s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); f=s.makefile('rw')
f.readline()
def cmd(c,a=None):
    f.write(json.dumps({"execute":c,**({"arguments":a} if a else {})})+"\n"); f.flush()
    while True:
        r=json.loads(f.readline())
        if 'return' in r or 'error' in r: return r
cmd("qmp_capabilities")
op=sys.argv[2]
if op=="screendump":
    a={"filename":sys.argv[3],"format":"png"}
    if len(sys.argv)>4: a["device"]=sys.argv[4]
    print(cmd("screendump",a))
elif op=="quit": print(cmd("quit"))
elif op=="sendkey": print(cmd("send-key",{"keys":[{"type":"qcode","data":k} for k in sys.argv[3:]]}))
elif op=="hmp": print(cmd("human-monitor-command",{"command-line":" ".join(sys.argv[3:])}))
