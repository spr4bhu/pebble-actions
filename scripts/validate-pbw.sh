#!/usr/bin/env bash
set -euo pipefail

# Validates a .pbw file: checks it exists, is a valid zip, and contains
# the expected platform directories with pebble-app.bin and manifest.json.
#
# Usage: validate-pbw.sh <pbw-path> [expected-platforms]
#   pbw-path:           Path to the .pbw file
#   expected-platforms: Optional space-separated list of platforms to verify
#                       e.g. "aplite basalt chalk diorite emery"

PBW_PATH="${1:-}"
EXPECTED_PLATFORMS="${2:-}"

if [ -z "$PBW_PATH" ]; then
  echo "::error::Usage: validate-pbw.sh <pbw-path> [expected-platforms]"
  exit 1
fi

# 1. File exists
if [ ! -f "$PBW_PATH" ]; then
  echo "::error::PBW file not found: $PBW_PATH"
  exit 1
fi
echo "PBW file exists: $PBW_PATH"

# 2. Valid zip
if ! unzip -t "$PBW_PATH" > /dev/null 2>&1; then
  echo "::error::PBW is not a valid zip file: $PBW_PATH"
  exit 1
fi
echo "PBW is a valid zip"

# 3. Check for platform directories with required files
contents=$(unzip -l "$PBW_PATH" | awk '{print $4}')
found_platforms=()

for entry in $contents; do
  # Match entries like "aplite/pebble-app.bin"
  if [[ "$entry" =~ ^([a-z]+)/pebble-app\.bin$ ]]; then
    platform="${BASH_REMATCH[1]}"
    # Verify manifest.json also exists for this platform
    if echo "$contents" | grep -q "^${platform}/manifest.json$"; then
      found_platforms+=("$platform")
    fi
  fi
done

if [ ${#found_platforms[@]} -eq 0 ]; then
  echo "::error::PBW contains no valid platform directories (expected <platform>/pebble-app.bin + manifest.json)"
  exit 1
fi

echo "Found platforms: ${found_platforms[*]}"

# 4. Check expected platforms if specified
if [ -n "$EXPECTED_PLATFORMS" ]; then
  IFS=' ' read -ra expected_arr <<< "$EXPECTED_PLATFORMS"
  missing=()
  for platform in "${expected_arr[@]}"; do
    found=false
    for fp in "${found_platforms[@]}"; do
      if [ "$fp" = "$platform" ]; then
        found=true
        break
      fi
    done
    if [ "$found" = false ]; then
      missing+=("$platform")
    fi
  done

  if [ ${#missing[@]} -gt 0 ]; then
    echo "::error::Missing expected platforms: ${missing[*]}"
    exit 1
  fi
  echo "All expected platforms present: ${expected_arr[*]}"
fi

echo "PBW validation passed"
