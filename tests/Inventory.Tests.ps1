BeforeAll {
    $scriptPath = Join-Path $PSScriptRoot '..' 'cloud-resource-inventory-reporter.ps1'
    $fixtures = Join-Path $PSScriptRoot '..' 'fixtures'
}
Describe 'Offline inventory' {
    It 'reports EC2, RDS and S3 without changing fixtures' {
        $before = Get-ChildItem $fixtures -File | Get-FileHash | Select-Object -ExpandProperty Hash
        $output = Join-Path $TestDrive 'report'
        & $scriptPath -FixtureDirectory $fixtures -OutputDirectory $output -Regions us-east-1
        $rows = @(Import-Csv (Join-Path $output 'inventory.csv'))
        $rows.Count | Should -Be 3
        @($rows.ResourceType | Sort-Object) | Should -Be @('EC2','RDS','S3')
        $json = Get-Content (Join-Path $output 'inventory.json') -Raw | ConvertFrom-Json
        @($json).Count | Should -Be 3
        $after = Get-ChildItem $fixtures -File | Get-FileHash | Select-Object -ExpandProperty Hash
        $after | Should -Be $before
    }
    It 'fails when a required fixture is missing' {
        { & $scriptPath -FixtureDirectory $TestDrive -OutputDirectory (Join-Path $TestDrive 'bad') } | Should -Throw '*Missing fixture*'
    }
}
