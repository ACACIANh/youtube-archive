#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# .env 로드
if [ -f "$ROOT_DIR/.env" ]; then
  source "$ROOT_DIR/.env"
fi

if [ -z "${YOUTUBE_API_KEY:-}" ]; then
  echo "오류: .env 파일에 YOUTUBE_API_KEY를 설정해주세요."
  exit 1
fi

URL="${1:-}"
KEYWORDS="${2:-}"

if [ -z "$URL" ] || [ -z "$KEYWORDS" ]; then
  echo "사용법: $0 <YouTube URL> <키워드1,키워드2,...>"
  echo "예시:   $0 \"https://youtube.com/watch?v=xxx\" \"철학,인문학,강의\""
  exit 1
fi

# 영상 ID 추출
VIDEO_ID=""
if [[ "$URL" =~ v=([^&]+) ]]; then
  VIDEO_ID="${BASH_REMATCH[1]}"
elif [[ "$URL" =~ youtu\.be/([^?]+) ]]; then
  VIDEO_ID="${BASH_REMATCH[1]}"
elif [[ "$URL" =~ shorts/([^?]+) ]]; then
  VIDEO_ID="${BASH_REMATCH[1]}"
fi

if [ -z "$VIDEO_ID" ]; then
  echo "오류: YouTube URL에서 영상 ID를 추출할 수 없습니다."
  exit 1
fi

echo "영상 정보 조회 중..."

# 영상 정보 조회
VIDEO_JSON=$(curl -s "https://www.googleapis.com/youtube/v3/videos?id=${VIDEO_ID}&part=snippet,statistics&key=${YOUTUBE_API_KEY}")

TITLE=$(echo "$VIDEO_JSON" | jq -r '.items[0].snippet.title')
CHANNEL_ID=$(echo "$VIDEO_JSON" | jq -r '.items[0].snippet.channelId')
CHANNEL_NAME=$(echo "$VIDEO_JSON" | jq -r '.items[0].snippet.channelTitle')
PUBLISHED_AT=$(echo "$VIDEO_JSON" | jq -r '.items[0].snippet.publishedAt[:10]')

if [ "$TITLE" = "null" ]; then
  echo "오류: 영상을 찾을 수 없습니다. URL 또는 API 키를 확인해주세요."
  exit 1
fi

# 채널 구독자수 조회
CHANNEL_JSON=$(curl -s "https://www.googleapis.com/youtube/v3/channels?id=${CHANNEL_ID}&part=statistics&key=${YOUTUBE_API_KEY}")
SUBSCRIBERS=$(echo "$CHANNEL_JSON" | jq -r '.items[0].statistics.subscriberCount')

# 등급 산정 (구독자수 ÷ interval → 인덱스로 등급 선택)
GRADE=$(jq -r --argjson subs "${SUBSCRIBERS}" '
  .grades[ ([($subs / .interval | floor), (.grades | length - 1)] | min) ]
' "$ROOT_DIR/config.json")

# 키워드 포맷
KEYWORDS_FORMATTED="[$(echo "$KEYWORDS" | sed 's/,/, /g')]"

ARCHIVED_AT=$(date +%Y-%m-%d)

# 영상 파일 저장
VIDEO_FILE="$ROOT_DIR/videos/${VIDEO_ID}.md"
{
  echo "---"
  echo "id: ${VIDEO_ID}"
  echo "title: \"${TITLE}\""
  echo "url: ${URL}"
  echo "channel_id: ${CHANNEL_ID}"
  echo "channel_name: \"${CHANNEL_NAME}\""
  echo "subscribers: ${SUBSCRIBERS}"
  echo "grade: ${GRADE}"
  echo "published_at: ${PUBLISHED_AT}"
  echo "archived_at: ${ARCHIVED_AT}"
  echo "keywords: ${KEYWORDS_FORMATTED}"
  echo "---"
} > "$VIDEO_FILE"

# 채널 파일 저장/갱신
CHANNEL_FILE="$ROOT_DIR/channels/${CHANNEL_ID}.md"
{
  echo "---"
  echo "id: ${CHANNEL_ID}"
  echo "name: \"${CHANNEL_NAME}\""
  echo "subscribers: ${SUBSCRIBERS}"
  echo "updated_at: ${ARCHIVED_AT}"
  echo "---"
} > "$CHANNEL_FILE"

# 역인덱스: 키워드 → 영상 ID 매핑
IFS=',' read -ra KEYWORD_LIST <<< "$KEYWORDS"
for kw in "${KEYWORD_LIST[@]}"; do
  kw="$(echo "$kw" | xargs)"  # 공백 제거
  KEYWORD_FILE="$ROOT_DIR/keywords/${kw}.md"

  if [ -f "$KEYWORD_FILE" ]; then
    # 이미 존재 → 중복 없이 video ID 추가
    CURRENT=$(grep "^videos:" "$KEYWORD_FILE" | sed 's/^videos: \[//' | sed 's/\]//')
    if [[ "$CURRENT" != *"${VIDEO_ID}"* ]]; then
      NEW_LIST="${CURRENT}, ${VIDEO_ID}"
      sed -i '' "s/^videos: .*/videos: [${NEW_LIST}]/" "$KEYWORD_FILE"
    fi
  else
    # 신규 키워드 파일 생성
    {
      echo "---"
      echo "keyword: ${kw}"
      echo "videos: [${VIDEO_ID}]"
      echo "---"
    } > "$KEYWORD_FILE"
  fi
done

echo ""
echo "✓ 아카이빙 완료"
echo "  제목    : ${TITLE}"
echo "  채널    : ${CHANNEL_NAME} (구독자 ${SUBSCRIBERS}명)"
echo "  등급    : ${GRADE}"
echo "  키워드  : ${KEYWORDS_FORMATTED}"
echo "  저장    : ${VIDEO_FILE}"
