#!/usr/bin/env bash

set -euo pipefail

PROJECT="cloud-computing-theo"

echo "==> Monitoring & Logging pour $PROJECT"

gcloud services enable logging.googleapis.com monitoring.googleapis.com \
  cloudtrace.googleapis.com --project="$PROJECT"

echo "[logging] Appliquer la politique d'audit (Data Access logs) :"
echo "  gcloud projects get-iam-policy $PROJECT > /tmp/policy.yaml"
echo "  (fusionner le bloc auditConfigs de audit-policy.yaml dans /tmp/policy.yaml)"
echo "  gcloud projects set-iam-policy $PROJECT /tmp/policy.yaml"

gcloud logging metrics create baas_access_denied \
  --project="$PROJECT" \
  --description="Accès refusés (PERMISSION_DENIED) sur Firestore/Storage" \
  --log-filter='protoPayload.status.code=7 AND
    (protoPayload.serviceName="firestore.googleapis.com" OR
     protoPayload.serviceName="storage.googleapis.com")' || true

echo
echo "[alerting] Créer un canal email puis la politique d'alerte :"
echo "  gcloud beta monitoring channels create --display-name='Alertes BaaS' \\"
echo "    --type=email --channel-labels=email_address=theo.mrhd@gmail.com"
echo "  gcloud alpha monitoring policies create --policy-from-file=alert-policy.json"

echo
echo "[dashboard] Créer le tableau de bord :"
echo "  gcloud monitoring dashboards create --config-from-file=dashboard.json"

echo
echo "[apm] Traces visibles dans Console > Trace (instrumentation OpenTelemetry dans app.py)"
echo
echo "==> Récap observabilité :"
echo "    Logging  : audit Data Access (Firestore + Storage)"
echo "    Metrics  : baas_access_denied (accès refusés)"
echo "    Alerting : email sur pic d'accès refusés"
echo "    APM      : Cloud Trace (latence par opération)"
echo "    Dashboard: dashboard.json (latence, erreurs, accès refusés)"
