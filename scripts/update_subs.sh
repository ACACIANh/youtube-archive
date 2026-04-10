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

CHANNELS_DIR="$ROOT_DIR/channels"
VIDEOS_DIR="$ROOT_DIR/videos"
TODAY=$(date +%Y-%m-%d)

if [ -z "$(ls -A "$CHANNELS_DIR"/*.md 2>/dev/null)" ]; then
  echo "등록된 채널이 없습니다."
  exit 0
fi

echo "구독자수 갱신 시작 (${TODAY})"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

for channel_file in "$CHANNELS_DIR"/*.md; do
  [ -f "$channel_file" ] || continue

  CHANNEL_ID=$(grep "^id:" "$channel_file" | sed 's/^id: //')
  CHANNEL_NAME=$(grep "^name:" "$channel_file" | sed 's/^name: //' | tr -d '"')
  OLD_SUBS=$(grep "^subscribers:" "$channel_file" | sed 's/^subscribers: //')

  # 구독자수 조회
  RESPONSE=$(curl -s "https://www.googleapis.com/youtube/v3/channels?id=${CHANNEL_ID}&part=statistics&key=${YOUTUBE_API_KEY}")
  NEW_SUBS=$(echo "$RESPONSE" | jq -r '.items[0].statistics.subscriberCount')

  if [ -z "$NEW_SUBS" ] || [ "$NEW_SUBS" = "null" ]; then
    echo "  ⚠ ${CHANNEL_NAME}: 조회 실패 (스킵)"
    continue
  fi

  # 채널 파일 갱신
  sed -i '' "s/^subscribers: .*/subscribers: ${NEW_SUBS}/" "$channel_file"
  sed -i '' "s/^updated_at: .*/updated_at: ${TODAY}/" "$channel_file"

  # 새 등급 산정 (구독자수 ÷ interval → 인덱스로 등급 선택)
  NEW_GRADE=$(jq -r --argjson subs "${NEW_SUBS}" '
    .grades[ ([($subs / .interval | floor), (.grades | length - 1)] | min) ]
  ' "$ROOT_DIR/config.json")

  # 해당 채널의 영상 파일 전체 갱신
  for video_file in "$VIDEOS_DIR"/*.md; do
    [ -f "$video_file" ] || continue
    if grep -q "^channel_id: ${CHANNEL_ID}" "$video_file"; then
      sed -i '' "s/^subscribers: .*/subscribers: ${NEW_SUBS}/" "$video_file"
      sed -i '' "s/^grade: .*/grade: ${NEW_GRADE}/" "$video_file"
    fi
  done

  echo "  ✓ ${CHANNEL_NAME}: ${OLD_SUBS} → ${NEW_SUBS}명 (등급 ${NEW_GRADE})"
done

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "갱신 완료"
echo ""
echo "cron 자동 갱신 등록 방법 (매일 새벽 2시):"
echo "  crontab -e 에서 아래 줄 추가:"
echo "  0 2 * * * ${SCRIPT_DIR}/update_subs.sh >> ${ROOT_DIR}/update.log 2>&1"
