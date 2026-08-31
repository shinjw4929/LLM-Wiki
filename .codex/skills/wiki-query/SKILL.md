---
name: wiki-query
description: 위키(저장소)를 참조해 이전 작업 맥락을 복원한다. 사용자가 "query", "어디까지 했지", "이전 맥락 불러와줘", "이어서 작업하자", 새 세션을 시작하며 지난 진행 상황을 알고 싶을 때 사용한다.
---

<!-- GENERATED-BY: scripts/sync-codex-skills.ps1 -->

# wiki-query

이 파일은 Claude용 스킬을 Codex에서 재사용하기 위한 자동 생성 브리지다.
직접 수정하지 말고 `.claude/skills/wiki-query/SKILL.md`를 수정한 뒤 `pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1`를 다시 실행한다.

## 실행 절차

1. 저장소 루트 기준 `.claude/skills/wiki-query/SKILL.md`를 먼저 끝까지 읽고, 그 내용을 canonical 절차로 따른다.
2. canonical 스킬이 `RULES.md`, `index.md`, `log.md`, `scripts/...`, `AI-Sessions/...`를 언급하면 모두 저장소 루트 기준 상대 경로로 해석한다.
3. 스크립트 실행이 필요하면 작업 디렉터리를 저장소 루트로 두고 실행한다.
