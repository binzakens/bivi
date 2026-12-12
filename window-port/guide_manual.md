---------------------------------------
## Automated Setup (`setup_bivi_wsl.ps1`)
Instead of running Steps 1–5 manually on a new workspace, you can automate the entire process using `setup_bivi_wsl.ps1` on Windows:

1. **Ensure WSL is initialized** (you have created your Ubuntu username and password at least once).
2. **Open Windows PowerShell** in the folder containing `setup_bivi_wsl.ps1` and run:
	```powershell
	powershell -ExecutionPolicy Bypass -File .\setup_bivi_wsl.ps1
	```
3. **Complete Microsoft SSO in Edge** if the proxy login prompt appears when the tabs open. The script will automatically wait until all 13 ZIP archives finish downloading, extract them into `~/.vim`, and apply the Linux cleanup and `xterm-256color` fixes.
4. **Open Ubuntu WSL** and run `vim` to launch your configured environment.
---------------------------------------



# Manual Vim (`bivi`) Setup Guide for WSL (Behind Corporate Proxy)
This guide covers setting up the `binzakens/bivi` Vim configuration from scratch in an Ubuntu WSL environment where direct `git clone` commands are blocked by a corporate SSO proxy (`HTTP 407` / `HTTP 503`).

---------------------------------------
## Step 1: Download & Extract the Base Config (`bivi`)
Because WSL cannot pass browser-based Microsoft SSO proxy authentication, download the base repository via Windows Edge and move it into WSL.

1. **Open Windows PowerShell** and run:
	```powershell
	\$url = "https://github" + ".com/binzakens/bivi/archive/refs/heads/master.zip"
	Start-Process "msedge.exe" \$url
	```
	*(Sign in via Microsoft SSO if Edge prompts you).*

2. **Extract `bivi-master.zip` directly into `~/.vim` in WSL:**
	```powershell
	zip = "env:USERPROFILE\Downloads\bivi-master.zip"
	\$dest = "\\wsl.localhost\Ubuntu\home\$env:USERNAME\.vim"
	# Note: Replace \$env:USERNAME with your Linux username (e.g., "bi") if they differ (e.g., $dest = "\\wsl.localhost\Ubuntu\home\bi\.vim\plugged")

	Expand-Archive -Path zip -DestinationPath "env:TEMP\bivi_extract" -Force
	New-Item -ItemType Directory -Force -Path \$dest | Out-Null
	Copy-Item -Path "\(env:TEMP\bivi_extract\bivi-master\*" -Destination \)dest -Recurse -Force
	Copy-Item -Path "\(env:TEMP\bivi_extract\bivi-master\.gitignore" -Destination \)dest -Force
	Remove-Item "\$env:TEMP\bivi_extract" -Recurse -Force
	```

3. **In your Ubuntu WSL terminal**, back up any existing `~/.vimrc` (so Vim loads `~/.vim/vimrc` instead) and clean up Windows metadata files:
	```bash
	mv ~/.vimrc ~/.vimrc.bak 2>/dev/null
	find ~/.vim -name "*:Zone.Identifier" -delete
	```
---------------------------------------
## Step 2: Fix Terminal Colors (`xterm-256color` vs `kitty`)
If your config sets `term=kitty`, Vim will throw `E558: Terminal entry not found in terminfo` in WSL.

1. **Check if `kitty` is hardcoded in your `~/.vim` files:** (the -n flag concole-out the string it found, wrapped around that line too)
	```bash
	grep -rn "kitty" ~/.vim/
	```
2. **Replace `set term=kitty` with `set term=xterm-256color`** (or delete the line so Vim inherits `xterm-256color` from WSL):
	```bash
	sed -i 's/set term=kitty/set term=xterm-256color/g' ~/.vim/*.vim
	```
3. **Verify your shell terminal variable** is set to `xterm-256color`:
	```bash
	echo \$TERM
	```
*(If it does not output `xterm-256color`, add `export TERM=xterm-256color` to your `~/.bashrc` and run `source ~/.bashrc`).*

---------------------------------------
## Step 3: Download All Vim Plugins via Edge
Because `:PlugInstall` uses `git clone` in the background (which fails with `407` or `503` behind the proxy), download the plugin ZIP archives through your authenticated Edge session.

1. **In Windows PowerShell**, trigger the downloads for all 11 plugins:
```powershell
	\$domain = "https://github" + ".com/"
	\$repos = @(
		"ghifarit53/tokyonight-vim",
		"junegunn/goyo.vim",
		"dense-analysis/ale",
		"prabirshrestha/vim-lsp",
		"tpope/vim-commentary",
		"vim-airline/vim-airline",
		"mattn/vim-lsp-settings",
		"preservim/nerdtree",
		"junegunn/fzf.vim",
		"cdelledonne/vim-cmake",
		"vim-airline/vim-airline-themes"
	)

	foreach (\$r in \(repos) {\)url = domain + r +"/archive/refs/heads/master.zip"
		Start-Process "msedge.exe" \$url
		Start-Sleep -Milliseconds 500 	}
```

2. **Download the `vim-cmake` submodule (`vim-libs`)**, which uses the `main` branch instead of `master`:
```powershell
	\$url = "https://github" + ".com/cdelledonne/vim-libs/archive/refs/heads/main.zip"
	Start-Process "msedge.exe" \$url
```
---------------------------------------
## Step 4: Extract Plugins & Submodule into `~/.vim/plugged`
Once all 12 ZIP files finish downloading into your Windows `Downloads` folder:

1. **Run this extraction script in Windows PowerShell** (update `bi` in `$plugged` if your WSL username is different):
```powershell
	\$plugged = "\\wsl.localhost\Ubuntu\home\bi\.vim\plugged"
# create a directory name "plugged", if exist overwrite it without confirming (Out-Null)
	New-Item -ItemType Directory -Force -Path \$plugged | Out-Null

	\$names = @(
		"tokyonight-vim", "goyo.vim", "ale", "vim-lsp",
		"vim-commentary", "vim-airline", "vim-lsp-settings",
		"nerdtree", "fzf.vim", "vim-cmake", "vim-airline-themes"
	)

	foreach (name in names) {
		zip = "env:USERPROFILE\Downloads\$name-master.zip"
		if (Test-Path \$zip) {
			Expand-Archive -Path zip -DestinationPath plugged -Force
			Remove-Item "\$plugged\$name" -Recurse -Force -ErrorAction SilentlyContinue
			Rename-Item -Path "plugged\$name-master" -NewName name -Force
			Write-Host "Installed \$name"
		}
	}

	# Extract the vim-cmake submodule into vim-cmake/autoload/libs
	libZip = "env:USERPROFILE\Downloads\vim-libs-main.zip"
	libDest = "plugged\vim-cmake\autoload"
	if (Test-Path \$libZip) {
		Expand-Archive -Path libZip -DestinationPath libDest -Force
		Remove-Item "\$libDest\libs" -Recurse -Force -ErrorAction SilentlyContinue
		Rename-Item -Path "\$libDest\vim-libs-main" -NewName "libs" -Force
		Write-Host "Installed vim-cmake libs submodule"
	}
```
---------------------------------------
## Step 5: Clean Up & Install System Dependencies

1. **Switch back to your Ubuntu WSL terminal** and remove all Windows `Zone.Identifier` shadow files:
	```bash
	find ~/.vim -name "*:Zone.Identifier" -delete
	```

2. **Install system packages** required by `fzf.vim` and `vim-cmake` (if `apt` can reach Ubuntu mirrors):
	```bash
	sudo apt update && sudo apt install -y fzf ripgrep cmake build-essential
	```

3. **Launch Vim** to verify everything works cleanly:
* Run `:PlugStatus` inside Vim to confirm all 11 plugins are loaded.

