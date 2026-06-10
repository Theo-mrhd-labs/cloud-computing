#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
BACKUP_BUCKET="baas-backups-theo"
BUCKET="baas-user-files-theo"
DB="(default)"

SCENARIO="${1:?Usage: ./06-restore.sh [firestore-backup|firestore-export|storage-file]}"

case "$SCENARIO" in

  firestore-backup)
    echo "==> Backups disponibles :"
    gcloud firestore backups list --project="$PROJECT" --location="$REGION" \
      --format='table(name, database, snapshotTime, state)'
    echo
    echo "Restaurer (remplacer BACKUP_ID et choisir un nom de base de reprise) :"
    echo "  gcloud firestore databases restore \\"
    echo "    --source-backup=projects/$PROJECT/locations/$REGION/backups/BACKUP_ID \\"
    echo "    --destination-database=baas-restore"
    ;;

  firestore-export)
    echo "==> Exports disponibles dans gs://$BACKUP_BUCKET/firestore/ :"
    gcloud storage ls "gs://$BACKUP_BUCKET/firestore/" || true
    echo
    echo "Réimporter (remplacer le chemin par l'export voulu) :"
    echo "  gcloud firestore import gs://$BACKUP_BUCKET/firestore/AAAAMMJJ \\"
    echo "    --project=$PROJECT --database='$DB'"
    ;;

  storage-file)
    echo "Lister les versions d'un objet puis restaurer la génération voulue :"
    echo "  gcloud storage ls -a gs://$BUCKET/users/USER/FICHIER"
    echo "  gcloud storage cp gs://$BUCKET/users/USER/FICHIER#GENERATION \\"
    echo "    gs://$BUCKET/users/USER/FICHIER"
    ;;

  *)
    echo "Scénario inconnu : $SCENARIO"
    exit 1
    ;;
esac

echo
echo "==> Après restauration : VÉRIFIER l'intégrité (compter les documents,"
echo "    relire un fichier) AVANT de rebasculer le trafic applicatif (cf. PRA.md)."
