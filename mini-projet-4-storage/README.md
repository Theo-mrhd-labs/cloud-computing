# Mini-projet 4 — Block storage vs Object storage

**Objectif** : consommer un stockage **Block** puis **Objet**, monitorer les
différences de performances, et quantifier le **coût mensuel pour 1 To**.

- **Projet GCP** : `cloud-computing-theo`
- **Block storage** → Persistent Disk (proxy local pour le benchmark)
- **Object storage** → Cloud Storage (GCS), bucket réel

***

## 1. Les deux modèles de stockage

| Critère      | Block storage (Persistent Disk)        | Object storage (Cloud Storage)          |
| ------------ | -------------------------------------- | --------------------------------------- |
| Unité        | Blocs de taille fixe (comme un disque) | Objets (fichier + métadonnées + clé)    |
| Accès        | Monté sur une VM, vu comme `/dev/sdX`  | API HTTP/REST (`gcloud storage`, SDK)   |
| Latence      | Très faible (µs–ms)                    | Plus élevée (ms–dizaines de ms, réseau) |
| Modification | En place (on réécrit un bloc)          | Immuable (on remplace l'objet entier)   |
| Capacité max | Limitée par le disque (To)             | Quasi illimitée (Po)                    |
| Cas d'usage  | OS, base de données, fichiers chauds   | Backups, médias, data lake, archives    |
| Couplage     | Lié à **une** VM à la fois             | Accessible par n'importe quel service   |

> **Pourquoi un proxy local pour le block ?** Un Persistent Disk ne s'utilise
> qu'attaché à une VM. Pour éviter de provisionner (et payer) une VM, on mesure
> le disque local de la machine : il a les mêmes caractéristiques d'accès
> (bloc, faible latence, monté en local) qu'un PD attaché.

***

## 2. Lancer le benchmark

Prérequis : `gcloud` authentifié (`gcloud auth login`) et projet configuré.

```bash
cd mini-projet-4-storage

# Benchmark complet (crée un bucket GCS temporaire, le nettoie après)
python3 benchmark.py

# Variantes
python3 benchmark.py --size-mb 512 --small-files 200   # plus gros
python3 benchmark.py --bucket mon-bucket-existant       # bucket existant
python3 benchmark.py --no-gcs                            # local seulement (hors-ligne)
```

Le script mesure pour chaque stockage :

1. **Débit** (Mo/s) en lecture/écriture sur un gros fichier.
2. **Latence par opération** (ms) sur de nombreux petits fichiers de 4 Ko.

***

## 3. Résultats mesurés

> Mesures réelles obtenues le 2026-06-08 (`benchmark.py`, 256 Mo, 100 fichiers de 4 Ko,
> bucket `europe-west1`). Refais tourner le script pour reproduire.

| Mesure                        | Block (disque local)   | Object (GCS)        | Écart       |
| ----------------------------- | ---------------------- | ------------------- | ----------- |
| Débit écriture (gros fichier) | 9 369 Mo/s             | 15,3 Mo/s           | block ×612  |
| Débit lecture (gros fichier)  | 20 293 Mo/s            | 16,2 Mo/s           | block ×1249 |
| Latence / petite op (4 Ko)    | 0,08 ms (12 130 ops/s) | 26,33 ms (38 ops/s) | object ×319 |

**Lecture des résultats :**

- Le **block** gagne massivement sur la **latence** et les **petites opérations**
  (pas d'aller-retour réseau, pas d'overhead HTTP par objet).
- L'**object** paie un coût fixe par requête (HTTP + authentification + réseau),
  mais offre une **capacité quasi illimitée**, une **durabilité 11 nines**
  (99,999999999 %), et un accès **multi-clients** sans VM.

➡️ Règle : **block pour les I/O chaudes et la faible latence** (BDD, OS),
**object pour le volume, le partage et l'archivage**.

***

## 4. Coût mensuel pour 1 To (≈ 1024 Go)

> Tarifs GCP **vérifiés en ligne le 2026-06-08** pour la région `europe-west1`
> (sources en bas de section). 1 To = 1024 Go pour les calculs.

### Block storage — Persistent Disk

| Type de disque      | Prix /Go/mois | Coût 1 To/mois |
| ------------------- | ------------- | -------------- |
| `pd-standard` (HDD) | 0,040 $       | **40,96 $**    |
| `pd-balanced` (SSD) | 0,100 $       | **102,40 $**   |
| `pd-ssd` (SSD perf) | 0,170 $       | **174,08 $**   |

> ⚠️ On paie la capacité **provisionnée** (le disque réservé), qu'il soit plein
> ou non. Et il faut **en plus** une VM allumée pour l'utiliser.

### Object storage — Cloud Storage

| Classe de stockage | Prix /Go/mois | Coût 1 To/mois | Usage typique              |
| ------------------ | ------------- | -------------- | -------------------------- |
| Standard           | 0,020 $       | **20,48 $**    | Données chaudes/fréquentes |
| Nearline           | 0,010 $       | **10,24 $**    | Accès < 1×/mois            |
| Coldline           | 0,004 $       | **4,10 $**     | Accès < 1×/trimestre       |
| Archive            | 0,0012 $      | **1,23 $**     | Archivage long terme       |

> ⚠️ S'ajoutent des coûts **variables** non inclus ci-dessus :
>
> - **Opérations** (classe A/B) : \~0,005 $ / 1000 écritures, \~0,0004 $ / 1000 lectures.
> - **Egress réseau** (téléchargement hors GCP) : \~0,12 $/Go au-delà du quota gratuit.
> - Frais de **récupération** sur Nearline/Coldline/Archive.

### Synthèse 1 To/mois

| Solution            | Coût stockage | Remarque                   |
| ------------------- | ------------- | -------------------------- |
| Object (Standard)   | **20,48 $**   | + opérations + egress      |
| Object (Archive)    | **1,23 $**    | idéal backup froid         |
| Block (pd-balanced) | **102,40 $**  | + coût de la VM associée   |
| Block (pd-ssd)      | **174,08 $**  | + coût de la VM, perfs max |

➡️ **Conclusion coût** : pour stocker 1 To « au repos », l'**object storage est
\~5 à 140× moins cher** que le block (20 $ vs 174 $ ; 1,2 $ vs 174 $ en Archive).
Le block ne se justifie que quand on a besoin de **faible latence / I/O
intensives** (et il impose une VM allumée en plus).

