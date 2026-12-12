# ==============================================================================
# Automated Vim (bivi) Setup for WSL Behind Corporate SSO Proxy
# ==============================================================================

$ErrorActionPreference = "Stop"

Write-Host "1. Detecting WSL environment..." -ForegroundColor Cyan

# Detect default WSL distro name (strips null bytes from wsl.exe UTF-16 output)
$distroRaw = (wsl.exe -l -q | Out-String) -replace "`0", ""
$distro = ($distroRaw -split "`r?`n" | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1).Trim()

if (-not $distro) {
    Write-Error "No WSL distribution found. Please ensure WSL is installed and initialized."
    exit 1
}

# Detect default Linux username inside WSL
$wslUser = ((wsl.exe -d $distro -e whoami | Out-String) -replace "`0", "").Trim()

if (-not $wslUser) {
    Write-Error "Could not detect WSL username."
    exit 1
}

$wslVimDir = "\\wsl.localhost\$distro\home\$wslUser\.vim"
$wslPluggedDir = "$wslVimDir\plugged"
$downloadsDir = "$env:USERPROFILE\Downloads"

Write-Host "   Detected Distro: $distro | User: $wslUser" -ForegroundColor Green
Write-Host "   Target Path:     $wslVimDir`n" -ForegroundColor Green

# ==============================================================================
# 2. Define Repositories & Download Links
# ==============================================================================

$domain = "https://github" + ".com/"

$items = @(
    @{ repo = "binzakens/bivi";              zip = "bivi-master.zip";              folder = "bivi-master";              target = "BASE" },
    @{ repo = "ghifarit53/tokyonight-vim";   zip = "tokyonight-vim-master.zip";    folder = "tokyonight-vim-master";    target = "tokyonight-vim" },
    @{ repo = "junegunn/goyo.vim";           zip = "goyo.vim-master.zip";          folder = "goyo.vim-master";          target = "goyo.vim" },
    @{ repo = "dense-analysis/ale";          zip = "ale-master.zip";               folder = "ale-master";               target = "ale" },
    @{ repo = "prabirshrestha/vim-lsp";      zip = "vim-lsp-master.zip";           folder = "vim-lsp-master";           target = "vim-lsp" },
    @{ repo = "tpope/vim-commentary";        zip = "vim-commentary-master.zip";    folder = "vim-commentary-master";    target = "vim-commentary" },
    @{ repo = "vim-airline/vim-airline";     zip = "vim-airline-master.zip";       folder = "vim-airline-master";       target = "vim-airline" },
    @{ repo = "mattn/vim-lsp-settings";      zip = "vim-lsp-settings-master.zip";  folder = "vim-lsp-settings-master";  target = "vim-lsp-settings" },
    @{ repo = "preservim/nerdtree";          zip = "nerdtree-master.zip";          folder = "nerdtree-master";          target = "nerdtree" },
    @{ repo = "junegunn/fzf.vim";            zip = "fzf.vim-master.zip";           folder = "fzf.vim-master";           target = "fzf.vim" },
    @{ repo = "cdelledonne/vim-cmake";       zip = "vim-cmake-master.zip";         folder = "vim-cmake-master";         target = "vim-cmake" },
    @{ repo = "vim-airline/vim-airline-themes"; zip = "vim-airline-themes-master.zip"; folder = "vim-airline-themes-master"; target = "vim-airline-themes" },
    @{ repo = "cdelledonne/vim-libs";        zip = "vim-libs-main.zip";            folder = "vim-libs-main";            target = "SUBMODULE_LIBS" }
)

# Remove old copies in Downloads to prevent Edge from renaming new files to "name (1).zip"
foreach ($item in $items) {
    $oldZip = Join-Path $downloadsDir $item.zip
    if (Test-Path $oldZip) {
        Remove-Item $oldZip -Force
    }
}

# ==============================================================================
# 3. Trigger Edge Downloads
# ==============================================================================

Write-Host "2. Launching Microsoft Edge to download 13 archives..." -ForegroundColor Cyan
Write-Host "   (If prompted by your corporate proxy, sign in via Microsoft SSO in Edge)`n" -ForegroundColor Yellow

foreach ($item in $items) {
    $branch = if ($item.zip -like "*-main.zip") { "main" } else { "master" }
    $url = $domain + $item.repo + "/archive/refs/heads/" + $branch + ".zip"
    Start-Process "msedge.exe" $url
    Start-Sleep -Milliseconds 600
}

# ==============================================================================
# 4. Wait for All Downloads to Complete
# ==============================================================================

Write-Host "3. Waiting for all ZIP files to finish downloading..." -ForegroundColor Cyan

$timeoutSeconds = 180
$elapsed = 0

while ($true) {
    $missing = @()
    foreach ($item in $items) {
        $zipPath = Join-Path $downloadsDir $item.zip
        # Ensure file exists, is not empty, and has no active .crdownload lock
        if (-not (Test-Path $zipPath) -or (Get-Item $zipPath).Length -eq 0) {
            $missing += $item.zip
        }
    }

    $activePartials = Get-ChildItem -Path $downloadsDir -Filter "*.crdownload" -ErrorAction SilentlyContinue

    if ($missing.Count -eq 0 -and -not $activePartials) {
        Write-Host "   All 13 archives downloaded successfully!`n" -ForegroundColor Green
        break
    }

    if ($elapsed -ge $timeoutSeconds) {
        Write-Error "Timed out waiting for downloads. Missing: $($missing -join ', ')"
        exit 1
    }

    Start-Sleep -Seconds 2
    $elapsed += 2
}

# ==============================================================================
# 5. Extract Archives into WSL
# ==============================================================================

Write-Host "4. Extracting configuration and plugins into WSL..." -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path $wslVimDir | Out-Null
New-Item -ItemType Directory -Force -Path $wslPluggedDir | Out-Null

$tempExtract = Join-Path $env:TEMP "bivi_setup_temp"

foreach ($item in $items) {
    $zipPath = Join-Path $downloadsDir $item.zip
    if (Test-Path $tempExtract) { Remove-Item $tempExtract -Recurse -Force }
    Expand-Archive -Path $zipPath -DestinationPath $tempExtract -Force

    $extractedSource = Join-Path $tempExtract $item.folder

    if ($item.target -eq "BASE") {
        Copy-Item -Path "$extractedSource\*" -Destination $wslVimDir -Recurse -Force
        if (Test-Path "$extractedSource\.gitignore") {
            Copy-Item -Path "$extractedSource\.gitignore" -Destination $wslVimDir -Force
        }
        Write-Host "   [OK] Installed base bivi config" -ForegroundColor Gray
    }
    elseif ($item.target -eq "SUBMODULE_LIBS") {
        $libDest = Join-Path $wslPluggedDir "vim-cmake\autoload\libs"
        if (Test-Path $libDest) { Remove-Item $libDest -Recurse -Force }
        New-Item -ItemType Directory -Force -Path (Split-Path $libDest) | Out-Null
        Move-Item -Path $extractedSource -Destination $libDest -Force
        Write-Host "   [OK] Installed vim-cmake submodule (libs)" -ForegroundColor Gray
    }
    else {
        $pluginDest = Join-Path $wslPluggedDir $item.target
        if (Test-Path $pluginDest) { Remove-Item $pluginDest -Recurse -Force }
        Move-Item -Path $extractedSource -Destination $pluginDest -Force
        Write-Host "   [OK] Installed plugin: $($item.target)" -ForegroundColor Gray
    }

    # Clean up downloaded zip
    Remove-Item $zipPath -Force
}

if (Test-Path $tempExtract) { Remove-Item $tempExtract -Recurse -Force }

# ==============================================================================
# 6. Run WSL Cleanup & Terminal Fixes via wsl -e
# ==============================================================================

Write-Host "`n5. Applying Linux cleanup and terminal fixes inside WSL..." -ForegroundColor Cyan

$linuxCmd = @'
mv ~/.vimrc ~/.vimrc.bak 2>/dev/null || true
find ~/.vim -name "*:Zone.Identifier" -delete
grep -q "TERM=xterm-256color" ~/.bashrc || echo 'export TERM=xterm-256color' >> ~/.bashrc
'@

# Strip Windows carriage returns (\r) before passing to bash
$linuxCmdUnix = $linuxCmd -replace "`r", ""
wsl.exe -d $distro -e bash -c $linuxCmdUnix

Write-Host "`nSetup complete! Open your Ubuntu terminal and run 'vim' to launch." -ForegroundColor Green
