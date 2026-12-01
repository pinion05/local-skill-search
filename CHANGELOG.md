# Changelog

## 1.0.0 — 2026-12-01

- 최초 공개 릴리스. 스킬과 검색 스크립트는 2026-10-28~11-25 부터 로컬에서 사용 중이던 것.
- `oc` 모드 추가: OpenCode 가 실제로 로드한 스킬과 "활성인데 미로드" 후보를 나란히 보여준다.
- `oc-add <이름>` 모드 추가: `skill.use` allow 항목과 적용 절차(백업 → 추가 → JSON 검증 → 리로드 → 확인)를 출력.
  설정 파일은 자동으로 고치지 않는다.
- SKILL.md 에 "OpenCode 노출" 섹션 추가: `opencode.json` `policies` 의 `skill.use` 전면 deny + allow 목록 구조에서는
  목록에 없는 스킬이 로드되지 않는다는 점('활성' ≠ '로드됨'), 새 스킬 제작 시 등록까지가 제작의 일부라는 원칙.
- 실험·배움의 원본 기록: [opencode-team/references/experiments.md](https://github.com/pinion05/opencode-team/blob/main/references/experiments.md) E10.
