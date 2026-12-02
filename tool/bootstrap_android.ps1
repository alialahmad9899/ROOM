$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw "Flutter SDK is not in PATH. Install Flutter 3.50 stable or later, then reopen PowerShell."
}

if (Test-Path (Join-Path $repoRoot "android")) {
    throw "The android folder already exists. This script will not overwrite it."
}

$tempProject = Join-Path $env:TEMP ("orbit_android_host_" + [guid]::NewGuid().ToString("N"))

try {
    flutter create --no-pub --platforms=android --org=com.orbitai --project-name=app $tempProject
    if ($LASTEXITCODE -ne 0) {
        throw "flutter create failed with exit code $LASTEXITCODE"
    }

    Copy-Item -Path (Join-Path $tempProject "android") -Destination (Join-Path $repoRoot "android") -Recurse
    $manifestPath = Join-Path $repoRoot "android/app/src/main/AndroidManifest.xml"
    if (-not (Test-Path $manifestPath)) {
        throw "Android scaffold was not generated correctly."
    }

    $manifestContent = Get-Content -Path $manifestPath -Raw
    if ($manifestContent -notmatch "android.permission.INTERNET") {
        $applicationPattern = [regex]::new('(?m)^\s*(<application\b)')
        $manifestContent = $applicationPattern.Replace(
            $manifestContent,
            '    <uses-permission android:name="android.permission.INTERNET" />' +
                [Environment]::NewLine + '    $1',
            1
        )
        $manifestContent = [regex]::Replace(
        $manifestContent,
        'android:label="[^"]+"',
        'android:label="ORBIT AI"',
        1
    )
    Set-Content -Path $manifestPath -Value $manifestContent -Encoding utf8
    }

    Write-Host "Android project files generated and internet permission added."
    Write-Host "Next run: flutter pub get; flutter analyze; flutter test; flutter build apk --debug"
}
finally {
    if (Test-Path $tempProject) {
        Remove-Item -Path $tempProject -Recurse -Force
    }
}
