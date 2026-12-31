[CmdletBinding()]
param(
    [ValidateSet('validate', 'next-prerelease', 'next-minor', 'next-major', 'release', 'self-test')]
    [string]$Action = 'validate',
    [ValidateSet('auto', 'nightly', 'stable')]
    [string]$Channel = 'auto',
    [switch]$Write,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'

function ConvertTo-FloodBoxVersion {
    param([string]$Value)

    $pattern = '^(?<major>0|[1-9][0-9]*)\.(?<minor>0|[1-9][0-9]*)\.(?<patch>0|[1-9][0-9]*)(?:-(?<letter>[a-g]))?$'
    $match = [regex]::Match($Value, $pattern)
    if (-not $match.Success) {
        throw "Invalid version '$Value'. Expected MAJOR.MINOR.PATCH or MAJOR.MINOR.PATCH-a through -g."
    }

    [pscustomobject]@{
        Major = [int]$match.Groups['major'].Value
        Minor = [int]$match.Groups['minor'].Value
        Patch = [int]$match.Groups['patch'].Value
        Letter = if ($match.Groups['letter'].Success) { $match.Groups['letter'].Value } else { $null }
        Value = $Value
    }
}

function Format-FloodBoxVersion {
    param([int]$Major, [int]$Minor, [int]$Patch, [string]$Letter)

    $value = "$Major.$Minor.$Patch"
    if ($Letter) { $value += "-$Letter" }
    return $value
}

function Get-NextPrereleaseVersion {
    param([string]$Current)

    $version = ConvertTo-FloodBoxVersion $Current
    if (-not $version.Letter) {
        return Format-FloodBoxVersion $version.Major $version.Minor ($version.Patch + 1) 'a'
    }
    if ($version.Letter -eq 'g') {
        return Format-FloodBoxVersion $version.Major $version.Minor ($version.Patch + 1) 'a'
    }
    $nextLetter = [char]([int][char]$version.Letter + 1)
    return Format-FloodBoxVersion $version.Major $version.Minor $version.Patch ([string]$nextLetter)
}

function Get-NextMinorVersion {
    param([string]$Current)
    $version = ConvertTo-FloodBoxVersion $Current
    return Format-FloodBoxVersion $version.Major ($version.Minor + 1) 0 'a'
}

function Get-NextMajorVersion {
    param([string]$Current)
    $version = ConvertTo-FloodBoxVersion $Current
    return Format-FloodBoxVersion ($version.Major + 1) 0 0 'a'
}

function Get-ReleaseVersion {
    param([string]$Current)
    $version = ConvertTo-FloodBoxVersion $Current
    if (-not $version.Letter) { throw "Version '$Current' is already a release." }
    return Format-FloodBoxVersion $version.Major $version.Minor $version.Patch $null
}

function Assert-VersionTests {
    $cases = @(
        @{ Name = 'start next series after stable'; Input = '0.1.0'; Action = 'next'; Expected = '0.1.1-a' }
        @{ Name = 'advance beta letter'; Input = '0.1.0-a'; Action = 'next'; Expected = '0.1.0-b' }
        @{ Name = 'advance final beta letter'; Input = '0.1.0-f'; Action = 'next'; Expected = '0.1.0-g' }
        @{ Name = 'roll patch after g'; Input = '0.1.0-g'; Action = 'next'; Expected = '0.1.1-a' }
        @{ Name = 'roll patch after stable promotion'; Input = '0.1.0'; Action = 'next'; Expected = '0.1.1-a' }
        @{ Name = 'promote to release'; Input = '0.1.0-g'; Action = 'release'; Expected = '0.1.0' }
        @{ Name = 'increment minor'; Input = '0.1.4-b'; Action = 'minor'; Expected = '0.2.0-a' }
        @{ Name = 'increment major'; Input = '0.1.4-b'; Action = 'major'; Expected = '1.0.0-a' }
    )

    foreach ($case in $cases) {
        $actual = switch ($case.Action) {
            'next' { Get-NextPrereleaseVersion $case.Input }
            'release' { Get-ReleaseVersion $case.Input }
            'minor' { Get-NextMinorVersion $case.Input }
            'major' { Get-NextMajorVersion $case.Input }
        }
        if ($actual -ne $case.Expected) {
            throw "Version test '$($case.Name)' failed: expected $($case.Expected), got $actual."
        }
    }

    foreach ($invalid in @('01.2.3', '1.2', '1.2.3-h', '1.2.3-alpha', '1.2.3-')) {
        $rejected = $false
        try { $null = ConvertTo-FloodBoxVersion $invalid } catch { $rejected = $true }
        if (-not $rejected) { throw "Invalid version '$invalid' was accepted." }
    }
    Write-Output "Passed $($cases.Count + 5) version tests."
}

$manifestPath = Join-Path $PSScriptRoot '../package.blood'
$manifest = [IO.File]::ReadAllText((Resolve-Path $manifestPath))
$versionMatch = [regex]::Match($manifest, '(?m)^\s+version:\s*"(?<version>[^"]+)"\s*$')
if (-not $versionMatch.Success) { throw 'Could not find Package.version in package.blood.' }
$currentVersion = $versionMatch.Groups['version'].Value

if ($Action -eq 'self-test') {
    Assert-VersionTests
    exit 0
}

$parsed = ConvertTo-FloodBoxVersion $currentVersion
if ($Channel -eq 'nightly' -and -not $parsed.Letter) {
    throw "Nightly builds require a -a through -g pre-release version, found '$currentVersion'."
}
if ($Channel -eq 'stable' -and $parsed.Letter) {
    throw "Stable releases must not have a pre-release suffix, found '$currentVersion'."
}

$nextVersion = switch ($Action) {
    'validate' { $currentVersion }
    'next-prerelease' { Get-NextPrereleaseVersion $currentVersion }
    'next-minor' { Get-NextMinorVersion $currentVersion }
    'next-major' { Get-NextMajorVersion $currentVersion }
    'release' { Get-ReleaseVersion $currentVersion }
}

if ($Write -and $Action -ne 'validate') {
    $versionStart = $versionMatch.Groups['version'].Index
    $versionEnd = $versionStart + $versionMatch.Groups['version'].Length
    $updatedManifest = $manifest.Substring(0, $versionStart) + $nextVersion + $manifest.Substring($versionEnd)
    [IO.File]::WriteAllText((Resolve-Path $manifestPath), $updatedManifest, [Text.UTF8Encoding]::new($false))
}

$result = [pscustomobject]@{
    version = $nextVersion
    channel = if ($parsed.Letter) { 'beta' } else { 'release' }
    prerelease = [bool]$parsed.Letter
}
if ($Json) {
    $result | ConvertTo-Json -Compress
} else {
    $result | Format-List
}
