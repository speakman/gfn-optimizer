#!/bin/zsh
set -eu
task_dir=${0:A:h}
user_uid=$(/usr/bin/id -u)
root_action() {
  /usr/bin/osascript - "$1" <<'APPLESCRIPT'
on run arguments
  do shell script "/bin/zsh " & quoted form of (item 1 of arguments) with administrator privileges
end run
APPLESCRIPT
}
if [[ "$user_uid" == 0 ]]; then
  print 'Starta denna fil som din vanliga användare, inte med sudo.'
  exit 1
fi
app_dir="$HOME/Applications/GFN Optimizer.app"
agent="$HOME/Library/LaunchAgents/local.gfn-optimizer.notifications.plist"
if [[ -e "$app_dir" || -e "$agent" || -e /Library/PrivilegedHelperTools/local.gfn-optimizer || -e /Library/LaunchDaemons/local.gfn-optimizer.plist ]]; then
  print 'En tidigare installation finns. Kör Uninstall.command först.'
  exit 1
fi
[[ -x "$task_dir/build/GFN Optimizer.app/Contents/MacOS/GFNOptimizer" && -x "$task_dir/build/gfn-awdl-helper" ]] || { print 'Byggfiler saknas.'; exit 1; }
print 'Installerar GFN Optimizer. Administratörsrättigheter används bara för AWDL-hjälparen.'
print 'Hjälparen pausar awdl0 när GeForceNOW körs och återställer ursprungsläget vid avslut.'
print 'Vanligt Wi-Fi, Ethernet, VPN, brandvägg och Platstjänster ändras inte.'
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
installed_user=0
installed_root=0
success=0
cleanup() {
  if [[ "$success" == 0 ]]; then
    print 'Installationen avbröts; återställer installerade delar.'
    if [[ "$installed_root" == 1 && ( -e /Library/PrivilegedHelperTools/local.gfn-optimizer || -e /Library/LaunchDaemons/local.gfn-optimizer.plist ) ]]; then
      root_action "$task_dir/uninstall-root.sh" || print 'Kör Uninstall.command för att slutföra återställningen.'
    fi
    if [[ "$installed_user" == 1 ]]; then
      can_remove=1
      if /bin/launchctl print "gui/$user_uid/local.gfn-optimizer.notifications" >/dev/null 2>&1; then
        /bin/launchctl bootout "gui/$user_uid" "$agent" || can_remove=0
      fi
      if [[ "$can_remove" == 1 ]]; then
        [[ ! -f "$agent" ]] || /bin/rm "$agent"
        [[ ! -d "$app_dir" ]] || /bin/mv "$app_dir" "$HOME/.Trash/GFN Optimizer-incomplete-$(date +%Y%m%d-%H%M%S).app"
      else
        print 'Kunde inte stoppa menyradsappen. Behåller filerna; kör Uninstall.command.'
      fi
    fi
  fi
}
trap cleanup EXIT
installed_user=1
/usr/bin/ditto "$task_dir/build/GFN Optimizer.app" "$app_dir"
/usr/bin/plutil -create xml1 "$agent"
/usr/bin/plutil -insert Label -string local.gfn-optimizer.notifications "$agent"
/usr/bin/plutil -insert ProgramArguments -json "[]" "$agent"
/usr/bin/plutil -insert ProgramArguments.0 -string "$app_dir/Contents/MacOS/GFNOptimizer" "$agent"
/usr/bin/plutil -insert RunAtLoad -bool YES "$agent"
/usr/bin/plutil -insert KeepAlive -bool YES "$agent"
installed_root=1
root_action "$task_dir/install-root.sh"
/bin/launchctl bootstrap "gui/$user_uid" "$agent"
success=1
print 'Installerat. Tillåt notiser när GFN Optimizer frågar.'
print 'Menyraden: GFN ● = aktivt, GFN ○ = återställt, GFN ! = fel.'
