#!/bin/bash
# Phase 6: copy the petclinic database from THIS VM to another MySQL (RDS).
# Usage (run on the db VM via SSM): dump-to.sh <target-host>
set -euo pipefail
source /etc/petclinic/lab.env
TARGET=$1
get() { aws ssm get-parameter --name "${SSM_PREFIX}/db/$1" --with-decryption --query Parameter.Value --output text; }
USER=$(get username); PW=$(get password)
exec 2> >(grep -v "when trying to dump masking policies" >&2)  # new mysqldump also reads a data-masking table we don't use or have access to; harmless, so hide that one line
# --single-transaction = a consistent snapshot without locking the tables.
mysqldump -h 127.0.0.1 -u "$USER" -p"$PW" --single-transaction --set-gtid-purged=OFF --no-tablespaces petclinic \
  | mysql -h "$TARGET" -u "$USER" -p"$PW" petclinic

# Prove it: count rows on both sides.
for t in owners pets visits vets; do
  src=$(mysql -N -h 127.0.0.1 -u "$USER" -p"$PW" petclinic -e "SELECT COUNT(*) FROM $t")
  dst=$(mysql -N -h "$TARGET"  -u "$USER" -p"$PW" petclinic -e "SELECT COUNT(*) FROM $t")
  echo "$t: vm=$src rds=$dst"
  [ "$src" = "$dst" ] || { echo "MISMATCH in $t"; exit 1; }
done
echo "Row counts match."
