#!/usr/bin/env bash
# Builds the buyer app for the web on Vercel (Vercel has no Flutter built in).
# Vercel → Project → Settings → Environment Variables:
#   API_BASE_URL   e.g. https://meetmyproduct-api.onrender.com/api/v1  (required)
#   FLUTTER_VERSION  optional, defaults to the version below
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.7}"
: "${API_BASE_URL:?Set API_BASE_URL in Vercel → Settings → Environment Variables}"

# Flutter's tool needs unzip and xz to unpack the Dart SDK.
for tool in unzip xz; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    dnf install -y "$tool" >/dev/null 2>&1 || yum install -y "$tool" >/dev/null 2>&1 || true
  fi
done

if [ ! -x ".flutter/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git .flutter
fi
export PATH="$PWD/.flutter/bin:$PATH"

flutter config --no-analytics --enable-web >/dev/null
flutter --version
flutter pub get
flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL"
