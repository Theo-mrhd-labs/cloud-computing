# Mini-projet 5 — Bucket non sécurisé : failles et impacts

**Objectif** : mettre en place un bucket de stockage objet, **« oublier » de le
sécuriser**, puis identifier les **impacts potentiels** de cette négligence.
Ce projet est **volontairement vulnérable** à des fins pédagogiques.

- **Scripts** : `setup-non-securise.sh` · `securiser.sh` · `cleanup.sh`

> ⚠️ **Avertissement** : un bucket public est indexé et scrappé par des bots en
> **quelques minutes**. Lancer `cleanup.sh` immédiatement après le test, ou
> rester sur l'analyse « papier » sans déployer.

---

## 1. Ce que je N'AI PAS sécurisé (les « oublis »)

| # | Oubli                                   | Dans le script                                                  | Conséquence directe                                              |
| - | --------------------------------------- | --------------------------------------------------------------- | ---------------------------------------------------------------- |
| 1 | **Public Access Prevention désactivée** | `--public-access-prevention=inherited` à la création            | Le garde-fou principal de GCP est levé : l'exposition devient possible |
| 2 | **Lecture ouverte à `allUsers`**        | binding IAM `allUsers` → `roles/storage.objectViewer`           | **N'importe qui** sur Internet peut télécharger les objets, sans compte Google |
| 3 | **Pas de chiffrement maîtrisé (CMEK)**  | aucun `--default-encryption-key`                                | Chiffrement par clé Google uniquement, pas de clé sous mon contrôle |
| 4 | **Pas de versioning**                   | aucun `--versioning`                                            | Une suppression/écrasement est **définitif** (pas de rollback)   |
| 5 | **Pas de logs d'accès**                 | aucun `--log-bucket`                                            | **Aucune traçabilité** : impossible de savoir qui a lu quoi      |
| 6 | **Pas de retention policy**             | aucune `--retention-period`                                     | Rien n'empêche une suppression prématurée des données           |

> Sur GCS, **un seul binding suffit** à tout exposer : `allUsers` +
> `objectViewer`. C'est exactement la fuite classique des buckets « public read ».

---

## 2. Impacts potentiels

### 🔓 Confidentialité — fuite de données

- **Lecture anonyme** : tout objet est téléchargeable via une simple URL HTTPS
  (`curl https://storage.googleapis.com/<bucket>/<objet>`), sans authentification.
  C'est le scénario des grandes fuites cloud (buckets S3 ou GCS mal configurés).
- **Découverte automatique** : les buckets publics sont scannés en continu par
  des bots et des outils (ex. *grayhatwarfare*) → découverts en quelques minutes.

### 💸 Disponibilité & coût — facture et déni de service

- **Egress non maîtrisé** : chaque téléchargement sortant est facturé
  (~0,12 $/Go au-delà du quota gratuit). Un bucket viral = **facture explosive**
  (*Denial of Wallet*).
- **Pas de versioning** : une erreur ou un acteur malveillant supprime les objets
  → **perte définitive**, aucun retour arrière.

### 🕵️ Intégrité & conformité

- **Aucun log d'accès** : en cas d'incident, **impossible de faire de
  l'investigation** (qui ? quand ? quoi ?).
- **Non-conformité** : viole le **RGPD** (si données personnelles) et les
  référentiels **CIS GCP Benchmark / ANSSI** (chiffrement maîtrisé, accès public
  interdit, journalisation).

---

## 3. Reproduire et démontrer la faille

```bash
cd mini-projet-5-s3-security
chmod +x *.sh

# Prérequis : gcloud authentifié (gcloud auth login) + projet configuré
./setup-non-securise.sh      # crée le bucket public + un objet de démo

# ⚠️ Démonstration : lecture SANS aucune authentification
curl https://storage.googleapis.com/mini-projet-5-bucket-non-securise-theo/donnees-sensibles.txt
#   → le contenu s'affiche : le bucket est exposé.

./cleanup.sh                 # NETTOYER IMMÉDIATEMENT
```

---

## 4. Remédiation (version sécurisée)

Voir `securiser.sh`. Les corrections, par ordre de priorité :

| Faille corrigée               | Correctif (`gcloud storage`)                                      |
| ----------------------------- | ---------------------------------------------------------------- |
| Accès public                  | `remove-iam-policy-binding --member=allUsers`                    |
| Garde-fou levé                | `--public-access-prevention` (réactive le blocage)              |
| ACL fine-grained              | `--uniform-bucket-level-access` (tout par IAM)                  |
| Pas de versioning             | `--versioning`                                                  |
| Pas de logs                   | `--log-bucket=gs://...` vers un bucket de logs dédié            |
| Pas de chiffrement maîtrisé   | `--default-encryption-key=` (clé Cloud KMS / CMEK)             |

> **Règle d'or** : sur GCP comme sur AWS, le **garde-fou anti-public**
> (*Public Access Prevention* / *Block Public Access*) doit rester **activé**.
> Ce projet montre précisément ce qui se passe quand on le **désactive** par
> négligence, et qu'on ajoute un accès `allUsers` « par commodité ».
