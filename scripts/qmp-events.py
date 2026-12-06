#!/usr/bin/env python3
# qmp-events.py SOCK LOG : log every QMP event (SHUTDOWN reason, RESET, GUEST_PANICKED, STOP...) with host time
import socket, sys, json, time
for _ in range(100):
    try:
        s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); break
    except OSError: time.sleep(0.2)
f = s.makefile('rw'); out = open(sys.argv[2], 'a', buffering=1)
f.readline(); f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n"); f.flush(); f.readline()
out.write(time.strftime('%T') + " connected\n")
for line in f:
    out.write(time.strftime('%T') + " " + line)
