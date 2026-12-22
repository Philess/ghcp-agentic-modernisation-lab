#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('backend', 'frontend')]
    [string] $Component,

    [Parameter(Mandatory)]
    [string] $OutputDirectory,

    [ValidateNotNullOrEmpty()]
    [string] $TargetRemote
)

$ErrorActionPreference = 'Stop'

function Invoke-Git {
    & git @args
    if ($LASTEXITCODE -ne 0) {
        throw "git $($args[0]) failed (exit $LASTEXITCODE)."
    }
}

$Component = $Component.ToLowerInvariant()
$source = Split-Path -Parent $PSScriptRoot
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)

if (Test-Path -LiteralPath $output) {
    throw 'OutputDirectory must not already exist. Choose a new directory.'
}
if ((Invoke-Git -C $source rev-parse --is-shallow-repository) -eq 'true') {
    throw 'The source is a shallow clone. Fetch its complete history before exporting.'
}

$manifest = if ($Component -eq 'backend') { 'pom.xml' } else { 'package.json' }
Invoke-Git -C $source cat-file -e "HEAD:${Component}/${manifest}"
Invoke-Git filter-repo --version | Out-Null

$legacy = 'app/Java - Spring Boot/Order Service'
$paths = @('--path', 'LICENSE', '--path', "$Component/", '--path-rename', "${Component}/:")
if ($Component -eq 'frontend') {
    $paths += @('--path', "$legacy/frontend/", '--path-rename', "$legacy/frontend/:")
} else {
    # The legacy Maven directory also contained the frontend and full-stack IDE configs.
    foreach ($path in '.gitignore', 'README.md', 'pom.xml', 'src/') {
        $paths += @('--path', "$legacy/$path")
    }
    $paths += @('--path-rename', "$legacy/:")
}

Invoke-Git clone --no-local --single-branch --no-tags -- $source $output
Invoke-Git -C $output filter-repo @paths
Invoke-Git -C $output branch -M main

if ($PSBoundParameters.ContainsKey('TargetRemote')) {
    Invoke-Git -C $output remote add -- origin $TargetRemote
}

Write-Output "Exported $Component to $output. No push was performed."
