#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"
REGION="europe-west1"
BUCKET="baas-user-files-theo"

echo "==> Durcissement réseau / surface d'attaque pour gs://$BUCKET"

gcloud storage buckets update "gs://$BUCKET" \
  --public-access-prevention \
  --uniform-bucket-level-access

echo
echo "[surface] Vérifier qu'AUCUN accès public n'existe :"
echo "  gcloud storage buckets get-iam-policy gs://$BUCKET \\"
echo "    --format=json | grep -E 'allUsers|allAuthenticatedUsers' && echo 'FUITE!' || echo 'OK: privé'"
echo
echo "[surface] Partage temporaire sécurisé (URL signée 15 min) au lieu d'un accès public :"
echo "  gcloud storage sign-url gs://$BUCKET/users/.../profil.txt \\"
echo "    --duration=15m --impersonate-service-account=baas-app-sa@${PROJECT}.iam.gserviceaccount.com"

cat <<'EOF'

[VPC-SC] Cible idéale (nécessite une Organisation GCP) :
  gcloud access-context-manager perimeters create baas-perimeter \
    --title="BaaS perimeter" \
    --resources=projects/PROJECT_NUMBER \
    --restricted-services=storage.googleapis.com,firestore.googleapis.com \
    --policy=POLICY_ID

  Effet : tout accès à Storage/Firestore depuis l'EXTÉRIEUR du périmètre
  (autre projet, IP non autorisée) est bloqué -> anti-exfiltration.

  À défaut d'organisation, la surface est déjà fortement réduite par :
    - public-access-prevention=enforced  (aucune exposition publique possible)
    - uniform-bucket-level-access        (tout l'accès passe par IAM auditable)
    - least privilege IAM                (cf. 01) + URL signées courtes
EOF

echo
echo "==> Surface d'attaque restante : API authentifiées par IAM uniquement,"
echo "    aucun point d'entrée public, aucun port ouvert (services managés)."
