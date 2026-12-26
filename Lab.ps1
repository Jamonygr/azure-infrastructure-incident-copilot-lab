#Requires -Version 7.2
[CmdletBinding(DefaultParameterSetName='Exercise')]
param(
    [Parameter(Mandatory, ParameterSetName='Preview')][switch]$Demo,
    [Parameter(ParameterSetName='Exercise')][ValidateSet('Offline','Azure')][string]$Mode = 'Offline',
    [Parameter(Mandatory, ParameterSetName='Exercise')][ValidateSet('Baseline','Incident','Recovery')][string]$Stage,
    [Parameter(ParameterSetName='Exercise')][switch]$UseModel,
    [switch]$Open
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/scripts/Incident.ps1"
. "$PSScriptRoot/scripts/Verify.ps1"

$casePath = Join-Path $PSScriptRoot 'evidence/INC-042.json'
$case = Read-IncidentEvidence $casePath
$track = if ($Demo) { 'demo' } else { $Mode.ToLowerInvariant() }
$dir = Join-Path $PSScriptRoot ".lab/$track"
$journal = Join-Path $dir 'history.json'
$page = Join-Path $dir 'index.html'
if ($Demo) {
    $Stage = 'Incident'
    $lab = @{ mode = 'demo'; link_present = $true; public_access = $false; endpoint_ip = '10.20.2.4' }
    $run = @{ id = 'PREVIEW'; revision = 0; checks = @{ Baseline = Get-LabObservation $lab Baseline demo } }
    $lab.link_present = $false
} else {
    $Stage = [Globalization.CultureInfo]::InvariantCulture.TextInfo.ToTitleCase($Stage.ToLowerInvariant())
    if ($UseModel -and $Stage -ne 'Incident') { throw 'Model analysis is available only during the incident.' }
    # This launcher never runs plan, apply or destroy. Read one named output only.
    $root = Join-Path $PSScriptRoot $track
    $raw = & terraform "-chdir=$root" output -json lab
    if ($LASTEXITCODE -ne 0) { throw 'No applied lab found. Follow the initial Terraform steps in the wiki.' }
    $lab = ($raw -join "`n") | ConvertFrom-Json -AsHashtable
    # Bind evidence to this topology, even when a new VM reuses the same IP.
    $instance = [Text.Encoding]::UTF8.GetBytes("$track/$($lab.instance)")
    $stamp = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($instance))
    if ($Stage -eq 'Baseline') {
        $run = @{ id = [guid]::NewGuid().ToString('N').Substring(0,8); revision = 0; checks = @{}; stamp = $stamp }
    } else {
        if (!(Test-Path -LiteralPath $journal)) { throw 'Capture a healthy Baseline before injecting the fault.' }
        $run = Get-Content -Raw -LiteralPath $journal | ConvertFrom-Json -AsHashtable
        if ($run['stamp'] -ne $stamp -or !$run.checks.Contains('Baseline') -or $run.checks.Baseline.expected -ne $lab.endpoint_ip -or
            ($Stage -eq 'Recovery' -and !$run.checks.Contains('Incident'))) { throw 'Missing matching baseline or incident. Start a fresh run.' }
        if ($Stage -eq 'Incident') { $run.checks.Remove('Recovery') }
    }
}
$check = Get-LabObservation $lab $Stage $track
$run.checks[$Stage] = $check
$run.revision++
if ($Stage -eq 'Incident') {
    $run.review = if ($UseModel) { Request-IncidentReview $casePath } else { Get-IncidentReview $case }
}
if ($Stage -eq 'Baseline') {
    $case.records = @($case.records | Where-Object id -eq 'MON-01')
    $run.review = $null
}
$display = @{ id = $run.id; revision = $run.revision; checks = $run.checks; review = $run.review }
$data = @{ mode = $track; stage = $Stage; run = $display; case = $case; created = [DateTimeOffset]::UtcNow.ToString('u') }
# Embed data as base64, never executable markup. The browser only renders via textContent.
$payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($data | ConvertTo-Json -Compress -Depth 16)))
$markup = Get-Content -LiteralPath "$PSScriptRoot/dashboard/index.html" -Raw
$markup = $markup.Replace('/*INLINE_STYLE*/', (Get-Content -LiteralPath "$PSScriptRoot/dashboard/style.css" -Raw))
$markup = $markup.Replace('/*INLINE_SCRIPT*/', (Get-Content -LiteralPath "$PSScriptRoot/dashboard/app.js" -Raw))
$markup = $markup.Replace('__INCIDENT_PAYLOAD__', $payload)
$null = New-Item -ItemType Directory -Force -Path $dir
[IO.File]::WriteAllText($page, $markup)
[IO.File]::WriteAllText($journal, ($run | ConvertTo-Json -Depth 12))
Write-Host "[$track / $Stage] Run $($run.id) · revision $($run.revision)"
Write-Host "DNS $($check.answer) · expected $($check.expected) · TLS $($check.tls) · public access disabled"
if ($run.review) {
    Write-Host "$($run.review.engine) · $($run.review.title)"
    foreach ($claim in $run.review.claims) { Write-Host "  $($claim.text) [$($claim.ids -join ', ')]" }
}
Write-Host "Snapshot saved. Open or refresh $page"
if ($Open) { Invoke-Item -LiteralPath $page }
if ($run.review -and $run.review.status -eq 'hold') { throw 'Review withheld. Check the evidence and model response.' }
