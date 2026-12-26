#!/usr/bin/env bash
# 校验交付 APK：文件存在、非空、输出大小与 SHA-256，并调用 apksigner 验证签名。
set -euo pipefail

APK="${1:-release/beibei-word-release.apk}"

if [[ ! -f "$APK" ]]; then
  echo "ERROR: APK 文件不存在: $APK" >&2
  exit 1
fi

if [[ ! -s "$APK" ]]; then
  echo "ERROR: APK 文件为空: $APK" >&2
  exit 1
fi

SIZE="$(wc -c < "$APK" | tr -d '[:space:]')"
echo "APK: $APK"
echo "SIZE_BYTES: $SIZE"
if command -v sha256sum >/dev/null 2>&1; then
  echo "SHA256: $(sha256sum "$APK" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
  echo "SHA256: $(shasum -a 256 "$APK" | awk '{print $1}')"
fi

find_apksigner() {
  if [[ -n "${APKSIGNER:-}" && -x "${APKSIGNER}" ]]; then
    echo "$APKSIGNER"
    return 0
  fi
  if command -v apksigner >/dev/null 2>&1; then
    command -v apksigner
    return 0
  fi
  local roots=()
  [[ -n "${ANDROID_HOME:-}" ]] && roots+=("$ANDROID_HOME")
  [[ -n "${ANDROID_SDK_ROOT:-}" ]] && roots+=("$ANDROID_SDK_ROOT")
  [[ -n "${LOCALAPPDATA:-}" ]] && roots+=("$LOCALAPPDATA/Android/Sdk")
  roots+=("$HOME/Android/Sdk" "/d/Android/SDK" "/c/Android/Sdk")
  local root candidate
  for root in "${roots[@]}"; do
    [[ -d "$root/build-tools" ]] || continue
    candidate="$(ls -1d "$root"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
    if [[ -n "$candidate" && -x "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
    candidate="$(ls -1d "$root"/build-tools/*/apksigner.bat 2>/dev/null | sort -V | tail -n 1 || true)"
    if [[ -n "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

if APKSIGNER_PATH="$(find_apksigner)"; then
  # apksigner 依赖可用的 JAVA_HOME；环境变量失效时回退到 PATH 中 java 的实际安装目录。
  if [[ -n "${JAVA_HOME:-}" && ! -e "$JAVA_HOME/bin/java" && ! -e "$JAVA_HOME/bin/java.exe" ]]; then
    unset JAVA_HOME
  fi
  if [[ -z "${JAVA_HOME:-}" ]] && command -v java >/dev/null 2>&1; then
    JAVA_HOME="$(java -XshowSettings:properties -version 2>&1 \
      | awk -F'= ' '/java.home =/{print $2}' | tr -d '\r' | head -n 1 || true)"
    [[ -n "$JAVA_HOME" ]] && export JAVA_HOME
  fi
  echo "APKSIGNER: $APKSIGNER_PATH"
  "$APKSIGNER_PATH" verify --verbose --print-certs "$APK"
  echo "APK_SIGNATURE_VERIFIED: OK"
else
  echo "ERROR: 未找到 apksigner，请设置 APKSIGNER 或 Android SDK build-tools 路径" >&2
  exit 1
fi
