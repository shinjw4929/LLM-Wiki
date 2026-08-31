#requires -Version 7.0
<#
.SYNOPSIS
  AI-Sessions/raw/ 안의 모든 원본 파일 해시를 기록해 .raw-manifest.json 을 만든다.

.DESCRIPTION
  lint.ps1의 raw 무결성 검사(검사 3)가 이 매니페스트와 현재 해시를 대조한다.
  raw는 추가 전용(append-only)이다. 새 원본(또는 갱신본 새 파일)을 추가한 직후에만
  이 스크립트를 다시 실행한다. 기존 항목 해시는 바뀌지 않는다.
  raw 정책은 RULES.md §2("raw는 추가 전용 아카이브다")를 따른다.
  (기존 파일이 바뀌면 변조로 간주되므로, raw를 수정·삭제하지 말 것.)

.EXAMPLE
  pwsh -NoProfile -File ./scripts/build-raw-manifest.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VaultRoot = Split-Path -Parent $ScriptDir
$RawDir    = Join-Path $VaultRoot 'AI-Sessions/raw'
$Manifest  = Join-Path $VaultRoot '.raw-manifest.json'

$map = [ordered]@{}
if (Test-Path $RawDir) {
    $files = Get-ChildItem -Path $RawDir -Recurse -File | Where-Object { $_.Name -ne '.gitkeep' } | Sort-Object FullName
    foreach ($f in $files) {
        $rel  = $f.FullName.Replace($VaultRoot + [IO.Path]::DirectorySeparatorChar, '') -replace '\\', '/'
        $hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        $map[$rel] = $hash
    }
}

$map | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $Manifest -Encoding utf8
Write-Host "raw 매니페스트 갱신 완료: $($map.Count)개 파일 → $Manifest" -ForegroundColor Green
