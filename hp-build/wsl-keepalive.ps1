# F11: keep the Ubuntu-22.04 WSL distro running AND resume an interrupted persistent build.
# Stop everything: create C:\Users\HP\ohos-build-logs\STOP-WSL
# Pause only the build auto-resume: create C:\Users\HP\ohos-build-logs\STOP-BUILD
# Does not change Windows power settings (see also keepawake.ps1).
#
# Why F11 (2026-12-08): the WSL2 VM kernel panicked at 02:13:31 CET (kswapd0 GPF in
# __destroy_inode, kernel 6.18.58.1-microsoft-standard-WSL2). The VM came back at 02:14:26 but
# nothing restarted tmux/03-build. Worse, the old probe
#     bash -lc 'pgrep -f "ohos-keepalive" ...'
# matched its OWN command line, so it always answered "ok" and never relaunched
# `exec -a ohos-keepalive sleep infinity`. With no process left in the distro, WSL stopped
# Ubuntu-22.04 ~15 s after every probe (dmesg: "Distribution Ubuntu-22.04 init process 2 exited",
# every ~60 s from 02:40 to 06:00). Now:
#   1. the probe is ~/hp-build/keepalive-probe.sh: argv[0] == "ohos-keepalive" via ps/awk
#      (no self-match; pgrep -x fails because comm stays "sleep" after exec -a);
#   2. each loop calls ~/hp-build/resume-if-interrupted.sh, which restarts the build only if
#      it was interrupted without a recorded build.exit, never duplicating 03 or 05.
$stop = "C:\Users\HP\ohos-build-logs\STOP-WSL"
$klog = "C:\Users\HP\ohos-build-logs\keepalive.log"
New-Item -ItemType Directory -Force -Path "C:\Users\HP\ohos-build-logs" | Out-Null
function KLog($m) { Add-Content -Path $klog -Value ("{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }
function Ensure-Keepalive {
    $probe = (wsl -d Ubuntu-22.04 -u ohos -- bash /home/ohos/hp-build/keepalive-probe.sh) -join ' '
    if ($probe -notmatch 'keepalive-up') {
        Start-Process -WindowStyle Hidden -FilePath wsl.exe -ArgumentList @(
            '-d','Ubuntu-22.04','-u','ohos','--','bash','-lc','exec -a ohos-keepalive sleep infinity'
        )
        KLog "started ohos-keepalive (sleep infinity) in Ubuntu-22.04"
        Start-Sleep -Seconds 3
    }
}
function Resume-Build {
    wsl -d Ubuntu-22.04 -u ohos -- bash /home/ohos/hp-build/resume-if-interrupted.sh | Out-Null
}
KLog "wsl-keepalive.ps1 (F11) started, pid $PID"
Ensure-Keepalive
while (-not (Test-Path $stop)) {
    Resume-Build
    Start-Sleep -Seconds 60
    Ensure-Keepalive
}
KLog "STOP-WSL present, wsl-keepalive.ps1 exiting"
