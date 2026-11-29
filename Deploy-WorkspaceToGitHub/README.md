# Deploy-WorkspaceToGitHub

## Problem Statement

Publishing a new local project directory to GitHub manually involves checking GitHub CLI authentication, running `git init`, making an initial commit (handling empty folders), creating the remote repository with the right visibility, adding `origin`, and pushing the primary branch. Doing these steps repeatedly increases friction and risks publishing sensitive folders as public by mistake.

## Overview

`Deploy-WorkspaceToGitHub.ps1` verifies `git` and `gh` availability (refreshing `$env:Path` from the registry if needed), ensures `gh auth` is active (falling back to SSH browser login), optionally prepares the local directory beforehand via `Initialize-GitIgnore.ps1` (`-InitializeGitIgnore`), initializes a `.git` repository with an initial commit in `-Path` if missing, creates a `public` or `private` GitHub repository via `gh repo create` (using either the folder name or a custom `-RepoName`), and pushes `-MainBranch` to `origin`.

## Environment & Prerequisites

- **OS:** Windows 10, Windows 11, or Windows Server
- **PowerShell:** Windows PowerShell 5.1 or PowerShell 7+
- **Dependencies:**
  - [Git for Windows](https://git-scm.com/) (`git.exe` in `$env:PATH`)
  - [GitHub CLI](https://cli.github.com/) (`gh.exe` in `$env:PATH`)
  - GitHub account with SSH authentication configured (or interactive browser access for `gh auth login`)
  - Optional: [`Initialize-GitIgnore.ps1`](../Initialize-GitIgnore/Initialize-GitIgnore.ps1) (required only when using `-InitializeGitIgnore`, `-ForceGitIgnore`, or `-GitIgnoreScriptPath`)

## Permissions Required

**User** — Operates within the user-specified `-Path` directory and the authenticated user's GitHub account; no Administrator privileges are required.

## Safety & Impact

- **Risk Level:** `Modifies local files & creates remote GitHub repository` — Optionally generates `.gitignore` (plus `.env/` and `.local/` unless `-CreateLocalEnv:$false`) via `Initialize-GitIgnore.ps1` before staging files, initializes `.git` in `-Path` (creating a placeholder `README.md` if no trackable files are staged and committing staged contents), creates a new `public` (default) or `private` repository on GitHub named after `-RepoName` (or the folder name), sets remote `origin`, and pushes `-MainBranch`. Skips `.git` initialization and remote creation idempotently if `.git` or `origin` already exist.
- **WhatIf / Confirm & Backup:** Does not support `-WhatIf` / `-Confirm` and creates no backups or disk log files. Existing `.gitignore` files are preserved unless `-ForceGitIgnore` is passed. Running without parameters or with `-Help` displays help safely without changes.

## Usage Examples

```powershell
# Unblock script if downloaded from GitHub
Unblock-File -Path .\Deploy-WorkspaceToGitHub.ps1

# Display built-in help (empty run or -Help / -h)
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Help

# Display PowerShell Comment-Based Help
Get-Help .\Deploy-WorkspaceToGitHub.ps1 -Full

# Initialize and publish a public GitHub repository (defaults to folder name)
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\GitHub\Dev\MyScripts"

# Publish with a custom GitHub repository name and private visibility
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\Projects\LocalFolder" -RepoName "Enterprise-Secret-Tools" -Visibility "private"

# Prepare .gitignore (.env/.local) via Initialize-GitIgnore.ps1 before Git init and push
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\Projects\LocalFolder" -RepoName "MyGitHubRepo" -Visibility "private" -InitializeGitIgnore

# Overwrite an existing .gitignore and skip creating .env/.local folders
powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\Projects\LocalFolder" -InitializeGitIgnore -ForceGitIgnore -CreateLocalEnv:$false
```

### Parameters

| Parameter | Alias | Target Scope | Required | Default | Description |
| :--- | :--- | :--- | :---: | :--- | :--- |
| `-Path` | *(none)* | Local Directory | Yes (to deploy) | *None* | Absolute or relative path to the target repository or workspace directory. |
| `-RepoName` | `-RepositoryName`, `-Name` | Remote Name | No | Folder name | Custom GitHub repository name (`repo` or `owner/repo`). Defaults to the target directory name. |
| `-Visibility` | *(none)* | Remote Visibility | No | `public` | GitHub repository visibility (`public` or `private`). |
| `-MainBranch` | *(none)* | Git Primary Branch | No | `main` | Default primary branch name for `git init` and `git push`. |
| `-InitializeGitIgnore` | `-InitGitIgnore`, `-GitIgnore` | Local Preparation | No | `$false` | Runs `Initialize-GitIgnore.ps1` on `-Path` prior to `git init` and commit. |
| `-ForceGitIgnore` | *(none)* | Local Preparation | No | `$false` | Passes `-Force` to `Initialize-GitIgnore.ps1` to overwrite an existing `.gitignore` (implies `-InitializeGitIgnore`). |
| `-CreateLocalEnv` | *(none)* | Local Preparation | No | `$true` | Passed to `Initialize-GitIgnore.ps1` to control creation of `.env` and `.local` directories. |
| `-GitIgnoreScriptPath` | *(none)* | Local Preparation | No | Auto-detected | Optional path to `Initialize-GitIgnore.ps1` or its directory (defaults to sibling `..\Initialize-GitIgnore\Initialize-GitIgnore.ps1` or `C:\Dane\rpindela\GitHub\Dev\Initialize-GitIgnore\Initialize-GitIgnore.ps1`; implies `-InitializeGitIgnore`). |
| `-Help` | `-h` | Control Switch | No | `$false` | Displays help manual, metadata, and usage examples, then exits. |

## Screenshots

### Standard Run (Help Menu / No Parameters)
![Standard Run](assets/Standard_run.jpg)

## Author

- **Roman Pindela**
- **Email:** [roman.pindela@gmail.com](mailto:roman.pindela@gmail.com)
- **GitHub:** [https://github.com/romanpindela](https://github.com/romanpindela)
- **Version:** `1.3.0`
- **License:** MIT
