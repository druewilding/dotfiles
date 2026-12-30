#!/bin/bash
# Tests for the dot command: ./test/dot-test.sh
# Every test gets its own throwaway home folder, its own pretend GitHub, and
# stand-ins for Homebrew, npm and friends, so your real setup isn't touched.

SOURCE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# Made up, and split so the secrets check doesn't trip over this file
FAKE_LEAK="XRAY_CLIENT_SEC""RET=0f1e2d3c4b5a69788796a5b4c3d2e1f00f1e2d3c"

fail() { echo "    $*"; exit 1; }
has() { case "$OUT" in *"$1"*) ;; *) fail "expected '$1' in: $OUT" ;; esac; }
hasnt() { case "$OUT" in *"$1"*) fail "didn't expect '$1' in: $OUT" ;; esac; }
dot() { OUT=$("$HOME/.dotfiles/bin/dot" "$@" 2>&1); }
stub() { printf '#!/bin/bash\n%s\n' "$2" >"$HOME/stubs/$1" && chmod +x "$HOME/stubs/$1"; }

setup() {
  export HOME="$WORK/$1"
  mkdir -p "$HOME/stubs" "$HOME/tmp"
  export PATH="$HOME/stubs:/usr/bin:/bin:/usr/sbin:/sbin" LOG="$HOME/log" TMPDIR="$HOME/tmp"
  export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.com
  unset DOT_ALLOW_SECRETS ZSH ZDOTDIR
  touch "$LOG"

  stub brew 'echo "brew $*" >>"$LOG"; case "$*" in leaves*) printf "listed\nnewtool\n" ;; "list --cask"*) echo newapp ;; esac'
  stub code 'exit 0'
  export DOT_SUDO_LOCAL="$HOME/sudo_local"
  stub sudo 'exec "$@"'
  stub bioutil 'echo "User 501:	1 biometric template(s)"'
  stub xcode-select 'exit 0'
  stub defaults 'echo "defaults $*" >>"$LOG"'
  stub curl 'echo "mkdir -p \"$HOME/.oh-my-zsh/tools\"; echo exit 0 >\"$HOME/.oh-my-zsh/tools/upgrade.sh\"; git clone -q \"$HOME/github.git\" \"$HOME/.oh-my-zsh/custom/plugins/zsh-completions\"; git init -q \"$HOME/.oh-my-zsh\"; echo cache/ >\"$HOME/.oh-my-zsh/.gitignore\"; git -C \"$HOME/.oh-my-zsh\" add tools; git -C \"$HOME/.oh-my-zsh\" commit -qm omz; echo KEEP=\$KEEP_ZSHRC RUN=\$RUNZSH >>\"$LOG\""'
  stub fnm 'exit 0'
  stub npm 'exit 0'
  stub node 'echo v24'
  stub gh 'exit 0'
  stub ssh 'echo "You have successfully authenticated"; exit 1'

  git init -q --bare -b main "$HOME/github.git"
  mkdir "$HOME/.dotfiles"
  (cd "$SOURCE" && git ls-files -co --exclude-standard | while read -r f; do [ -e "$f" ] && echo "$f"; done |
    tar cf - -T -) | tar xf - -C "$HOME/.dotfiles"
  cd "$HOME/.dotfiles" || exit 1
  git init -q -b main && git add -A && git commit -qm start
  git remote add origin "$HOME/github.git" && git push -qu origin main
  echo home >"$HOME/.dotfiles-profile"
}

other_computer() { # other_computer file "text": pushes a change from elsewhere
  git clone -q "$HOME/github.git" "$HOME/other"
  echo "$2" >>"$HOME/other/$1"
  git -C "$HOME/other" add -A && git -C "$HOME/other" commit -qm "Change from other" && git -C "$HOME/other" push -q
}

test_install_sets_everything_up_and_can_be_rerun() {
  rm "$HOME/.dotfiles-profile"
  echo "my old settings" >"$HOME/.zshrc"
  OUT=$(printf 'banana\nwork\n' | "$HOME/.dotfiles/bin/dot" install 2>&1)
  [ "$(cat "$HOME/.dotfiles-profile")" = work ] || fail "profile not saved: $OUT"
  [ "$HOME/.zshrc" -ef zsh/.zshrc ] || fail "not linked: $OUT"
  grep -q "my old settings" "$HOME"/.dotfiles-backup/*/.zshrc || fail "old .zshrc not kept"
  [ "$HOME/Library/Application Support/Code/User/settings.json" -ef visual-studio-code/settings.json ] || fail "VS Code not linked"
  grep -q "Brewfile.work" "$LOG" || fail "work apps not installed"
  grep -q "Brewfile.home" "$LOG" && fail "home apps installed on a work computer"
  grep -q "KEEP=yes RUN=no" "$LOG" || fail "Oh My Zsh would replace .zshrc: $(cat "$LOG")"
  "$HOME/.dotfiles/bin/dot" install </dev/null >"$HOME/second" 2>&1
  OUT=$(cat "$HOME/second")
  hasnt "Moved your old"
  hasnt "Is this computer"
}

test_install_carries_on_after_a_failure() {
  stub brew 'exit 1'
  dot install </dev/null && fail "should have failed"
  has "Apps for every computer"
  has "🐙 GitHub"
  has "another look"
  [ "$HOME/.zshrc" -ef zsh/.zshrc ] || fail "not linked"
}

test_old_plugin_clones_are_moved_out() {
  dot install </dev/null
  git init -q "$HOME/.oh-my-zsh/plugins/zsh-autosuggestions"
  dot install </dev/null
  [ -d "$HOME/.oh-my-zsh-old-plugins/zsh-autosuggestions" ] || fail "not moved: $OUT"
  [ ! -e "$HOME/.oh-my-zsh/plugins/zsh-autosuggestions" ] || fail "still there"
}

test_sync_commits_pulls_and_pushes() {
  other_computer Brewfile.work 'brew "fromwork"'
  echo 'alias hi="echo hi"' >>zsh/.aliases
  OUT=$(printf 'y\n\n' | bin/dot sync 2>&1) || fail "$OUT"
  has "In sync"
  [ "$(git log -1 --format=%s)" = "chore: Update .aliases" ] || fail "message: $(git log -1 --format=%s)"
  grep -q fromwork Brewfile.work || fail "didn't pull"
  [ "$(git rev-parse HEAD)" = "$(git -C "$HOME/github.git" rev-parse main)" ] || fail "didn't push"
}

test_sync_keeps_your_work_when_both_changed_the_same_line() {
  other_computer zsh/.aliases 'alias a="other"'
  echo 'alias a="mine"' >>zsh/.aliases
  OUT=$(printf 'y\n\n' | bin/dot sync 2>&1) && fail "should have stopped"
  has "put things back"
  has "zsh/.aliases"
  grep -q '<<<<' zsh/.aliases && fail "conflict markers in live settings"
  grep -q mine zsh/.aliases || fail "lost my change"
  [ -z "$(git status --porcelain)" ] || fail "left a mess"
}

test_nothing_opens_a_pager() {
  other_computer README.md hello
  # script pretends to be a terminal, because git only uses a pager in one
  GIT_PAGER='echo opened >>"$LOG"; cat' script -q "$HOME/screen" bin/dot sync </dev/null >/dev/null 2>&1
  OUT=$(cat "$HOME/screen")
  has "Change from other"
  has "In sync"
  ! grep -q opened "$LOG" || fail "opened a pager"
}

test_sync_can_be_declined() {
  echo x >>README.md
  OUT=$(echo n | bin/dot sync 2>&1) && fail "should have stopped"
  [ "$(git status --porcelain)" = " M README.md" ] || fail "changed something: $(git status --porcelain)"
}

test_sync_stops_for_secrets() {
  echo "$FAKE_LEAK" >>zsh/.functions
  OUT=$(printf 'y\n\n' | bin/dot sync 2>&1) && fail "should have stopped"
  has "zsh/.functions:$(wc -l <zsh/.functions | tr -d ' ')"
  hasnt "0f1e2d3c"
  [ "$(git rev-parse HEAD)" = "$(git -C "$HOME/github.git" rev-parse main)" ] || fail "committed it"
}

test_sync_stops_for_secrets_in_earlier_commits() {
  echo "$FAKE_LEAK" >secret && git add -A && git commit -qm one
  git rm -q secret && git commit -qm two
  dot sync </dev/null && fail "should have stopped"
  has "secret:1"
  [ "$(git -C "$HOME/github.git" rev-list --count main)" = 1 ] || fail "pushed it"
}

test_sync_only_works_on_main() {
  git switch -qc idea
  dot sync </dev/null && fail "should have stopped"
  has "'idea'"
}

test_hooks_stop_plain_git() {
  dot link
  echo "$FAKE_LEAK" >secret && git add -A
  git commit -qm leak 2>/dev/null && fail "commit allowed"
  git commit -qnm leak
  git push -q origin main 2>/dev/null && fail "push allowed"
  git push -q origin main:refs/heads/elsewhere 2>/dev/null && fail "push to a branch allowed"
  DOT_ALLOW_SECRETS=1 git push -q origin main 2>/dev/null || fail "can't override"
  echo fine >fine && git add -A && git commit -qm fine 2>/dev/null || fail "blocked a normal commit"
  git push -q origin main 2>/dev/null || fail "blocked a normal push"
}

test_these_files_pass_the_secrets_check() {
  git checkout -q --orphan fresh
  dot check-secrets || fail "$OUT"
}

test_apps_adds_to_the_right_brewfile() {
  echo 'brew "listed"' >>Brewfile
  OUT=$(printf 'h\nn\n' | bin/dot apps 2>&1)
  grep -q '^brew "newtool"$' Brewfile.home || fail "not added: $OUT"
  grep -q newapp Brewfile* && fail "ignored app was added"
  OUT=$(bin/dot apps 2>&1 </dev/null)
  hasnt newapp
  hasnt newtool
}

test_apps_includes_vscode_extensions() {
  echo 'vscode "listed.extension"' >>Brewfile
  stub code 'printf "Listed.Extension\nNew.Extension\n"'
  OUT=$(printf 'n\nn\nn\ne\n' | bin/dot apps 2>&1)
  has "new.extension (VS Code extension)"
  hasnt "listed.extension"
  [ "$(tail -1 Brewfile)" = 'vscode "new.extension"' ] || fail "not added: $(tail -3 Brewfile)"
}

test_update_updates_everything() {
  dot install </dev/null
  stub npm 'echo "npm $*" >>"$LOG"'
  dot update </dev/null || fail "$OUT"
  has "All done"
  grep -q "^brew upgrade" "$LOG" && grep -q "^npm update -g" "$LOG" || fail "$(cat "$LOG")"
  stub brew '[ "$1" != upgrade ]'
  : >"$LOG"
  dot update </dev/null && fail "should have failed"
  has "dot update"
  grep -q "^npm update -g" "$LOG" || fail "stopped after Homebrew failed"
}

test_touch_id_keeps_what_was_there() {
  echo '#auth       sufficient     pam_tid.so' >"$DOT_SUDO_LOCAL"
  dot touch-id || fail "$OUT"
  dot touch-id || fail "$OUT"
  [ "$(cat "$DOT_SUDO_LOCAL")" = '#auth       sufficient     pam_tid.so
auth       sufficient     pam_tid.so' ] || fail "$(cat "$DOT_SUDO_LOCAL")"
}

test_touch_id_needs_a_fingerprint() {
  stub bioutil 'echo "User 501:	0 biometric template(s)"'
  dot touch-id || fail "$OUT"
  has "No fingerprint"
  [ ! -e "$DOT_SUDO_LOCAL" ] || fail "changed sudo"
}

test_doctor_finds_problems() {
  dot install </dev/null
  echo EXIT_STATUS=1 >"$HOME/.oh-my-zsh/cache/.zsh-update"
  dot doctor && fail "missed the failed update"
  dot install </dev/null
  dot doctor || fail "should be healthy: $OUT"
  rm "$HOME/.zshrc" && touch "$HOME/.zshrc.local"
  chmod 644 "$HOME/.zshrc.local"
  stub ssh 'exit 255'
  stub brew '[ "$1" = leaves ] && printf "nodeenv\nnode@20\n"; exit 0'
  dot doctor && fail "should have found problems"
  has "4 things to fix"
  has "brew uninstall node@20"
}

test_reminder_shows_once_a_day() {
  local run='source "$HOME/.dotfiles/lib/dot.zsh"; _dotfiles_reminder'
  OUT=$(zsh -fc "$run" 2>&1) && [ -z "$OUT" ] || fail "nothing to say, but said: $OUT"
  echo x >>README.md
  OUT=$(zsh -fc "$run" 2>&1)
  has "1 not committed. Run dot sync"
  OUT=$(zsh -fc "$run" 2>&1)
  [ -z "$OUT" ] || fail "said it twice"
}

test_reminder_notices_the_other_computer() {
  other_computer README.md hello
  local run='source "$HOME/.dotfiles/lib/dot.zsh"; _dotfiles_reminder' tries=0
  zsh -fc "$run"
  while [ "$(git rev-list --count HEAD..origin/main)" = 0 ]; do
    tries=$((tries + 1)) && [ $tries -gt 50 ] && fail "never fetched"
    sleep 0.1
  done
  OUT=$(zsh -fc "$run" 2>&1)
  has "1 to pull"
}

test_reload_and_edit_change_this_terminal() {
  stub zsh 'echo "new shell $*"; exec /bin/zsh -fc "source \"\$HOME/.dotfiles/lib/dot.zsh\"; echo left=\$DOT_RELOADING."'
  stub code 'echo "code $*"'
  OUT=$(/bin/zsh -fc 'source "$HOME/.dotfiles/lib/dot.zsh"; dot reload; echo "old shell"' 2>&1)
  has "Reloading zsh"
  has "new shell"
  has "Your settings are up to date"
  has "left=."
  hasnt "old shell"
  OUT=$(/bin/zsh -fc 'cd /; source "$HOME/.dotfiles/lib/dot.zsh"; dot edit; pwd; dot profile' 2>&1)
  has "code $HOME/.dotfiles"
  has "
$HOME/.dotfiles
home"
}

TESTS=$(declare -F | awk '$3 ~ /^test_/ { print $3 }')
for t in $TESTS; do
  (setup "$t" >"$WORK/$t.out" 2>&1 && "$t" >>"$WORK/$t.out" 2>&1 && touch "$WORK/$t.ok") &
done
wait
failed=0
for t in $TESTS; do
  if [ -e "$WORK/$t.ok" ]; then
    echo "✓ ${t//_/ }"
  else
    echo "✗ ${t//_/ }"
    cat "$WORK/$t.out"
    failed=1
  fi
done
exit $failed
