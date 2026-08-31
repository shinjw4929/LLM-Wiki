# LLM Wiki

여러 AI 에이전트(Claude Code, Codex 등)와 사람이 **같은 업무 맥락을 공유**하며 일하는 Obsidian 기반 AI 업무 지식 베이스입니다.

질의할 때마다 원본을 다시 검색하는 RAG와 달리, 지식을 한 번 정제해 **영속적인 위키로 축적**합니다. (Andrej Karpathy의 *LLM Wiki* 패턴을 업무용으로 재구성)

## 핵심 특징

- **단일 규칙 출처** — 모든 작업 규칙은 [`RULES.md`](RULES.md) 하나에. `CLAUDE.md`/`AGENTS.md`는 Windows·macOS 심볼릭 링크로 같은 파일을 열어 에이전트 간 동작이 갈리지 않습니다.
- **raw / wiki 분리** — `raw/`는 읽기 전용 불변 원본, `wiki/`는 가공된 지식.
- **5가지 저장 필터** — 저장 가치가 있는 정보만 남겨 지식 베이스 오염을 방지.
- **frontmatter 필수 + 자동 점검** — 메타데이터 누락·위치 오류·키 유출·raw 변조를 `lint.ps1`이 기계적으로 차단.
- **에이전트 스킬** — `wiki-save` / `wiki-ingest` / `wiki-query` / `wiki-lint`. Claude Code·Codex 등에서 자연어로 말해도 자동 호출.
- **index 자동 생성** — 문서 frontmatter를 읽어 `index.md` 카탈로그를 스크립트로 재생성(수동 갱신 누락 방지).

## 폴더 구조

이 폴더 자체가 git 저장소이자 Obsidian vault이자 Claude 프로젝트입니다(세 루트 정렬).

```text
LLM-Wiki/                  # = git repo = Obsidian vault = Claude 프로젝트
├── README.md              # (이 파일)
├── RULES.md               # 모든 에이전트 공통 규칙 (single source of truth)
├── CLAUDE.md              # Claude Code 진입점 → RULES.md 심볼릭 링크
├── AGENTS.md              # Codex 등 진입점 → RULES.md 심볼릭 링크
├── index.md               # 저장소 카탈로그 (build-index.ps1이 생성)
├── log.md                 # 작업 로그
├── .claude/skills/        # wiki-save / ingest / query / lint
├── scripts/               # OS별 초기화·lint·index·raw 무결성 도구
├── prompts/               # 최초 1회 셋업 프롬프트
├── AI-Sessions/
│   ├── raw/               # 불변 1차 자료
│   ├── media/             # wiki 첨부 자료
│   │   ├── images/        # 사진·그림
│   │   └── videos/        # 짧은 동영상
│   ├── conversations/     # 시간순 세션 인수인계
│   └── wiki/              # sources·concepts·decisions·errors·projects·design·dev-tasks
```

## 빠른 시작

1. Obsidian에서 **이 폴더(LLM-Wiki)** 를 `Open folder as vault`로 엽니다.
2. 같은 폴더에서 Claude Code를 실행합니다.
3. 최초 1회 [`prompts/first-setup.md`](prompts/first-setup.md)의 프롬프트를 붙여넣어 규칙·구조를 학습시킵니다.
4. 이후엔 "저장해줘"(→ `wiki-save`), "점검해줘"(→ `wiki-lint`)처럼 자연어로, 또는 `/wiki-*` 스킬로 운용합니다.

### 운영체제별 초기화

#### Windows

이 템플릿은 Windows의 PowerShell 7에서 바로 실행하며, `CLAUDE.md`와 `AGENTS.md`는 `RULES.md`를 가리키는 파일 심볼릭 링크입니다. 압축 해제나 복사 과정에서 링크가 일반 파일로 바뀌었다면 Windows 개발자 모드를 켜거나 관리자 PowerShell을 연 뒤 다음 명령으로 복구합니다.

```powershell
pwsh -NoProfile -File .\scripts\setup-windows.ps1
```

스크립트는 독립적인 규칙 파일을 덮어쓰지 않습니다. 링크 대신 다른 내용의 일반 파일이 있으면 중단하며, 이를 의도적으로 교체할 때만 `-Force`를 붙입니다.

#### macOS

macOS에서는 Git이 보통 심볼릭 링크를 그대로 복원합니다. 압축 해제나 복사 과정에서 링크가 일반 파일로 바뀌었다면 다음 POSIX 셸 스크립트로 복구합니다. 관리자 권한은 필요하지 않습니다.

```sh
./scripts/setup-macos.sh
```

실행 권한이 유실된 경우에는 `sh ./scripts/setup-macos.sh`로 실행할 수 있습니다. 독립적인 규칙 파일을 의도적으로 링크로 교체할 때만 `--force`를 붙입니다.

## 기본 작업 (에이전트 스킬)

일상 작업은 `.claude/skills/`의 스킬로 실행합니다. 규칙 본문은 `RULES.md`가 단일 출처이며, 스킬은 그 절차를 실행합니다.

| 스킬 | 역할 |
|------|------|
| `wiki-save` | 현재 작업 맥락 저장 (5필터 → 문서 생성 → index/log 갱신) |
| `wiki-ingest` | `raw/` 원본을 읽어 wiki 문서로 정제 |
| `wiki-query` | index/log/wiki를 참조해 이전 맥락 복원 |
| `wiki-lint` | 구조·규칙 위반 점검 (`lint.ps1` 실행) |

## 자동화 스크립트 (PowerShell 7+)

```powershell
pwsh -NoProfile -File ./scripts/lint.ps1                 # 구조·규칙 위반 점검
pwsh -NoProfile -File ./scripts/build-index.ps1          # index.md 재생성
pwsh -NoProfile -File ./scripts/build-raw-manifest.ps1   # raw 무결성 기준선
```

`lint.ps1`을 git pre-commit 훅이나 Claude Code Stop 훅(`.claude/settings.json.example` 참고)에 걸면 위반을 자동 차단할 수 있습니다.

## 참고

이 프로젝트는 Andrej Karpathy의 [LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) 패턴을 참고했습니다. 원문은 저장소에 복제하지 않고 최초 셋업 때 공식 Gist를 한 번 읽습니다.
