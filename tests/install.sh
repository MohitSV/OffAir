#!/bin/bash
# Exercise the real installer in an isolated home without registering a login item.
set -euo pipefail
root=$(mktemp -d "$PWD/.build/test.XXXXXX")
export HOME="$root/test home"
mkdir -p "$HOME" "$root/bin"
cat > "$root/bin/launchctl" <<'SH'
#!/bin/bash
set -eu
case "$1" in
  print) test -e "$HOME/loaded" ;;
  bootstrap) plutil -lint "$3"; touch "$HOME/loaded" ;;
  bootout) unlink "$HOME/loaded" ;;
  *) exit 1 ;;
esac
SH
chmod +x "$root/bin/launchctl"
export PATH="$root/bin:$PATH"
OFFAIR_EXTRA_IDS=test.dictator ./offair install
agent="$HOME/Library/LaunchAgents/io.github.mohitsv.offair.plist"
bin="$HOME/Library/Application Support/OffAir/offair"
test -x "$bin" && test -e "$HOME/loaded" || exit 1
test "$(plutil -extract ProgramArguments.0 raw "$agent")" = "$bin"
test "$(plutil -extract EnvironmentVariables.OFFAIR_EXTRA_IDS raw "$agent")" = test.dictator
./offair uninstall
test ! -e "$bin" && test ! -e "$agent" && test ! -e "$HOME/loaded" || exit 1
