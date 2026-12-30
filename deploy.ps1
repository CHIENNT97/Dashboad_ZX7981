param(
    [string]$HostIp = "192.168.6.1",
    [string]$User = "root"
)

$ErrorActionPreference = "Stop"
$target = "$User@$HostIp"
$sshOpts = @("-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL")

Write-Host "Deploying ZX7981PD Dashboard to $target ..." -ForegroundColor Cyan

& ssh @sshOpts $target "mkdir -p /www/dashboard /www/cgi-bin /usr/bin /etc/init.d /etc/uci-defaults"
& scp -O @sshOpts ".\files\www\dashboard\index.html" "${target}:/www/dashboard/index.html"
& scp -O @sshOpts ".\files\www\cgi-bin\dashboard-api" "${target}:/www/cgi-bin/dashboard-api"
& scp -O @sshOpts ".\files\usr\bin\dash-watchdog.sh" "${target}:/usr/bin/dash-watchdog.sh"
& scp -O @sshOpts ".\files\etc\init.d\dash-watchdog" "${target}:/etc/init.d/dash-watchdog"
& scp -O @sshOpts ".\files\etc\uci-defaults\99-zx7981pd-dashboard" "${target}:/etc/uci-defaults/99-zx7981pd-dashboard"
& scp -O @sshOpts ".\files\etc\dashboard-theme.json" "${target}:/etc/dashboard-theme.json"
& scp -O @sshOpts ".\files\etc\dash-watchdog.json" "${target}:/etc/dash-watchdog.json"

& ssh @sshOpts $target "sed -i 's/\r$//' /www/cgi-bin/dashboard-api /usr/bin/dash-watchdog.sh /etc/init.d/dash-watchdog /etc/uci-defaults/99-zx7981pd-dashboard && chmod +x /www/cgi-bin/dashboard-api /usr/bin/dash-watchdog.sh /etc/init.d/dash-watchdog /etc/uci-defaults/99-zx7981pd-dashboard && /etc/uci-defaults/99-zx7981pd-dashboard && /etc/init.d/dash-watchdog restart"

Write-Host "Done! Open http://$HostIp/" -ForegroundColor Green
