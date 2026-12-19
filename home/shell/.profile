# Entorno de la sesión. Lo leen greetd (source_profile, vía /bin/sh) al
# arrancar sway/Hyprland y zsh de login (~/.zprofile), así lo ven tanto las
# apps gráficas como las terminales.
export EDITOR=nvim
export VISUAL=nvim

# Comando `theme` (~/.config/theme) y paquetes globales de npm en el home
# (npm -g sin sudo).
export NPM_CONFIG_PREFIX="$HOME/.npm-global"
export PATH="$HOME/.config/theme/bin:$NPM_CONFIG_PREFIX/bin:$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

# JDK por defecto de Arch (archlinux-java): GraalVM, ver install.sh.
export JAVA_HOME=/usr/lib/jvm/default

# Agente SSH como servicio de usuario (~/.config/systemd/user/ssh-agent.service).
export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ssh-agent.socket"
