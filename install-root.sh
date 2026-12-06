#!/bin/zsh
set -eu
[[ $(/usr/bin/id -u) == 0 ]] || { print 'Kräver administratör.'; exit 1; }
task_dir=${0:A:h}
helper=/Library/PrivilegedHelperTools/local.gfn-optimizer
plist=/Library/LaunchDaemons/local.gfn-optimizer.plist
if [[ -e "$helper" || -e "$plist" ]]; then
  print 'En tidigare installation finns. Avinstallera den före ominstallation.'
  exit 1
fi
for directory in /Library/PrivilegedHelperTools /Library/LaunchDaemons; do
  [[ ! -L "$directory" ]] || { print 'Oväntad symbolisk länk.'; exit 1; }
  /usr/bin/install -d -o root -g wheel -m 755 "$directory"
done
[[ ! -L /var/db/local.gfn-optimizer ]] || exit 1
/usr/bin/install -d -o root -g wheel -m 755 /var/db/local.gfn-optimizer
/usr/bin/install -o root -g wheel -m 755 "$task_dir/build/gfn-awdl-helper" "$helper"
/usr/bin/install -o root -g wheel -m 644 "$task_dir/local.gfn-optimizer.plist" "$plist"
state=/var/db/local.gfn-optimizer/status.json
[[ ! -e "$state" ]] || /bin/rm "$state"
/bin/launchctl bootstrap system "$plist"
for attempt in {1..15}; do
  if [[ -f "$state" ]]; then
    mode=$(/usr/bin/plutil -extract mode raw -o - "$state" 2>/dev/null || true)
    modified=$(/usr/bin/stat -f %m "$state")
    now=$(/bin/date +%s)
    if [[ ( "$mode" == active || "$mode" == idle ) && $((now - modified)) -ge 0 && $((now - modified)) -lt 5 ]]; then
      print "AWDL-hjälparen är startad och verifierad: $mode."
      exit 0
    fi
  fi
  /bin/sleep 1
done
print 'Hjälparen kunde inte verifieras inom 15 sekunder.'
exit 1
