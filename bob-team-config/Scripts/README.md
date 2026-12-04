# BOB configuration sync – Windows

These two scripts keep your local IBM Bob configuration (`%USERPROFILE%\.bob`) in sync with the team's shared configuration repository, then start Bob.

| File | Role |
|------|------|
| `sync-bob-windows.cmd` | Double-click launcher. Opens a PowerShell window titled **"BOB Sync"** and runs the `.ps1` script (`-NoProfile -ExecutionPolicy Bypass`), so you don't need to change your PowerShell execution policy. |
| `sync-bob-windows.ps1` | Does the actual work: updates the config repository, copies the files into `~\.bob`, and launches Bob. |

> A macOS equivalent is available: `sync-bob-mac.sh`.

## Prerequisites

- **Git for Windows** installed and on the `PATH` ([download](https://git-scm.com/download/win)).
- Access to the private repository `MyRepo/bob-team-config` on GitHub (you will be asked to sign in the first time).
- **IBM Bob** installed in the default location:
  `%USERPROFILE%\AppData\Local\Programs\IBM Bob\IBM Bob.exe`

## Usage

Double-click `sync-bob-windows.cmd` (or create a shortcut to it and use it instead of Bob's usual shortcut).

Tip: you can pin a shortcut to `sync-bob-windows.cmd` on your desktop or taskbar so that Bob always starts with the latest team configuration.

## What the script does

1. **Checks Git** – if Git is missing, it opens the Git download page and stops.
2. **Clones or updates the config repository** into `%USERPROFILE%\bob-team-config`:
   - first run: `git clone`
   - next runs: `git pull origin main`
3. **Creates** `%USERPROFILE%\.bob` if it doesn't exist.
4. **Copies** the repository's `.bob` folder into `%USERPROFILE%\.bob` using `robocopy /E`.
   - Files and subfolders are added/overwritten.
   - Local files that are not in the repository are **kept** (nothing is deleted).
   - If `robocopy` fails, it retries with `Copy-Item`.
5. **Checks the key files** `custom_modes.yaml` and `config.json` are present in `~\.bob` (warning only if missing).
6. **Launches Bob**, fully detached from the PowerShell window (via WMI `Win32_Process.Create`), so Bob stays open when the window closes.

## Log and behaviour on errors

Every run is recorded in a log file (overwritten each time):

```
%LOCALAPPDATA%\bob-sync\sync-bob.log
```

| Situation | What happens |
|-----------|--------------|
| Everything OK | Bob starts and the PowerShell window closes automatically after 2 seconds. |
| Non-blocking issue (e.g. `robocopy` failed but `Copy-Item` succeeded) | Bob starts **and opens the log file** so you can see what went wrong. |
| Missing `custom_modes.yaml` / `config.json` | Warning written in the window and the log; Bob starts normally. |
| Blocking error (Git missing, clone/pull failed, `.bob` folder missing from the repo, copy failed, Bob not found, Bob failed to start) | Bob is **not** started. The window stays open with the error message and the log path; press **Enter** to close it. |

## Configuration

The settings are at the top of `sync-bob-windows.ps1`:

| Variable | Default | Description |
|----------|---------|-------------|
| `$GITHUB_USER` | `myLogin` | GitHub **login** (not e-mail) used in the clone URL. Leave empty to use your default Git credentials. |
| `$REPO_URL` | `https://github.com/MyRepo/bob-team-config.git` | Config repository URL (built from `$GITHUB_USER`). |
| `$REPO_LOCAL_PATH` | `%USERPROFILE%\bob-team-config` | Local clone of the repository. |
| `$BOB_CONFIG_DIR` | `%USERPROFILE%\.bob` | Bob configuration folder (destination of the copy). |
| `$BOB_EXE_PATH` | `%USERPROFILE%\AppData\Local\Programs\IBM Bob\IBM Bob.exe` | Path to the Bob executable. Change it if Bob is installed elsewhere. |
| `$LOG_FILE` | `%LOCALAPPDATA%\bob-sync\sync-bob.log` | Log of the last run. |

## Troubleshooting

- **Clone / pull fails** – check your network connection and that your GitHub account has access to the private repository. If you edited files inside `%USERPROFILE%\bob-team-config`, `git pull` may fail because of local changes: discard them (or delete the folder so it gets cloned again).
- **"BOB not found"** – Bob is not at the expected path; update `$BOB_EXE_PATH`.
- **Your local changes in `~\.bob` were overwritten** – expected for files that also exist in the repository. Files that exist only locally are left untouched.
