# Historial
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE SHARE_HISTORY

# Completado insensible a mayúsculas y con menú
fpath=(/usr/share/zsh/site-functions $fpath)
autoload -Uz compinit && compinit
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' menu select

# Navegación
setopt AUTO_CD INTERACTIVE_COMMENTS
bindkey -e
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# Alias
alias ls='eza --icons --group-directories-first'
alias ll='eza -l --icons --group-directories-first --git'
alias la='eza -la --icons --group-directories-first --git'
alias tree='eza --tree --icons'
alias cat='bat --paging=never'
alias ..='cd ..'
alias ...='cd ../..'
alias gs='git status -sb'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate -20'
alias kssh='kitten ssh'
alias update='paru -Syu'
alias oniricat='cd ~/Documents/janzsh/oniricat'

# Herramientas. Los colores de starship y fzf los genera `theme`
# (~/.config/theme) en ~/.cache/theme: starship relee su config en cada
# prompt y fzf se re-source en precmd, así `theme set` aplica sin reabrir.
export STARSHIP_CONFIG="$HOME/.cache/theme/starship.toml"
_theme_reload() { [[ -r ~/.cache/theme/fzf.zsh ]] && source ~/.cache/theme/fzf.zsh }
precmd_functions+=(_theme_reload)

source <(fzf --zsh)
eval "$(zoxide init zsh --cmd cd)"   # `cd` inteligente (cd foo salta por frecuencia)
eval "$(direnv hook zsh)"
# Versiones de Node solo a pedido: `fnm use` (lee .nvmrc/.node-version) o
# `fnm use 20`; `fnm use system` vuelve al node del sistema
# (nodejs-lts-krypton), que es el que usan Mason y los LSP.
eval "$(fnm env --version-file-strategy=recursive --shell zsh)"
eval "$(starship init zsh)"

# Plugins (pacman). syntax-highlighting debe ir al final.
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
