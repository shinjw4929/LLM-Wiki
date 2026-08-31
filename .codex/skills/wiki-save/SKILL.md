---
name: wiki-save
description: 현재까지의 작업 맥락을 AI 업무 위키(저장소)에 문서로 기록한다. 사용자가 "저장", "정리해서 남겨", "기록해줘", "save", "옵시디언에 남겨줘" 등 작업 결과를 영구 보존하려 할 때 사용한다. 저장 전 RULES.md의 5가지 저장 필터를 반드시 적용한다.
---

<!-- GENERATED-BY: scripts/sync-codex-skills.ps1 -->

# wiki-save

이 파일은 Claude용 스킬을 Codex에서 재사용하기 위한 자동 생성 브리지다.
직접 수정하지 말고 `.claude/skills/wiki-save/SKILL.md`를 수정한 뒤 `pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1`를 다시 실행한다.

## 실행 절차

1. 저장소 루트 기준 `.claude/skills/wiki-save/SKILL.md`를 먼저 끝까지 읽고, 그 내용을 canonical 절차로 따른다.
2. canonical 스킬이 `RULES.md`, `index.md`, `log.md`, `scripts/...`, `AI-Sessions/...`를 언급하면 모두 저장소 루트 기준 상대 경로로 해석한다.
3. 스크립트 실행이 필요하면 작업 디렉터리를 저장소 루트로 두고 실행한다.
