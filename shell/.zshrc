# ============================================================================
# INSTANT PROMPT (Must stay at the top)
# ============================================================================
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ============================================================================
# OH MY ZSH CONFIGURATION
# ============================================================================
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Plugins
plugins=(git)

# Load Oh My Zsh
source $ZSH/oh-my-zsh.sh

# ============================================================================
# PATH CONFIGURATION
# ============================================================================
export PATH=$HOME/.local/bin:$PATH

# Android SDK
export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/tools
export PATH=$PATH:$ANDROID_HOME/tools/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools

# Bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================
# Load sensitive environment variables from separate file
[[ -f ~/.zshenv.local ]] && source ~/.zshenv.local

# ============================================================================
# TOOL INITIALIZATION
# ============================================================================
# fnm (Node.js version manager)
eval "$(fnm env --use-on-cd)"

# Zsh completions
if [[ -n "$ZSH_VERSION" ]]; then
  autoload -Uz compinit
  compinit
  source <(fnm completions --shell zsh)
fi

# Bun completions
[[ -s "$HOME/.bun/_bun" ]] && source "$HOME/.bun/_bun"

# ============================================================================
# ALIASES
# ============================================================================
alias claude="$HOME/.claude/local/claude"
alias develop="$HOME/.config/hypr/scripts/launchWorkspaces/launch-workspace.sh"

# ============================================================================
# THEME CONFIGURATION (Must be at the end)
# ============================================================================
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
