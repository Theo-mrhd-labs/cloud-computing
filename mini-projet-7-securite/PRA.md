# PRA — Plan de Reprise d'Activité (BaaS sécurisé)

> Le PRA décrit **comment remettre le service en marche** après un incident
> majeur (perte de données, panne régionale, compromission). Il complète le
> backup : sauvegarder ne suffit pas, il faut savoir **restaurer dans un délai
> maîtrisé**.

## 1. Objectifs de reprise

| Indicateur                         | Cible      | Signification                                                                                             |
| ---------------------------------- | ---------- | --------------------------------------------------------------------------------------------------------- |
| **RPO** (Recovery Point Objective) | **≤ 24 h** | Perte de données maximale tolérée. Garanti par le backup Firestore **quotidien** + le versioning Storage. |
| **RTO** (Recovery Time Objective)  | **≤ 1 h**  | Temps maximal pour rétablir le service après décision de reprise.                                         |

> Pour viser un RPO plus court (ex. 1 h), passer à des exports Firestore horaires
> et activer la réplication continue (dual-region bucket).

## 2. Périmètre & dépendances

- **Données** : base Firestore `(default)` (collection `users`) + fichiers
  `gs://baas-user-files-theo`.
- **Sauvegardes** : backups Firestore managés (quotidien 7 j / hebdo 14 sem) +
  exports GCS et copie des fichiers dans `gs://baas-backups-theo`
  (**région secondaire** **`europe-west4`**), le tout chiffré **CMEK**.
- **Identités** : compte de service `baas-app-sa` (least privilege), clé KMS
  `baas-key`.

## 3. Scénarios d'incident et procédures de reprise

### Scénario A — Suppression / corruption de données (erreur humaine, bug)

**Cause** : un document ou un fichier est supprimé/écrasé par erreur.
**Reprise** (RTO \~15 min) :

1. Fichier : restaurer la version précédente — `./scripts/06-restore.sh storage-file`.
2. Données Firestore : réimporter le dernier export — `./scripts/06-restore.sh firestore-export`.
3. Vérifier l'intégrité (compter les documents, relire un fichier).

### Scénario B — Compromission / ransomware (chiffrement ou exfiltration)

**Cause** : credentials volés, données chiffrées par un attaquant.
**Reprise** (RTO \~30 min) :

1. **Contenir** : révoquer le compte de service compromis et **désactiver la clé
   KMS** (`gcloud kms keys versions disable …`) → coupe tout déchiffrement.
2. Faire tourner (rotation) la clé KMS et recréer un SA propre (script 01).
3. Restaurer Firestore depuis une **sauvegarde managée antérieure à l'incident**
   vers une **nouvelle base** — `./scripts/06-restore.sh firestore-backup`.
4. Restaurer les fichiers depuis `gs://baas-backups-theo` (versioning = versions
   saines conservées).
5. Analyser les **logs d'audit Data Access** pour le périmètre de la fuite.

### Scénario C — Panne régionale (`europe-west1` indisponible)

**Cause** : incident GCP région primaire.
**Reprise** (RTO \~1 h) :

1. Provisionner une base Firestore et un bucket en **région secondaire
   `europe-west4`** (Terraform/scripts rejouables).
2. Restaurer les données depuis `gs://baas-backups-theo` (déjà en `europe-west4`).
3. Repointer l'application (variable `GCP_PROJECT`/endpoint) vers la région DR.
4. Communiquer le rétablissement.

## 4. Plan de secours (si le PRA principal échoue)

> Le « plan B » : que faire si la restauration elle-même échoue.

- **Backup hors-périmètre** : conserver une copie d'export Firestore dans un
  **second projet GCP** (ou un autre cloud) avec des credentials distincts →
  survit à la compromission totale du projet principal.
- **Dégradation maîtrisée** : si la restauration des fichiers prend du temps,
  rouvrir l'app en **lecture seule** sur les données Firestore restaurées, en
  attendant la reprise complète du Storage.
- **Restauration partielle priorisée** : restaurer d'abord les données critiques
  (comptes utilisateurs) avant les fichiers volumineux.
- **Contacts & escalade** : responsable technique → support GCP (rôle/numéro de
  contrat à renseigner) → communication utilisateurs.

