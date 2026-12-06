# Keep the Ubuntu-22.04 WSL VM running so a tmux build survives when no interactive session is open.
# Stop: create C:\Users\HP\ohos-build-logs\STOP-WSL
# Does not change Windows power settings (see also keepawake.ps1).
$stop = "C:\Users\HP\ohos-build-logs\STOP-WSL"
New-Item -ItemType Directory -Force -Path "C:\Users\HP\ohos-build-logs" | Out-Null
function Ensure-Keepalive {
    $probe = wsl -d Ubuntu-22.04 -u ohos -- bash -lc 'pgrep -f "ohos-keepalive" >/dev/null && echo ok || echo down'
    if ($probe -notmatch 'ok') {
        Start-Process -WindowStyle Hidden -FilePath wsl.exe -ArgumentList @(
            '-d','Ubuntu-22.04','-u','ohos','--','bash','-lc','exec -a ohos-keepalive sleep infinity'
        )
    }
}
Ensure-Keepalive
while (-not (Test-Path $stop)) {
    Start-Sleep -Seconds 60
    Ensure-Keepalive
}
