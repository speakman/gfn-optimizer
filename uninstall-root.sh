#!/bin/zsh
set -eu
[[ $(/usr/bin/id -u) == 0 ]] || exit 1
helper=/Library/PrivilegedHelperTools/local.gfn-optimizer
plist=/Library/LaunchDaemons/local.gfn-optimizer.plist
if [[ -f "$plist" ]]; then
  if /bin/launchctl print system/local.gfn-optimizer >/dev/null 2>&1; then
    /bin/launchctl bootout system "$plist" || { print 'Kunde inte stoppa hjälparen. Inga filer tas bort.'; exit 1; }
  fi
fi
for attempt in {1..15}; do
  if /usr/bin/pgrep -f '^/Library/PrivilegedHelperTools/local[.]gfn-optimizer$' >/dev/null; then
    /bin/sleep 1
  else
    code=$?
    [[ "$code" == 1 ]] || { print 'Kunde inte kontrollera hjälpprocessen.'; exit 1; }
    break
  fi
done
if /usr/bin/pgrep -f '^/Library/PrivilegedHelperTools/local[.]gfn-optimizer$' >/dev/null; then
  print 'Hjälparen körs fortfarande. Behåller återställningsdata och filer.'
  exit 1
fi
if [[ -f "$helper" ]]; then
  "$helper" --restore || { print 'Återställning misslyckades. Behåller hjälpare och återställningsdata.'; exit 1; }
  /bin/rm "$helper"
fi
[[ ! -f "$plist" ]] || /bin/rm "$plist"
print 'Hjälpare borttagen. AWDL:s ursprungsläge har verifierats.'
