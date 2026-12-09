#!/usr/bin/env bash
# Dotfiles installer for Arch Linux + Hyprland + Noctalia.
#
#   ./install.sh                 full install (packages, links, services)
#   ./install.sh --links-only    only (re)create symlinks and generated files
#   ./install.sh --dry-run       print what would happen, change nothing
#   ./install.sh --host laptop   force the host profile (desktop | laptop)
#   ./install.sh --reset-gui     drop Noctalia GUI overrides so the repo config wins
#
# Anything replaced is moved to ~/.local/state/dotfiles/backup/<date>/ first.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$STATE_DIR/backup/$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
LINKS_ONLY=0
RESET_GUI=0
HOST=""

c_blue=$'\e[34m' c_green=$'\e[32m' c_yellow=$'\e[33m' c_red=$'\e[31m' c_dim=$'\e[2m' c_off=$'\e[0m'
step() { printf '\n%s==>%s %s\n' "$c_blue" "$c_off" "$*"; }
info() { printf '  %s\n' "$*"; }
ok()   { printf '  %s✓%s %s\n' "$c_green" "$c_off" "$*"; }
warn() { printf '  %s!%s %s\n' "$c_yellow" "$c_off" "$*"; }
die()  { printf '%serror:%s %s\n' "$c_red" "$c_off" "$*" >&2; exit 1; }

run() {
	if ((DRY_RUN)); then
		printf '  %s[dry-run]%s %s\n' "$c_dim" "$c_off" "$*"
	else
		"$@"
	fi
}

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

while (($#)); do
	case "$1" in
		--dry-run) DRY_RUN=1 ;;
		--links-only) LINKS_ONLY=1 ;;
		--reset-gui) RESET_GUI=1 ;;
		--host) HOST="${2:-}"; shift ;;
		--host=*) HOST="${1#*=}" ;;
		-h|--help) usage ;;
		*) die "unknown option: $1 (see --help)" ;;
	esac
	shift
done

[[ $EUID -eq 0 ]] && die "run as your user, not root (sudo is used when needed)"

# ---------------------------------------------------------------------------
# Host profile
# ---------------------------------------------------------------------------
detect_host() {
	if [[ -n "$HOST" ]]; then echo "$HOST"; return; fi
	if [[ -s "$STATE_DIR/host" ]]; then cat "$STATE_DIR/host"; return; fi
	if compgen -G "/sys/class/power_supply/BAT*" >/dev/null; then echo laptop; else echo desktop; fi
}
HOST="$(detect_host)"
[[ -f "$DOTFILES/config/hypr/hosts/$HOST.lua" ]] || die "unknown host '$HOST' (no config/hypr/hosts/$HOST.lua)"

step "Host profile: ${c_green}$HOST${c_off}"
run mkdir -p "$STATE_DIR"
if ((DRY_RUN)); then info "[dry-run] echo $HOST > $STATE_DIR/host"; else echo "$HOST" >"$STATE_DIR/host"; fi

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
backup() {
	local target="$1" rel
	rel="${target#"$HOME"/}"
	run mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
	run mv "$target" "$BACKUP_DIR/$rel"
	warn "backed up ~/$rel"
}

# link <source in repo> <target>
link() {
	local src="$DOTFILES/$1" dst="$2"
	[[ -e "$src" ]] || die "missing $src"
	if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
		ok "${dst/#$HOME/\~}"
		return
	fi
	if [[ -e "$dst" || -L "$dst" ]]; then backup "$dst"; fi
	run mkdir -p "$(dirname "$dst")"
	run ln -s "$src" "$dst"
	ok "${dst/#$HOME/\~} -> ${src#"$DOTFILES"/}"
}

# render <template in repo> <target>: copies a file replacing @HOME@
render() {
	local src="$DOTFILES/$1" dst="$2" tmp
	tmp="$(mktemp)"
	sed "s|@HOME@|$HOME|g" "$src" >"$tmp"
	if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s "$tmp" "$dst"; then
		ok "${dst/#$HOME/\~} (generated)"
		rm -f "$tmp"
		return
	fi
	if [[ -e "$dst" || -L "$dst" ]]; then backup "$dst"; fi
	run mkdir -p "$(dirname "$dst")"
	if ((DRY_RUN)); then rm -f "$tmp"; info "[dry-run] render ${src#"$DOTFILES"/} -> $dst"; else mv "$tmp" "$dst"; fi
	ok "${dst/#$HOME/\~} (generated)"
}

read_list() { grep -hvE '^\s*(#|$)' "$@" 2>/dev/null | sed 's/\s*#.*//' || true; }

# ---------------------------------------------------------------------------
# Packages
# ---------------------------------------------------------------------------
install_packages() {
	step "Official packages"
	local pkgs
	mapfile -t pkgs < <(read_list "$DOTFILES/packages/pacman.txt" "$DOTFILES/packages/$HOST.txt")

	# GPU userspace drivers
	local gpu
	gpu="$(lspci -nn 2>/dev/null | grep -Ei 'vga|3d|display' || true)"
	grep -qi 'amd\|ati' <<<"$gpu" && pkgs+=(mesa vulkan-radeon)
	grep -qi 'intel' <<<"$gpu" && pkgs+=(mesa vulkan-intel intel-media-driver)
	grep -qi 'nvidia' <<<"$gpu" && warn "NVIDIA GPU detected: install the right nvidia driver yourself (see the Arch wiki)"

	# --noconfirm answers "no" to replacing conflicting packages, which aborts the whole
	# transaction. Skip packages whose conflicting counterpart is already installed.
	local -A conflicts=([pipewire-jack]=jack2)
	local p filtered=()
	for p in "${pkgs[@]}"; do
		if [[ -n "${conflicts[$p]:-}" ]] && pacman -Qq "${conflicts[$p]}" >/dev/null 2>&1; then
			warn "skipping $p: ${conflicts[$p]} is installed (replace it by hand if you want $p)"
			continue
		fi
		[[ " ${filtered[*]} " == *" $p "* ]] || filtered+=("$p")
	done
	pkgs=("${filtered[@]}")

	# An old ISO ships an old keyring: refresh it first or signatures fail
	run sudo pacman -Sy --needed --noconfirm archlinux-keyring
	run sudo pacman -Su --needed --noconfirm "${pkgs[@]}"

	step "AUR packages"
	local aur
	if command -v paru >/dev/null; then aur=paru
	elif command -v yay >/dev/null; then aur=yay
	else
		info "no AUR helper found, building yay-bin"
		local tmp; tmp="$(mktemp -d)"
		run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
		(cd "$tmp/yay-bin" && run makepkg -si --noconfirm)
		rm -rf "$tmp"
		aur=yay
	fi
	local aur_pkgs
	mapfile -t aur_pkgs < <(read_list "$DOTFILES/packages/aur.txt")
	((${#aur_pkgs[@]})) && run "$aur" -S --needed --noconfirm "${aur_pkgs[@]}"
}

# ---------------------------------------------------------------------------
# Links
# ---------------------------------------------------------------------------
install_links() {
	step "Linking config"
	link config/hypr "$CONFIG_HOME/hypr"
	link config/kitty "$CONFIG_HOME/kitty"
	link config/starship.toml "$CONFIG_HOME/starship.toml"
	link home/.zshrc "$HOME/.zshrc"
	link home/.zprofile "$HOME/.zprofile"
	link bin/dotfiles "$HOME/.local/bin/dotfiles"
	link bin/wallpaper-fit "$HOME/.local/bin/wallpaper-fit"

	# Noctalia reads every *.toml in its config dir, so link files, not the dir.
	if [[ -L "$CONFIG_HOME/noctalia" ]]; then backup "$CONFIG_HOME/noctalia"; fi
	run mkdir -p "$CONFIG_HOME/noctalia"
	local old
	for old in "$CONFIG_HOME"/noctalia/*.json; do
		[[ -e "$old" ]] && backup "$old" # leftovers from Noctalia v4
	done
	link config/noctalia/base.toml "$CONFIG_HOME/noctalia/00-base.toml"
	link "config/noctalia/hosts/$HOST.toml" "$CONFIG_HOME/noctalia/10-host.toml"
	link config/noctalia/plugins/next-event "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins/next-event"

	render config/qt6ct/qt6ct.conf.in "$CONFIG_HOME/qt6ct/qt6ct.conf"

	run mkdir -p "$HOME/Pictures/Wallpapers"
}

# Drop Noctalia GUI overrides that the repo now manages
reset_gui() {
	local s="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml"
	[[ -f "$s" ]] || return 0
	step "Resetting Noctalia GUI overrides (wallpapers, calendars and widgets are kept)"
	local tmp; tmp="$(mktemp)"
	# Machine-local sections that stay out of the repo: wallpapers, calendar accounts, widget layouts
	awk '/^[ \t]*\[/ { h = $0; sub(/^[ \t]+/, "", h); keep = (h ~ /^\[(wallpaper|calendar|desktop_widgets|lockscreen_widgets)(\]|\.)/) } keep' "$s" >"$tmp"
	backup "$s"
	if ((DRY_RUN)); then rm -f "$tmp"; else mv "$tmp" "$s"; fi
	ok "GUI overrides reset"
}

# ---------------------------------------------------------------------------
# System
# ---------------------------------------------------------------------------
install_system() {
	step "Services"
	local svc
	for svc in NetworkManager bluetooth power-profiles-daemon sddm; do
		if systemctl is-enabled --quiet "$svc" 2>/dev/null; then ok "$svc"; else run sudo systemctl enable "$svc" && ok "$svc enabled"; fi
	done

	step "Power key opens the session menu instead of shutting down"
	local logind=/etc/systemd/logind.conf.d/10-dotfiles-power-key.conf
	if [[ -f "$logind" ]]; then ok "$logind"; else
		run sudo mkdir -p /etc/systemd/logind.conf.d
		if ((DRY_RUN)); then info "[dry-run] write $logind"; else
			printf '[Login]\nHandlePowerKey=ignore\n' | sudo tee "$logind" >/dev/null
		fi
		ok "$logind (applies after reboot)"
	fi

	step "Default shell"
	if [[ "$(getent passwd "$USER" | cut -d: -f7)" == */zsh ]]; then ok "zsh"; else run chsh -s /usr/bin/zsh && ok "zsh set"; fi

	run xdg-user-dirs-update
}

reload_running() {
	((DRY_RUN)) && return
	if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null; then
		step "Reloading running session"
		if pgrep -x noctalia >/dev/null; then
			noctalia msg config-reload >/dev/null && ok "noctalia reloaded"
			noctalia msg templates-apply >/dev/null && ok "colors applied"
			sleep 1 # templates are written asynchronously
		fi
		hyprctl reload >/dev/null && ok "hyprland reloaded"
		local errs; errs="$(hyprctl configerrors 2>/dev/null || true)"
		if [[ -n "${errs//[[:space:]]/}" ]]; then warn "hyprland config errors:"; echo "$errs"; fi
	fi
}

# ---------------------------------------------------------------------------
((LINKS_ONLY)) || install_packages
install_links
((RESET_GUI)) && reset_gui
((LINKS_ONLY)) || install_system
reload_running

step "Done"
[[ -d "$BACKUP_DIR" ]] && info "Backups: $BACKUP_DIR"
((LINKS_ONLY)) || info "Reboot (or log out) and pick the Hyprland session in SDDM."
info "Drop wallpapers in ~/Pictures/Wallpapers and pick one with Super+Shift+W."
