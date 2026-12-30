<#
.SYNOPSIS
    Zero-token handoff discovery and Git-state drift detector.
.DESCRIPTION
    Finds *handoff*.md files under docs/plans/, extracts Status, Branch, and HEAD
    metadata, and compares them against live Git state.
#>
[CmdletBinding()]
param(
    [string]$Query = '',
    [int]$Limit = 10,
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
    $branchRaw = git rev-parse --abbrev-ref HEAD 2>$null
    $branch = if ($LASTEXITCODE -eq 0 -and $branchRaw) { $branchRaw.Trim() } else { 'unborn' }
    $headRaw = git rev-parse --short HEAD 2>$null
    $hasCommits = ($LASTEXITCODE -eq 0 -and [bool]$headRaw)
    $headSha = if ($hasCommits) { $headRaw.Trim() } else { 'no-commits' }
    $dirtyCount = @(git status --porcelain 2>$null | Where-Object { $_ -and $_.Trim() -ne '' }).Count
    $recentCommits = if ($hasCommits) { @(git log -n 5 --format='%h %cs %s' 2>$null) } else { @() }

    $searchDir = Join-Path $repoRoot 'docs\plans'
    $files = @()
    if (Test-Path $searchDir) {
        $files = @(Get-ChildItem -Path $searchDir -File -Filter '*.md' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match 'handoff' })
    }

    if ($Query) {
        $escaped = [regex]::Escape($Query)
        $files = @($files | Where-Object { $_.Name -match $escaped -or $_.FullName -match $escaped })
    }

    $files = @($files | Sort-Object LastWriteTime -Descending | Select-Object -First $Limit)
    $rows = @()

    foreach ($f in $files) {
        $rel = $f.FullName.Substring($repoRoot.Length).TrimStart('\') -replace '\\', '/'
        $lineCount = (Get-Content -Path $f.FullName -ErrorAction SilentlyContinue | Measure-Object -Line).Lines
        $headLines = Get-Content -Path $f.FullName -TotalCount 25 -ErrorAction SilentlyContinue

        $recStatus = '-'
        $recBranch = '-'
        $recHead = '-'
        foreach ($hl in $headLines) {
            if ($hl -match '^\s*[-*]?\s*(?:\*\*)?Status:(?:\*\*)?\s*`?([A-Za-z0-9 _\-]+)`?\s*$') { $recStatus = $Matches[1].Trim() }
            if ($hl -match '^\s*[-*]?\s*(?:\*\*)?Branch:(?:\*\*)?\s*`?([A-Za-z0-9._/\-]+)`?\s*$') { $recBranch = $Matches[1].Trim() }
            if ($hl -match '^\s*[-*]?\s*(?:\*\*)?HEAD:(?:\*\*)?\s*`?([0-9a-fA-F]{7,40})`?\s*$') { $recHead = $Matches[1].Trim() }
        }

        $flags = @()
        if ($recBranch -ne '-' -and $recBranch -ne $branch) {
            $flags += "BRANCH_MISMATCH($recBranch vs $branch)"
        }
        if ($recHead -ne '-' -and -not $headSha.StartsWith($recHead, [System.StringComparison]::OrdinalIgnoreCase) -and -not $recHead.StartsWith($headSha, [System.StringComparison]::OrdinalIgnoreCase)) {
            $ahead = git rev-list --count "$recHead..HEAD" 2>$null
            if ($LASTEXITCODE -eq 0 -and $ahead -and [int]$ahead -gt 0) {
                $flags += "COMMITS_SINCE_HANDOFF($ahead)"
            } else {
                $flags += "HEAD_MISMATCH($recHead vs $headSha)"
            }
        }
        if ($lineCount -gt 120) { $flags += "LARGE(${lineCount}L)" }

        $rows += [PSCustomObject]@{
            File   = $rel
            Status = $recStatus
            Branch = $recBranch
            HEAD   = $recHead
            Lines  = $lineCount
            Flags  = if ($flags.Count -gt 0) { $flags -join ', ' } else { 'IN_SYNC' }
        }
    }

    if ($Json) {
        [PSCustomObject]@{
            Branch        = $branch
            HEAD          = $headSha
            DirtyFiles    = $dirtyCount
            RecentCommits = $recentCommits
            Handoffs      = $rows
        } | ConvertTo-Json -Depth 4
        return
    }

    Write-Output "REPO: branch=$branch  head=$headSha  dirty=$dirtyCount"
    if ($rows.Count -eq 0) {
        Write-Output 'HANDOFFS: none found under docs/plans/'
    } else {
        Write-Output 'HANDOFFS:'
        foreach ($r in $rows) {
            Write-Output "  - $($r.File) | status=$($r.Status) | head=$($r.HEAD) | lines=$($r.Lines) | $($r.Flags)"
        }
    }
    Write-Output 'RECENT_COMMITS:'
    foreach ($c in $recentCommits) { Write-Output "  $c" }
}
finally {
    Pop-Location
}
