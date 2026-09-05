#requires -Version 7.0
<#
.SYNOPSIS
  wiki/ 문서들의 frontmatter를 읽어 index.md의 카탈로그 영역을 자동 재생성한다.

.DESCRIPTION
  index.md의 <!-- AUTO:START --> ~ <!-- AUTO:END --> 구간만 교체한다.
  Start Here / Repository Structure / Prompt Library 등 수동 영역은 보존된다.
  손으로 갱신하다 누락되는 문제(원본 템플릿의 약점)를 없애기 위한 도구.

.EXAMPLE
  pwsh -NoProfile -File ./scripts/build-index.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$WikiDir   = Join-Path $RepoRoot 'AI-Sessions/wiki'
$ConvDir   = Join-Path $RepoRoot 'AI-Sessions/conversations'
$IndexFile = Join-Path $RepoRoot 'index.md'

# 출력 순서와 제목 (폴더명 → 섹션 표시명)
$sections = [ordered]@{
    'projects'      = 'Projects'
    'decisions'     = 'Decisions'
    'sources'       = 'Sources'
    'concepts'      = 'Concepts'
    'errors'        = 'Errors / Lessons'
    'design'        = 'Design'
    'dev-tasks'     = 'Dev Tasks'
    'conversations' = 'Session Handoffs'
}

function Get-Field {
    param([string]$Frontmatter, [string]$Key)
    if ($Frontmatter -match "(?m)^\s*$Key\s*:\s*(.+?)\s*$") { return $Matches[1].Trim() }
    return $null
}

function Get-Title {
    param([string]$Body, [string]$Fallback)
    if ($Body -match '(?m)^#\s+(.+?)\s*$') { return $Matches[1].Trim() }
    return $Fallback
}

# 문서 한 건을 한 줄 링크로 변환
function Format-Entry {
    param([System.IO.FileInfo]$Doc)
    $raw = Get-Content -LiteralPath $Doc.FullName -Raw
    $fm = ''
    $body = $raw
    if ($raw -match '(?s)^﻿?---\s*\r?\n(.*?)\r?\n---(.*)$') { $fm = $Matches[1]; $body = $Matches[2] }

    $title  = Get-Title $body $Doc.BaseName
    $date   = Get-Field $fm 'date'
    $status = Get-Field $fm 'status'

    $badge = switch ($status) {
        'active'     { '' }
        'draft'      { ' _(draft)_' }
        'superseded' { ' ~~superseded~~' }
        default      { '' }
    }
    $dateStr = if ($date) { " — $date" } else { '' }
    # 정렬 키: active(0)/draft(1)/superseded(2), 그 다음 날짜 역순
    $rank = switch ($status) { 'active' {0} 'draft' {1} 'superseded' {2} default {1} }
    [pscustomobject]@{
        Rank = $rank
        Date = if ($date) { $date } else { '0000-00-00' }
        Line = "- [[$($Doc.BaseName)]] — $title$dateStr$badge"
    }
}

# 섹션별 본문 생성
$blocks = [System.Collections.Generic.List[string]]::new()
$totalDocs = 0

foreach ($folder in $sections.Keys) {
    $dir = if ($folder -eq 'conversations') { $ConvDir } else { Join-Path $WikiDir $folder }
    if (-not (Test-Path $dir)) { continue }

    $docs = @(Get-ChildItem -Path $dir -Recurse -File -Filter *.md)
    if ($docs.Count -eq 0) { continue }

    $entries = @($docs | ForEach-Object { Format-Entry $_ } |
        Sort-Object Rank, @{ Expression = 'Date'; Descending = $true })

    $blocks.Add("## $($sections[$folder])")
    $blocks.Add('')
    foreach ($e in $entries) { $blocks.Add($e.Line) }
    $blocks.Add('')
    $totalDocs += $docs.Count
}

if ($totalDocs -eq 0) {
    $blocks.Add('아직 등록된 문서가 없습니다. (`pwsh -NoProfile -File ./scripts/build-index.ps1` 로 갱신)')
    $blocks.Add('')
}

$autoContent = ($blocks -join "`n").TrimEnd()

# index.md의 AUTO 구간만 교체
$index = Get-Content -LiteralPath $IndexFile -Raw
$pattern = '(?s)(<!-- AUTO:START.*?-->)(.*?)(<!-- AUTO:END -->)'
if ($index -notmatch $pattern) {
    Write-Error "index.md에 <!-- AUTO:START --> / <!-- AUTO:END --> 마커가 없습니다."
    exit 1
}
$replacement = "`$1`n`n$autoContent`n`n`$3"
$updated = [regex]::Replace($index, $pattern, $replacement)

# 줄바꿈을 LF로 정규화하고 파일 끝에는 개행 하나만 유지한다.
$updated = ($updated -replace "`r`n", "`n").TrimEnd([char[]]"`r`n") + "`n"
Set-Content -LiteralPath $IndexFile -Value $updated -Encoding utf8 -NoNewline

Write-Host "index.md 갱신 완료: ${totalDocs}개 문서 카탈로그화" -ForegroundColor Green
