#!/bin/bash
# Start (or resume) the 03-build inside a tmux session that outlives SSH/WSL interop sessions.
# A separate `sleep infinity` named ohos-keepalive is expected to be launched from Windows.
set -u
LOG=$HOME/ohos-logs
mkdir -p "$LOG"
# tmux server + keeper window
if ! tmux has-session -t ohos 2>/dev/null; then
  tmux new-session -d -s ohos -n keep "exec -a ohos-keepalive sleep infinity"
fi
# build window: only launch 03 if it is not already running
if pgrep -f '/hp-build/03-build.sh' >/dev/null; then
  echo "03-build.sh already running"
else
  tmux kill-window -t ohos:build 2>/dev/null || true
  tmux new-window -t ohos -n build "bash /home/ohos/hp-build/03-build.sh >> /home/ohos/build-driver.log 2>&1; echo BUILD_WRAPPER_EXIT=\$? >> /home/ohos/build-driver.log; exec bash"
  echo "started 03-build.sh in tmux session ohos:build"
fi
if pgrep -f '/hp-build/05-wait-and-publish.sh' >/dev/null; then
  echo "05-wait-and-publish.sh already running"
else
  # only start 05 after the caller asks (env START_PUBLISH=1) so we can wait until ninja is up
  if [ "${START_PUBLISH:-0}" = 1 ]; then
    sleep 15  # let 03 remove the previous build.exit first
    tmux kill-window -t ohos:publish 2>/dev/null || true
    tmux new-window -t ohos -n publish "bash /home/ohos/hp-build/05-wait-and-publish.sh >> /home/ohos/ohos-logs/publish-wait.log 2>&1; exec bash"
    echo "started 05-wait-and-publish.sh in tmux session ohos:publish"
  fi
fi
tmux list-windows -t ohos
