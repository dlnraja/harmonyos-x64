#!/bin/bash
# F11: prints keepalive-up if a process whose argv[0] is "ohos-keepalive" exists, else keepalive-down.
# (The old Windows probe `pgrep -f "ohos-keepalive"` matched its own bash -lc command line,
#  and `pgrep -x` does not work because the kernel comm stays "sleep" after `exec -a`.)
ps -eo args= | awk '$1=="ohos-keepalive"{f=1} END{print (f?"keepalive-up":"keepalive-down")}'
