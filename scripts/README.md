# scripts — 자동 점검 도구

이 저장소의 규칙(RULES.md)을 **사람·에이전트와 무관하게 기계적으로** 점검하는 PowerShell 스크립트 모음입니다. PowerShell 7+(`pwsh`)가 필요합니다.

## sync-codex-skills.ps1 — Codex 스킬 동기화

```powershell
pwsh -NoProfile -File ./scripts/sync-codex-skills.ps1
```

- **정본은 `.claude/skills/`** 입니다. 이 스크립트가 거기서 `name`/`description`을 읽어 `.codex/skills/`에 **얇은 브리지**(정본을 읽어 따르라는 안내)를 자동 생성합니다.
- 생성물엔 `<!-- GENERATED-BY: ... -->` 마커가 붙습니다. **`.codex/skills/`는 직접 수정하지 말고**, `.claude/skills/`를 고친 뒤 이 스크립트를 다시 실행하세요.
- 이렇게 두 에이전트(Claude Code·Codex)가 같은 정본을 공유해 **미러가 갈리지 않습니다**.

## setup-windows.ps1 — Windows 심볼릭 링크 초기화

```powershell
pwsh -NoProfile -File .\scripts\setup-windows.ps1
```

- `CLAUDE.md`와 `AGENTS.md`를 `RULES.md`에 대한 Windows 파일 심볼릭 링크로 생성하거나 검증합니다.
- 링크 생성 권한이 없으면 Windows 개발자 모드를 켜거나 관리자 PowerShell에서 다시 실행합니다.
- 다른 내용의 일반 파일은 기본적으로 보존하고 중단합니다. 의도적으로 링크로 교체할 때만 `-Force`를 사용합니다.

## setup-macos.sh — macOS 심볼릭 링크 초기화

```sh
./scripts/setup-macos.sh
```

- `CLAUDE.md`와 `AGENTS.md`를 `RULES.md`에 대한 상대 심볼릭 링크로 생성하거나 검증합니다.
- macOS 기본 POSIX 셸과 기본 명령만 사용하며 관리자 권한은 필요하지 않습니다.
- 실행 권한이 유실됐으면 `sh ./scripts/setup-macos.sh`로 실행합니다.
- 다른 내용의 일반 파일은 기본적으로 보존하고 중단합니다. 의도적으로 링크로 교체할 때만 `--force`를 사용합니다.

## lint.ps1 — 저장소 점검

```powershell
pwsh -NoProfile -File ./scripts/lint.ps1
```

검사 항목:

1. wiki/conversations 문서의 frontmatter 존재 + 필수 필드(`type`/`date`/`status`) — `tags` 누락은 WARN(권장)
2. `type` 값과 실제 폴더 위치 일치 (예: `type: decision`은 `decisions/`에)
3. raw 원본 무결성 (`.raw-manifest.json` 해시 대조)
4. 중요 문서의 `index.md` 링크 누락 + index의 깨진 링크
5. 실제 키 패턴(OpenAI/AWS/GitHub/Google/Slack/PEM) 유출
6. `active` 문서가 `superseded` 문서를 참조하는지
7. 동시작업 `lock` 점검 — 2시간 넘은 좀비 lock / 형식 오류 시 WARN
8. `CLAUDE.md`/`AGENTS.md`가 `RULES.md`를 가리키는 심볼릭 링크인지

결과: **FAIL이 1건이라도 있으면 종료코드 1**, 없으면 0. (WARN은 종료코드에 영향 없음)

## build-index.ps1 — index.md 자동 재생성

```powershell
pwsh -NoProfile -File ./scripts/build-index.ps1
```

- `wiki/`(및 `conversations/`) 문서의 frontmatter를 읽어 `index.md`의 카탈로그를 다시 만듭니다.
- `index.md`의 `<!-- AUTO:START -->` ~ `<!-- AUTO:END -->` **구간만** 교체하며, Start Here / Repository Structure / Prompt Library 등 수동 영역은 보존합니다.
- 카테고리별로 묶고, `active → draft → superseded` 순 + 날짜 역순으로 정렬합니다(폐기 문서는 취소선 표시).
- 손으로 index를 갱신하다 누락되는 원본 템플릿의 약점을 없앱니다. `save`/`ingest` 직후 실행하세요.

## build-raw-manifest.ps1 — raw 무결성 기준선 생성

```powershell
pwsh -NoProfile -File ./scripts/build-raw-manifest.ps1
```

- `AI-Sessions/raw/`의 모든 원본 해시를 `.raw-manifest.json`에 기록합니다.
- raw는 **추가 전용**입니다. **새 원본(또는 갱신본 새 파일)을 추가한 직후에만** 다시 실행하세요. 기존 항목 해시는 바뀌지 않습니다(append-only). 자세한 정책은 `RULES.md §2`("raw는 추가 전용 아카이브다").
- 기존 파일이 바뀌면 lint가 "변조 FAIL"로 잡습니다(의도된 동작 — 무단 변경 차단).
- 원본이 갱신되면 덮어쓰지 말고 버전 표기된 새 파일(`...-v2`)을 추가하고, ingest 때 "갱신본"임을 명시합니다(출처 이력 보존 + 기존 위키 페이지 정정·병합).

## 자동 실행으로 강제하기 (선택)

스크립트만 있으면 여전히 손으로 실행해야 합니다. 진짜로 강제하려면 자동 실행 지점에 거세요.

### A. Claude Code Stop 훅

`.claude/settings.json.example`을 `.claude/settings.json`으로 복사하면, 에이전트가 작업을 끝낼 때마다 lint가 자동 실행됩니다. (보안상 직접 활성화해야 합니다.)

### B. git pre-commit 훅

git을 쓴다면 `.git/hooks/pre-commit`에 아래를 넣으세요. 위반이 있으면 커밋이 막힙니다.

```bash
#!/usr/bin/env sh
pwsh -NoProfile -File "$(git rev-parse --show-toplevel)/scripts/lint.ps1" || exit 1
```

(Windows에서 git 훅은 `.sh` 내용이라도 git이 sh로 실행합니다. `pwsh`가 PATH에 있어야 합니다.)
