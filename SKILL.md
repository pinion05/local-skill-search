---
name: local-skill-search
version: 1.1.1
source: https://github.com/pinion05/local-skill-search
description: "⚠️ 작업 시작 전 필수 선행 도구(Pre-task gate) — 반드시 먼저 사용. 이 머신에는 수백 개의 스킬이 설치돼 있지만 대부분 disable-model-invocation:true라 시스템 프롬프트에 보이지 않는다. 즉 '로드된 스킬에 없다'는 판단은 거의 항상 틀린 것이다. 어떤 실질 과업이든 (웹조사·브라우저 자동화·GUI/컴퓨터 제어·디자인·문서·음성/TTS·주식·메일·서버 운영·크론·기억·게임·전자상거래 등) 시작 전에 이 스킬로 키워드 검색을 먼저 돌려 전용 스킬을 확인하고, 있으면 그 스킬을 read해 그 지시를 따른다. 새 스킬 생성 요청 시에도 중복 확인으로 반드시 먼저 검색. MUST run this FIRST — Use when: any non-trivial task begins, 로드된 스킬로 커버 안 되는 작업, 사용자가 '스킬 있어?', '어떤 스킬 있지?', '스킬 목록', '스킬 찾아줘', 로컬스킬검색 언급. 검색은 한글·영어 병행(claude-design은 design에서만 잡힘), 복합어는 단어 분리('컴퓨터 제어'→'컴퓨터'+'제어'), 안 나오면 grep으로 본문까지."
---

# 로컬스킬검색 (local-skill-search)

로컬 스킬 대부분은 `disable-model-invocation: true` 상태라 자동 로딩·토큰 주입이 없다.
그래서 **작업 전에 이 스킬로 검색**해서 맞는 스킬을 찾아 `read` 도구로 직접 읽고 그 지시를 따르면,
비활성 스킬도 토큰 비용 0으로 사용할 수 있다.

## 검색 스크립트

이 스크립트는 이 스킬 디렉터리 기준 상대경로다 (스킬 경로는 시스템 프롬프트의 location 참고):

```bash
bash <skill-dir>/scripts/skill-search.sh <모드> [인자]
```

| 모드 | 인자 | 설명 |
|---|---|---|
| `list` | 없음 | 전체 스킬: 상태(활성/비활성) · 이름 · 경로 · 설명 |
| `search` | 키워드... | 이름+설명에서 대소문자 무시 AND 검색. 한글 OK |
| `grep` | 정규식 | 모든 SKILL.md 본문 전체에서 검색 (라인 매치 표시) |
| `grepall` | 정규식 | 스킬 디렉터리 전체 파일(SKILL.md + references/·scripts/ 등 부속파일)에서 검색 |
| `path` | 이름 | 해당 스킬의 SKILL.md 절대경로 출력 |
| `cat` | 이름 | 해당 스킬의 SKILL.md 전문 출력 |
| `oc` | 없음 | OpenCode 가 **실제로 로드한** 스킬 + "활성인데 미로드" 후보 |
| `oc-add` | 이름 | OpenCode 노출용 `skill.use` allow 항목과 적용 절차 출력 (설정 자동 수정 안 함) |
| `issue` | 이름, 제목, [본문] | 그 스킬의 `source` 저장소에 `gh issue create` — 자기 개선은 이슈로, 직접 푸시 금지 |
| `roots` | 없음 | 검색 대상 루트 디렉터리 목록 |

검색 대상 루트: `~/.pi/agent/skills`(단일 도서관 `~/.agents/skills` — pi는 `~/.pi/agent/skills` 루트 심링크로 접근, DSH는 user-agents 루트 네이티브 스캔)
`~/.pi/agent/npm/node_modules`와 `~/.pi/agent/git`(패키지 스킬),
프로젝트 `.agents/skills`(cwd에서 git root까지).

상태 표시는 frontmatter 기준: **활성** = `disable-model-invocation` 없음(자동 로딩 가능),
**비활성** = 숨김 처리. 패키지 스킬은 pi 설정에서 활성화돼 있지 않으면 실제 로드되지 않으므로 상태 표시와 다를 수 있다.
**OpenCode 에서는 '활성' ≠ '로드됨'**이다 — 이유는 아래 "OpenCode 노출" 참고. 실제 로드 목록은 `oc` 모드로 본다.

## OpenCode 노출 — "스킬이 있는데 안 보여요"

이 머신의 `~/.config/opencode/opencode.json` 은 `policies` 에서 `skill.use` 를 **전면 deny + 스킬별 allow 목록**으로
묶어 뒀다(시스템 프롬프트를 작게 유지하기 위한 의도된 설계). 그래서 **allow 목록에 없는 스킬은 파일이 있어도
로드되지 않는다** — clone 을 하고 `opencode reload` 를 해도 `opencode api skill.list` 에 안 나온다.
2026-12-01 실측: `opencode-team`, `cheap-agent-swarm` 둘 다 이 벽에 막혔고, `oc` 로 보면 활성인데 미로드된 스킬이 20개 이상.

**스킬을 만들거나 clone 한 뒤 OpenCode 에서 바로 쓰이게 하려면:**

```bash
bash <skill-dir>/scripts/skill-search.sh oc                 # 미로드 후보인지 확인
bash <skill-dir>/scripts/skill-search.sh oc-add <이름>      # 적용 절차 출력
# 1) 설정 백업  2) policies 배열에 { "action": "skill.use", "resource": "<이름>", "effect": "allow" } 추가
# 3) JSON 검증 → opencode reload → opencode api skill.list 에 있는지 확인
```

- `resource` 는 frontmatter 의 `name`(= 디렉터리 이름 = `skill.list` 의 `id`)과 일치해야 한다.
- 설정 파일을 저장하면 자동 리로드되지만, 확실히 하려면 `opencode reload`. **리로드는 MCP 서버를 수 초간 끊었다가 다시 붙인다.**
- 설정 편집은 항상 백업(`opencode.json.bak-<이름>-<시각>`) 후 최소 편집 + JSON 검증. 다른 세션도 같은 파일을 고친다.
- 순서: **안 보이면 먼저 `oc`** (→ 정책 문제). allow 에 이미 있는데도 안 보이면 그제야 frontmatter 를
  로드된 스킬과 비교한다(`name`·`description` 형식, `disable-model-invocation` 유무).

## 워크플로

1. 작업 키워드로 `search` (예: `search KBO 결과`, `search youtube transcript`)
   - **한글·영어 병행 필수**: 컬렉션이 한글 번역 설명과 영어 원문 설명이 섞여 있어 한쪽 언어만 검색하면 절반을 놓친다.
     실측: 디자인→`search design` 7건 vs `search 디자인` 4건(claude-design은 영어만), 컴퓨터→`search computer` 4건(macos/orca-computer-use는 영어만), 반면 수리 노하우는 `search 수리`·grep으로만 잡힘.
   - AND 검색이라 복합어는 0건 나오기 쉬움: "컴퓨터 제어"→`search 컴퓨터` + `search 제어` 또는 `search computer`로 분리.
   - 이름·설명만으론 안 나오면 본문까지: `grep "특정 CLI명|함수명|한글 용어"`
   - references/·스크립트 등 부속파일까지 뒤집어야 하면: `grepall "키워드"`
2. 후보가 있으면 `read`로 해당 `SKILL.md`를 직접 읽는다 (`path 이름` 으로 경로 확인)
3. 그 스킬의 지시를 따른다. 스킬 내 상대경로(`scripts/`, `references/`)는 **그 스킬의 디렉터리** 기준으로 해석
4. 스킬이 활성(discoverable)이면 사용자에게 `/skill:이름` 강제 로드도 안내 가능

## 원칙
- 새 스킬 제작 요청을 받으면 **먼저 `search`로 중복 확인** 후 만든다. 다 만들면 OpenCode 에서 바로 쓰이게
  할지 물어보고, 그렇다면 **`oc-add <이름>` 절차로 allow 목록에 등록**까지가 제작의 일부다 (안 하면 "있는데 안 보이는" 스킬이 된다).
- 검색 결과가 많으면 키워드를 좁히고, 사용자에게 후보 이름·설명만 간단히 보여준다.

## 스킬 관리원칙
- 이 스킬은 https://github.com/pinion05/local-skill-search 가 업스트림이며, 최신버전을 확인해야합니다.
- **자기 개선 = 그 자리에서 gh 이슈.** 어떤 스킬을 쓰다가 불편·잘못된 정보·최적화 포인트를 찾으면 **직접 수정·푸시하지 않고 바로 이슈로 올린다** —
  `bash <skill-dir>/scripts/skill-search.sh issue <스킬이름> "제목" [본문파일|-]` (스킬 frontmatter 의 `source` 저장소로 `gh issue create`).
  제목은 `[스킬] …`, 본문은 상황·기대·실측·제안 4줄. 이 규칙은 모든 스킬에 전역으로 적용된다.
- 텍스트 다이어트 철학 불필요하게 skill.md 의 텍스트가 늘어나는업데이트를 경계합니다.
