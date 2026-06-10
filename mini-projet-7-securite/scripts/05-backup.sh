#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
DR_REGION="europe-west4"
BUCKET="baas-user-files-theo"
BACKUP_BUCKET="baas-backups-theo"
KEYRING="baas-keyring"
KEY="baas-key"
DB="(default)"

KEY_PATH="projects/${PROJECT}/locations/${REGION}/keyRings/${KEYRING}/cryptoKeys/${KEY}"

echo "==> Backup BaaS : Firestore + gs://$BUCKET"

gcloud firestore backups schedules create \
  --project="$PROJECT" --database="$DB" \
  --recurrence=daily --retention=7d || true

gcloud firestore backups schedules create \
  --project="$PROJECT" --database="$DB" \
  --recurrence=weekly --day-of-week=SUN --retention=14w || true

gcloud storage buckets create "gs://$BACKUP_BUCKET" \
  --project="$PROJECT" --location="$DR_REGION" \
  --uniform-bucket-level-access \
  --public-access-prevention \
  --default-encryption-key="$KEY_PATH" || true

echo "[firestore] Export manuel/à planifier (Cloud Scheduler) :"
echo "  gcloud firestore export gs://$BACKUP_BUCKET/firestore/\$(date +%Y%m%d) \\"
echo "    --project=$PROJECT --database='$DB'"

gcloud storage buckets update "gs://$BUCKET" --versioning

echo "[storage] Réplication vers la région DR (à planifier quotidiennement) :"
echo "  gcloud storage rsync -r gs://$BUCKET gs://$BACKUP_BUCKET/files"

cat <<EOF

[scheduler] Automatiser exports + réplication (exemple) :
  gcloud services enable cloudscheduler.googleapis.com --project=$PROJECT
  (job quotidien 02:00 appelant un Cloud Run/Function qui lance export + rsync)

Vérifier les backups Firestore :
  gcloud firestore backups list --project=$PROJECT --location=$REGION
  gcloud firestore backups schedules list --project=$PROJECT --database='$DB'

==> RPO visé : 24 h (backup quotidien). RTO visé : < 1 h (cf. PRA.md).
EOF
