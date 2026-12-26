Set-StrictMode -Version Latest

function Read-ProbeResult {
    param([string]$Log, [string]$Hostname, [long]$After, [long]$Now)
    # Discard all unrelated serial console contents, including bootstrap output.
    $last = $null
    foreach ($match in [regex]::Matches($Log, 'IC_PROBE (\{[^\r\n}]+\})')) {
        try {
            $r = $match.Groups[1].Value | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            if ($r.host -cne $Hostname -or $r.time -le $After -or $r.time -gt ($Now + 15) -or
                $r.tls -cnotin @('passed','failed','skipped') -or $r.ip -notmatch '^[0-9.,]{0,80}$') { continue }
            if (!$last -or $last.time -lt $r.time) {
                $last = @{ ip = $r.ip; tls = $r.tls; time = [long]$r.time }
            }
        } catch { continue }
    }
    return $last
}

function Get-AzureObservation {
    param($Lab)
    if ($Lab.mode -ne 'azure' -or $Lab.hostname -notmatch '^ic[a-z0-9]{6,16}\.blob\.core\.windows\.net$' -or
        $Lab.vm_name -ne 'vm-probe' -or $Lab.resource_group -notmatch '^[a-zA-Z0-9_-]{1,80}$' -or
        $Lab.subscription -notmatch '^[a-f0-9-]{36}$') { throw 'Unexpected lab metadata.' }
    $subscription = az account show --query id -o tsv --only-show-errors
    if ($LASTEXITCODE -ne 0 -or $subscription -ne $Lab.subscription) { throw 'Select the subscription used for this lab.' }
    $scope = @('--resource-group', $Lab.resource_group, '--subscription', $subscription, '--only-show-errors')
    $account = $Lab.hostname.Split('.')[0]
    $public = az storage account show @scope --name $account --query publicNetworkAccess -o tsv
    if ($LASTEXITCODE -ne 0 -or $public -ne 'Disabled') { throw 'Public access is not confirmed disabled. Stop and review the storage configuration.' }
    $endpoint = az network private-endpoint show @scope --name pe-blob --query 'privateLinkServiceConnections[0].privateLinkServiceConnectionState.status' -o tsv
    if ($LASTEXITCODE -ne 0 -or $endpoint -ne 'Approved') { throw 'The Blob connection is not confirmed Approved.' }
    $start = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    Write-Host 'Waiting up to three minutes for a fresh VM probe. Only the probe fields will be kept.'
    do {
        Start-Sleep -Seconds 10
        $log = az vm boot-diagnostics get-boot-log @scope --name $Lab.vm_name -o tsv
        if ($LASTEXITCODE -ne 0) { throw 'Unable to retrieve the VM boot log. Check access and managed boot diagnostics.' }
        $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        $result = Read-ProbeResult ($log -join "`n") $Lab.hostname $start $now
        if ($result) {
            $healthy = $result.ip -eq $Lab.endpoint_ip -and $result.tls -eq 'passed'
            $broken = $result.ip -ne $Lab.endpoint_ip -and $result.tls -eq 'skipped'
            if (($Lab.link_present -and $healthy) -or (!$Lab.link_present -and $broken)) { return $result }
        }
    } while ($now -lt ($start + 180))
    throw 'Unverified. No fresh probe matched the expected state. Check DNS caching, TLS, the VM service and serial log. No simulation was substituted.'
}

function Get-LabObservation {
    param($Lab, [string]$Stage, [string]$Mode)
    if ($Lab.mode -ne $Mode -or $Lab.public_access -isnot [bool] -or $Lab.public_access -or
        $Lab.link_present -isnot [bool] -or $Lab.endpoint_ip -notmatch '^10\.20\.2\.\d{1,3}$') {
        throw 'Unexpected Terraform output or unsafe public access. Do not continue.'
    }
    if ($Lab.link_present -ne ($Stage -ne 'Incident')) { throw 'Applied link state does not match the requested stage. Review terraform plan and the selected variable file.' }
    if ($Mode -eq 'azure') { $result = Get-AzureObservation $Lab }
    else {
        $result = @{
            ip = if ($Lab.link_present) { $Lab.endpoint_ip } else { '192.0.2.20' }
            tls = if ($Lab.link_present) { 'passed' } else { 'skipped' }
            time = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        }
    }
    [ordered]@{
        stage = $Stage; expected = $Lab.endpoint_ip; answer = $result.ip
        tls = $result.tls; link = $Lab.link_present; publicAccess = $Lab.public_access
        observed = [DateTimeOffset]::FromUnixTimeSeconds($result.time).ToString('u')
    }
}
