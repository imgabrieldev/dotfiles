# dotfiles

Every machine's configuration in one place.

| Folder   | Links to          | How                                    |
|----------|-------------------|----------------------------------------|
| `nvim/`  | `~/.config/nvim`  | symlink                                |
| `nixos/` | `/etc/nixos`      | symlink (nitro5, NixOS with a flake)   |
| `tmux/`  | `~/.tmux.conf`    | symlink                                |
| `hypr/`  | `~/.config/hypr`  | symlink (Hyprland, nitro5)             |
| `kitty/` | `~/.config/kitty` | symlink                                |
| `waybar/`| `~/.config/waybar`| symlink (bar, started by hypr)         |
| `mako/`  | `~/.config/mako`  | symlink (notification daemon)          |

## Setting up a new machine

```sh
git clone git@github.com:imgabrieldev/dotfiles.git ~/dotfiles

ln -s ~/dotfiles/nvim ~/.config/nvim
ln -s ~/dotfiles/tmux/tmux.conf ~/.tmux.conf
ln -s ~/dotfiles/hypr ~/.config/hypr
ln -s ~/dotfiles/kitty ~/.config/kitty
ln -s ~/dotfiles/waybar ~/.config/waybar
ln -s ~/dotfiles/mako ~/.config/mako

sudo mv /etc/nixos /etc/nixos.pre-dotfiles
sudo ln -s /home/gabe/dotfiles/nixos /etc/nixos
```

## nvim

LazyVim. Everything it needs at runtime (LSP servers, formatters, the
treesitter toolchain) is declared in `nixos/configuration.nix` instead of
Mason: Mason downloads pre-built binaries, which do not run on NixOS.

## nixos

Flake-based. Rebuild with:

```sh
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

**Watch out:** a flake inside a git repo only sees tracked files. A new
`.nix` file needs `git add` before the rebuild, otherwise nix cannot see it
and the build fails for no apparent reason. Files that are already tracked
and merely modified work fine (nix warns "Git tree is dirty" and uses the
working tree).

## tmux

TPM with `tmux-sensible` and `tmux-resurrect`. Prefix is `F10`. The config
lives at `~/.tmux.conf` rather than under `~/.config/tmux/` because its own
`bind r` sources `~/.tmux.conf`.

```sh
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
# then inside tmux: F10 + I
```

## wallpapers

Stored at exactly **1920 px wide** (the panel's resolution). hyprpaper with
`fit_mode = cover` only crops when the width already matches, and cropping
costs nothing; any other width makes it rescale the image at draw time, which
visibly softens it. Height may be larger than 1080 -- that is cropped, not
scaled.

Adding one:

```sh
magick input.jpg -resize '1920x1080^' -quality 92 -strip ~/dotfiles/wallpapers/name.jpg
# if the result is wider than 1920, crop instead of letting hyprpaper scale:
magick name.jpg -gravity center -crop 1920x1080+0+0 +repage -quality 96 -strip name.jpg
```

The picker scans the directory, so there is no list to update.
