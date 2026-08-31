#requires -Version 7.0
<#
.SYNOPSIS
  .claude/skills를 .codex/skills Codex 브리지로 동기화한다.

.DESCRIPTION
  Claude 스킬을 canonical source로 두고, Codex가 트리거할 수 있는 얇은
  SKILL.md 브리지를 .codex/skills/<skill-name>/에 생성한다.
  name/description frontmatter는 Claude 스킬에서 가져오며, 본문은 실행 시
  대응되는 Claude 스킬을 먼저 읽도록 안내한다.

.EXAMPLE
  pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VaultRoot = Split-Path -Parent $ScriptDir
$ClaudeSkillsDir = Join-Path $VaultRoot '.claude/skills'
$CodexSkillsDir = Join-Path $VaultRoot '.codex/skills'
$GeneratedMarker = '<!-- GENERATED-BY: scripts/sync-codex-skills.ps1 -->'

function Get-Frontmatter {
    param([string]$Text, [string]$File)

    if ($Text -notmatch '(?s)^﻿?---\s*\r?\n(.*?)\r?\n---') {
        throw "frontmatter 블록 없음: $File"
    }
    return $Matches[1]
}

function Get-FrontmatterValue {
    param([string]$Frontmatter, [string]$Key, [string]$File)

    if ($Frontmatter -match "(?m)^\s*$([regex]::Escape($Key))\s*:\s*(.+?)\s*$") {
        return $Matches[1].Trim()
    }
    throw "frontmatter 필드 누락: $Key ($File)"
}

function New-CodexBridge {
    param([string]$SkillName, [string]$Description)

    @"
---
name: $SkillName
description: $Description
---

$GeneratedMarker

# $SkillName

이 파일은 Claude용 스킬을 Codex에서 재사용하기 위한 자동 생성 브리지다.
직접 수정하지 말고 ``.claude/skills/$SkillName/SKILL.md``를 수정한 뒤 ``pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1``를 다시 실행한다.

## 실행 절차

1. 저장소 루트 기준 ``.claude/skills/$SkillName/SKILL.md``를 먼저 끝까지 읽고, 그 내용을 canonical 절차로 따른다.
2. canonical 스킬이 ``RULES.md``, ``index.md``, ``log.md``, ``scripts/...``, ``AI-Sessions/...``를 언급하면 모두 저장소 루트 기준 상대 경로로 해석한다.
3. 스크립트 실행이 필요하면 작업 디렉터리를 저장소 루트로 두고 실행한다.
"@
}

if (-not (Test-Path $ClaudeSkillsDir)) {
    throw ".claude/skills 디렉터리를 찾을 수 없습니다: $ClaudeSkillsDir"
}

New-Item -ItemType Directory -Path $CodexSkillsDir -Force | Out-Null

$claudeSkills = @(Get-ChildItem -LiteralPath $ClaudeSkillsDir -Directory | Sort-Object Name)
if ($claudeSkills.Count -eq 0) {
    Write-Host "동기화할 Claude 스킬이 없습니다: $ClaudeSkillsDir" -ForegroundColor Yellow
    exit 0
}

$synced = 0
foreach ($skillDir in $claudeSkills) {
    $source = Join-Path $skillDir.FullName 'SKILL.md'
    if (-not (Test-Path $source)) {
        Write-Host "건너뜀: SKILL.md 없음 - $($skillDir.Name)" -ForegroundColor Yellow
        continue
    }

    $raw = Get-Content -LiteralPath $source -Raw
    $frontmatter = Get-Frontmatter $raw $source
    $name = Get-FrontmatterValue $frontmatter 'name' $source
    $description = Get-FrontmatterValue $frontmatter 'description' $source

    if ($name -ne $skillDir.Name) {
        Write-Host "경고: 폴더명 '$($skillDir.Name)'과 frontmatter name '$name'이 다릅니다. name 값을 사용합니다." -ForegroundColor Yellow
    }

    $targetDir = Join-Path $CodexSkillsDir $name
    $target = Join-Path $targetDir 'SKILL.md'
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null

    $bridge = New-CodexBridge -SkillName $name -Description $description
    Set-Content -LiteralPath $target -Value $bridge -Encoding utf8
    $synced++
}

Write-Host "Codex 스킬 동기화 완료: ${synced}개 → $CodexSkillsDir" -ForegroundColor Green
