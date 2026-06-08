#!/usr/bin/env bash
# ============================================================================
#  VERSION SÉCURISÉE — remédiation du bucket exposé
#  À comparer avec setup-non-securise.sh
# ============================================================================
set -euo pipefail

PROJECT="cloud-computing-theo"
BUCKET="mini-projet-5-bucket-non-securise-theo"

echo "==> Remédiation de gs://$BUCKET"

# 1. Retirer l'accès public anonyme
gcloud storage buckets remove-iam-policy-binding "gs://$BUCKET" \
  --member="allUsers" \
  --role="roles/storage.objectViewer"

# 2. Réactiver le garde-fou « Public Access Prevention »
#    (équivalent du « Block Public Access » de S3 — empêche toute exposition)
gcloud storage buckets update "gs://$BUCKET" \
  --public-access-prevention

# 3. Forcer l'accès uniforme par IAM (désactive les ACL fine-grained)
gcloud storage buckets update "gs://$BUCKET" \
  --uniform-bucket-level-access

# 4. Activer le versioning (protège contre suppression/écrasement)
gcloud storage buckets update "gs://$BUCKET" --versioning

# 5. (Option) Journaliser les accès vers un bucket de logs dédié
# gcloud storage buckets update "gs://$BUCKET" \
#   --log-bucket="gs://mon-bucket-de-logs" --log-object-prefix="access/"

# 6. (Option) Chiffrement avec clé maîtrisée (CMEK via Cloud KMS)
# gcloud storage buckets update "gs://$BUCKET" \
#   --default-encryption-key="projects/$PROJECT/locations/europe-west1/keyRings/...//cryptoKeys/..."

echo "==> Bucket re-sécurisé. Vérifier l'IAM :"
echo "    gcloud storage buckets get-iam-policy gs://$BUCKET"
