# CLAUDE.md

Claude Code 전용 프로젝트 설정입니다.

## 프로젝트 개요

YouTube 영상을 마크다운 파일로 아카이빙하는 CLI 도구.
DB 없이 파일 기반으로 동작하며, 역인덱스 방식으로 키워드를 관리한다.

## 자주 쓰는 명령

### 영상 아카이빙
```bash
./scripts/archive.sh "<YouTube URL>" "<키워드1,키워드2>"
```

### 키워드 검색
```bash
./scripts/search.sh <키워드>
```

### 구독자수 갱신
```bash
./scripts/update_subs.sh
```

## 데이터 구조

| 디렉토리 | 역할 |
|---------|------|
| `videos/` | 영상별 `.md` (frontmatter에 메타데이터) |
| `channels/` | 채널별 `.md` (구독자수, 갱신일) |
| `keywords/` | 역인덱스 — `{키워드}.md` → 영상 ID 목록 |

## 등급 기준

`config.json`의 `interval`과 `grades` 배열로 관리.
`구독자수 ÷ interval`을 내림해서 인덱스로 등급 선택.
마지막 등급이 상한 없는 최하 등급.

## 원칙

- 복잡도 추가 금지 — DB, 웹 서버, 프레임워크 도입하지 않음
- 스크립트 수정 시 `archive.sh` / `search.sh` / `update_subs.sh` 세 파일만 건드림
- `.env`는 절대 커밋하지 않음
- 새 기능은 기존 스크립트 확장 우선, 새 파일 생성은 최소화
