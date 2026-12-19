#!/usr/bin/env bash
# Instalador de los dotfiles en Arch. Cada paso se puede correr por separado
# y repetir sin romper nada:
#
#   ./install.sh packages   pacman + paru (lo instala si falta) + rustup
#   ./install.sh link       enlaces de home/ a ~ con GNU Stow
#   ./install.sh system     copia system/ a / (sudo), locale, greeter y grupos
#   ./install.sh services   habilita servicios del sistema y de usuario
#   ./install.sh all        todo lo anterior, en orden
set -euo pipefail

DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
STOW_PACKAGES=(shell zsh git bat xdg systemd portals nix direnv sway hyprland quickshell kitty nvim theme)

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# Lista de paquetes sin comentarios ni líneas vacías.
list() { sed 's/#.*//' "$DOTFILES/packages/$1" | tr -s ' \t' '\n' | sed '/^$/d'; }

packages() {
    if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
        echo "Falta [multilib] en /etc/pacman.conf (steam, lib32-*). Descoméntalo y vuelve a correr." >&2
        exit 1
    fi
    log "pacman"
    list pacman.txt | sudo pacman -Syu --needed --noconfirm -

    if ! command -v paru >/dev/null; then
        log "paru (AUR helper)"
        local tmp; tmp=$(mktemp -d)
        git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
        (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
        rm -rf "$tmp"
    fi
    log "AUR"
    list aur.txt | paru -S --needed --noconfirm -

    log "rust (rustup)"
    rustup default stable
    rustup component add rust-analyzer rust-src

    # GraalVM como JDK por defecto (JAVA_HOME=/usr/lib/jvm/default, ver ~/.profile).
    local graal; graal=$(archlinux-java status | awk '/graalvm/ {print $1; exit}')
    [[ -n $graal ]] && sudo archlinux-java set "$graal"

    # Nix: daemon + grupo nix-users (para usarlo sin sudo) + nix-direnv.
    sudo systemctl enable --now nix-daemon.socket
    sudo usermod -aG nix-users "$USER"
    # sg: el grupo nuevo aún no aplica a esta sesión.
    if ! sg nix-users -c 'nix profile list' 2>/dev/null | grep -q nix-direnv; then
        log "nix-direnv (nix profile)"
        sg nix-users -c 'nix --extra-experimental-features "nix-command flakes" profile add nixpkgs#nix-direnv' \
            || sg nix-users -c 'nix --extra-experimental-features "nix-command flakes" profile install nixpkgs#nix-direnv'
    fi
}

link() {
    log "stow: ${STOW_PACKAGES[*]}"
    mkdir -p ~/.config ~/.config/systemd/user ~/.npm-global
    # --no-folding en los paquetes que comparten carpeta con otros (systemd,
    # xdg-desktop-portal...) para no convertir ~/.config/<x> en un enlace.
    stow -d "$DOTFILES/home" -t ~ --restow --no-folding shell zsh git bat xdg systemd portals nix direnv
    stow -d "$DOTFILES/home" -t ~ --restow sway hyprland quickshell kitty nvim theme
    xdg-user-dirs-update
    ~/.config/theme/bin/theme apply || true
}

system() {
    log "system/ -> /"
    sudo cp -rT "$DOTFILES/system/etc" /etc
    sudo install -Dm755 "$DOTFILES/system/usr/local/bin/greeter" /usr/local/bin/greeter
    # Greeter: su shell.qml + Theme y LoadingRing compartidos con el escritorio.
    local qs="$DOTFILES/home/quickshell/.config/quickshell"
    sudo install -Dm644 -t /usr/local/share/greeter \
        "$DOTFILES/greeter/shell.qml" "$qs/Theme.qml" "$qs/LoadingRing.qml"
    sudo systemd-tmpfiles --create /etc/tmpfiles.d/greeter.conf
    sudo sysctl --system >/dev/null

    log "locale y hora"
    sudo sed -i -E 's/^#\s*(en_US\.UTF-8 UTF-8|es_CO\.UTF-8 UTF-8)/\1/' /etc/locale.gen
    sudo locale-gen
    sudo timedatectl set-timezone America/Bogota
    sudo localectl set-x11-keymap latam

    log "usuario: zsh y grupos"
    sudo usermod -aG video,docker "$USER"
    [[ $(getent passwd "$USER" | cut -d: -f7) == /usr/bin/zsh ]] || chsh -s /usr/bin/zsh
}

services() {
    # Otro gestor de login activo (SDDM en CachyOS, GDM...) ocupa
    # display-manager.service y no deja habilitar greetd.
    local dm; dm=$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null || true)
    if [[ -n $dm && $dm != greetd.service ]]; then
        log "desactivando $dm (greetd lo sustituye)"
        sudo systemctl disable "$dm"
    fi

    log "servicios del sistema"
    sudo systemctl enable NetworkManager bluetooth power-profiles-daemon cups \
        sshd tailscaled docker scx_loader ananicy-cpp greetd
    log "servicios de usuario"
    systemctl --user daemon-reload
    systemctl --user enable ssh-agent wm-state-bridge hyprpolkitagent
}

case "${1:-}" in
    packages|link|system|services) "$1" ;;
    all) packages; link; system; services; log "Listo. Reinicia para entrar por greetd." ;;
    *) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
