# youtube-archive

YouTube 영상을 마크다운 파일로 아카이빙하는 CLI 도구.

영상 URL과 키워드를 입력하면 채널 구독자수 기반으로 등급을 부여하고, 역인덱스 방식으로 키워드를 매핑해 빠른 검색을 지원한다.

---

## 디렉토리 구조

```
youtube-archive/
├── config.json       # 등급 기준 설정
├── .env              # YouTube API 키 (직접 생성)
├── videos/           # 영상별 마크다운
├── channels/         # 채널별 마크다운
├── keywords/         # 역인덱스 (키워드 → 영상 ID 목록)
└── scripts/
    ├── archive.sh    # 영상 아카이빙
    ├── search.sh     # 키워드 검색
    └── update_subs.sh # 구독자수 갱신
```

---

## 시작하기

### 1. API 키 설정

```bash
cp .env.example .env
# .env 파일을 열어 YOUTUBE_API_KEY 값 입력
```

YouTube Data API v3 키는 [Google Cloud Console](https://console.cloud.google.com/apis/credentials)에서 발급.

### 2. 등급 기준 설정

`config.json`에서 `interval`(구독자수 단위)과 등급 목록을 설정한다.

```json
{
  "interval": 40000,
  "grades": ["A", "B", "C", "D", "F"]
}
```

`interval`이 40000이면:

| 등급 | 구독자수 범위 |
|------|-------------|
| A | 0 ~ 39,999 |
| B | 40,000 ~ 79,999 |
| C | 80,000 ~ 119,999 |
| D | 120,000 ~ 159,999 |
| F | 160,000 이상 |

---

## 사용법

### 영상 아카이빙

```bash
./scripts/archive.sh <YouTube URL> <키워드1,키워드2,...>
```

```bash
./scripts/archive.sh "https://youtu.be/OvJp5Z3vCP8" "클로드,코팩"
```

### 키워드 검색

```bash
./scripts/search.sh <키워드>
```

```bash
./scripts/search.sh 클로드
```

출력 예시:
```
「클로드」 관련 영상
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  [B] 방금 나온 클로드 더 똑똑하게 만들어주는 공식 기능. 클로드 Advisor Tool
      채널   : 코드팩토리 (구독자 67000명)
      키워드 : [클로드, 코팩]
      저장일 : 2026-04-10
      링크   : https://youtu.be/OvJp5Z3vCP8

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
총 1개
```

### 구독자수 갱신

```bash
# 수동 갱신
./scripts/update_subs.sh

# 자동 갱신 (매일 새벽 2시)
# crontab -e 에서 아래 줄 추가:
# 0 2 * * * /path/to/scripts/update_subs.sh >> /path/to/update.log 2>&1
```

---

## 데이터 구조

### 영상 파일 (`videos/{video_id}.md`)

```yaml
---
id: OvJp5Z3vCP8
title: "영상 제목"
url: https://youtu.be/OvJp5Z3vCP8
channel_id: UCxxxxx
channel_name: "채널명"
subscribers: 67000
grade: B
published_at: 2026-04-10
archived_at: 2026-04-10
keywords: [클로드, 코팩]
---
```

### 키워드 역인덱스 (`keywords/{keyword}.md`)

```yaml
---
keyword: 클로드
videos: [OvJp5Z3vCP8, anotherVideoId]
---
```

---

## 의존성

- `curl`
- `jq`
