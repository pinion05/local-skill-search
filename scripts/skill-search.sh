#!/usr/bin/env bash
# local-skill-search — 로컬(비활성 포함) 스킬 키워드 검색 + OpenCode 노출 진단
# 모드: list | search <kw>... | grep <regex> | path <name> | cat <name> | oc | oc-add <name> | issue <name> <제목> [본문] | roots
# https://github.com/pinion05/local-skill-search
set -euo pipefail

# ── 검색 루트 수집 (존재하는 것만, realpath 중복 제거 — 루트 심링크 이중 스캔 방지) ──
ROOTS=()
add_root() {
  [ -d "$1" ] || return 0
  local rp; rp="$(realpath "$1" 2>/dev/null)" || return 0
  local e
  for e in "${ROOTS[@]:-}"; do [ "$e" = "$rp" ] && return 0; done
  ROOTS+=("$rp")
}
add_root "$HOME/.pi/agent/skills"
add_root "$HOME/.agents/skills"
add_root "$HOME/.pi/agent/npm/node_modules"
add_root "$HOME/.pi/agent/git"
# 프로젝트 .agents/skills: cwd → git root (없으면 홈까지)
_d="$PWD"
while [ "$_d" != "/" ] && [ "$_d" != "$HOME" ]; do
  add_root "$_d/.agents/skills"
  [ -d "$_d/.git" ] && break
  _d="$(dirname "$_d")"
done

MODE="${1:-help}"; shift || true

# ── 메타데이터 TSV: 상태 \t 이름 \t 경로 \t 설명 ──────────────────────────
collect_tsv() {
  local files=()
  for r in "${ROOTS[@]}"; do
    while IFS= read -r -d '' f; do files+=("$f"); done < <(
      find -L "$r" -type f -name SKILL.md -not -path '*/node_modules/*/node_modules/*' \
        -not -path '*/test/fixtures/*' -not -path '*/.git/*' -not -path '*/tests/fixtures/*' \
        -not -path '*/legacy/unsupported-skills/*' \
        -print0 2>/dev/null
    )
  done
  [ ${#files[@]} -eq 0 ] && return 0

  awk '
    function flush() {
      if (name == "") name = basename(prevfile)
      status = dmi ? "비활성" : "활성"
      # 접힘 설명 정리: 공백 합치기, 앞뒤 따옴표 제거
      gsub(/[ \t]+/, " ", desc); sub(/^ /, "", desc); sub(/ $/, "", desc)
      gsub(/^"/, "", desc); gsub(/"$/, "", desc)
      # 설명은 자르지 않는다 — 자르면 검색이 뒤쪽 키워드(예: "swarm", "스웜")를 놓친다.
      # 표시 폭 제한은 소비 쪽(short 함수)에서 한다.
      printf "%s\t%s\t%s\t%s\n", status, name, prevfile, desc
    }
    function basename(p,   a, n) { n = split(p, a, "/"); return a[n-1] }
    FNR == 1 {
      if (prevfile != "") flush()
      prevfile = FILENAME; infm = 0; fmcnt = 0; name = ""; desc = ""; dmi = 0; descmode = 0
    }
    !infm && fmcnt == 0 && $0 == "---" { infm = 1; fmcnt = 1; next }
    infm && $0 == "---" { infm = 0; next }
    infm {
      # 접힘 description 연속 줄 (들여쓰기)
      if (descmode && /^[ \t]+[^ \t]/) { d = $0; gsub(/^[ \t]+/, "", d); desc = desc " " d; next }
      if (descmode) descmode = 0
      line = $0
      key = line; sub(/:.*/, "", key)
      val = line; sub(/^[^:]*:[ \t]*/, "", val)
      if (key == "name") { gsub(/^["\x27]|["\x27]$/, "", val); if (name == "") name = val }
      else if (key == "description") {
        if (val ~ /^[>|][+-]?[ \t]*$/) { descmode = 1; next }   # > 또는 | 접힘
        gsub(/^"/, "", val); gsub(/"$/, "", val)
        desc = val; descmode = 1; next
      }
      else if (key == "disable-model-invocation" && val ~ /true/) dmi = 1
    }
    END { if (prevfile != "") flush() }
  ' "${files[@]}"
}

# 설명을 지정 폭으로 자르기 (bash ${#s}/${s:0:w} 는 로케일 기준 **문자** 단위 — 한글 안전)
short() { local s="$1" w="${2:-110}"; [ "${#s}" -gt "$w" ] && s="${s:0:$w}…"; printf '%s' "$s"; }

# ── 모드 ─────────────────────────────────────────────────────────────────
case "$MODE" in
  roots)
    if [ ${#ROOTS[@]} -gt 0 ]; then printf '%s\n' "${ROOTS[@]}"; fi
    ;;
  list)
    collect_tsv | sort -t$'\t' -k2,2 -k3,3 | while IFS=$'\t' read -r st nm pth dc; do
      printf '%s  %-28s %s\n' "[$st]" "$nm" "$(short "$dc" 90)"
      printf '%s\n' "      $pth"
    done
    ;;
  search)
    [ $# -ge 1 ] || { echo "usage: skill-search.sh search 키워드..." >&2; exit 1; }
    pat="$(printf '%s|' "$@")"; pat="${pat%|}"   # 키워드들을 | 로 연결(정규식 OR로 확장)
    collect_tsv | awk -F'\t' -v kw="$pat" '
      BEGIN { n = split(kw, K, "|") }
      { low = tolower($2 " " $4); ok = 1
        for (i = 1; i <= n; i++) if (index(low, tolower(K[i])) == 0) { ok = 0; break }
        if (ok) print }' | while IFS=$'\t' read -r st nm pth dc; do
      printf '%s  %-28s %s\n' "[$st]" "$nm" "$(short "$dc" 120)"
      printf '%s\n' "      $pth"
    done
    ;;
  grep)
    [ $# -ge 1 ] || { echo "usage: skill-search.sh grep <정규식>" >&2; exit 1; }
    pat="$1"
    for r in "${ROOTS[@]}"; do
      rg -i --no-heading -e "$pat" -g 'SKILL.md' \
        --glob '!node_modules/*/node_modules/**' --glob '!**/test/fixtures/**' \
        --glob '!**/tests/fixtures/**' --glob '!**/.git/**' --glob '!**/legacy/unsupported-skills/**' "$r" 2>/dev/null \
        | cut -c1-200 || true
    done
    ;;
  grepall)
    [ $# -ge 1 ] || { echo "usage: skill-search.sh grepall <정규식>" >&2; exit 1; }
    pat="$1"
    for r in "${ROOTS[@]}"; do
      rg -i --no-heading -e "$pat" \
        --glob '!node_modules/*/node_modules/**' --glob '!**/test/fixtures/**' \
        --glob '!**/tests/fixtures/**' --glob '!**/.git/**' --glob '!**/legacy/unsupported-skills/**' \
        --glob '!**/.venv/**' --glob '!**/node_modules/**' "$r" 2>/dev/null \
        | cut -c1-200 || true
    done
    ;;
  path)
    [ $# -ge 1 ] || { echo "usage: skill-search.sh path <이름>" >&2; exit 1; }
    q="${1,,}"
    collect_tsv | awk -F'\t' -v q="$q" 'tolower($2) ~ q { print $3 }'
    ;;
  cat)
    [ $# -ge 1 ] || { echo "usage: skill-search.sh cat <이름>" >&2; exit 1; }
    q="${1,,}"
    f="$(collect_tsv | awk -F'\t' -v q="$q" 'tolower($2) == q { print $3; exit }')"
    if [ -z "$f" ]; then
      f="$(collect_tsv | awk -F'\t' -v q="$q" 'tolower($2) ~ q { print $3; exit }')"
    fi
    [ -n "$f" ] && cat "$f" || { echo "스킬을 찾지 못함: $1" >&2; exit 1; }
    ;;
  oc)
    # OpenCode 가 실제로 로드한 스킬 vs 로컬 '활성' 스킬 — 차이가 나면 skill.use allow 목록을 본다
    command -v opencode >/dev/null 2>&1 || { echo "opencode CLI 없음" >&2; exit 1; }
    loaded="$(opencode api skill.list 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for s in (d.get("data") or d):
    print(str(s.get("id")) + "\t" + str(s.get("path") or ""))
' 2>/dev/null || true)"
    if [ -z "$loaded" ]; then
      echo "OpenCode 가 로드한 스킬이 없거나 서버 응답이 없습니다 (opencode service status 확인)"; exit 0
    fi
    echo "== OpenCode 로드됨 =="
    printf '%s\n' "$loaded" | while IFS=$'\t' read -r id p; do printf '  %-28s %s\n' "$id" "$p"; done
    ids="$(printf '%s\n' "$loaded" | cut -f1)"
    echo "== 활성인데 미로드 후보 (skill.use allow 목록 확인 → oc-add <이름>) =="
    n=0
    # (a) 검색 루트 중 OpenCode 도 보는 위치의 활성 스킬
    collect_tsv | while IFS=$'\t' read -r st nm pth dc; do
      [ "$st" = "활성" ] || continue
      case "$(realpath "$pth" 2>/dev/null)" in
        "$HOME"/.agents/skills/*|"$HOME"/.config/opencode/skills/*|"$HOME"/.opencode/skills/*|"$HOME"/.claude/skills/*) ;;
        *) continue ;;
      esac
      grep -qxF -- "$nm" <<<"$ids" && continue
      printf '  %-28s %s\n' "$nm" "$pth"
    done
    # (b) OpenCode 전용 스킬 디렉터리 중 검색 루트에 없는 곳
    for r in "$HOME/.config/opencode/skills" "$HOME/.opencode/skills" "$HOME/.claude/skills"; do
      [ -d "$r" ] || continue
      while IFS= read -r -d '' f; do
        nm="$(awk 'FNR>1 && /^---$/ {exit} FNR>1 && /^name:/ {sub(/^name:[ \t]*/,""); gsub(/^["\x27]|["\x27]$/,""); print; exit}' "$f")"
        [ -n "$nm" ] || nm="$(basename "$(dirname "$f")")"
        grep -qxF -- "$nm" <<<"$ids" && continue
        printf '  %-28s %s\n' "$nm" "$f"
      done < <(find -L "$r" -mindepth 2 -maxdepth 3 -type f -name SKILL.md -print0 2>/dev/null)
    done
    ;;
  oc-add)
    # allow 항목과 적용 절차만 출력 — 설정 파일은 자동 수정하지 않는다
    [ $# -ge 1 ] || { echo "usage: skill-search.sh oc-add <이름>" >&2; exit 1; }
    nm="$1"; cfg="$HOME/.config/opencode/opencode.json"
    echo "대상: $cfg  (없으면 프로젝트 opencode.json 의 policies)"
    if [ -f "$cfg" ] && grep -q "\"resource\": \"$nm\"" "$cfg" 2>/dev/null; then
      echo "* 이미 '$nm' 항목이 있습니다 — 리로드만: opencode reload"
    else
      echo "1) 백업:   cp -p $cfg $cfg.bak-$nm-\$(date +%Y%m%d-%H%M%S)"
      echo "2) policies 배열에 추가:"
      printf '   { "action": "skill.use", "resource": "%s", "effect": "allow" }\n' "$nm"
    fi
    echo "3) 검증·리로드·확인 (JSON 검증 → 리로드는 MCP 를 수 초간 재접속):"
    echo "   python3 -c 'import json; json.load(open(\"$cfg\"))' && opencode reload && opencode api skill.list"
    ;;
  issue)
    # 자기 개선은 이슈로: 스킬 frontmatter 의 source 저장소에 gh issue create (직접 수정·푸시 금지)
    [ $# -ge 2 ] || { echo "usage: skill-search.sh issue <스킬이름> \"제목\" [본문파일|-]" >&2; exit 1; }
    q="${1,,}"; title="$2"; bodyfile="${3:-}"
    f="$(collect_tsv | awk -F'\t' -v q="$q" 'tolower($2) == q { print $3; exit }')"
    [ -n "$f" ] || f="$(collect_tsv | awk -F'\t' -v q="$q" 'tolower($2) ~ q { print $3; exit }')"
    [ -n "$f" ] || { echo "스킬을 찾지 못함: $1" >&2; exit 1; }
    src="$(awk '/^source:/{print $2; exit}' "$f")"
    if [ -z "$src" ]; then
      d="$(dirname "$f")"
      src="$(git -C "$d" remote get-url origin 2>/dev/null | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##' || true)"
      [ -z "$src" ] || src="https://github.com/$src"
    fi
    case "$src" in https://github.com/*) ;; *) echo "저장소를 특정할 수 없음(source/frontmatter 또는 git remote): $src" >&2; exit 1;; esac
    repo="${src#https://github.com/}"; repo="${repo%/}"
    if [ -n "$bodyfile" ]; then
      [ "$bodyfile" = "-" ] && body="$(cat)" || body="$(cat "$bodyfile")"
    else
      body="## 상황
## 기대
## 실측
## 제안"
    fi
    case "$title" in "[스킬]"*) ;; *) title="[스킬] $title";; esac
    command -v gh >/dev/null || { echo "gh CLI 가 없습니다" >&2; exit 1; }
    gh issue create -R "$repo" --title "$title" --body "$body"
    ;;
  help|*)
    sed -n '2,3p' "$0"
    echo "usage: skill-search.sh list | search <kw>... | grep <regex> | grepall <regex> | path <name> | cat <name> | oc | oc-add <name> | issue <name> \"제목\" [본문] | roots"
    ;;
esac
