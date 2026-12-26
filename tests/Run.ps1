#Requires -Version 7.2
[CmdletBinding()]
param([switch]$SkipAzureMocks, [switch]$TestDashboard)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path $PSScriptRoot
$env:CHECKPOINT_DISABLE = '1'
if (Get-ChildItem Env: | Where-Object Name -Match '^TF_(CLI_ARGS|DATA_DIR|WORKSPACE|VAR_)') {
    throw 'Use a clean test shell without TF_CLI_ARGS*, TF_DATA_DIR, TF_WORKSPACE or TF_VAR_* overrides.'
}
function Assert-Lab([bool]$Condition, [string]$Label) {
    if (!$Condition) { throw "FAILED: $Label" }
    Write-Host "PASS  $Label"
}
function Assert-LabError([scriptblock]$Action, [string]$Label) {
    $rejected = $false
    try { & $Action | Out-Null } catch { $rejected = $true }
    Assert-Lab $rejected $Label
}
function Invoke-TerraformCheck([string]$RootPath, [string[]]$Arguments) {
    & terraform "-chdir=$RootPath" @Arguments -no-color
    if ($LASTEXITCODE) { throw "Failed: terraform $($Arguments -join ' ')" }
}

. "$root/scripts/Incident.ps1"
. "$root/scripts/Verify.ps1"
$fixture = "$root/evidence/INC-042.json"
$case = Read-IncidentEvidence $fixture
$review = Get-IncidentReview $case
Assert-Lab ($review.status -eq 'review' -and $review.fix -eq 'restore_link') 'deterministic diagnosis'
foreach ($claim in $review.claims) {
    foreach ($id in $claim.ids) {
        Assert-Lab ($id -cin $case.records.id) "citation $id exists"
    }
}
$reply = @{
    hypothesis = 'missing_link'; repair = 'restore_link'; reason = 'Probe changed.'; uncertainty = 'Verify TLS.'
    citations = @('ACT-07','MON-01','MON-03','ARG-12')
}
Assert-Lab ((Get-IncidentReview $case -ModelReply $reply).engine -eq 'Azure OpenAI') 'mocked structured answer'
foreach ($badId in 'ACT-06','FAKE','MON-01') {
    $reply.citations[0] = $badId
    Assert-Lab ((Get-IncidentReview $case -ModelReply $reply).status -eq 'hold') "reject irrelevant, unknown or duplicate ID $badId"
}
$reply.citations[0] = 'ACT-07'
$reply.repair = 'open_public_access'
Assert-Lab ($null -eq (Get-IncidentReview $case -ModelReply $reply).fix) 'reject unsafe model action'
$case.records[-1].data.matchingLinks = 1
Assert-Lab ((Get-IncidentReview $case).status -eq 'hold') 'conflicting graph evidence'
$case.records = @($case.records | Select-Object -First 4)
Assert-Lab ((Get-IncidentReview $case).status -eq 'hold') 'missing graph evidence'
$line = 'IC_PROBE {"host":"archive","time":100,"ip":"10.20.2.4","tls":"passed"}'
Assert-Lab ($null -eq (Read-ProbeResult $line archive 100 200)) 'stale VM sample'
Assert-Lab ($null -eq (Read-ProbeResult $line different 0 101)) 'wrong VM target'
Assert-Lab ((Read-ProbeResult "noise`n$line" archive 95 110).tls -eq 'passed') 'fresh matching VM observation'
Assert-LabError { Get-LabObservation @{ mode='offline'; public_access=$true } Recovery offline } 'public access cannot pass verification'

# Use a clean, unique copy so the test cannot overwrite a learner's run.
$work = Join-Path $root ".lab/tmp/$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path "$work/offline" -Force
foreach ($d in 'modules','scripts','evidence','dashboard','environments','Lab.ps1') {
    Copy-Item -LiteralPath "$root/$d" -Destination $work -Recurse
}
$localRoot = "$work/offline"
Copy-Item -Path "$root/offline/*.tf" -Destination $localRoot
Copy-Item -LiteralPath "$root/offline/tests" -Destination $localRoot -Recurse
'{}' | Set-Content -LiteralPath "$work/not-approved.json"
Assert-LabError { Read-IncidentEvidence "$work/not-approved.json" } 'unreviewed fixture refused'
$source = (Get-Content -Path "$localRoot/*.tf","$work/modules/incident/*.tf" -Raw) -join "`n"
if ($source -match '(?m)^\s*(provider|backend|cloud|provisioner|data)\s' -or
    $source -match 'resource\s+"(?!terraform_data")' -or $source -match 'source\s*=\s*"(?!\.\./modules/incident")') {
    throw 'The offline exercise must stay local and provider-free.'
}
Invoke-TerraformCheck $localRoot @('init','-input=false')
Invoke-TerraformCheck $localRoot @('validate')
Invoke-TerraformCheck $localRoot @('test')

function Invoke-SimulatedChange([string]$Profile, [string]$Decision, [string]$Expected) {
    # Only feed test input to the isolated terraform_data root.
    $out = $Decision | & terraform "-chdir=$localRoot" apply -no-color "-var-file=../environments/$Profile.tfvars" 2>&1
    $ok = $LASTEXITCODE -eq 0
    $log = $out -join "`n"
    if (!$log.Contains($Expected) -or ($ok -ne ($Decision -eq 'yes'))) { throw $log }
    Write-Host "PASS  $Profile $Decision / $Expected"
}
Invoke-SimulatedChange healthy yes '2 added, 0 changed, 0 destroyed'
& "$work/Lab.ps1" -Stage Baseline
if ($TestDashboard) { Copy-Item -LiteralPath "$work/.lab/offline/index.html" -Destination "$work/Baseline.html" }
Assert-LabError { & "$work/Lab.ps1" -Stage Incident } 'refuse to invent an outage'
Invoke-SimulatedChange fault yes '0 added, 0 changed, 1 destroyed'
$journalPath = "$work/.lab/offline/history.json"
$savedJournal = Get-Content -Raw -LiteralPath $journalPath
$stale = $savedJournal | ConvertFrom-Json -AsHashtable
$stale.stamp = 'previous topology'
$stale | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $journalPath
Assert-LabError { & "$work/Lab.ps1" -Stage Incident } 'refuse a stale journal even with the same endpoint IP'
Set-Content -LiteralPath $journalPath -Value $savedJournal
& "$work/Lab.ps1" -Stage Incident
if ($TestDashboard) { Copy-Item -LiteralPath "$work/.lab/offline/index.html" -Destination "$work/Incident.html" }
Invoke-SimulatedChange healthy no 'cancelled'
Assert-LabError { & "$work/Lab.ps1" -Stage Recovery } 'declining leaves the link absent'
Invoke-SimulatedChange healthy yes '1 added, 0 changed, 0 destroyed'
& "$work/Lab.ps1" -Stage Recovery
if ($TestDashboard) {
    Copy-Item -LiteralPath "$work/.lab/offline/index.html" -Destination "$work/Recovery.html"
    node "$PSScriptRoot/dashboard.cjs" --exercise $work
    if ($LASTEXITCODE) { throw 'Browser exercise failed.' }
}
$history = Get-Content -LiteralPath "$work/.lab/offline/history.json" -Raw | ConvertFrom-Json
Assert-Lab ($history.checks.Baseline.tls -eq 'passed' -and $history.checks.Incident.tls -eq 'skipped' -and
    $history.checks.Recovery.tls -eq 'passed' -and $history.revision -eq 3) 'complete history'
Invoke-TerraformCheck $localRoot @('plan','-input=false','-detailed-exitcode','-var-file=../environments/healthy.tfvars')
& "$work/Lab.ps1" -Stage Baseline
$history = Get-Content -LiteralPath "$work/.lab/offline/history.json" -Raw | ConvertFrom-Json -AsHashtable
Assert-Lab (!$history.checks.Contains('Incident') -and $history.revision -eq 1) 'baseline resets the journal'
'yes' | & terraform "-chdir=$localRoot" destroy -no-color | Out-Null
if ($LASTEXITCODE) { throw 'Local simulation teardown failed.' }
$resources = & terraform "-chdir=$localRoot" state list
Assert-Lab ($LASTEXITCODE -eq 0 -and !$resources) 'empty local state'
$actual = (Resolve-Path -LiteralPath $work).Path
$base = (Resolve-Path -LiteralPath "$root/.lab/tmp").Path
if ((Split-Path $actual) -eq $base -and (Split-Path $actual -Leaf) -match '^[0-9a-f]{32}$') {
    Remove-Item -LiteralPath $actual -Recurse -Force
}
if (!$SkipAzureMocks) {
    $azTests = Get-Content -LiteralPath "$root/azure/tests/private_path.tftest.hcl" -Raw
    if ($azTests -notmatch 'mock_provider "azurerm"' -or
        ([regex]::Matches($azTests,'(?m)^run "')).Count -ne ([regex]::Matches($azTests,'(?m)^\s*command\s*=\s*plan\s*$')).Count) {
        throw 'Azure checks must use a mock provider and plan mode.'
    }
    Invoke-TerraformCheck "$root/azure" @('init','-backend=false','-lockfile=readonly','-input=false')
    Invoke-TerraformCheck "$root/azure" @('validate')
    $filter = Join-Path 'tests' 'private_path.tftest.hcl'
    $results = Invoke-TerraformCheck "$root/azure" @('test',"-filter=$filter")
    $results
    Assert-Lab (($results -join " ") -match '4 passed, 0 failed') 'all four Azure mock runs executed'
} else { Write-Host 'SKIP  Azure mock plans (explicitly requested)' }
Write-Host 'PASS  No live Azure operations or model requests.'
