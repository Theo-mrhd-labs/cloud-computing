#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
SERVICE="mini-projet-6-scaling-app"

echo "==> Suppression du service Cloud Run : $SERVICE"
gcloud run services delete "$SERVICE" \
  --project="$PROJECT" --region="$REGION" --quiet

echo "==> Service supprimé."
echo
echo "Optionnel — purger l'image de build dans Artifact Registry :"
echo "  gcloud artifacts repositories list --project=$PROJECT --location=$REGION"
echo "  (le dépôt 'cloud-run-source-deploy' est créé automatiquement au 1er déploiement)"
