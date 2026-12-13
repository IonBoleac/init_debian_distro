# PATH aggiuntivi (ognuno solo se la cartella esiste: portabile tra macchine)
[ -d "$HOME/.local/bin" ]       && export PATH="$HOME/.local/bin:$PATH"
[ -d "$HOME/.opencode/bin" ]    && export PATH="$HOME/.opencode/bin:$PATH"
[ -d "/usr/local/go/bin" ]      && export PATH="/usr/local/go/bin:$PATH"
[ -d "$HOME/go/bin" ]           && export PATH="$HOME/go/bin:$PATH"
[ -d "$HOME/.tfenv/bin" ]       && export PATH="$HOME/.tfenv/bin:$PATH"
