# Mini-projet 6 — Scaler une application sous charge (Cloud Run)

**Objectif** : déployer une **application simple** sur un service Cloud, puis la
**« scaler » automatiquement** pour absorber une montée en charge, sans toucher
à un seul serveur à la main.

- **Service** : Google **Cloud Run** (conteneur serverless, autoscaling natif)
- **App** : mini-API Flask avec un endpoint **CPU-bound** (`/work`)
- **Scripts** : `deploy.sh` · `load-test.sh` · `cleanup.sh`

***

## 1. L'idée

On veut démontrer le **scaling horizontal automatique** : quand la charge
augmente, l'infra ajoute des **instances** toute seule ; quand elle retombe,
elle les supprime (jusqu'à **0**).

Pour le prouver, l'app expose `/work?n=35` qui calcule un **Fibonacci récursif
naïf** — un calcul volontairement gourmand en CPU (\~1 s par requête). Chaque
réponse renvoie l'**`instance`** qui l'a traitée :

```json
{ "instance": "mini-projet-6-scaling-app-00001-abc-xxxxxxxxxx", "n": 35, "result": 9227465, "compute_ms": 980.4 }
```

Sous charge, on verra **plusieurs** **`instance`** **différentes** répondre → Cloud Run
a bien scalé.

***

## 2. Les leviers de scaling (le cœur du projet)

Configurés dans `deploy.sh` :

| Paramètre            | Valeur      | Rôle                                                                           |
| -------------------- | ----------- | ------------------------------------------------------------------------------ |
| `--concurrency`      | `4`         | Requêtes simultanées **par instance**. Bas → on sature vite → scaling rapide.  |
| `--min-instances`    | `0`         | **Scale-to-zero** : 0 instance au repos (mais *cold start* au réveil).         |
| `--max-instances`    | `10`        | **Plafond** : protège contre l'emballement et la facture (*Denial of Wallet*). |
| `--cpu` / `--memory` | `1 / 512Mi` | Taille d'une instance = scaling **vertical**.                                  |

> **Scaling horizontal vs vertical**
>
> - **Horizontal** = ajouter des **instances** (ce que fait Cloud Run automatiquement).
> - **Vertical** = grossir une instance (plus de CPU/RAM) → `--cpu` / `--memory`.

***

## 3. Déployer

```bash
cd mini-projet-6-scaling
chmod +x *.sh

# Prérequis : gcloud authentifié (gcloud auth login) + projet configuré
./deploy.sh
#   → build du conteneur (Cloud Build) + déploiement + affiche l'URL publique
```

Test rapide une fois déployé :

```bash
curl https://<URL>/                 # health, répond instantanément
curl "https://<URL>/work?n=35"      # ~1 s de CPU, renvoie l'instance
```

***

## 4. Générer la charge et observer le scaling

```bash
./load-test.sh https://<URL> 35 300 50
#   35  = charge CPU par requête (/work?n=35)
#   300 = nombre total de requêtes
#   50  = requêtes en parallèle
```

- Avec **`hey`** (`brew install hey`) : rapport latences + débit.
- Sans `hey` : fallback `curl + xargs` qui **compte les instances distinctes**
  ayant répondu → preuve directe du scaling.

**Où voir le scaling :**
Console GCP → **Cloud Run** → service → onglet **Métriques** → graphe
**« Instances de conteneur »**. On voit la courbe **monter** pendant le test, puis **redescendre vers 0** quelques minutes après la fin.

***

## 5. Nettoyer

```bash
./cleanup.sh        # supprime le service Cloud Run
```

> Cloud Run au repos (`min-instances=0`) ne coûte rien, mais on supprime
> proprement le service et on pense à purger l'image dans Artifact Registry
> (commande rappelée par `cleanup.sh`).

