#!/bin/sh
# 배포 전 게이트 — 여기서 실패하면 DeployBar 가 아카이브를 만들지 않는다.
#
# 앱 · 위젯이 함께 Release 로 빌드되는지 본다. 핵심 기능 시험은 DeployBar 가 docs/core-features.json 을 보고 따로 돌린다.
# (CODE_SIGNING_ALLOWED=NO 를 쓰지 않는다 — 실제 배포 경로와 같게 빌드한다.)
set -e
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

echo "▶︎ Release 빌드 (Externalize + 위젯)"
xcodebuild -project Externalize.xcodeproj -scheme Externalize -configuration Release \
  -destination 'generic/platform=iOS Simulator' -quiet build

echo "✅ 게이트 통과 — 배포 가능"
