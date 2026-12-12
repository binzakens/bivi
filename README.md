# bivi

My Vim configuration. There are two ways to set it up.

## Native Linux

```bash
chmod +x install_bivi.sh
./install.sh
```

Please run it as your normal user, not with `sudo`, or your specific distro administrator's privilege.
An existing `~/.vim` or `~/.vimrc` will be backed up automatically.

## WSL on Windows (for "Behind a corporate proxy" situation)

Initialize WSL first, then open PowerShell in the `window-port` folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup_bivi_wsl.ps1
```

Sign in through Microsoft SSO in Edge if prompted.

If the script fails, follow the manual steps in [`window-port/guide_manual.md`](window-port/guide_manual.md).

## Backups and reverting

Backups stay in your home directory:

- `install.sh` renames them to `~/.vim.bak-<date>-<time>` and `~/.vimrc.bak-<date>-<time>`.
- `setup_bivi_wsl.ps1` only backs up `~/.vimrc`, to `~/.vimrc.bak`. It does **NOT** back up `~/.vim`.

To revert after executed `install.sh`:

```sh
# 1. List the backups
ls -d ~/.vim.bak-* ~/.vimrc.bak-*

# 2. Move the current config aside
mv ~/.vim ~/.vim.replaced-$(date +%s)

# 3. Restore (replace <stamp> with the one from step 1; skip any you don't have)
mv ~/.vim.bak-<stamp> ~/.vim
mv ~/.vimrc.bak-<stamp> ~/.vimrc
```

To restore `~/.vimrc` after executed the WSL script:

```sh
mv ~/.vimrc.bak ~/.vimrc
```

While `~/.vimrc` exists, Vim loads it instead of `~/.vim/vimrc`.
