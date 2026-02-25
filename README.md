# Pebble Actions

GitHub Actions for building, testing, and releasing Pebble watch apps.

This repo provides two things:
1. **A composite action** (`setup-pebble`) — installs pebble-tool and the Pebble SDK
2. **A reusable workflow** (`pebble-ci`) — complete CI/CD pipeline with build, screenshots, and release automation

## Quick Start

### Option 1: Reusable Workflow (recommended)

The easiest way to add CI/CD to your Pebble app — one line in your workflow file:

```yaml
# .github/workflows/ci.yml
name: CI
on: [push, pull_request]

jobs:
  ci:
    uses: spr4bhu/pebble-actions/.github/workflows/pebble-ci.yml@v1
    with:
      sdk-version: "latest"
      enable-screenshots: true
```

### Option 2: Composite Action

For custom workflows, use the action directly:

```yaml
# .github/workflows/build.yml
name: Build
on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: spr4bhu/pebble-actions@v1
        id: pebble
      - run: pebble build
      - run: echo "Built with SDK ${{ steps.pebble.outputs.sdk-version }}"
```

## Composite Action Reference

### Inputs

| Input | Default | Description |
|---|---|---|
| `sdk-version` | `"latest"` | SDK version (e.g. `"4.9.127"`). `"latest"` auto-resolves. |
| `pebble-tool-version` | `""` | Pin pebble-tool to a specific version. Empty = latest. |
| `install-emulator-deps` | `"false"` | Install Xvfb for emulator screenshots. |
| `cache-write` | `"true"` | Set to `"false"` for read-only cache (use in matrix jobs). |

### Outputs

| Output | Description |
|---|---|
| `sdk-version` | The resolved SDK version that was installed |

## Reusable Workflow Reference

### Inputs

| Input | Type | Default | Description |
|---|---|---|---|
| `sdk-version` | string | `"latest"` | SDK version to install |
| `pebble-tool-version` | string | `""` | Pin pebble-tool version |
| `project-path` | string | `"."` | Path to the Pebble project directory |
| `enable-screenshots` | boolean | `false` | Take emulator screenshots for each platform |
| `create-release` | boolean | `false` | Create a GitHub Release on tag push |

### Jobs

- **build** — Builds the `.pbw`, detects target platforms from `package.json`, validates the output, uploads as artifact
- **screenshot** (optional) — Boots QEMU emulator for each platform, installs the app, captures a screenshot
- **release** (optional) — Creates a GitHub Release with the `.pbw` and screenshots attached (only on tag pushes)

## Caching

The SDK is cached at `~/.pebble-sdk/SDKs` with a key based on the resolved version and OS:

```
pebble-sdk-4.9.127-Linux
```

When `sdk-version` is `"latest"`, the version is resolved via the SDK API before caching. This ensures the cache key changes when a new SDK is released, preventing stale caches.

For matrix jobs, set `cache-write: "false"` on parallel jobs to avoid cache save race conditions. Only one job (typically the build job) should write the cache.

## Screenshots

The screenshot jobs use QEMU and Xvfb to boot a Pebble emulator, install the built app, and capture a screenshot. The composite action handles Xvfb installation when `install-emulator-deps` is set to `"true"`.

Screenshots are uploaded as artifacts and attached to releases when `create-release` is enabled.

## Release Automation

When `create-release: true` and you push a tag (e.g. `v1.0.0`), the workflow:
1. Builds the `.pbw`
2. Takes screenshots (if enabled)
3. Creates a GitHub Release with the `.pbw` and screenshots attached

## Versioning

This action follows GitHub Actions versioning conventions:

- **`v1`** — Moving tag pointing to the latest `v1.x.x` release (recommended)
- **`v1.0.0`** — Pinned to a specific release

```yaml
# Recommended: always get the latest v1.x
uses: spr4bhu/pebble-actions@v1

# Pinned: specific release
uses: spr4bhu/pebble-actions@v1.0.0
```