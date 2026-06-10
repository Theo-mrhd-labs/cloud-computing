#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
DR_REGION="europe-west4"
BACKUP_BUCKET="baas-backups-theo"
SA_EMAIL="baas-app-sa@${PROJECT}.iam.gserviceaccount.com"
KEYRING="baas-keyring"
KEY="baas-key"

echo "==> Nettoyage des ressources de sécurité (projet $PROJECT)"

echo "[monitoring] Supprimer dashboard/alerte via Console, puis :"
echo "  gcloud logging metrics delete baas_access_denied --project=$PROJECT"

gcloud storage rm -r "gs://$BACKUP_BUCKET" --project="$PROJECT" 2>/dev/null \
  && echo "[backup] bucket $BACKUP_BUCKET supprimé" \
  || echo "[backup] $BACKUP_BUCKET absent ou non vide"

gcloud iam service-accounts delete "$SA_EMAIL" --project="$PROJECT" --quiet 2>/dev/null \
  && echo "[iam] SA supprimé" || echo "[iam] SA absent"

echo "[kms] Planifier la destruction de la clé (irréversible après le délai) :"
echo "  gcloud kms keys versions destroy 1 --key=$KEY --keyring=$KEYRING --location=$REGION"

echo
echo "==> Backups Firestore managés : supprimer les planifications si besoin :"
echo "  gcloud firestore backups schedules list --database='(default)' --project=$PROJECT"
echo "  gcloud firestore backups schedules delete BACKUP_SCHEDULE_ID --database='(default)'"
