# The dot command, its tab completion and the daily reminder, loaded by zsh/.zshrc

path=("$HOME/.dotfiles/bin" ${path:#$HOME/.dotfiles/bin})

# A script can't change the terminal it was run from, so these two live here
dot() {
  case $1 in
    reload)
      # A fresh shell also forgets aliases and functions you've removed
      print -P "%F{magenta}💜 Reloading zsh...%f"
      export DOT_RELOADING=1
      if [[ -o login ]]; then exec zsh -l; else exec zsh; fi
      ;;
    edit) cd "$HOME/.dotfiles" && command dot edit ;;
    *) command dot "$@" ;;
  esac
}

_dotfiles_dot() {
  if (( CURRENT == 2 )); then
    compadd sync status doctor update apps edit reload install link touch-id profile help
  elif [[ $words[2] == profile ]]; then
    compadd home work
  fi
}
(( $+functions[compdef] )) && compdef _dotfiles_dot dot

# Says once a day if there's something to commit, push or pull
_dotfiles_reminder() {
  local repo="$HOME/.dotfiles" state="$HOME/.local/state/dotfiles"
  local today last line url ahead=0 behind=0 changed=0
  local -a parts
  zmodload zsh/datetime
  strftime -s today %Y-%m-%d $EPOCHSECONDS
  [[ -d $state ]] || mkdir -p "$state"

  [[ -r $state/reminded ]] && last=$(<"$state/reminded")
  if [[ $last != $today ]]; then
    for line in "${(@f)$(git -C "$repo" status --porcelain=v2 --branch 2>/dev/null)}"; do
      case $line in
        '# branch.ab '*) ahead=${${line#*+}%% *} behind=${line##*-} ;;
        '#'*|'') ;;
        *) (( changed++ )) ;;
      esac
    done
    (( changed )) && parts+=("$changed not committed")
    (( ahead )) && parts+=("$ahead to push")
    (( behind )) && parts+=("$behind to pull")
    if (( $#parts )); then
      print -P "%F{magenta}💜 dotfiles:%f ${(j:, :)parts}. Run %Bdot sync%b"
      print -r -- "$today" >| "$state/reminded"
    fi
  fi

  # Look for changes from other computers every few hours, in the background.
  # The repo is public, so https needs no login and never asks for a password.
  local -a recent=("$state"/fetched(Nmh-4))
  if (( ! $#recent )); then
    : >| "$state/fetched"
    url=$(git -C "$repo" remote get-url origin 2>/dev/null)
    url=${url/#git@github.com:/https://github.com/}
    [[ -n $url ]] && (GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --quiet "$url" \
      +refs/heads/main:refs/remotes/origin/main </dev/null &>/dev/null &)
  fi
}
[[ -o interactive && -t 1 ]] && _dotfiles_reminder

# This is the last thing .zshrc loads, so getting here means it all loaded
if [[ -n $DOT_RELOADING ]]; then
  unset DOT_RELOADING
  print -P "%F{green}✓%f Your settings are up to date"
fi
