#!/bin/sh

set -eu

force=0

usage() {
    printf '%s\n' 'Usage: ./scripts/setup-macos.sh [--force]'
}

if [ "$#" -gt 1 ]; then
    usage >&2
    exit 2
fi

case "${1-}" in
    '') ;;
    -f|--force) force=1 ;;
    -h|--help)
        usage
        exit 0
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac

if [ "$(uname -s)" != 'Darwin' ]; then
    printf '%s\n' '이 스크립트는 macOS에서만 실행할 수 있습니다.' >&2
    exit 1
fi

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
vault_root=$(CDPATH= cd "$script_dir/.." && pwd -P)
rules_file="$vault_root/RULES.md"

if [ ! -f "$rules_file" ]; then
    printf 'RULES.md를 찾을 수 없습니다: %s\n' "$rules_file" >&2
    exit 1
fi

for entry_name in CLAUDE.md AGENTS.md; do
    entry_path="$vault_root/$entry_name"

    if [ -L "$entry_path" ]; then
        link_target=$(readlink "$entry_path")
        if [ "$link_target" = 'RULES.md' ]; then
            printf '확인: %s -> RULES.md\n' "$entry_name"
            continue
        fi

        if [ "$force" -ne 1 ]; then
            printf '%s\n' "$entry_name 이 잘못된 심볼릭 링크입니다. 확인 후 의도적으로 교체하려면 --force를 사용하세요." >&2
            exit 1
        fi
        rm -f "$entry_path"
    elif [ -e "$entry_path" ]; then
        is_checkout_placeholder=0
        if [ -f "$entry_path" ] && [ "$(cat "$entry_path")" = 'RULES.md' ]; then
            is_checkout_placeholder=1
        fi

        if [ "$force" -ne 1 ] && [ "$is_checkout_placeholder" -ne 1 ]; then
            printf '%s\n' "$entry_name 이 독립 파일입니다. 내용을 확인한 뒤 의도적으로 교체하려면 --force를 사용하세요." >&2
            exit 1
        fi
        rm -f "$entry_path"
    fi

    ln -s 'RULES.md' "$entry_path"
    printf '생성: %s -> RULES.md\n' "$entry_name"
done

printf '%s\n' 'macOS 초기화 완료: 모든 에이전트 진입 파일이 RULES.md 하나를 사용합니다.'
