<#
.SYNOPSIS
Run the naptime BYOND test suite on Windows or in WSL.

.DESCRIPTION
Runs in a temporary directory using dm.exe and dd.exe on PATH or in BYOND_BIN.
Use -Verbose to see every case and the total number of checks.
Suites with shell fixtures require Git for Windows.

.PARAMETER Wsl
Run the Linux version of BYOND inside WSL.

.PARAMETER List
List selected case IDs and BYOND forum report links without running tests.

.PARAMETER Trace
Log each individual check with its source file, line number, and outcome.

.PARAMETER Seed
Shuffle the main suite with a seed from 0 to 32767. The stack check runs first.

.PARAMETER Suite
Run diagnostics, progress, or a DME in isolated without its file extension.

.PARAMETER Build
Run a BYOND build listed in builds.txt from BYOND_ROOT. Checks that compiler
and daemon versions match the requested build.

.PARAMETER Filter
Select only cases equal to Filter or starting with Filter/. Allowed characters
are lowercase letters, digits, underscores, and slashes.

.PARAMETER Exact
Match only the case named by -Filter.

.EXAMPLE
.\run.ps1 -Filter pointers -Verbose

.EXAMPLE
.\run.ps1 -Build 515.1637 -Seed 42

.EXAMPLE
.\run.ps1 -Suite strings -List

.NOTES
For -Build, put the binaries in <BYOND_ROOT>\<build>\windows\byond\bin.
Exit codes are 0 for success, 1 for failure, 2 for runner or engine errors,
and 3 if a bug forced a skip, a known failure passed or no tests could run.
#>
[CmdletBinding()]
param(
    [switch]$Wsl,
    [switch]$List,
    [switch]$Trace,
    [switch]$Exact,
    [ValidateRange(0,32767)][int]$Seed,
    [ValidatePattern('^[a-z0-9_]+$')][string]$Suite,
    [ValidatePattern('^\d+\.\d+$')][string]$Build,
    [ValidatePattern('^[a-z0-9_/]+$')][string]$Filter
)

$ErrorActionPreference = 'Stop'
$work = $null
try {
    $shuffle = $PSBoundParameters.ContainsKey('Seed')
    if ($shuffle -and $Suite) { throw 'Only the main suite supports -Seed' }
    if ($Exact -and !$Filter) { throw '-Exact requires -Filter' }
    $flags = foreach ($name in 'list', 'trace', 'verbose', 'exact') {
        if ($PSBoundParameters[$name]) { $name }
    }

    # Share fixture setup with the Bash runner.
    $fixture = $Suite -and (Test-Path -LiteralPath "$PSScriptRoot/isolated/$Suite.sh")
    if ($Wsl -or $fixture -or $Suite -in 'peer', 'http', 'modpath_save') {
        $options = @(foreach ($flag in $flags) { "--$flag" })
        foreach ($name in 'build', 'suite', 'filter', 'seed') {
            if ($PSBoundParameters.ContainsKey($name)) { $options += "--$name", $PSBoundParameters[$name] }
        }
        if ($Wsl) {
            wsl.exe --cd $PSScriptRoot --exec bash ./run.sh @options
        } else {
            $git = Split-Path (Split-Path (Get-Command git.exe).Source)
            $bash = Join-Path $git 'bin/bash.exe'
            if (!(Test-Path $bash)) { throw "Install Git for Windows to run $Suite" }
            & $bash "$PSScriptRoot/run.sh" @options
        }
        exit $LASTEXITCODE
    }

    $bin = $env:BYOND_BIN
    if ($Build) {
        if (!$env:BYOND_ROOT -or $Build -notin (Get-Content "$PSScriptRoot/builds.txt")) {
            throw 'Use a build in builds.txt and set BYOND_ROOT'
        }
        $bin = Join-Path $env:BYOND_ROOT "$Build/windows/byond/bin"
    }
    $world = if ($Suite) { "isolated/$Suite" } else { 'naptime' }
    if (!(Test-Path -LiteralPath "$PSScriptRoot/$world.dme")) { throw "Unknown suite $Suite" }
    $work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $work | Out-Null
    foreach ($item in 'framework', 'compat', 'tests', 'isolated', 'naptime.dme') {
        Copy-Item -Recurse -LiteralPath "$PSScriptRoot/$item" -Destination $work
    }

    function Invoke-NaptimeTool($exe, $arguments) {
        $path = if ($bin) { Join-Path $bin $exe } else { (Get-Command $exe).Source }
        $redirect = @{
            RedirectStandardOutput = "$work/$exe.stdout"
            RedirectStandardError = "$work/$exe.stderr"
        }
        $process = Start-Process -FilePath $path -ArgumentList $arguments -WorkingDirectory $work -NoNewWindow -PassThru @redirect
        if (!$process.WaitForExit(60000)) {
            $process.Kill()
            $process.WaitForExit()
            throw "$exe timed out"
        }
        $process.WaitForExit()
        $lines = Get-Content "$work/$exe.stdout", "$work/$exe.stderr"
        if ($process.ExitCode -ne 0) {
            $lines | Out-Host
            throw "$exe exited with $($process.ExitCode)"
        }
        $lines
    }

    $compiled = Invoke-NaptimeTool 'dm.exe' @("$world.dme")
    if (!(Test-Path "$work/$world.dmb")) {
        $compiled | Out-Host
        throw 'Missing DMB'
    }
    $options = "filter=$Filter"
    if ($shuffle) { $options += "&seed=$Seed" }
    if ($Suite -eq 'files') { $options += '&scratch=1' }
    foreach ($flag in $flags) { $options += "&$flag=1" }
    $arguments = @("$world.dmb", '-close', '-invisible', '-quiet', '-safe', '-ip', '127.0.0.1', '-params', $options)
    $lines = @(Invoke-NaptimeTool 'dd.exe' $arguments)
    foreach ($log in 'naptime.log', 'isolated/naptime.log') {
        if (Test-Path "$work/$log") { $lines += Get-Content "$work/$log" }
    }
    $lines = @($lines -cnotmatch '^The BYOND hub reports that port [0-9]+ is not reachable\.$')
    if ($Build -and !($lines -like "naptime  DM $Build  DD $Build  *")) {
        $lines | Out-Host
        throw 'Unexpected BYOND build'
    }
    if ($lines -match '^(BUG:|runtime error:)') {
        $lines | Out-Host
        throw 'Unexpected engine error'
    }
    $header = @($lines -like 'naptime  DM *')
    if (!$header -or $lines[-1] -ne 'DONE' -or !($lines -match '^([0-9]+ passed .* unavailable|[0-9]+ cases)$')) {
        $lines | Out-Host
        throw 'Incomplete run'
    }
    $start = [array]::IndexOf($lines, $header[0])
    $lines[$start..($lines.Length - 1)]
    switch ($lines[-2]) {
        'RESULT PASS' { exit 0 }
        'RESULT FAIL' { exit 1 }
        'RESULT NEUTRAL' { exit 3 }
        default { exit 2 }
    }
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
} finally {
    if ($work -and (Test-Path $work)) { Remove-Item -LiteralPath $work -Force -Recurse }
}
