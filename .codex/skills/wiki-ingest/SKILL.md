---
name: wiki-ingest
description: AI-Sessions/raw/에 새로 들어온 원본 자료를 읽어 위키 문서로 정제한다. 사용자가 "ingest", "이 자료 정리해서 위키에 넣어줘", "raw 읽고 요약해줘", 새 원본을 추가했으니 처리해 달라고 할 때 사용한다. raw 원본은 절대 수정하지 않는다.
---

<!-- GENERATED-BY: scripts/sync-codex-skills.ps1 -->

# wiki-ingest

이 파일은 Claude용 스킬을 Codex에서 재사용하기 위한 자동 생성 브리지다.
직접 수정하지 말고 `.claude/skills/wiki-ingest/SKILL.md`를 수정한 뒤 `pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1`를 다시 실행한다.

## 실행 절차

1. 저장소 루트 기준 `.claude/skills/wiki-ingest/SKILL.md`를 먼저 끝까지 읽고, 그 내용을 canonical 절차로 따른다.
2. canonical 스킬이 `RULES.md`, `index.md`, `log.md`, `scripts/...`, `AI-Sessions/...`를 언급하면 모두 저장소 루트 기준 상대 경로로 해석한다.
3. 스크립트 실행이 필요하면 작업 디렉터리를 저장소 루트로 두고 실행한다.
