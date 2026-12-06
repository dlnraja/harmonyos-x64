#!/bin/bash
# Wait for THIS run of 03-build.sh to finish (build.exit is written at the end; the stale
# BUILD_EXIT=0 in build.log from 13:26 is ignored), then run 04-publish-results.sh.
# On failure, 04 publishes logs only (no image release).
# Does not start the build. Example:
#   tmux new-window -t ohos -n publish "bash ~/hp-build/05-wait-and-publish.sh"
set -u
LOG=$HOME/ohos-logs
echo "[$(date)] 05 waiting for $LOG/build.exit (not the stale BUILD_EXIT in the log)" | tee -a $LOG/publish-wait.log
# If a leftover build.exit exists from a previous completed run, ignore it until 03 removes it and rewrites it.
# 03 deletes build.exit just before launching build.sh. We wait until the file appears AND is newer than "build start".
while true; do
  if [ -f $LOG/build.exit ] && [ -f $LOG/build.log ]; then
    last_start=$(grep -n "build start" $LOG/build.log | tail -1 | cut -d: -f1)
    last_exit_line=$(grep -n "BUILD_EXIT=" $LOG/build.log | tail -1 | cut -d: -f1)
    if [ -n "$last_start" ] && [ -n "$last_exit_line" ] && [ "$last_exit_line" -gt "$last_start" ]; then
      break
    fi
  fi
  sleep 120
done
ec=$(tr -dc 0-9 < $LOG/build.exit)
echo "[$(date)] detected BUILD_EXIT=$ec — starting publish (images only if exit 0)" | tee -a $LOG/publish-wait.log
export BUILD_EXIT_CODE=$ec
bash "$HOME/hp-build/04-publish-results.sh"
