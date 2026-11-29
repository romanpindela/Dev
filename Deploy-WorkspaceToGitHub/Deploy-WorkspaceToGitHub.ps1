<#
.SYNOPSIS
    Verifies GitHub CLI session connectivity and automates local repository initialization and deployment.
.DESCRIPTION
    This script encapsulates an automated DevOps workflow tailored for infrastructure administrators.
    It verifies system requirements, handles active GitHub environment authentication loops, optionally
    prepares the local repository with a security-oriented .gitignore via Initialize-GitIgnore.ps1,
    initializes untracked project folders, creates public or private remote repositories (using either
    the folder name or a custom -RepoName), and deploys local codebases securely utilizing standard SSH profiles.
.PARAMETER Path
    The absolute or relative system path to the target script repository or workspace directory.
.PARAMETER RepoName
    Optional custom repository name on GitHub (e.g. 'MyRepo' or 'my-org/MyRepo').
    If omitted, the local target folder name is used.
.PARAMETER Visibility
    Defines the structural visibility state on GitHub. Valid inputs are 'public' or 'private'. Defaults to 'public'.
.PARAMETER MainBranch
    The target default primary tracking branch name. Defaults to 'main'.
.PARAMETER InitializeGitIgnore
    Runs Initialize-GitIgnore.ps1 on the local repository before Git initialization and commit
    to generate a standardized .gitignore file (and optional .env/.local directories).
.PARAMETER ForceGitIgnore
    Passes -Force to Initialize-GitIgnore.ps1 to overwrite an existing .gitignore file.
    Automatically enables -InitializeGitIgnore.
.PARAMETER CreateLocalEnv
    Passed to Initialize-GitIgnore.ps1 when -InitializeGitIgnore is active. Defaults to $true
    (creates .env and .local directories if missing). Pass -CreateLocalEnv:$false to skip them.
.PARAMETER GitIgnoreScriptPath
    Optional path to Initialize-GitIgnore.ps1 or its parent directory.
    If omitted, automatically resolves ..\Initialize-GitIgnore\Initialize-GitIgnore.ps1 relative to this script
    with fallback to C:\Dane\rpindela\GitHub\Dev\Initialize-GitIgnore\Initialize-GitIgnore.ps1.
    Automatically enables -InitializeGitIgnore.
.PARAMETER Help
    Displays the technical manual, operational examples, code version, and owner profiles.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\GitHub\Dev\MyScripts"
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\GitHub\Dev\SecretScripts" -RepoName "Enterprise-Secret-Tools" -Visibility "private"
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\Projects\LocalTool" -RepoName "MyGitHubRepo" -Visibility "private" -InitializeGitIgnore
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path "C:\Projects\LocalTool" -InitializeGitIgnore -ForceGitIgnore -CreateLocalEnv:$false
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Help
.NOTES
    Author: Roman Pindela
    Email: roman.pindela@gmail.com
    GitHub: https://github.com/romanpindela
    Version: 1.3.0
    License: MIT
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory=$false, HelpMessage="Absolute or relative path to the local repository directory.")]
    [string]$Path,

    [Parameter(Mandatory=$false, HelpMessage="Custom GitHub repository name ('repo' or 'owner/repo'). Defaults to the local directory name.")]
    [Alias("RepositoryName", "Name")]
    [string]$RepoName,

    [Parameter(Mandatory=$false)]
    [ValidateSet("public", "private")]
    [string]$Visibility = "public",

    [Parameter(Mandatory=$false)]
    [string]$MainBranch = "main",

    [Parameter(Mandatory=$false, HelpMessage="Prepares the local repository using Initialize-GitIgnore.ps1 before Git initialization and push.")]
    [Alias("InitGitIgnore", "GitIgnore")]
    [switch]$InitializeGitIgnore,

    [Parameter(Mandatory=$false, HelpMessage="Overwrites an existing .gitignore file via Initialize-GitIgnore.ps1 -Force (implies -InitializeGitIgnore).")]
    [switch]$ForceGitIgnore,

    [Parameter(Mandatory=$false, HelpMessage="Controls whether Initialize-GitIgnore.ps1 creates .env and .local directories (default: true).")]
    [bool]$CreateLocalEnv = $true,

    [Parameter(Mandatory=$false, HelpMessage="Optional path to Initialize-GitIgnore.ps1 or its directory (implies -InitializeGitIgnore).")]
    [string]$GitIgnoreScriptPath,

    [Parameter(Mandatory=$false)]
    [Alias("h")]
    [switch]$Help
)

function Show-ScriptHelp {
    Clear-Host
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "          ENTERPRISE WORKSPACE INITIALIZATION & DEPLOYMENT ENGINE" -ForegroundColor Cyan
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "Version : 1.3.0" -ForegroundColor Yellow
    Write-Host "Author  : Roman Pindela (roman.pindela@gmail.com)" -ForegroundColor Yellow
    Write-Host "GitHub  : https://github.com/romanpindela" -ForegroundColor Yellow
    Write-Host "---------------------------------------------------------------------"
    Write-Host "DESCRIPTION:"
    Write-Host "  Establishes safe GitHub CLI authentication wrappers, optionally"
    Write-Host "  prepares .gitignore via Initialize-GitIgnore.ps1, dynamically builds"
    Write-Host "  local git tracking structures, creates remote targets (with optional"
    Write-Host "  custom -RepoName), and runs push actions."
    Write-Host ""
    Write-Host "USAGE OPTIONS:"
    Write-Host "  Deploy local repository with default configuration (Public):"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path 'C:\MyScripts'"
    Write-Host ""
    Write-Host "  Deploy with custom GitHub repository name (Private Override):"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path 'C:\MyScripts' -RepoName 'MyCustomRepo' -Visibility 'private'"
    Write-Host ""
    Write-Host "  Prepare .gitignore via Initialize-GitIgnore.ps1 before deploying:"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path 'C:\MyScripts' -RepoName 'MyCustomRepo' -InitializeGitIgnore"
    Write-Host ""
    Write-Host "  Force overwrite existing .gitignore without creating .env/.local:"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Path 'C:\MyScripts' -InitializeGitIgnore -ForceGitIgnore -CreateLocalEnv:`$false"
    Write-Host ""
    Write-Host "  Display this operational manual:"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\Deploy-WorkspaceToGitHub.ps1 -Help"
    Write-Host "=====================================================================" -ForegroundColor Cyan
}

function Resolve-GitIgnoreScript {
    param (
        [string]$CustomPath
    )

    if (-not [string]::IsNullOrWhiteSpace($CustomPath)) {
        $Trimmed = $CustomPath.Trim()
        if (Test-Path -Path $Trimmed -PathType Container) {
            $Candidate = Join-Path -Path $Trimmed -ChildPath "Initialize-GitIgnore.ps1"
            if (Test-Path -Path $Candidate -PathType Leaf) {
                return (Get-Item -Path $Candidate).FullName
            }
            return $null
        }
        if (Test-Path -Path $Trimmed -PathType Leaf) {
            return (Get-Item -Path $Trimmed).FullName
        }
        return $null
    }

    $SearchCandidates = @()
    if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
        $ParentDir = Split-Path -Path $PSScriptRoot -Parent
        if (-not [string]::IsNullOrWhiteSpace($ParentDir)) {
            $SearchCandidates += Join-Path -Path $ParentDir -ChildPath "Initialize-GitIgnore\Initialize-GitIgnore.ps1"
        }
    }
    $SearchCandidates += "C:\Dane\rpindela\GitHub\Dev\Initialize-GitIgnore\Initialize-GitIgnore.ps1"
    $SearchCandidates += "C:\GitHub\Dev\Initialize-GitIgnore\Initialize-GitIgnore.ps1"

    foreach ($Candidate in $SearchCandidates) {
        if (Test-Path -Path $Candidate -PathType Leaf) {
            return (Get-Item -Path $Candidate).FullName
        }
    }

    return $null
}

# Enforcement of empty-run validation rule & input sanitization guardrails
if ($Help -or ($PSBoundParameters.Count -eq 0) -or [string]::IsNullOrWhiteSpace($Path)) {
    Show-ScriptHelp
    Exit 0
}

# Explicit path verification guardrails
if (-not (Test-Path -Path $Path -PathType Container)) {
    Write-Error "System Validation Failure: Target path directory reference '$Path' does not exist or is invalid."
    Exit 1
}

$AbsoluteTargetBranchPath = (Get-Item -Path $Path).FullName

# Resolve and validate target GitHub repository name
if (-not [string]::IsNullOrWhiteSpace($RepoName)) {
    $RepositoryName = $RepoName.Trim()
    if ($RepositoryName -notmatch '^([A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?\/)?[A-Za-z0-9._-]+$') {
        Write-Error "System Validation Failure: Invalid GitHub repository name '$RepositoryName'. Use letters, numbers, '.', '-', '_' (or 'owner/repo')."
        Exit 1
    }

    $RepoShortName = ($RepositoryName -split '/')[-1]
    if ($RepoShortName -eq '.' -or $RepoShortName -eq '..' -or $RepoShortName.Length -gt 100) {
        Write-Error "System Validation Failure: Repository name '$RepoShortName' cannot be '.', '..', or longer than 100 characters."
        Exit 1
    }
} else {
    $RepositoryName = (Get-Item -Path $Path).Name
    $RepoShortName = $RepositoryName
}

# Determine if Initialize-GitIgnore preparation was requested and verify script availability upfront
$ShouldRunGitIgnore = $InitializeGitIgnore.IsPresent -or $ForceGitIgnore.IsPresent -or (-not [string]::IsNullOrWhiteSpace($GitIgnoreScriptPath))
$ResolvedGitIgnoreScriptPath = $null

if ($ShouldRunGitIgnore) {
    $ResolvedGitIgnoreScriptPath = Resolve-GitIgnoreScript -CustomPath $GitIgnoreScriptPath
    if (-not $ResolvedGitIgnoreScriptPath) {
        Write-Error "System Validation Failure: Unable to locate 'Initialize-GitIgnore.ps1'. Verify 'C:\Dane\rpindela\GitHub\Dev\Initialize-GitIgnore\Initialize-GitIgnore.ps1' exists or specify -GitIgnoreScriptPath."
        Exit 1
    }
}

Write-Host "[*] Auditing automation environment state variables..." -ForegroundColor Green
Write-Host "[*] Target local directory : $AbsoluteTargetBranchPath" -ForegroundColor Cyan
Write-Host "[*] Target GitHub repo     : $RepositoryName ($Visibility)" -ForegroundColor Cyan
Write-Host "[*] Primary branch         : $MainBranch" -ForegroundColor Cyan
if ($ShouldRunGitIgnore) {
    Write-Host "[*] Pre-deploy .gitignore  : Enabled ($ResolvedGitIgnoreScriptPath)" -ForegroundColor Cyan
}

# Step 1: Binary Dependency Check
if (-not (Get-Command git -ErrorAction SilentlyContinue) -or -not (Get-Command gh -ErrorAction SilentlyContinue)) {
    # Refresh process PATH from registry in case dependencies were recently installed
    $env:Path = [System.Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [System.Environment]::GetEnvironmentVariable('Path', 'User')
}

if (-not (Get-Command git -ErrorAction SilentlyContinue) -or -not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error "Missing Dependency: Ensure both 'git.exe' and 'gh.exe' (GitHub CLI) binaries reside within system execution environments."
    Exit 1
}

# Step 2: Session Connectivity Management Validation Loop
Write-Host "[*] Evaluating active authentication context state..." -ForegroundColor Gray
$AuthStatus = gh auth status 2>&1

if ($AuthStatus -match "Logged in to github.com") {
    Write-Host "[SUCCESS] Verified active execution session context for GitHub CLI connection." -ForegroundColor Green
} else {
    Write-Host "[!] Unauthorized context detected. Initializing web-browser token handshake..." -ForegroundColor Yellow
    gh auth login --hostname github.com --git-protocol ssh --web

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Authentication Failure: High-level cryptographic security token loop handshake abandoned."
        Exit 1
    }
}

# Step 3: Optional Local Repository Preparation via Initialize-GitIgnore
if ($ShouldRunGitIgnore) {
    Write-Host "[+] Preparing local repository security exclusions via Initialize-GitIgnore..." -ForegroundColor Blue

    $InitGitIgnoreParams = @{
        RepoPath       = $AbsoluteTargetBranchPath
        CreateLocalEnv = $CreateLocalEnv
    }
    if ($ForceGitIgnore) {
        $InitGitIgnoreParams['Force'] = $true
    }

    try {
        $InitGitIgnoreErrors = $null
        & $ResolvedGitIgnoreScriptPath @InitGitIgnoreParams -ErrorVariable InitGitIgnoreErrors

        if ($InitGitIgnoreErrors -and $InitGitIgnoreErrors.Count -gt 0) {
            Write-Error "Repository Preparation Failure: Initialize-GitIgnore.ps1 reported an error. Deployment aborted to protect repository contents."
            Exit 1
        }
    }
    catch {
        Write-Error "Repository Preparation Failure: Exception while executing Initialize-GitIgnore.ps1: $_"
        Exit 1
    }
}

# Step 4 & Step 5: Local Repository Orchestration & Remote Infrastructure Mapping
Push-Location -Path $AbsoluteTargetBranchPath
try {
    # Step 4: Local Repository Orchestration Loop
    if (-not (Test-Path (Join-Path $AbsoluteTargetBranchPath ".git"))) {
        Write-Host "[+] Local tracking files absent. Instantiating a new Git structure..." -ForegroundColor Blue

        git init -b $MainBranch
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Git Initialization Failure: Unable to initialize local Git repository on branch '$MainBranch'."
            Exit 1
        }

        git add .
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Git Staging Failure: Unable to stage files in '$AbsoluteTargetBranchPath'."
            Exit 1
        }

        # Ensure at least one trackable file is staged (handles empty folders or folders with only ignored files such as .gitignore/.env/.local)
        $StagedFiles = @(git diff --cached --name-only | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($StagedFiles.Count -eq 0) {
            $ReadmePath = Join-Path $AbsoluteTargetBranchPath "README.md"
            if (-not (Test-Path -Path $ReadmePath -PathType Leaf)) {
                Write-Host "[!] No trackable files staged for initial commit. Generating placeholder README.md..." -ForegroundColor Yellow
                Set-Content -Path $ReadmePath -Value "# $RepoShortName" -Encoding utf8
            }

            git add "README.md"
            $StagedFiles = @(git diff --cached --name-only | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            if ($StagedFiles.Count -eq 0) {
                Write-Error "Git Staging Failure: No trackable files could be staged for the initial commit. Check .gitignore rules in '$AbsoluteTargetBranchPath'."
                Exit 1
            }
        }

        git commit -m "Initial commit: Production scripts ingestion layout"
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Git Commit Failure: Unable to create initial commit. Verify Git user.name, user.email, and commit signing configuration."
            Exit 1
        }
    } else {
        Write-Host "[!] Target infrastructure has a registered local tracking layer. Skipping initialization." -ForegroundColor DarkYellow
    }

    # Step 5: Remote Infrastructure Mapping & Code Shipping
    $RemoteVerification = git remote | Where-Object { $_ -eq "origin" }

    if (-not $RemoteVerification) {
        Write-Host "[+] Injecting remote structure tracking definitions on upstream host ($RepositoryName)..." -ForegroundColor Blue

        # Translate structural profile arguments to literal command line string parameters
        $VisibilityParameter = if ($Visibility -eq "private") { "--private" } else { "--public" }

        # Deploy target upstream project framework
        gh repo create $RepositoryName $VisibilityParameter --source=. --remote=origin

        if ($LASTEXITCODE -eq 0) {
            Write-Host "[SUCCESS] Target repository namespace '$RepositoryName' safely committed to GitHub platform ($Visibility)." -ForegroundColor Green
            Write-Host "[+] Encrypting and pushing changes over secure SSH protocol..." -ForegroundColor Blue
            git push -u origin $MainBranch
            if ($LASTEXITCODE -ne 0) {
                Write-Error "Git Push Failure: Remote repository '$RepositoryName' was created, but pushing branch '$MainBranch' to 'origin' failed."
                Exit 1
            }
        } else {
            Write-Error "Deployment Fault: Remote engine declined allocation. Verify if target repository name '$RepositoryName' conflicts with existing remote namespaces."
            Exit 1
        }
    } else {
        Write-Host "[!] Remote infrastructure mapping 'origin' already defined. Secure pipeline delivery bypassed." -ForegroundColor DarkYellow
    }
}
finally {
    Pop-Location
}

Write-Host "`n[+] Workspace processing completed successfully!" -ForegroundColor Green
