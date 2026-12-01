# local-skill-search

로컬에 깔린 수백 개의 에이전트 스킬을 **작업 전에 먼저 훑게 만드는 선행 게이트(pre-task gate)** 스킬.
대부분의 스킬이 `disable-model-invocation: true` 라 시스템 프롬프트에 안 보이는데, 이 스킬의
검색 스크립트로 이름·설명·본문·부속파일까지 뒤져서 찾은 뒤 `read` 로 직접 읽어 쓴다(토큰 비용 0).

덤으로 **"스킬이 있는데 OpenCode 에 안 보여요"** 문제의 진단·해결 절차도 여기 있다.

## 모드

```bash
bash ~/.agents/skills/local-skill-search/scripts/skill-search.sh <모드> [인자]
```

| 모드 | 설명 |
|---|---|
| `list` | 전체 스킬: 활성/비활성 · 이름 · 경로 · 설명 |
| `search <키워드>...` | 이름+설명 AND 검색(한글 OK, 대소문자 무시) |
| `grep <정규식>` / `grepall <정규식>` | SKILL.md 본문 / 스킬 디렉터리 전체 |
| `path <이름>` / `cat <이름>` | 경로 / 전문 |
| `oc` | OpenCode 가 **실제로 로드한** 스킬 + "활성인데 미로드" 후보 |
| `oc-add <이름>` | OpenCode 노출용 `skill.use` allow 항목과 적용 절차 출력 (설정 자동 수정 안 함) |
| `roots` | 검색 대상 루트 |

검색 루트: `~/.agents/skills`(pi 는 `~/.pi/agent/skills` 심링크), `~/.pi/agent/npm/node_modules`,
`~/.pi/agent/git`, 프로젝트 `.agents/skills`.

## OpenCode 노출 — '활성' ≠ '로드됨'

`opencode.json` 의 `policies` 를 `skill.use` 전면 deny + 스킬별 allow 목록으로 쓰고 있으면
**목록에 없는 스킬은 clone·리로드를 해도 로드되지 않는다** (시스템 프롬프트를 작게 유지하는 설계).
`opencode-team`, `cheap-agent-swarm` 모두 이 벽에 막혔고, `oc` 로 보면 활성인데 미로드된 스킬이 20개 이상.

```bash
bash ~/.agents/skills/local-skill-search/scripts/skill-search.sh oc              # 진단
bash ~/.agents/skills/local-skill-search/scripts/skill-search.sh oc-add <이름>   # 절차 출력
# 백업 → policies 에 {"action":"skill.use","resource":"<이름>","effect":"allow"} 추가
# → JSON 검증 → opencode reload → opencode api skill.list 확인
```

## 설치

```bash
git clone https://github.com/pinion05/local-skill-search ~/.agents/skills/local-skill-search
```

설치 폴더가 곧 git clone 이다. 갱신:

```bash
git -C ~/.agents/skills/local-skill-search pull
```

OpenCode 에서 자동 로딩되게 하려면 위 `oc-add` 절차로 allow 목록에 등록한다.
검색 루트는 이 머신 기준(`~/.pi`, `~/.agents`)이라 다른 환경이면 스크립트 상단의 `add_root` 줄을 맞춘다.

## 구성

```
SKILL.md                  게이트 지시 · 모드 · 검색 팁 · OpenCode 노출 절차 · 원칙
scripts/skill-search.sh   검색/진단 스크립트 (bash + awk + rg, python3 은 oc 모드에서만)
CHANGELOG.md
```

## 라이선스

MIT
