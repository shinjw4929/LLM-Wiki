# AI Agent Wiki Index

저장소 전체를 한눈에 보는 카탈로그입니다. 아래 자동 영역은 `build-index.ps1`이 생성하며, 에이전트는 새 wiki 문서를 만들면 이 인덱스에 반영해야 합니다.

## Start Here

- [[RULES]]
- [[CLAUDE]]
- [[AGENTS]]
- [[README]]
- [[log]]

## Repository Structure

- `AI-Sessions/raw/`: 수정하지 않는 1차 자료
- `AI-Sessions/media/images/`: wiki 문서에 첨부하는 사진·그림
- `AI-Sessions/media/videos/`: wiki 문서에 첨부하는 짧은 동영상
- `AI-Sessions/conversations/`: 시간순 세션 인수인계
- `AI-Sessions/wiki/sources/`: raw 자료 요약
- `AI-Sessions/wiki/concepts/`: 반복 사용 개념
- `AI-Sessions/wiki/decisions/`: 의사결정
- `AI-Sessions/wiki/errors/`: 실패와 리스크
- `AI-Sessions/wiki/projects/`: 프로젝트 맥락
- `AI-Sessions/wiki/design/`: 디자인 가이드와 IA
- `AI-Sessions/wiki/dev-tasks/`: 개발 태스크

<!-- AUTO:START — 이 구간은 scripts/build-index.ps1 이 자동 생성합니다. 손으로 고치지 마세요. -->

아직 등록된 문서가 없습니다. (`pwsh -NoProfile -File ./scripts/build-index.ps1` 로 갱신)

<!-- AUTO:END -->

## Skills

일상 작업은 `.claude/skills/`의 스킬로 실행한다. Claude Code·Codex 등 스킬 지원 에이전트에서 자연어로 말해도 description 매칭으로 자동 호출된다.

- `wiki-save` — 작업 맥락 저장 (저장 필터 → 문서 생성 → index/log 갱신)
- `wiki-ingest` — raw 원본을 위키로 정제
- `wiki-query` — 이전 맥락 복원
- `wiki-lint` — 구조·규칙 위반 점검 (lint.ps1 실행)

## Prompt Library

- [[prompts/first-setup]] — 최초 1회 셋업용 프롬프트
