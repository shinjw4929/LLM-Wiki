#requires -Version 7.0
<#
.SYNOPSIS
  Windows에서 에이전트 진입 파일을 RULES.md 심볼릭 링크로 초기화한다.

.DESCRIPTION
  CLAUDE.md와 AGENTS.md에는 독립적인 규칙 내용을 두지 않는다.
  두 파일을 저장소 루트 RULES.md에 대한 상대 심볼릭 링크로 만들고 검증한다.

.PARAMETER Force
  기존 일반 파일이나 잘못된 링크를 RULES.md 링크로 교체한다.

.EXAMPLE
  pwsh -NoProfile -File .\scripts\setup-windows.ps1
#>

[CmdletBinding()]
param(
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$vaultRoot = Split-Path -Parent $scriptDir
$rulesFile = Join-Path $vaultRoot 'RULES.md'
$entryNames = 'CLAUDE.md', 'AGENTS.md'

if ($env:OS -ne 'Windows_NT') {
    throw '이 스크립트는 Windows 네이티브 환경에서만 실행할 수 있습니다.'
}

if (-not (Test-Path -LiteralPath $rulesFile -PathType Leaf)) {
    throw "RULES.md를 찾을 수 없습니다: $rulesFile"
}

foreach ($entryName in $entryNames) {
    $entryPath = Join-Path $vaultRoot $entryName
    $existing = Get-Item -Force -LiteralPath $entryPath -ErrorAction SilentlyContinue

    if ($null -ne $existing) {
        $targetValue = if ($existing.LinkType -eq 'SymbolicLink') { [string]@($existing.Target)[0] } else { '' }
        $resolvedTarget = if ([IO.Path]::IsPathRooted($targetValue)) {
            [IO.Path]::GetFullPath($targetValue)
        } elseif ($targetValue) {
            [IO.Path]::GetFullPath((Join-Path $existing.DirectoryName $targetValue))
        } else {
            ''
        }
        $isCorrectLink = $existing.LinkType -eq 'SymbolicLink' -and
            $resolvedTarget.Equals([IO.Path]::GetFullPath($rulesFile), [StringComparison]::OrdinalIgnoreCase)

        if ($isCorrectLink) {
            Write-Host "확인: $entryName -> RULES.md" -ForegroundColor Green
            continue
        }

        $isCheckoutPlaceholder = -not $existing.LinkType -and
            (Get-Content -LiteralPath $entryPath -Raw).Trim() -eq 'RULES.md'

        if (-not $Force -and -not $isCheckoutPlaceholder) {
            throw "$entryName 이 독립 파일 또는 잘못된 링크입니다. 내용을 확인한 뒤 의도적으로 교체하려면 -Force를 사용하세요."
        }

        Remove-Item -Force -LiteralPath $entryPath
    }

    try {
        New-Item -ItemType SymbolicLink -Path $entryPath -Target 'RULES.md' | Out-Null
    } catch {
        throw "$entryName 심볼릭 링크를 만들지 못했습니다. Windows 개발자 모드를 켜거나 관리자 PowerShell에서 다시 실행하세요. 원인: $($_.Exception.Message)"
    }

    Write-Host "생성: $entryName -> RULES.md" -ForegroundColor Green
}

Write-Host 'Windows 초기화 완료: 모든 에이전트 진입 파일이 RULES.md 하나를 사용합니다.' -ForegroundColor Cyan
