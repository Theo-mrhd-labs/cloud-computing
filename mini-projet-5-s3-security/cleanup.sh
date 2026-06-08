#!/usr/bin/env bash
# Supprime le bucket de démonstration et son contenu.
set -euo pipefail

BUCKET="mini-projet-5-bucket-non-securise-theo"

echo "==> Suppression de gs://$BUCKET (et de tout son contenu)"
gcloud storage rm --recursive "gs://$BUCKET"
echo "==> Bucket supprimé."
