#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
BUCKET="baas-user-files-theo"
KEYRING="baas-keyring"
KEY="baas-key"

PROJECT_NUMBER=$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')

echo "==> CMEK : keyring=$KEYRING key=$KEY (location=$REGION)"

echo "[transit] TLS imposé par les API Google (https://storage.googleapis.com ...)"

gcloud services enable cloudkms.googleapis.com --project="$PROJECT"

gcloud kms keyrings create "$KEYRING" \
  --project="$PROJECT" --location="$REGION" || true

gcloud kms keys create "$KEY" \
  --project="$PROJECT" --location="$REGION" --keyring="$KEYRING" \
  --purpose=encryption \
  --rotation-period=90d \
  --next-rotation-time="$(date -u -v+90d +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '+90 days' +%Y-%m-%dT%H:%M:%SZ)" \
  || true

KEY_PATH="projects/${PROJECT}/locations/${REGION}/keyRings/${KEYRING}/cryptoKeys/${KEY}"

GCS_AGENT="service-${PROJECT_NUMBER}@gs-project-accounts.iam.gserviceaccount.com"
gcloud kms keys add-iam-policy-binding "$KEY" \
  --project="$PROJECT" --location="$REGION" --keyring="$KEYRING" \
  --member="serviceAccount:${GCS_AGENT}" \
  --role="roles/cloudkms.cryptoKeyEncrypterDecrypter"

gcloud storage buckets update "gs://$BUCKET" --default-encryption-key="$KEY_PATH"

echo
echo "==> Firestore (note importante) :"
echo "    Firestore est chiffré au repos par défaut (clé Google). La CMEK Firestore"
echo "    se définit À LA CRÉATION de la base, elle n'est pas modifiable après coup :"
echo "    gcloud firestore databases create --location=$REGION \\"
echo "      --kms-key-name=$KEY_PATH        (pour une nouvelle base)"
echo
echo "==> BACKUP — le bucket de sauvegarde réutilisera cette même CMEK"
echo "    (configuré dans 05-backup.sh) → exports Firestore chiffrés par notre clé."
echo
echo "Vérifier la CMEK du bucket :"
echo "  gcloud storage buckets describe gs://$BUCKET --format='value(default_kms_key)'"
