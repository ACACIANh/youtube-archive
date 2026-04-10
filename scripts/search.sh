#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

KEYWORD="${1:-}"

if [ -z "$KEYWORD" ]; then
  echo "사용법: $0 <키워드>"
  echo "예시:   $0 철학"
  exit 1
fi

KEYWORDS_DIR="$ROOT_DIR/keywords"
VIDEOS_DIR="$ROOT_DIR/videos"

KEYWORD_FILE="$KEYWORDS_DIR/${KEYWORD}.md"

echo ""
echo "「${KEYWORD}」 관련 영상"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "$KEYWORD_FILE" ]; then
  echo "  등록된 영상이 없습니다."
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "총 0개"
  echo ""
  exit 0
fi

# 역인덱스에서 영상 ID 목록 추출
VIDEO_IDS=$(grep "^videos:" "$KEYWORD_FILE" | sed 's/^videos: \[//' | sed 's/\]//' | tr ',' '\n' | xargs)

COUNT=0
for VIDEO_ID in $VIDEO_IDS; do
  VIDEO_FILE="$VIDEOS_DIR/${VIDEO_ID}.md"
  [ -f "$VIDEO_FILE" ] || continue

  TITLE=$(grep "^title:" "$VIDEO_FILE" | sed 's/^title: //' | tr -d '"')
  URL=$(grep "^url:" "$VIDEO_FILE" | sed 's/^url: //')
  GRADE=$(grep "^grade:" "$VIDEO_FILE" | sed 's/^grade: //')
  CHANNEL=$(grep "^channel_name:" "$VIDEO_FILE" | sed 's/^channel_name: //' | tr -d '"')
  SUBS=$(grep "^subscribers:" "$VIDEO_FILE" | sed 's/^subscribers: //')
  KEYWORDS=$(grep "^keywords:" "$VIDEO_FILE" | sed 's/^keywords: //')
  ARCHIVED=$(grep "^archived_at:" "$VIDEO_FILE" | sed 's/^archived_at: //')

  echo ""
  echo "  [${GRADE}] ${TITLE}"
  echo "      채널   : ${CHANNEL} (구독자 ${SUBS}명)"
  echo "      키워드 : ${KEYWORDS}"
  echo "      저장일 : ${ARCHIVED}"
  echo "      링크   : ${URL}"

  COUNT=$((COUNT + 1))
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "총 ${COUNT}개"
echo ""
