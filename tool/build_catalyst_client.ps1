$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$buildOutput = Join-Path $projectRoot 'build\web'
$clientOutput = Join-Path $projectRoot 'client'

Push-Location $projectRoot
try {
    Write-Host 'Building Flutter web release...'
    flutter build web --release --base-href / --no-pub

    if (-not (Test-Path -LiteralPath $buildOutput)) {
        throw "Flutter did not create the expected output folder: $buildOutput"
    }

    if (Test-Path -LiteralPath $clientOutput) {
        Remove-Item -LiteralPath $clientOutput -Recurse -Force
    }
    New-Item -ItemType Directory -Path $clientOutput | Out-Null
    Copy-Item -Path (Join-Path $buildOutput '*') -Destination $clientOutput -Recurse -Force

    $package = @{
        name = 'Balnadu'
        version = '1.0.0'
        description = 'Balnadu Jain Stories'
        homepage = 'index.html'
    } | ConvertTo-Json
    Set-Content -LiteralPath (Join-Path $clientOutput 'client-package.json') `
        -Value $package -Encoding UTF8

    Write-Host "Catalyst client generated at $clientOutput"
    Write-Host 'Commit the client/ folder when deploying directly from GitHub.'
}
finally {
    Pop-Location
}
