[CmdletBinding()]
param(
    [string[]]$Regions = @('us-east-1'),
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'reports'),
    [string]$FixtureDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-InventoryQuery {
    param([string]$Service, [string]$Operation, [string]$Region)
    if ($FixtureDirectory) {
        $name = if ($Service -eq 's3api') { 's3-buckets.json' } else { "$Service-$Region.json" }
        $path = Join-Path $FixtureDirectory $name
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing fixture: $path" }
        return (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json)
    }
    if (-not (Get-Command aws -ErrorAction SilentlyContinue)) { throw 'AWS CLI was not found. Install it or use -FixtureDirectory.' }
    $arguments = @($Service, $Operation, '--output', 'json')
    if ($Service -ne 's3api') { $arguments += @('--region', $Region) }
    $raw = & aws @arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "AWS $Service $Operation failed: $($raw -join ' ')" }
    return (($raw -join "`n") | ConvertFrom-Json)
}

if (-not $Regions -or @($Regions | Where-Object { $_ -notmatch '^[a-z]{2}(-gov)?-[a-z]+(?:-[a-z]+)*-\d+$' }).Count -gt 0) {
    throw 'Specify at least one valid AWS region, for example us-east-1.'
}
$rows = [System.Collections.Generic.List[object]]::new()
foreach ($region in ($Regions | Select-Object -Unique)) {
    $ec2 = Invoke-InventoryQuery ec2 describe-instances $region
    foreach ($reservation in @($ec2.Reservations)) {
        foreach ($instance in @($reservation.Instances)) {
            $nameTag = @($instance.Tags | Where-Object { $_.Key -eq 'Name' } | Select-Object -First 1)
            $rows.Add([pscustomobject]@{ CloudProvider='AWS'; ResourceType='EC2'; ResourceId=$instance.InstanceId; ResourceName=$(if ($nameTag.Count) { $nameTag[0].Value } else { $instance.InstanceId }); Status=$instance.State.Name; Region=$region; Details=$instance.InstanceType })
        }
    }
    $rds = Invoke-InventoryQuery rds describe-db-instances $region
    foreach ($db in @($rds.DBInstances)) {
        $rows.Add([pscustomobject]@{ CloudProvider='AWS'; ResourceType='RDS'; ResourceId=$db.DBInstanceArn; ResourceName=$db.DBInstanceIdentifier; Status=$db.DBInstanceStatus; Region=$region; Details=$db.Engine })
    }
}
$s3 = Invoke-InventoryQuery s3api list-buckets ''
foreach ($bucket in @($s3.Buckets)) {
    $rows.Add([pscustomobject]@{ CloudProvider='AWS'; ResourceType='S3'; ResourceId=$bucket.Name; ResourceName=$bucket.Name; Status='listed'; Region='not queried'; Details='Bucket location is not queried' })
}

# Write only to the explicitly selected local report directory, never to cloud resources.
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$csvPath = Join-Path $OutputDirectory 'inventory.csv'
$jsonPath = Join-Path $OutputDirectory 'inventory.json'
$columns = 'CloudProvider','ResourceType','ResourceId','ResourceName','Status','Region','Details'
if ($rows.Count) { $rows | Export-Csv -LiteralPath $csvPath -NoTypeInformation }
else { ($columns -join ',') | Set-Content -LiteralPath $csvPath }
ConvertTo-Json -InputObject @($rows.ToArray()) -Depth 6 | Set-Content -LiteralPath $jsonPath
Write-Host "Inventory complete: $($rows.Count) resources. CSV: $csvPath JSON: $jsonPath"
