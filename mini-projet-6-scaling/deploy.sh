#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
SERVICE="mini-projet-6-scaling-app"

echo "==> Projet : $PROJECT | Service : $SERVICE | Région : $REGION"

gcloud services enable run.googleapis.com cloudbuild.googleapis.com \
  artifactregistry.googleapis.com --project="$PROJECT"

gcloud run deploy "$SERVICE" \
  --source=./app \
  --project="$PROJECT" \
  --region="$REGION" \
  --allow-unauthenticated \
  --min-instances=0 \
  --max-instances=10 \
  --concurrency=4 \
  --cpu=1 \
  --memory=512Mi

URL=$(gcloud run services describe "$SERVICE" \
  --project="$PROJECT" --region="$REGION" \
  --format='value(status.url)')

echo
echo "==> Service déployé : $URL"
echo "    Test rapide    : curl $URL/"
echo "    Endpoint charge: curl \"$URL/work?n=35\""
echo
echo "==> Lancer le test de charge : ./load-test.sh $URL"
echo "==> Observer le scaling      : Console > Cloud Run > $SERVICE > Métriques"
echo "                               (graphe 'Nombre d'instances de conteneur')"
