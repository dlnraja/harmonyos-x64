#!/bin/bash
# Run as user 'ohos' in ~/ohos. repo init + sync (+lfs) + prebuilts. Logs in ~/ohos-logs/
set -u
ROOT=$HOME/ohos; LOG=$HOME/ohos-logs; mkdir -p $ROOT $LOG; cd $ROOT
git config --global user.name ohos-build; git config --global user.email ohos-build@localhost
git config --global color.ui false; git config --global http.postBuffer 1048576000; git lfs install
TAG=${TAG:-OpenHarmony-v7.0-Release}
URL=${URL:-https://gitee.com/openharmony/manifest.git}
echo "[$(date)] repo init $URL -b refs/tags/$TAG" | tee -a $LOG/sync.log
[ -d .repo ] || repo init -u "$URL" -b "refs/tags/$TAG" --no-repo-verify -g default,ohos:standard >> $LOG/sync.log 2>&1 || {
  echo "tag init failed, trying branch OpenHarmony-7.0-Release" | tee -a $LOG/sync.log
  rm -rf .repo; repo init -u "$URL" -b OpenHarmony-7.0-Release --no-repo-verify -g default,ohos:standard >> $LOG/sync.log 2>&1 || { echo SYNC_FAILED_INIT | tee -a $LOG/sync.log; exit 1; }; }
for i in 1 2 3; do
  echo "[$(date)] repo sync attempt $i" | tee -a $LOG/sync.log
  repo sync -c -j8 --no-tags --optimized-fetch --force-sync >> $LOG/sync.log 2>&1 && break
done
echo "[$(date)] git lfs pull" | tee -a $LOG/sync.log
repo forall -c 'git lfs pull' >> $LOG/lfs.log 2>&1
echo "[$(date)] prebuilts_download" | tee -a $LOG/sync.log
bash build/prebuilts_download.sh >> $LOG/prebuilts.log 2>&1 && echo PREBUILTS_OK | tee -a $LOG/sync.log || echo PREBUILTS_FAILED | tee -a $LOG/sync.log
echo "[$(date)] SYNC_DONE" | tee -a $LOG/sync.log
