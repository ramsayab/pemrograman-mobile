#!/bin/sh
set -e
COMPOSE="docker compose -f ${1:-docker-compose.yml}"
WAKTU=$(date +%Y%m%d-%H%M%S)
mkdir -p backups

# --single-transaction: salinan konsisten tanpa mengunci tabel InnoDB.
$COMPOSE exec -T mysql sh -c 'exec mysqldump --single-transaction \
    --no-tablespaces -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"' \
    | gzip > "backups/db-$WAKTU.sql.gz"

$COMPOSE exec -T api tar -C /data -czf - uploads > "backups/uploads-$WAKTU.tar.gz"

echo "Backup selesai: backups/db-$WAKTU.sql.gz dan backups/uploads-$WAKTU.tar.gz"
