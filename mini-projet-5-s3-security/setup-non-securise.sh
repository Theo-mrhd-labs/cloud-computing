#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
BUCKET="mini-projet-5-bucket-non-securise-theo"
REGION="europe-west1"

echo "==> Projet : $PROJECT | Bucket : gs://$BUCKET | Région : $REGION"

# ----------------------------------------------------------------------------
# 1. FAILLE #1 — Créer le bucket SANS « Public Access Prevention »
#    --public-access-prevention=inherited lève le garde-fou GCP
#    (l'équivalent du « Block Public Access » de S3).
# ----------------------------------------------------------------------------
gcloud storage buckets create "gs://$BUCKET" \
  --project="$PROJECT" \
  --location="$REGION" \
  --public-access-prevention=inherited \
  --uniform-bucket-level-access

# ----------------------------------------------------------------------------
# 2. Déposer un objet de démonstration
# ----------------------------------------------------------------------------
echo "Si vous lisez ceci sans credentials GCP, le bucket est exposé." \
  > /tmp/donnees-sensibles.txt
gcloud storage cp /tmp/donnees-sensibles.txt "gs://$BUCKET/donnees-sensibles.txt"

# ----------------------------------------------------------------------------
# 3. FAILLE #2 — Ouvrir la LECTURE à TOUT INTERNET (anonyme)
#    allUsers = n'importe qui, sans authentification (= Principal "*" sur S3).
# ----------------------------------------------------------------------------
gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member="allUsers" \
  --role="roles/storage.objectViewer"

# On « oublie » aussi :
#   - le versioning (--versioning)
#   - les logs d'accès (--log-bucket)
#   - une clé de chiffrement maîtrisée CMEK (--default-encryption-key)
#   - une retention policy

echo
echo "==> URL publique testable SANS authentification :"
echo "    https://storage.googleapis.com/$BUCKET/donnees-sensibles.txt"
echo
echo "==> Tester l'exposition :"
echo "    curl https://storage.googleapis.com/$BUCKET/donnees-sensibles.txt"
echo
echo "⚠️  Bucket PUBLIC. Lancer ./cleanup.sh après le test."
