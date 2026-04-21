# Mini Projet 1 — BaaS (Backend as a Service)

## Qu'est-ce que le BaaS ?

Le BaaS (Backend as a Service) fournit des briques backend prêtes à l'emploi accessibles via des API, sans coder ni gérer de serveur.

## Ce qui a été déployé

Simulation d'un BaaS avec Google Cloud Platform :

- **Firestore** — base de données NoSQL managée (équivalent Firebase Firestore / AWS DynamoDB)
- **Cloud Storage** — stockage de fichiers (équivalent Firebase Storage / AWS S3)

## Configuration GCP

1. Créer un projet GCP avec la facturation activée
2. Activer les APIs nécessaires :
```bash
gcloud services enable firestore.googleapis.com storage.googleapis.com
```
3. Créer la base Firestore :
```bash
gcloud firestore databases create --location=europe-west1
```
4. Créer le bucket Cloud Storage (remplacer `MON_BUCKET` par un nom unique) :
```bash
gcloud storage buckets create gs://MON_BUCKET --location=europe-west1
```
5. Mettre à jour `app.py` avec ton projet et ton bucket :
```python
PROJECT_ID = "mon-projet-gcp"
BUCKET_NAME = "MON_BUCKET"
```

## Prérequis

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
gcloud auth application-default login
```

## Lancer l'application

```bash
python3 app.py
```

## Résultat attendu

```
[BaaS] Utilisateur créé : Alice Dupont (5d257d7f...)
[BaaS] Fichier uploadé : users/5d257d7f-.../profil.txt
[BaaS] Application BaaS opérationnelle !
```

L'utilisateur est enregistré dans Firestore (collection `users`) et son fichier est stocké dans le bucket Cloud Storage.
