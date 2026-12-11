#!/bin/bash
set -u
echo "Mac compliance check for $(hostname)"
FAILS=0

if fdesetup status | grep -q "FileVault is On"; then
  echo "FileVault:  PASS"
else
  echo "FileVault:  FAIL"; FAILS=$((FAILS + 1))
fi

if /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate | grep -q "State = [12]"; then
  echo "Firewall:   PASS"
else
  echo "Firewall:   FAIL"; FAILS=$((FAILS + 1))
fi

if spctl --status | grep -q "assessments enabled"; then
  echo "Gatekeeper: PASS"
else
  echo "Gatekeeper: FAIL"; FAILS=$((FAILS + 1))
fi

if dseditgroup -o checkmember -m "$USER" admin | grep -q "^yes"; then
  echo "Admin:      FAIL ($USER is an admin)"; FAILS=$((FAILS + 1))
else
  echo "Admin:      PASS"
fi

echo "Total failures: $FAILS"
echo "$(date '+%Y-%m-%d %H:%M'),$(hostname),$USER,$FAILS" >> compliance_log.csv
echo "Result logged to compliance_log.csv"
