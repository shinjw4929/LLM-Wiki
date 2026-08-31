#requires -Version 7.0
<#
.SYNOPSIS
  AI 업무 위키 저장소를 기계적으로 점검하는 lint 스크립트.

.DESCRIPTION
  RULES.md의 규칙을 사람/에이전트와 무관하게 직접 검사한다.
  위반(FAIL)이 하나라도 있으면 종료코드 1, 없으면 0을 반환한다.
  (경고 WARN은 종료코드에 영향 없음)

  검사 항목:
    1. wiki/conversations 문서의 frontmatter 존재 + 필수 필드(type/date/status)
    2. type 값과 실제 폴더 위치 일치
    3. raw 원본 무결성 (.raw-manifest.json 대조)
    4. 중요 문서의 index.md 링크 누락 + index의 깨진 링크
    5. 실제 키 패턴(비밀정보) 유출
    6. active 문서가 superseded 문서를 참조하는지
    7. 동시작업 lock 형식과 경과 시간
    8. CLAUDE.md/AGENTS.md 심볼릭 링크 무결성

.EXAMPLE
  pwsh -NoProfile -File ./scripts/lint.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ── 경로 설정 ────────────────────────────────────────────────
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VaultRoot = Split-Path -Parent $ScriptDir
$WikiDir   = Join-Path $VaultRoot 'AI-Sessions/wiki'
$ConvDir   = Join-Path $VaultRoot 'AI-Sessions/conversations'
$RawDir    = Join-Path $VaultRoot 'AI-Sessions/raw'
$IndexFile = Join-Path $VaultRoot 'index.md'
$Manifest  = Join-Path $VaultRoot '.raw-manifest.json'
$RulesFile = Join-Path $VaultRoot 'RULES.md'

# ── 위반 수집기 ──────────────────────────────────────────────
$violations = [System.Collections.Generic.List[object]]::new()
function Add-Violation {
    param([string]$File, [ValidateSet('FAIL','WARN')][string]$Level, [string]$Message)
    $rel = $File.Replace($VaultRoot + [IO.Path]::DirectorySeparatorChar, '')
    $violations.Add([pscustomobject]@{ File = $rel; Level = $Level; Message = $Message })
}

# ── 기준 데이터 ──────────────────────────────────────────────
$validTypes    = 'source','concept','decision','error','project','design','dev-task','handoff'
$validStatus   = 'draft','active','superseded'
$typeToFolder  = @{
    'source'='sources'; 'concept'='concepts'; 'decision'='decisions'; 'error'='errors'
    'project'='projects'; 'design'='design'; 'dev-task'='dev-tasks'; 'handoff'='conversations'
}
$importantCats = 'decisions','projects','sources'   # index.md 링크가 필수인 카테고리

# frontmatter에서 키 값을 뽑는 헬퍼
function Get-FrontmatterValue {
    param([string]$Frontmatter, [string]$Key)
    if ($Frontmatter -match "(?m)^\s*$Key\s*:\s*(.+?)\s*$") { return $Matches[1].Trim() }
    return $null
}

# ── 검사 대상 문서 수집 (.gitkeep 제외) ─────────────────────
$docFiles = @()
foreach ($dir in @($WikiDir, $ConvDir)) {
    if (Test-Path $dir) {
        $docFiles += Get-ChildItem -Path $dir -Recurse -File -Filter *.md
    }
}

# 상태 추적용 (검사 6에서 사용)
$statusByName = @{}      # BaseName -> status
$linksByDoc   = @{}      # FullName -> [string[]] 본문 내 [[링크]]

# ── 검사 1·2: frontmatter + 폴더 위치 ───────────────────────
foreach ($doc in $docFiles) {
    $raw = Get-Content -LiteralPath $doc.FullName -Raw

    # 본문 [[링크]] 미리 수집
    $linksByDoc[$doc.FullName] = [regex]::Matches($raw, '\[\[([^\]\|]+)') | ForEach-Object { $_.Groups[1].Value.Trim() }

    if ($raw -notmatch '(?s)^﻿?---\s*\r?\n(.*?)\r?\n---') {
        Add-Violation $doc.FullName 'FAIL' 'frontmatter 블록 없음 (--- ... --- 필요)'
        continue
    }
    $fm = $Matches[1]

    $type   = Get-FrontmatterValue $fm 'type'
    $date   = Get-FrontmatterValue $fm 'date'
    $status = Get-FrontmatterValue $fm 'status'
    $tags   = Get-FrontmatterValue $fm 'tags'

    if (-not $type)   { Add-Violation $doc.FullName 'FAIL' '필수 필드 누락: type' }
    if (-not $date)   { Add-Violation $doc.FullName 'FAIL' '필수 필드 누락: date' }
    if (-not $status) { Add-Violation $doc.FullName 'FAIL' '필수 필드 누락: status' }
    # tags는 권장(검색 일관성). 비었거나 빈 배열이면 WARN.
    if (-not $tags -or $tags -match '^\[\s*\]$') {
        Add-Violation $doc.FullName 'WARN' 'tags 권장: 검색 일관성을 위해 1개 이상 다는 것을 권장'
    }

    # 동시작업 lock 검사 (RULES §10): 2시간 넘은 lock은 좀비일 수 있음
    $lock = Get-FrontmatterValue $fm 'lock'
    if ($lock) {
        if ($lock -match '(\d{4}-\d{2}-\d{2}T\d{2}:\d{2})') {
            $lockTime = [datetime]::ParseExact($Matches[1], 'yyyy-MM-ddTHH:mm', $null)
            $ageHours = ((Get-Date) - $lockTime).TotalHours
            if ($ageHours -gt 2) {
                Add-Violation $doc.FullName 'WARN' "좀비 lock 의심: '$lock' ($([math]::Round($ageHours,1))시간 경과) → conversations 확인 후 해제"
            }
        } else {
            Add-Violation $doc.FullName 'WARN' "lock 형식 오류: '$lock' (예: claude-2026-06-14T15:30)"
        }
    }

    if ($type -and $type -notin $validTypes) {
        Add-Violation $doc.FullName 'FAIL' "type 값이 잘못됨: '$type' (허용: $($validTypes -join ', '))"
    }
    if ($date -and $date -notmatch '^\d{4}-\d{2}-\d{2}$') {
        Add-Violation $doc.FullName 'FAIL' "date 형식 오류: '$date' (YYYY-MM-DD 필요)"
    }
    if ($status) {
        if ($status -notin $validStatus) {
            Add-Violation $doc.FullName 'FAIL' "status 값이 잘못됨: '$status' (허용: $($validStatus -join ', '))"
        }
        $statusByName[$doc.BaseName] = $status
    }

    # 검사 2: type ↔ 폴더 위치
    if ($type -and $typeToFolder.ContainsKey($type)) {
        $expected = $typeToFolder[$type]
        if ($doc.Directory.Name -ne $expected) {
            Add-Violation $doc.FullName 'FAIL' "type=$type 인데 $($doc.Directory.Name)/ 에 있음 → $expected/ 로 이동"
        }
    }
}

# ── 검사 3: raw 무결성 ──────────────────────────────────────
if (Test-Path $Manifest) {
    $expected = Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json
    $expectedMap = @{}
    foreach ($p in $expected.PSObject.Properties) {
        $normalizedKey = $p.Name -replace '\\', '/'
        $expectedMap[$normalizedKey] = $p.Value
    }

    $currentFiles = @()
    if (Test-Path $RawDir) {
        $currentFiles = Get-ChildItem -Path $RawDir -Recurse -File | Where-Object { $_.Name -ne '.gitkeep' }
    }
    # 변조/삭제 감지
    foreach ($key in $expectedMap.Keys) {
        $full = Join-Path $VaultRoot $key
        if (-not (Test-Path $full)) {
            Add-Violation $full 'FAIL' 'raw 원본이 삭제됨 (불변 규칙 위반)'
            continue
        }
        $now = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
        if ($now -ne $expectedMap[$key]) {
            Add-Violation $full 'FAIL' 'raw 원본이 변조됨 (불변 규칙 위반)'
        }
    }
    # 매니페스트에 없는 신규 raw (등록 필요 안내)
    foreach ($f in $currentFiles) {
        $rel = $f.FullName.Replace($VaultRoot + [IO.Path]::DirectorySeparatorChar, '') -replace '\\', '/'
        if (-not $expectedMap.ContainsKey($rel)) {
            Add-Violation $f.FullName 'WARN' 'raw 매니페스트에 미등록 → build-raw-manifest.ps1 재실행 필요'
        }
    }
} else {
    Add-Violation $RawDir 'WARN' '.raw-manifest.json 없음 → raw 무결성 검사 생략 (build-raw-manifest.ps1로 생성)'
}

# ── 검사 4: index.md 링크 ───────────────────────────────────
if (Test-Path $IndexFile) {
    $indexText = Get-Content -LiteralPath $IndexFile -Raw
    $indexLinks = [regex]::Matches($indexText, '\[\[([^\]\|]+)') | ForEach-Object { $_.Groups[1].Value.Trim() -replace '^.*/', '' }

    # 4a. 중요 문서가 index에 없는 경우
    foreach ($doc in $docFiles) {
        if ($doc.Directory.Name -in $importantCats -and $doc.BaseName -notin $indexLinks) {
            Add-Violation $doc.FullName 'FAIL' "중요 문서인데 index.md에 링크 없음"
        }
    }
    # 4b. index에 있으나 실제 파일이 없는 깨진 링크
    $allDocNames = @($docFiles | ForEach-Object { $_.BaseName })
    $allDocNames += 'RULES','CLAUDE','AGENTS','README','log','index'
    $allDocNames += (Get-ChildItem (Join-Path $VaultRoot 'prompts') -Filter *.md -ErrorAction SilentlyContinue | ForEach-Object { "prompts/$($_.BaseName)" })
    foreach ($lnk in ($indexLinks | Select-Object -Unique)) {
        $bare = $lnk -replace '^prompts/', ''
        if ($lnk -notin $allDocNames -and "prompts/$bare" -notin $allDocNames -and $bare -notin ($allDocNames -replace '^prompts/','')) {
            Add-Violation $IndexFile 'WARN' "index.md의 깨진 링크: [[$lnk]] (대상 파일 없음)"
        }
    }
} else {
    Add-Violation $IndexFile 'FAIL' 'index.md 없음'
}

# ── 검사 5: 실제 키 패턴 유출 ───────────────────────────────
$secretPatterns = @{
    'OpenAI/Anthropic 키' = 'sk-[A-Za-z0-9_\-]{20,}'
    'AWS access key'      = 'AKIA[0-9A-Z]{16}'
    'GitHub token'        = 'gh[pousr]_[A-Za-z0-9]{36}'
    'Google API key'      = 'AIza[0-9A-Za-z_\-]{35}'
    'Slack token'         = 'xox[baprs]-[0-9A-Za-z\-]{10,}'
    'Private key block'   = '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----'
}
$scanFiles = Get-ChildItem -Path $VaultRoot -Recurse -File -Filter *.md |
    Where-Object { $_.FullName -notlike "*$([IO.Path]::DirectorySeparatorChar)scripts$([IO.Path]::DirectorySeparatorChar)*" }
foreach ($f in $scanFiles) {
    $text = Get-Content -LiteralPath $f.FullName -Raw
    foreach ($name in $secretPatterns.Keys) {
        if ($text -match $secretPatterns[$name]) {
            $hint = $Matches[0].Substring(0, [Math]::Min(8, $Matches[0].Length))
            Add-Violation $f.FullName 'FAIL' "$name 로 의심되는 문자열 발견: ${hint}..."
        }
    }
}

# ── 검사 6: active 문서가 superseded 문서를 참조 ────────────
foreach ($doc in $docFiles) {
    if (($statusByName[$doc.BaseName]) -eq 'active') {
        foreach ($lnk in $linksByDoc[$doc.FullName]) {
            $target = ($lnk -replace '^.*/', '')
            if ($statusByName.ContainsKey($target) -and $statusByName[$target] -eq 'superseded') {
                Add-Violation $doc.FullName 'WARN' "active 문서가 superseded 문서를 참조함: [[$lnk]]"
            }
        }
    }
}

# ── 검사 8: 에이전트 진입 파일 심볼릭 링크 ──────────────────
foreach ($entryName in @('CLAUDE.md', 'AGENTS.md')) {
    $entryPath = Join-Path $VaultRoot $entryName
    if (-not (Test-Path -LiteralPath $entryPath)) {
        Add-Violation $entryPath 'FAIL' '파일 없음 (RULES.md 심볼릭 링크 필요)'
        continue
    }

    $entry = Get-Item -Force -LiteralPath $entryPath
    if ($entry.LinkType -ne 'SymbolicLink') {
        Add-Violation $entryPath 'FAIL' '일반 파일로 존재함 (RULES.md 심볼릭 링크 필요)'
        continue
    }

    $targetValue = [string]@($entry.Target)[0]
    $resolvedTarget = if ([IO.Path]::IsPathRooted($targetValue)) {
        [IO.Path]::GetFullPath($targetValue)
    } else {
        [IO.Path]::GetFullPath((Join-Path $entry.DirectoryName $targetValue))
    }
    if (-not $resolvedTarget.Equals([IO.Path]::GetFullPath($RulesFile), [StringComparison]::OrdinalIgnoreCase)) {
        Add-Violation $entryPath 'FAIL' "잘못된 링크 대상: '$targetValue' (RULES.md 필요)"
    }
}

# ── 결과 출력 ────────────────────────────────────────────────
Write-Host ""
Write-Host "AI Wiki Lint — $VaultRoot" -ForegroundColor Cyan
Write-Host ("=" * 60)

$fails = @($violations | Where-Object Level -eq 'FAIL')
$warns = @($violations | Where-Object Level -eq 'WARN')

if ($violations.Count -eq 0) {
    Write-Host "통과: 위반 없음 ($($docFiles.Count)개 문서 검사)" -ForegroundColor Green
    exit 0
}

foreach ($grp in ($violations | Group-Object File | Sort-Object Name)) {
    $hasFail = @($grp.Group | Where-Object Level -eq 'FAIL').Count -gt 0
    $tag = if ($hasFail) { '[FAIL]' } else { '[WARN]' }
    $color = if ($hasFail) { 'Red' } else { 'Yellow' }
    Write-Host ""
    Write-Host "$tag $($grp.Name)" -ForegroundColor $color
    foreach ($v in $grp.Group) {
        Write-Host "   - $($v.Message)"
    }
}

Write-Host ""
Write-Host ("=" * 60)
Write-Host "요약: 문서 $($docFiles.Count)개 / FAIL $($fails.Count)건 / WARN $($warns.Count)건"

if ($fails.Count -gt 0) { exit 1 } else { exit 0 }
