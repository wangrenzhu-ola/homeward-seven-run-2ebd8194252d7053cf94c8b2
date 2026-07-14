#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

test -f Package.swift
test -f HomewardSeven.xcodeproj/project.pbxproj
test -f App/Resources/PrivacyInfo.xcprivacy
test -f App/Info.plist
plutil -lint App/Info.plist App/Resources/PrivacyInfo.xcprivacy >/dev/null
rg -q 'IPHONEOS_DEPLOYMENT_TARGET = 14.0' HomewardSeven.xcodeproj/project.pbxproj
rg -q 'SWIFT_VERSION = 5.0' HomewardSeven.xcodeproj/project.pbxproj
rg -q 'NSCameraUsageDescription' App/Info.plist
rg -q 'NSPrivacyTracking.*false' -U App/Resources/PrivacyInfo.xcprivacy
if rg -n 'sk-kimi-|ghp_|MOONSHOT_API_KEY\s*=|KIMI_API_KEY\s*=' App Sources Tests Package.swift project.yml README.md; then
  echo "credential-like source found" >&2
  exit 1
fi
echo "source_validation=PASS swift=5 deployment_target=14.0 privacy_manifest=present credentials=absent"
