# Changelog

## 1.1.1 — 2026-12-01

- `issue` 모드: 저장소를 못 찾는 스킬(git remote 없음)에서 `set -e`+`pipefail` 로 조용히 rc 128 로 죽던 것 → 안내 메시지와 rc 1 로 종료.
- 버전 표기 정리: 1.0.1 → 1.1.0(기능 추가) → 1.1.1(수정). 잘못 달린 태그 v1.1.2/v1.1.3 은 삭제.

## 1.1.0 — 2026-12-01

- **자기 개선 원칙 전역 변경**: "바로 수정 후 깃헙에 푸시" → **"그 자리에서 gh 이슈"**. 모든 스킬에 적용되는 규칙을
  "스킬 관리원칙"에 명시 (직접 수정·푸시 금지, 제목 `[스킬] …`, 본문은 상황·기대·실측·제안).
- `skill-search.sh issue <스킬> "제목" [본문|-]`: 스킬 frontmatter 의 `source` (없으면 git remote) 저장소로
  `gh issue create` 를 실행한다.

## 1.0.0 — 2026-12-01

- 최초 공개 릴리스. 스킬과 검색 스크립트는 2026-10-28~11-25 부터 로컬에서 사용 중이던 것.
- `oc` 모드 추가: OpenCode 가 실제로 로드한 스킬과 "활성인데 미로드" 후보를 나란히 보여준다.
- `oc-add <이름>` 모드 추가: `skill.use` allow 항목과 적용 절차(백업 → 추가 → JSON 검증 → 리로드 → 확인)를 출력.
  설정 파일은 자동으로 고치지 않는다.
- SKILL.md 에 "OpenCode 노출" 섹션 추가: `opencode.json` `policies` 의 `skill.use` 전면 deny + allow 목록 구조에서는
  목록에 없는 스킬이 로드되지 않는다는 점('활성' ≠ '로드됨'), 새 스킬 제작 시 등록까지가 제작의 일부라는 원칙.
- 실험·배움의 원본 기록: [opencode-team/references/experiments.md](https://github.com/pinion05/opencode-team/blob/main/references/experiments.md) E10.
