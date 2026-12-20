#!/usr/bin/env bash
set -euo pipefail

# بناء Flutter الرسمي فقط؛ المفاتيح العامة لا تمنح أي تجاوز لسياسات RLS.
repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
flutter_version="3.47.7"
flutter_directory="$repository_root/.cache/flutter-$flutter_version"
if ! command -v flutter >/dev/null 2>&1; then
  if [[ ! -x "$flutter_directory/bin/flutter" ]]; then
    mkdir -p "$repository_root/.cache"
    git clone --depth 1 --branch "$flutter_version" \
      https://github.com/flutter/flutter.git "$flutter_directory"
  fi
  export PATH="$flutter_directory/bin:$PATH"
fi
cd "$repository_root/frontend/greencare"
flutter --version
flutter pub get
flutter gen-l10n
flutter build web --release --dart-define-from-file=config/runtime.public.json
