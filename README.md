# general-dotfiles

Mi escritorio en Arch Linux: sway (swayfx) y Hyprland con una shell propia en
Quickshell, greeter de greetd también en Quickshell, temas en caliente,
kitty, zsh y Neovim.

Versión para Arch de [dotfiles](https://github.com/janzsh/dotfiles) (NixOS).
La config de las apps es la misma; lo que allí declara Nix aquí son listas de
paquetes, enlaces de Stow y archivos de `/etc`.

## Estructura

```
home/        un paquete de Stow por app; se enlaza tal cual a ~
  sway/  hyprland/  quickshell/  kitty/  nvim/  theme/
  zsh/  shell/ (.profile)  git/  bat/  xdg/  systemd/ (units de usuario)  portals/
  nix/ (nix.conf)  direnv/ (nix-direnv)
greeter/     shell.qml del login (se copia a /usr/local/share/greeter)
system/      archivos de / : greetd, PAM, zram, sysctl, scx_loader, locale...
packages/    pacman.txt y aur.txt
install.sh   instalador por pasos
```

Los enlaces apuntan al repo, así que editar la config no requiere reinstalar
nada: Quickshell recarga solo, sway y Hyprland con `mod+shift+c`.

## Usarlo

Sobre un Arch o CachyOS recién instalado (con usuario, red y `[multilib]` activado en
`/etc/pacman.conf`):

```sh
git clone git@github.com:janzsh/general-dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh all
```

O por pasos: `packages`, `link`, `system`, `services`. Cada uno se puede
repetir.

- **Paquetes.** `pacman.txt` con pacman y `aur.txt` con paru (se instala solo
  si falta). Rust va con rustup y el JDK por defecto es GraalVM (archlinux-java).
- **Nix.** El paquete `nix` de Arch como gestor extra: `nix shell nixpkgs#x`,
  flakes y nix-direnv (`use flake` en un `.envrc`).
- **Node.** El del sistema es el LTS (lo usan Mason y los LSP); fnm cambia de
  versión solo al entrar a un proyecto con `.nvmrc` o `.node-version`.
- **Neovim.** Los LSP, formateadores, depuradores y jars de Java los instala
  mason al abrir Neovim (`lua/plugins/lsp/mason.lua`); los runtimes vienen del
  sistema.
- **Greeter.** `/usr/local/bin/greeter` genera la lista de sesiones desde
  `/usr/share/wayland-sessions` en cada arranque y lanza Quickshell en cage.
  `system/etc/pam.d/greetd` añade gnome-keyring al PAM de greetd; si pacman
  deja un `.pacnew` al actualizar greetd, conserva estas líneas.
- **Rendimiento.** zram con zstd, sysctl de CachyOS, `scx_lavd` (scx_loader),
  ananicy-cpp con reglas de CachyOS y gamemode (`gamemoderun %command%`).

En CachyOS conviene instalar sin escritorio ("No Desktop"). Ya trae paru,
multilib, ananicy-cpp y zram configurados; los archivos de `system/` aplican
los mismos valores, así que no chocan. `install.sh services` desactiva SDDM
(o el gestor de login que haya) para dejar greetd.

Lo que depende del hardware (drivers de GPU, microcódigo, gestor de arranque)
no está aquí: se elige al instalar Arch.

## Temas

`theme list | set <nombre> | next | prev` (o `mod+shift+t`). Los temas viven
en `home/theme/.config/theme/themes/` y se renderizan a `~/.cache/theme` para
Quickshell, sway, Hyprland, kitty, starship, fzf y Pear Desktop.
