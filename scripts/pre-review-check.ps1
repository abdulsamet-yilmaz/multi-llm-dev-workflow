<#
.SYNOPSIS
    Change-aware deterministic pre-review verification gate (generic template).
.DESCRIPTION
    Classifies changed files relative to BaseRef (plus working tree and untracked files),
    prints high-risk review flags, and runs only the relevant checks. Customize the
    command blocks below to match your project stack.
#>
[CmdletBinding()]
param(
    [string]$BaseRef = '',
    [switch]$Full,
    [switch]$DryRun,
    [switch]$Json
)

$ErrorActionPreference = 'Continue'
$repoRoot = (git rev-parse --show-toplevel 2>$null)
if (-not $repoRoot) {
    Write-Error 'Not inside a Git repository.'
    exit 1
}
$repoRoot = $repoRoot.Trim()
Push-Location $repoRoot

try {
    $branch = (git rev-parse --abbrev-ref HEAD 2>$null).Trim()
    $headSha = (git rev-parse --short HEAD 2>$null).Trim()

    $diffBase = $BaseRef
    if (-not $diffBase) {
        if ($branch -ne 'main' -and (git rev-parse --verify main 2>$null)) {
            $diffBase = 'main'
        } elseif ($branch -ne 'master' -and (git rev-parse --verify master 2>$null)) {
            $diffBase = 'master'
        } else {
            $diffBase = 'HEAD'
        }
    }

    $changedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    if ($diffBase -ne 'HEAD') {
        foreach ($f in (git diff --name-only "$diffBase...HEAD" 2>$null)) {
            if ($f -and $f.Trim()) { [void]$changedSet.Add(($f.Trim() -replace '\\', '/')) }
        }
    }

    foreach ($line in (git status --porcelain --untracked-files=all 2>$null)) {
        if (-not $line -or $line.Length -lt 4) { continue }
        $pathPart = $line.Substring(3).Trim()
        if ($pathPart -match ' -> ') { $pathPart = ($pathPart -split ' -> ')[-1].Trim() }
        $pathPart = $pathPart.Trim('"') -replace '\\', '/'
        if ($pathPart -and $pathPart -notmatch '^(node_modules/|dist/|bin/|obj/)') {
            [void]$changedSet.Add($pathPart)
        }
    }

    $changedFiles = @($changedSet | Sort-Object)
    $cats = [ordered]@{
        Docs       = @()
        Frontend   = @()
        Backend    = @()
        Migrations = @()
        Security   = @()
        Scripts    = @()
    }

    foreach ($f in $changedFiles) {
        $isDoc = ($f -match '\.md$' -or $f -match '^docs/')
        if ($isDoc) { $cats.Docs += $f }
        if ($f -match '^frontend/') { $cats.Frontend += $f }
        if ($f -match '^backend/') { $cats.Backend += $f }
        if ($f -match 'Migrations?/') { $cats.Migrations += $f }
        if (-not $isDoc -and $f -match '(Auth|Identity|OAuth|Audit|Security|Permission|Policy)') { $cats.Security += $f }
        if ($f -match '\.ps1$|\.sh$|\.yml$|\.yaml$') { $cats.Scripts += $f }
    }

    $flags = @()
    if ($cats.Migrations.Count -gt 0) { $flags += 'HIGH_STAKES:MIGRATIONS' }
    if ($cats.Security.Count -gt 0) { $flags += 'HIGH_STAKES:SECURITY_OR_AUDIT' }
    if ($changedFiles.Count -gt 25) { $flags += "LARGE_DIFF($($changedFiles.Count)_FILES)" }

    $tier = if ($flags -match 'HIGH_STAKES') { 'high-stakes-review (High effort)' } else { 'standard-review (Medium effort)' }

    $plannedChecks = @()
    if ($Full -or $cats.Frontend.Count -gt 0) {
        $plannedChecks += [PSCustomObject]@{ Name = 'frontend-lint-type-test'; Command = 'npm --prefix frontend run lint; npm --prefix frontend test; npm --prefix frontend run build' }
    }
    if ($Full -or $cats.Backend.Count -gt 0) {
        $plannedChecks += [PSCustomObject]@{ Name = 'backend-unit-tests'; Command = 'dotnet test --filter "Category!=Database" --no-restore' }
    }
    if ($cats.Scripts.Count -gt 0) {
        $plannedChecks += [PSCustomObject]@{ Name = 'powershell-syntax'; Command = 'Parse-check changed .ps1 files via System.Management.Automation.Language.Parser' }
    }

    $results = @()
    if (-not $DryRun) {
        foreach ($chk in $plannedChecks) {
            if ($chk.Name -eq 'powershell-syntax') {
                $parseErrors = @()
                foreach ($psFile in ($cats.Scripts | Where-Object { $_ -match '\.ps1$' })) {
                    $fullPsPath = Join-Path $repoRoot $psFile
                    if (-not (Test-Path -LiteralPath $fullPsPath)) { continue }
                    $tokens = $null
                    $errs = $null
                    [void][System.Management.Automation.Language.Parser]::ParseFile($fullPsPath, [ref]$tokens, [ref]$errs)
                    if ($errs -and $errs.Count -gt 0) { $parseErrors += "$psFile ($($errs.Count) error(s))" }
                }
                $results += [PSCustomObject]@{
                    Name   = $chk.Name
                    Status = if ($parseErrors.Count -eq 0) { 'PASS' } else { 'FAIL' }
                    Detail = if ($parseErrors.Count -eq 0) { 'All changed .ps1 files parse cleanly.' } else { $parseErrors -join '; ' }
                }
            } else {
                # Customize execution for your local repository layout before running in CI.
                $results += [PSCustomObject]@{
                    Name   = $chk.Name
                    Status = 'SKIPPED_TEMPLATE'
                    Detail = "Customize command: $($chk.Command)"
                }
            }
        }
    }

    if ($Json) {
        [PSCustomObject]@{
            Branch       = $branch
            HEAD         = $headSha
            BaseRef      = $diffBase
            ChangedCount = $changedFiles.Count
            SuggestedTier = $tier
            Flags        = $flags
            Planned      = $plannedChecks
            Results      = $results
        } | ConvertTo-Json -Depth 4
        return
    }

    Write-Output "PRE-REVIEW: branch=$branch  head=$headSha  base=$diffBase  files=$($changedFiles.Count)"
    Write-Output "SUGGESTED_TIER: $tier"
    if ($flags.Count -gt 0) { Write-Output "FLAGS: $($flags -join ', ')" }
    Write-Output "PLANNED_CHECKS: $(if ($plannedChecks.Count -eq 0) { 'none' } else { ($plannedChecks.Name -join ', ') })"
    if ($DryRun) {
        foreach ($p in $plannedChecks) { Write-Output "  [DRY] $($p.Name): $($p.Command)" }
    } else {
        foreach ($r in $results) { Write-Output "  [$($r.Status)] $($r.Name): $($r.Detail)" }
    }
}
finally {
    Pop-Location
}
