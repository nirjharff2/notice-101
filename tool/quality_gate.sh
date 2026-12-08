#!/usr/bin/env bash
set -euo pipefail

# Use Flutter's noninteractive bot path without probing host metadata services.
export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true

cd "$(dirname "${BASH_SOURCE[0]}")/.."
mode="${1:-all}"
case "$mode" in
  all|review|verify|build) ;;
  *) printf 'Usage: bash tool/quality_gate.sh [all|review|verify|build]\n' >&2; exit 2 ;;
esac

expected_version="$(tr -d '[:space:]' < .flutter-version)"
version_metadata="$(flutter --version --machine)"
actual_version="$(printf '%s\n' "$version_metadata" | sed -n 's/.*"frameworkVersion": "\([^"]*\)".*/\1/p')"
if [ "$actual_version" != "$expected_version" ]; then
  printf 'Expected Flutter %s; found %s. Install the version in .flutter-version.\n' "$expected_version" "$actual_version" >&2
  exit 1
fi

dependencies() {
  flutter pub get --enforce-lockfile
}

review() {
  dart tool/review.dart
}

verify() {
  dart run build_runner build
  git diff --exit-code -- '*.g.dart' '*.freezed.dart' pubspec.lock
  untracked_generated="$(git ls-files --others --exclude-standard -- '*.g.dart' '*.freezed.dart')"
  if [ -n "$untracked_generated" ]; then
    printf 'Generated source must be committed:\n%s\n' "$untracked_generated" >&2
    exit 1
  fi
  source_directories=()
  for directory in lib test integration_test tool; do
    if [ -d "$directory" ]; then source_directories+=("$directory"); fi
  done
  dart format --output=none --set-exit-if-changed "${source_directories[@]}"
  flutter analyze --fatal-infos --no-pub
  flutter test --no-pub --coverage --test-randomize-ordering-seed=101
  dart tool/check_coverage.dart coverage/lcov.info 80
}

build() {
  flutter build web --release --no-pub --no-web-resources-cdn
}

case "$mode" in
  review) review ;;
  verify) dependencies; verify ;;
  build) dependencies; build ;;
  all) dependencies; review; verify; build ;;
esac
