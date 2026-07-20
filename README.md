# winget-app-installer

A simple, transparent bulk app installer for Windows, powered by [winget](https://learn.microsoft.com/windows/package-manager/winget/). Tick the apps you want, click **Install** — winget pulls each one from its official source and installs it silently. Think of it as a homemade [Ninite](https://ninite.com/) you fully control.

Includes a **GUI app** and a set of **editable scripts** (Windows + Linux).

![App Installer GUI](docs/screenshot.png)

## Features

- 🖥️ **Desktop GUI** — checkbox list grouped by category, search filter, live install log, progress bar
- 📦 **winget-powered** — official sources, silent installs, skips apps already installed
- ✏️ **Fully editable** — add/remove apps by editing one list; no scraping, no bundled binaries
- 🐧 **Linux script too** — auto-detects apt / dnf / pacman / zypper, with flatpak fallback

## Quick start

**Option A — single .exe (easiest):** grab `AppInstaller.exe` from the [latest release](../../releases/latest), double-click it, approve the admin prompt, and go. No PowerShell or scripts needed.

**Option B — scripts:**

1. Download `AppInstaller.ps1` and `AppInstaller.bat` (keep them in the same folder).
2. Double-click **`AppInstaller.bat`** and approve the admin prompt.
3. Tick the apps you want, then click **Install Selected**.

> Requires Windows 10/11 with **App Installer** (winget). It ships with Windows 11; on Windows 10 get it from the Microsoft Store.

## Adding your own apps (GUI)

Open `AppInstaller.ps1` and add a line to the `$Catalog` block near the top:

```powershell
[pscustomobject]@{ Cat='Media'; Name='Steam'; Id='Valve.Steam' }
```

Find any app's ID with:

```powershell
winget search "app name"
```

## Scripts (no GUI)

In [`scripts/`](scripts/):

| File | Platform | Run it |
|------|----------|--------|
| `install-apps.ps1` | Windows | Right-click → Run with PowerShell, or use `install-apps.bat` |
| `install-apps.bat` | Windows | Double-click (elevates + bypasses execution policy) |
| `install-apps.sh`  | Linux   | `chmod +x install-apps.sh && ./install-apps.sh` |

Edit the app list at the top of each script before running.

## How it works

Every install is just a `winget install --id <AppId> --silent` call (or the native package manager on Linux). Nothing is downloaded from unofficial sources, and the whole thing is readable plain-text — you can see exactly what it does before running it.

## Releasing (maintainers)

The `.exe` is built automatically by GitHub Actions ([`.github/workflows/build-release.yml`](.github/workflows/build-release.yml)). To cut a new release, just push a version tag:

```bash
git tag v1.0.2
git push origin v1.0.2
```

GitHub then compiles `AppInstaller.exe` (via `ps2exe`, with the app icon) on a Windows runner and publishes a release with the binary attached — no manual build or upload needed. You can also trigger a build manually from the **Actions** tab (that run uploads the `.exe` as an artifact but does not publish a release).

## License

[MIT](LICENSE)
