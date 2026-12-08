#!/bin/bash
# F11: called every minute by the Windows keepalive (hp-build/wsl-keepalive.ps1).
# Restarts the persistent build (03-build.sh + 05-wait-and-publish.sh in tmux session "ohos")
# ONLY when the build was interrupted without a recorded result, e.g. the WSL2 VM kernel panic
# of 2026-12-08 02:13:31 CET. Incremental: out/ and out/sdk are kept (03-build.sh never cleans
# them unless CLEAN_SDK=1, which is not set here).
#
# Never restarts when:
#   - 03-build.sh is running (a missing 05 is then added, at most one);
#   - ~/ohos-logs/build.exit exists (the run ended: success or final failure -> 05 publishes);
#   - C:\Users\HP\ohos-build-logs\STOP-BUILD or STOP-WSL exists (manual pause).
set -u
LOG=$HOME/ohos-logs
WINLOG=/mnt/c/Users/HP/ohos-build-logs
WLOG=$LOG/resume-watch.log
mkdir -p "$LOG"
note() { echo "[$(date '+%F %T %Z')] $*" >> "$WLOG"; }

exec 9>"$LOG/.resume-watch.lock"
flock -n 9 || exit 0

if [ -e "$WINLOG/STOP-BUILD" ] || [ -e "$WINLOG/STOP-WSL" ]; then
  exit 0
fi

# count processes whose argv[0] is bash and argv[1] is the script (not a shell whose text mentions it)
count_script() { ps -eo args= | awk -v s="$1" '($1=="bash"||$1=="/bin/bash") && $2==s {c++} END{print c+0}'; }
n03=$(count_script /home/ohos/hp-build/03-build.sh)
n05=$(count_script /home/ohos/hp-build/05-wait-and-publish.sh)

if [ "${n03:-0}" -gt 0 ]; then
  if [ "${n05:-0}" -eq 0 ]; then
    note "03-build.sh running, 05 missing -> adding one 05"
    START_PUBLISH=1 bash "$HOME/hp-build/start-persistent-build.sh" >> "$WLOG" 2>&1
  fi
  exit 0
fi

if [ -f "$LOG/build.exit" ]; then
  # recorded result (0 = success, != 0 = final failure): leave it to 05 / to a human decision
  exit 0
fi

note "no 03-build.sh and no build.exit: interrupted build -> incremental resume (F11)"
START_PUBLISH=1 bash "$HOME/hp-build/start-persistent-build.sh" >> "$WLOG" 2>&1
sleep 5
note "after resume: 03=$(count_script /home/ohos/hp-build/03-build.sh) 05=$(count_script /home/ohos/hp-build/05-wait-and-publish.sh) tmux=[$(tmux list-windows -t ohos -F '#W' 2>/dev/null | tr '\n' ' ')]"
