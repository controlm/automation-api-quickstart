param([switch]$Stop)
$ctm = "<path to ctm.cmd file>"
$stopFlag = Join-Path $PSScriptRoot "alerts_listener.stop"
$checkIntervalSeconds = 30
if ($Stop) {
    New-Item -ItemType File -Path $stopFlag -Force | Out-Null
    & $ctm run alerts:listener::stop
    exit 0
}
Remove-Item $stopFlag -ErrorAction SilentlyContinue
$listenerPid = $null
while (-not (Test-Path $stopFlag)) {
    if (-not $listenerPid -or -not (Get-Process -Id $listenerPid -ErrorAction SilentlyContinue)) {
        Write-Output "$(Get-Date -Format s) starting alerts listener"
        $out = & $ctm run alerts:listener::start 2>&1 | Out-String
        Write-Output $out
        if ($out -match '(?:"listenerPid":\s*"|pid: )(\d+)') {
            $listenerPid = [int]$Matches[1]
        } else {
            $listenerPid = $null
        }
    }
    Start-Sleep -Seconds $checkIntervalSeconds
}
Write-Output "$(Get-Date -Format s) stop requested, exiting"
exit 0