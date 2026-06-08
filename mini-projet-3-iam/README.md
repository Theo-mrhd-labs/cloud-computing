# Mini-projet 3 — Sécuriser son application avec IAM

**Objectif** : créer un accès sécurisé pour qu'un collègue de classe puisse déployer
son serveur (VM Compute Engine) dans mon projet GCP, en appliquant le principe du
**moindre privilège** (*least privilege*).

- **Projet GCP** : `cloud-computing-theo`
- **Propriétaire** : theo.mrhd@gmail.com (`roles/owner`)
- **Service ciblé** : Compute Engine (un « serveur » = une VM)

---

## 1. Concepts IAM (Identity and Access Management)

Un accès IAM sur GCP est un **trio** :

| Élément      | Question  | Exemple                                      |
|--------------|-----------|----------------------------------------------|
| **Member**   | Qui ?     | `user:collegue@gmail.com`                    |
| **Role**     | Quoi ?    | `roles/compute.instanceAdmin.v1`             |
| **Resource** | Où ?      | le projet `cloud-computing-theo`             |

### Types de rôles
- **Rôles de base** (`owner`, `editor`, `viewer`) → trop larges, **à éviter**.
- **Rôles prédéfinis** (`roles/compute.instanceAdmin.v1`, …) → ciblés par service. ✅
- **Rôles personnalisés** (custom) → on choisit chaque permission. ✅✅ (moindre privilège maximal)

### Principe du moindre privilège
On donne **uniquement** les permissions nécessaires à la tâche, et **rien de plus**.
Le collègue doit pouvoir **déployer une VM**, mais **pas** :
- modifier la facturation,
- supprimer d'autres ressources (Firestore, Functions…),
- gérer les accès des autres membres.

---

## 2. Rôles minimaux pour « déployer un serveur »

| Rôle                              | Pourquoi                                                          |
|-----------------------------------|------------------------------------------------------------------|
| `roles/compute.instanceAdmin.v1`  | Créer / démarrer / arrêter / supprimer des instances (VMs)       |
| `roles/iam.serviceAccountUser`    | Obligatoire pour attacher un compte de service à la VM à sa création |

> Sans `serviceAccountUser`, la création de VM échoue : GCP attache toujours
> un compte de service à une instance.

---

## 3. État IAM initial du projet (avant ajout du collègue)

Commande de vérification :

```bash
gcloud projects get-iam-policy cloud-computing-theo \
  --flatten="bindings[].members" \
  --format="table(bindings.role, bindings.members)"
```

Résultat (extrait) : seul `theo.mrhd@gmail.com` est `roles/owner`.
Tous les autres membres sont des **service agents** créés automatiquement par GCP
(Firestore, Cloud Functions, Cloud Run, Cloud Build…). Aucun autre humain n'a accès.

---

## 4. Procédure : donner l'accès au collègue

> Remplacer `EMAIL_COLLEGUE@gmail.com` par l'adresse Google réelle du collègue.

```bash
# (1) Gérer les VMs
gcloud projects add-iam-policy-binding cloud-computing-theo \
  --member="user:EMAIL_COLLEGUE@gmail.com" \
  --role="roles/compute.instanceAdmin.v1"

# (2) Attacher un compte de service à la VM
gcloud projects add-iam-policy-binding cloud-computing-theo \
  --member="user:EMAIL_COLLEGUE@gmail.com" \
  --role="roles/iam.serviceAccountUser"
```

---

## 5. Vérifier l'accès accordé

```bash
gcloud projects get-iam-policy cloud-computing-theo \
  --flatten="bindings[].members" \
  --filter="bindings.members:EMAIL_COLLEGUE@gmail.com" \
  --format="table(bindings.role, bindings.members)"
```

On doit voir les deux rôles attribués au collègue.
