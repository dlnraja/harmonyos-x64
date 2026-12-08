# F11: keep the HP awake while the OpenHarmony WSL build is unfinished.
# Same mechanism as before: SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED). No Windows power settings changed.
# The previous version stopped after 48 h (started 06/12 12:29 -> expiry 08/12 ~12:29).
# This version stops when any of these happens:
#   - the build has a recorded result: \\wsl.localhost\Ubuntu-22.04\home\ohos\ohos-logs\build.exit exists
#     (written by 03-build.sh at the end; absent while the build runs or was interrupted);
#   - C:\Users\HP\ohos-build-logs\STOP-AWAKE (or the legacy STOP) exists;
#   - safety cap of 7 days (well above the requested 72 h).
# Start: Start-Process -WindowStyle Hidden powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','C:\Users\HP\ohos-build-logs\keepawake.ps1'
$log = "C:\Users\HP\ohos-build-logs\keepawake.log"
$buildExit = "\\wsl.localhost\Ubuntu-22.04\home\ohos\ohos-logs\build.exit"
$end = (Get-Date).AddDays(7)
Add-Type -Namespace W -Name P -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
function KLog($m) { Add-Content -Path $log -Value ("{0} pid={1} {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $PID, $m) }
KLog ("keepawake (F11) started; safety cap {0}" -f $end.ToString('yyyy-MM-dd HH:mm'))
$reason = ""
while ($true) {
  if ((Get-Date) -ge $end) { $reason = "safety cap reached"; break }
  if ((Test-Path "C:\Users\HP\ohos-build-logs\STOP-AWAKE") -or (Test-Path "C:\Users\HP\ohos-build-logs\STOP")) { $reason = "STOP-AWAKE/STOP present"; break }
  if (Test-Path $buildExit) { $reason = "build.exit present (build finished)"; break }
  [W.P]::SetThreadExecutionState(0x80000001) | Out-Null   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED
  Start-Sleep 60
}
[W.P]::SetThreadExecutionState(0x80000000) | Out-Null
KLog "keepawake exiting: $reason"
