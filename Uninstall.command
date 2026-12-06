#!/bin/zsh
set -eu
task_dir=${0:A:h}
/usr/bin/osascript - "$task_dir/uninstall-root.sh" <<'APPLESCRIPT'
on run arguments
  do shell script "/bin/zsh " & quoted form of (item 1 of arguments) with administrator privileges
end run
APPLESCRIPT
agent="$HOME/Library/LaunchAgents/local.gfn-optimizer.notifications.plist"
if [[ -f "$agent" ]]; then
  domain="gui/$(/usr/bin/id -u)"
  if /bin/launchctl print "$domain/local.gfn-optimizer.notifications" >/dev/null 2>&1; then
    /bin/launchctl bootout "$domain" "$agent" || { print 'Kunde inte stoppa menyradsappen. Behåller dess filer.'; exit 1; }
  fi
  /bin/rm "$agent"
fi
if [[ -d "$HOME/Applications/GFN Optimizer.app" ]]; then
  backup="$HOME/.Trash/GFN Optimizer-$(date +%Y%m%d-%H%M%S).app"
  /bin/mv "$HOME/Applications/GFN Optimizer.app" "$backup"
fi
print 'Avinstallerat och AWDL återställt. Platstjänster hanteras i Systeminställningar.'
