#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
BUCKET="baas-user-files-theo"
SA_NAME="baas-app-sa"
SA_EMAIL="${SA_NAME}@${PROJECT}.iam.gserviceaccount.com"

echo "==> Projet : $PROJECT | Compte de service : $SA_EMAIL"

gcloud iam service-accounts create "$SA_NAME" \
  --project="$PROJECT" \
  --display-name="BaaS application (least privilege)" || true

gcloud projects add-iam-policy-binding "$PROJECT" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/datastore.user" \
  --condition=None

gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/storage.objectAdmin"

CALLER=$(gcloud config get-value account 2>/dev/null)
gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" \
  --project="$PROJECT" \
  --member="user:${CALLER}" \
  --role="roles/iam.serviceAccountTokenCreator"

echo
echo "==> Pour lancer l'app SANS clé téléchargée (impersonation) :"
echo "    gcloud auth application-default login --impersonate-service-account=$SA_EMAIL"
echo "    python3 app.py"
echo
echo "==> Vérifier les rôles effectifs du SA (doit rester MINIMAL) :"
echo "    gcloud projects get-iam-policy $PROJECT \\"
echo "      --flatten='bindings[].members' \\"
echo "      --filter='bindings.members:${SA_EMAIL}' \\"
echo "      --format='table(bindings.role)'"
echo
echo "Bonnes pratiques appliquées :"
echo "  - 1 compte de service par application (pas de compte partagé)"
echo "  - rôles prédéfinis minimaux (datastore.user, objectAdmin) — jamais owner/editor"
echo "  - permissions Storage limitées AU BUCKET, pas au projet"
echo "  - aucune clé JSON téléchargée → impersonation à courte durée de vie"
