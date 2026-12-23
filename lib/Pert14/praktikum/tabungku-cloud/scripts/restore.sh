#!/bin/sh
set -e
if [ -z "$1" ]; then
    echo "Pemakaian: sh scripts/restore.sh <WAKTU> [berkas-compose]"
    exit 1
fi
WAKTU="$1"
COMPOSE="docker compose -f ${2:-docker-compose.yml}"

gzip -dc "backups/db-$WAKTU.sql.gz" | $COMPOSE exec -T mysql sh -c \
    'exec mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"'

$COMPOSE exec -T api tar -C /data -xzf - < "backups/uploads-$WAKTU.tar.gz"

echo "Restore selesai untuk snapshot $WAKTU"
