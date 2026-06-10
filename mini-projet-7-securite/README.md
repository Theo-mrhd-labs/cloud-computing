# Mini-projet 7 — Sécuriser une application Cloud (BaaS durci)

**Objectif** : reprendre l'application du **mini-projet 1** (BaaS = Firestore +
Cloud Storage) et démontrer une **configuration sécurisée de bout en bout**,
couvrant les 4 piliers de sécurité + un **plan de reprise d'activité (PRA)** avec
backup/restauration automatiques.

- **App durcie** : `app.py` (IAM par impersonation, logging structuré, APM/Trace)
- **Scripts par pilier** : dossier `scripts/`
- **PRA** : `PRA.md` · **Dashboard** : `dashboard.json` · **Audit** : `audit-policy.yaml`

***

## 1. Vue d'ensemble

| Pilier                          | Ce qui est mis en place                                                                    | Fichier                                           |
| ------------------------------- | ------------------------------------------------------------------------------------------ | ------------------------------------------------- |
| **IAM — moindre privilège**     | Compte de service dédié, rôles minimaux, **aucune clé téléchargée** (impersonation)        | `scripts/01-iam-least-privilege.sh`               |
| **Chiffrement**                 | TLS en transit (natif) · **CMEK** au repos (Cloud KMS) · backup chiffré par la même clé    | `scripts/02-encryption.sh`                        |
| **Sécurité réseau**             | Blocage accès public, accès 100 % IAM, **réduction de la surface d'attaque**, cible VPC-SC | `scripts/03-network-security.sh`                  |
| **Monitoring & Logging**        | Audit Data Access, métrique d'accès refusés, alerte, **dashboard**, APM (Trace)            | `scripts/04-monitoring-logging.sh`                |
| **Backup / Restauration / PRA** | Backups Firestore managés + exports GCS + versioning + **PRA testé**                       | `scripts/05-backup.sh`, `06-restore.sh`, `PRA.md` |

***

## 2. Les 4 piliers en détail

### IAM — Rôles & moindre privilège

- **1 compte de service par application** (`baas-app-sa`), jamais de compte humain.
- Rôles **prédéfinis minimaux** : `datastore.user` (Firestore) + `storage.objectAdmin`
  **limité au bucket** (pas au projet). Jamais `owner`/`editor`.
- **Zéro clé JSON** téléchargée (cause n°1 des fuites IAM) → **impersonation** à
  jetons courts (`--impersonate-service-account`).

### Chiffrement des données

- **En transit** : TLS 1.2+ imposé par toutes les API Google (rien à coder).
- **Au repos** : **CMEK** — clé Cloud KMS sous notre contrôle (rotation 90 j,
  révocable), au lieu de la clé Google par défaut.
- **Backup** : le bucket de sauvegarde réutilise la **même CMEK** → exports
  Firestore et fichiers sauvegardés chiffrés par notre clé.

### Sécurité réseau — surface d'attaque

- Services **managés** = pas de VM/port à fermer ; la surface = les API.
- `public-access-prevention=enforced` + `uniform-bucket-level-access` : **aucune
  exposition publique possible**, tout l'accès passe par IAM auditable.
- Partage ponctuel via **URL signée courte** (pas d'ouverture permanente).
- Cible idéale : **VPC Service Controls** (périmètre anti-exfiltration) — documenté
  (nécessite une organisation GCP).

### Monitoring & Logging

- **Logging** : **Data Access Audit Logs** activés (qui lit/écrit quoi, quand).
- **Metrics** : métrique log-based `baas_access_denied` (tentatives non autorisées).
- **Alerting** : email si pic d'accès refusés (`alert-policy.json`).
- **APM** : **Cloud Trace** (latence par opération) instrumenté dans `app.py`.
- **Dashboard** : `dashboard.json` (accès refusés, volume Storage/Firestore, latence).

***

## 3. Backup, restauration & PRA

- **Backup automatique** : sauvegardes Firestore managées (**quotidien 7 j**,
  hebdo 14 sem) + exports GCS + **versioning** Storage + copie en **région
  secondaire** `europe-west4`.
- **Restauration** : 3 scénarios outillés (`06-restore.sh`) — rollback de fichier,
  réimport d'export, restauration vers une base de reprise.
- **PRA** (`PRA.md`) : RPO ≤ 24 h, RTO ≤ 1 h, 3 scénarios d'incident (erreur,
  ransomware, panne régionale), **plan de secours** et **plan de tests**.

***

## 4. Mise en œuvre

```bash
cd mini-projet-7-securite
chmod +x scripts/*.sh

# Prérequis : gcloud authentifié + projet cloud-computing-theo + mini-projet 1 déployé

# Dans l'ordre (chaque script est commenté) :
./scripts/01-iam-least-privilege.sh     # compte de service + rôles minimaux
./scripts/02-encryption.sh              # CMEK (Cloud KMS) sur le bucket
./scripts/03-network-security.sh        # blocage public + durcissement
./scripts/04-monitoring-logging.sh      # audit, métrique, alerte, dashboard, APM
./scripts/05-backup.sh                  # backups Firestore + versioning + bucket DR

# Lancer l'app SANS clé (impersonation du compte de service) :
gcloud auth application-default login \
  --impersonate-service-account=baas-app-sa@cloud-computing-theo.iam.gserviceaccount.com
pip install -r requirements.txt
python3 app.py

# Tester une restauration (indispensable : un backup non testé ne compte pas) :
./scripts/06-restore.sh storage-file
```

***

## 5. Vérifications rapides (preuves)

```bash
# IAM : le SA n'a QUE des rôles minimaux
gcloud projects get-iam-policy cloud-computing-theo \
  --flatten='bindings[].members' \
  --filter='bindings.members:baas-app-sa@cloud-computing-theo.iam.gserviceaccount.com' \
  --format='table(bindings.role)'

# Chiffrement : la CMEK est bien la clé par défaut du bucket
gcloud storage buckets describe gs://baas-user-files-theo --format='value(default_kms_key)'

# Réseau : aucun accès public
gcloud storage buckets get-iam-policy gs://baas-user-files-theo --format=json \
  | grep -E 'allUsers|allAuthenticatedUsers' && echo 'FUITE!' || echo 'OK: privé'

# Backup : sauvegardes Firestore présentes
gcloud firestore backups list --location=europe-west1
```

***

## 6. Nettoyer

```bash
./scripts/cleanup.sh    # supprime SA, bucket de backup, métrique ; planifie la destruction KMS
```

> Le script de nettoyage **ne touche pas** aux données du mini-projet 1 (base
> Firestore et bucket de fichiers) — uniquement aux ressources de sécurité
> ajoutées ici. Conforme au plan de désinstallation gcloud en fin de cours.

