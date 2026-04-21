# Mini Projet 2 — FaaS (Function as a Service)

## Qu'est-ce que le FaaS ?

Le FaaS (Function as a Service) permet d'exécuter du code à la demande, déclenché par un événement, sans provisionner de serveur.

## Ce qui a été déployé

Une Cloud Function GCP déclenchée via HTTP qui :
- Salue un utilisateur
- Calcule le carré d'un nombre

## Configuration GCP

1. Activer les APIs nécessaires :
```bash
gcloud services enable cloudfunctions.googleapis.com cloudbuild.googleapis.com run.googleapis.com
```

2. Déployer la fonction :
```bash
gcloud functions deploy faas-demo \
  --gen2 \
  --runtime=python312 \
  --region=europe-west1 \
  --source=. \
  --entry-point=handler \
  --trigger-http \
  --allow-unauthenticated
```

## Tester la fonction

```bash
# Saluer
curl -X POST https://europe-west1-<VOTRE_PROJET>.cloudfunctions.net/faas-demo \
  -H "Content-Type: application/json" \
  -d '{"nom": "Bob", "action": "saluer"}'

# Calculer
curl -X POST https://europe-west1-<VOTRE_PROJET>.cloudfunctions.net/faas-demo \
  -H "Content-Type: application/json" \
  -d '{"nom": "Bob", "action": "calculer", "nombre": 7}'
```

## Résultat attendu

```json
{"message": "Bonjour Bob ! Il est 09:06", "timestamp": "2026-04-21T09:06:01.545925"}
{"message": "Le carré de 7 est 49", "timestamp": "2026-04-21T09:06:08.032701"}
```
