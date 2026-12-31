[CmdletBinding()]
param(
    [Parameter(Mandatory)] [ValidateSet('Install', 'Apply')] [string]$Action,
    [string]$Url,
    [string]$Sha256,
    [string]$SigstoreBundle,
    [string]$IdentityRegex,
    [string]$ExpectedTag,
    [string]$FileName,
    [string]$TargetPath,
    [string]$CachePath,
    [int]$ParentPid = 0,
    [string]$StagePath
)

$ErrorActionPreference = 'Stop'

function Quote-Argument([string]$Value) {
    '"' + $Value.Replace('"', '\"') + '"'
}

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if ($Action -eq 'Install') {
    $uri = $null
    if (![Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -ne 'https' -or $uri.Host -ne 'github.com' -or
        $uri.UserInfo -or $uri.Query -or $uri.Fragment -or
        $uri.AbsolutePath -notin @("/starhollow2008/FloodBox/releases/download/$ExpectedTag/$FileName", "/starhollow2008/Flood-box/releases/download/$ExpectedTag/$FileName", "/FloodBoxApp/FloodBox/releases/download/$ExpectedTag/$FileName") -or
        $ExpectedTag -notin @('stable-test-latest', 'nightly-latest')) {
        throw 'The update URL is not a Flood Box release ZIP.'
    }
    if ($Sha256 -notmatch '^[A-Fa-f0-9]{64}$') { throw 'The update SHA-256 digest is invalid.' }
    if ($FileName -notmatch '^Flood-Box-[A-Za-z0-9._-]+-windows-x64\.zip$' -or
        $FileName.Contains('..') -or [IO.Path]::IsPathRooted($FileName) -or
        [IO.Path]::GetFileName($uri.AbsolutePath) -cne $FileName) {
        throw 'The update filename does not match the release URL.'
    }
    if ($SigstoreBundle -cne "$Url.sigstore.json" -or !$IdentityRegex) {
        throw 'The update signature bundle does not match the release asset.'
    }
    if (!(Test-Path -LiteralPath $TargetPath -PathType Leaf)) { throw 'The installed executable could not be found.' }

    New-Item -ItemType Directory -Force -Path $CachePath | Out-Null
    $archive = Join-Path $CachePath $FileName
    $stage = Join-Path $CachePath ('stage-' + [guid]::NewGuid().ToString('N'))
    & curl.exe --fail --location --proto '=https' --proto-redir '=https' --silent --show-error --retry 2 --max-time 180 --output $archive $Url
    if ($LASTEXITCODE -ne 0) { throw 'Could not download the update package.' }
    $actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $Sha256.ToLowerInvariant()) { throw 'The downloaded package failed its SHA-256 check.' }
    $bundle = "$archive.sigstore.json"
    & curl.exe --fail --location --proto '=https' --proto-redir '=https' --silent --show-error --retry 2 --max-time 60 --output $bundle $SigstoreBundle
    if ($LASTEXITCODE -ne 0) { throw 'Could not download the update signature bundle.' }
    $verifier = Join-Path $PSScriptRoot 'sigstore-verify.exe'
    if (!(Test-Path -LiteralPath $verifier -PathType Leaf)) { throw 'The bundled Sigstore verifier is missing.' }
    & $verifier --bundle $bundle --artifact $archive --identity-regex $IdentityRegex
    if ($LASTEXITCODE -ne 0) { throw 'The update package signature is invalid.' }

    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Expand-Archive -LiteralPath $archive -DestinationPath $stage -Force
    if (!(Test-Path -LiteralPath (Join-Path $stage 'flood-box.exe') -PathType Leaf)) {
        throw 'The update package does not contain flood-box.exe.'
    }
    if (!(Test-Path -LiteralPath (Join-Path $stage 'updater\windows.ps1') -PathType Leaf)) {
        throw 'The update package does not contain its updater helper.'
    }
    if (!(Test-Path -LiteralPath (Join-Path $stage 'updater\sigstore-verify.exe') -PathType Leaf)) {
        throw 'The update package does not contain its Sigstore verifier.'
    }

    $powershell = Join-Path $PSHOME 'powershell.exe'
    $arguments = @(
        '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File',
        (Quote-Argument $PSCommandPath), '-Action', 'Apply',
        '-TargetPath', (Quote-Argument $TargetPath),
        '-StagePath', (Quote-Argument $stage),
        '-ParentPid', [string]$ParentPid
    ) -join ' '
    Start-Process -FilePath $powershell -ArgumentList $arguments -WindowStyle Hidden | Out-Null
    exit 0
}

if ($Action -eq 'Apply') {
    if (!(Test-Path -LiteralPath (Join-Path $StagePath 'flood-box.exe') -PathType Leaf)) {
        throw 'The staged executable is missing.'
    }

    if ($ParentPid -gt 0) {
        while (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue) { Start-Sleep -Milliseconds 250 }
    }

    $programFiles = [IO.Path]::GetFullPath($env:ProgramFiles).TrimEnd('\') + '\'
    $fullTarget = [IO.Path]::GetFullPath($TargetPath)
    if ($fullTarget.StartsWith($programFiles, [StringComparison]::OrdinalIgnoreCase) -and !(Test-Administrator)) {
        $powershell = Join-Path $PSHOME 'powershell.exe'
        $arguments = @(
            '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File',
            (Quote-Argument $PSCommandPath), '-Action', 'Apply',
            '-TargetPath', (Quote-Argument $TargetPath),
            '-StagePath', (Quote-Argument $StagePath),
            '-ParentPid', '0'
        ) -join ' '
        try {
            Start-Process -FilePath $powershell -ArgumentList $arguments -Verb RunAs -WindowStyle Hidden -ErrorAction Stop | Out-Null
        } catch {
            Start-Process -FilePath $TargetPath -WorkingDirectory (Split-Path -Parent $TargetPath) -WindowStyle Hidden | Out-Null
            throw
        }
        exit 0
    }

    $targetDirectory = Split-Path -Parent $TargetPath
    $backup = "$TargetPath.previous"
    $updaterSource = Join-Path $StagePath 'updater\windows.ps1'
    $updaterTarget = Join-Path $targetDirectory 'updater\windows.ps1'
    $updaterBackup = "$updaterTarget.previous"
    $updaterExisted = Test-Path -LiteralPath $updaterTarget -PathType Leaf
    $verifierSource = Join-Path $StagePath 'updater\sigstore-verify.exe'
    $verifierTarget = Join-Path $targetDirectory 'updater\sigstore-verify.exe'
    $verifierBackup = "$verifierTarget.previous"
    $verifierExisted = Test-Path -LiteralPath $verifierTarget -PathType Leaf
    if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Force }
    foreach ($old in @($updaterBackup, $verifierBackup)) {
        if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force }
    }

    Copy-Item -LiteralPath $TargetPath -Destination $backup
    if ($updaterExisted) { Copy-Item -LiteralPath $updaterTarget -Destination $updaterBackup }
    if ($verifierExisted) { Copy-Item -LiteralPath $verifierTarget -Destination $verifierBackup }
    try {
        Copy-Item -LiteralPath (Join-Path $StagePath 'flood-box.exe') -Destination $TargetPath -Force
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $updaterTarget) | Out-Null
        Copy-Item -LiteralPath $updaterSource -Destination $updaterTarget -Force
        Copy-Item -LiteralPath $verifierSource -Destination $verifierTarget -Force
        $started = Start-Process -FilePath $TargetPath -WorkingDirectory $targetDirectory -PassThru
        Start-Sleep -Seconds 8
        $started.Refresh()
        if ($started.HasExited) { throw 'The updated application exited during its startup check.' }
    } catch {
        Copy-Item -LiteralPath $backup -Destination $TargetPath -Force
        if (Test-Path -LiteralPath $updaterBackup) {
            Copy-Item -LiteralPath $updaterBackup -Destination $updaterTarget -Force
        } elseif (!$updaterExisted -and (Test-Path -LiteralPath $updaterTarget)) {
            Remove-Item -LiteralPath $updaterTarget -Force
        }
        if (Test-Path -LiteralPath $verifierBackup) {
            Copy-Item -LiteralPath $verifierBackup -Destination $verifierTarget -Force
        } elseif (!$verifierExisted -and (Test-Path -LiteralPath $verifierTarget)) {
            Remove-Item -LiteralPath $verifierTarget -Force
        }
        Start-Process -FilePath $TargetPath -WorkingDirectory $targetDirectory | Out-Null
        throw
    }
}
