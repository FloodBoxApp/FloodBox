[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('stable', 'nightly')]
    [string]$Channel,
    [ValidateSet('windows-x64', 'macos-arm64', 'linux-x64')]
    [string]$Platform = 'windows-x64',
    [uint64]$BuildNumber = 0,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$configPath = Join-Path $root 'assets/branding/channels.json'
$brandingPath = Join-Path $root 'branding.blood'
$packagePath = Join-Path $root 'package.blood'

$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$selection = $config.$Channel
if (-not $selection) { throw "Branding channel '$Channel' is not defined in channels.json." }

$iconPath = Join-Path $root $selection.icon
if (-not (Test-Path -LiteralPath $iconPath -PathType Leaf)) {
    throw "The $Channel executable icon does not exist: $($selection.icon)"
}

$constantNames = [ordered]@{
    INK_RGB = 'ink'
    DARK_RGB = 'dark'
    FOAM_RGB = 'foam'
    ACCENT_RGB = 'accent'
    SURFACE_RGB = 'surface'
    RAISED_RGB = 'raised'
    BORDER_RGB = 'border'
    MUTED_RGB = 'muted'
    PRIMARY_HOVER_RGB = 'primary_hover'
    PRIMARY_PRESSED_RGB = 'primary_pressed'
    SECONDARY_HOVER_RGB = 'secondary_hover'
    SELECTED_HOVER_RGB = 'selected_hover'
    DANGER_HOVER_RGB = 'danger_hover'
}

$package = [IO.File]::ReadAllText($packagePath)
$versionMatch = [regex]::Match($package, '(?m)^\s+version:\s*"(?<value>[^"]+)"\s*$')
if (-not $versionMatch.Success) { throw 'Could not find Package.version in package.blood.' }
$version = $versionMatch.Groups['value'].Value
$identityRegex = '^https://github\.com/(starhollow2008/FloodBox|FloodBoxApp/FloodBox)/\.github/workflows/release\.yml@refs/(heads/(Stable|Nightly)|tags/v[0-9][0-9A-Za-z.-]*)$'
$identityPattern = [regex]::new($identityRegex)
$validIdentities = @(
    'https://github.com/starhollow2008/FloodBox/.github/workflows/release.yml@refs/heads/Stable'
    'https://github.com/starhollow2008/FloodBox/.github/workflows/release.yml@refs/heads/Nightly'
    'https://github.com/starhollow2008/FloodBox/.github/workflows/release.yml@refs/tags/v0.1.0'
    'https://github.com/starhollow2008/FloodBox/.github/workflows/release.yml@refs/tags/v0.1.0-a'
    'https://github.com/FloodBoxApp/FloodBox/.github/workflows/release.yml@refs/heads/Stable'
    'https://github.com/FloodBoxApp/FloodBox/.github/workflows/release.yml@refs/heads/Nightly'
    'https://github.com/FloodBoxApp/FloodBox/.github/workflows/release.yml@refs/tags/v0.1.0'
)
$invalidIdentities = @(
    'https://github.com/another-owner/Flood-box/.github/workflows/release.yml@refs/heads/Nightly'
    'https://github.com/starhollow2008/Flood-box/.github/workflows/ci.yml@refs/heads/Nightly'
    'https://github.com/starhollow2008/FloodBox/.github/workflows/release.yml@refs/heads/main'
    'http://github.com/starhollow2008/Flood-box/.github/workflows/release.yml@refs/heads/Stable'
)
foreach ($identity in $validIdentities) {
    if (!$identityPattern.IsMatch($identity)) { throw "Release identity regex rejected expected identity: $identity" }
}
foreach ($identity in $invalidIdentities) {
    if ($identityPattern.IsMatch($identity)) { throw "Release identity regex accepted an untrusted identity: $identity" }
}

$lines = @(
    'namespace flood_box.branding'
    ''
    '/// Generated from assets/branding/channels.json by scripts/set-channel.ps1.'
    "pub const PRODUCT_NAME: str = `"$($selection.product_name)`""
    "pub const RELEASE_CHANNEL: str = `"$($selection.release_channel)`""
    "pub const VERSION: str = `"$version`""
    "pub const BUILD_NUMBER: u64 = ${BuildNumber}u64"
    "pub const PLATFORM: str = `"$Platform`""
    "pub const RELEASE_SIGNER_IDENTITY_REGEX: str = r#`"$identityRegex`"#"
)
foreach ($constant in $constantNames.GetEnumerator()) {
    $hex = [string]$config.ui_colors.($constant.Value)
    if ($hex -notmatch '^[0-9A-Fa-f]{6}$') {
        throw "Invalid RGB color '$hex' for '$($constant.Value)' in channels.json."
    }
    $lines += "pub const $($constant.Key): u32 = 0x${hex}u32"
}
$expectedBranding = ($lines -join "`n") + "`n"

foreach ($field in @('icon', 'product')) {
    $pattern = '(?m)^(\s+' + [regex]::Escape($field) + ':\s*")(?<value>[^\"]+)("\s*)$'
    $match = [regex]::Match($package, $pattern)
    if (-not $match.Success) { throw "Could not find Windows $field metadata in package.blood." }
    $value = if ($field -eq 'icon') { $selection.icon } else { $selection.product_name }
    $start = $match.Groups['value'].Index
    $end = $start + $match.Groups['value'].Length
    $package = $package.Substring(0, $start) + $value + $package.Substring($end)
}

$currentBranding = [IO.File]::ReadAllText($brandingPath)
if ($CheckOnly) {
    if ($currentBranding -cne $expectedBranding) { throw "branding.blood does not match the '$Channel' channel. Run scripts/set-channel.ps1 -Channel $Channel." }
    if ((Get-Content -LiteralPath $packagePath -Raw) -cne $package) {
        throw "package.blood does not match the '$Channel' executable metadata. Run scripts/set-channel.ps1 -Channel $Channel."
    }
    foreach ($expected in @(
        "pub const VERSION: str = `"$version`""
        "pub const BUILD_NUMBER: u64 = ${BuildNumber}u64"
        "pub const PLATFORM: str = `"$Platform`""
        "pub const RELEASE_SIGNER_IDENTITY_REGEX: str = r#`"$identityRegex`"#"
    )) {
        if ($currentBranding -notmatch [regex]::Escape($expected)) {
            throw "branding.blood does not match version/build/platform metadata. Run scripts/set-channel.ps1 -Channel $Channel -Platform $Platform -BuildNumber $BuildNumber."
        }
    }
} else {
    [IO.File]::WriteAllText($brandingPath, $expectedBranding, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($packagePath, $package, [Text.UTF8Encoding]::new($false))
}

[pscustomobject]@{
    channel = $Channel
    product = $selection.product_name
    icon = $selection.icon
    version = $version
    build = $BuildNumber
    platform = $Platform
    mode = if ($CheckOnly) { 'validated' } else { 'applied' }
} | Format-List
