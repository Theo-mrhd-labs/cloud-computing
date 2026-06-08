#!/usr/bin/env python3
"""
Mini-projet 4 — Benchmark Block storage vs Object storage.

- Block storage  -> proxy = disque local (équivalent d'un Persistent Disk monté sur une VM)
- Object storage -> Cloud Storage (GCS), accédé via la CLI `gcloud storage`

Le script mesure, pour chaque type de stockage :
  1. Le débit (throughput) sur un GROS fichier (write + read)
  2. La latence par opération sur de NOMBREUX petits fichiers

Usage:
    python3 benchmark.py                       # crée un bucket temporaire et nettoie après
    python3 benchmark.py --bucket mon-bucket   # utilise un bucket existant
    python3 benchmark.py --size-mb 512 --small-files 200
    python3 benchmark.py --no-gcs              # benchmark local uniquement (hors-ligne)

Prérequis : gcloud CLI authentifié (`gcloud auth login`) et un projet configuré.
"""

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time


def human(n_bytes: float) -> str:
    for unit in ("o", "Ko", "Mo", "Go", "To"):
        if n_bytes < 1024:
            return f"{n_bytes:.1f} {unit}"
        n_bytes /= 1024
    return f"{n_bytes:.1f} Po"


def run(cmd: list[str]) -> None:
    """Lance une commande et lève une exception si elle échoue."""
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError(f"Commande échouée: {' '.join(cmd)}\n{res.stderr.strip()}")


# --------------------------------------------------------------------------- #
# BLOCK STORAGE (disque local = proxy du Persistent Disk)
# --------------------------------------------------------------------------- #

def bench_block_throughput(size_mb: int, workdir: str) -> dict:
    """Écrit puis relit un gros fichier sur le disque local."""
    data = os.urandom(size_mb * 1024 * 1024)
    path = os.path.join(workdir, "bigfile.bin")

    # Écriture (avec fsync pour mesurer un vrai write disque, pas juste le cache)
    t0 = time.perf_counter()
    with open(path, "wb") as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    write_s = time.perf_counter() - t0

    # Lecture
    t0 = time.perf_counter()
    with open(path, "rb") as f:
        while f.read(1024 * 1024):
            pass
    read_s = time.perf_counter() - t0

    os.remove(path)
    mb = size_mb
    return {
        "write_s": write_s,
        "read_s": read_s,
        "write_mbps": mb / write_s,
        "read_mbps": mb / read_s,
    }


def bench_block_small(n: int, workdir: str) -> dict:
    """Écrit n petits fichiers (4 Ko) -> mesure la latence par opération."""
    payload = os.urandom(4 * 1024)
    d = os.path.join(workdir, "small")
    os.makedirs(d, exist_ok=True)

    t0 = time.perf_counter()
    for i in range(n):
        with open(os.path.join(d, f"f{i}.bin"), "wb") as f:
            f.write(payload)
    total_s = time.perf_counter() - t0

    shutil.rmtree(d)
    return {"total_s": total_s, "per_op_ms": (total_s / n) * 1000, "ops_per_s": n / total_s}


# --------------------------------------------------------------------------- #
# OBJECT STORAGE (Cloud Storage / GCS)
# --------------------------------------------------------------------------- #

def bench_object_throughput(size_mb: int, bucket: str, workdir: str) -> dict:
    """Upload puis download d'un gros objet vers/depuis GCS."""
    path = os.path.join(workdir, "bigobj.bin")
    with open(path, "wb") as f:
        f.write(os.urandom(size_mb * 1024 * 1024))
    remote = f"gs://{bucket}/bigobj.bin"

    # Upload
    t0 = time.perf_counter()
    run(["gcloud", "storage", "cp", path, remote])
    up_s = time.perf_counter() - t0

    # Download
    dl_path = os.path.join(workdir, "bigobj_dl.bin")
    t0 = time.perf_counter()
    run(["gcloud", "storage", "cp", remote, dl_path])
    dl_s = time.perf_counter() - t0

    run(["gcloud", "storage", "rm", remote])
    os.remove(path)
    os.remove(dl_path)
    mb = size_mb
    return {
        "up_s": up_s,
        "dl_s": dl_s,
        "up_mbps": mb / up_s,
        "dl_mbps": mb / dl_s,
    }


def bench_object_small(n: int, bucket: str, workdir: str) -> dict:
    """Upload n petits objets (4 Ko) -> latence par requête HTTP."""
    d = os.path.join(workdir, "smallobj")
    os.makedirs(d, exist_ok=True)
    payload = os.urandom(4 * 1024)
    for i in range(n):
        with open(os.path.join(d, f"o{i}.bin"), "wb") as f:
            f.write(payload)

    # Upload en masse (gcloud storage parallélise) -> on mesure le temps total
    t0 = time.perf_counter()
    run(["gcloud", "storage", "cp", "--recursive", d, f"gs://{bucket}/smallobj"])
    total_s = time.perf_counter() - t0

    run(["gcloud", "storage", "rm", "--recursive", f"gs://{bucket}/smallobj"])
    shutil.rmtree(d)
    return {"total_s": total_s, "per_op_ms": (total_s / n) * 1000, "ops_per_s": n / total_s}


# --------------------------------------------------------------------------- #

def get_project() -> str:
    res = subprocess.run(
        ["gcloud", "config", "get-value", "project"], capture_output=True, text=True
    )
    return res.stdout.strip()


def main() -> int:
    ap = argparse.ArgumentParser(description="Benchmark Block vs Object storage")
    ap.add_argument("--size-mb", type=int, default=256, help="Taille du gros fichier (Mo)")
    ap.add_argument("--small-files", type=int, default=100, help="Nb de petits fichiers (4 Ko)")
    ap.add_argument("--bucket", help="Bucket GCS existant (sinon un temporaire est créé)")
    ap.add_argument("--no-gcs", action="store_true", help="Benchmark local uniquement")
    args = ap.parse_args()

    workdir = tempfile.mkdtemp(prefix="mp4-bench-")
    created_bucket = None
    print(f"Répertoire de travail : {workdir}\n")

    try:
        # ---- BLOCK ----
        print("=" * 60)
        print("BLOCK STORAGE (disque local = proxy Persistent Disk)")
        print("=" * 60)
        bt = bench_block_throughput(args.size_mb, workdir)
        print(f"  Gros fichier ({args.size_mb} Mo) :")
        print(f"    write : {bt['write_s']:.2f}s  -> {bt['write_mbps']:.1f} Mo/s")
        print(f"    read  : {bt['read_s']:.2f}s  -> {bt['read_mbps']:.1f} Mo/s")
        bs = bench_block_small(args.small_files, workdir)
        print(f"  {args.small_files} petits fichiers (4 Ko) :")
        print(f"    latence/op : {bs['per_op_ms']:.2f} ms  ({bs['ops_per_s']:.0f} ops/s)\n")

        ot = os_ = None
        if not args.no_gcs:
            project = get_project()
            bucket = args.bucket
            if not bucket:
                bucket = f"mp4-bench-{project}-{int(time.time())}"
                print(f"Création du bucket temporaire gs://{bucket} ...")
                run(["gcloud", "storage", "buckets", "create", f"gs://{bucket}",
                     f"--project={project}", "--location=EUROPE-WEST1"])
                created_bucket = bucket
                print("OK\n")

            print("=" * 60)
            print(f"OBJECT STORAGE (Cloud Storage gs://{bucket})")
            print("=" * 60)
            ot = bench_object_throughput(args.size_mb, bucket, workdir)
            print(f"  Gros objet ({args.size_mb} Mo) :")
            print(f"    upload   : {ot['up_s']:.2f}s  -> {ot['up_mbps']:.1f} Mo/s")
            print(f"    download : {ot['dl_s']:.2f}s  -> {ot['dl_mbps']:.1f} Mo/s")
            os_ = bench_object_small(args.small_files, bucket, workdir)
            print(f"  {args.small_files} petits objets (4 Ko) :")
            print(f"    latence/op : {os_['per_op_ms']:.2f} ms  ({os_['ops_per_s']:.0f} ops/s)\n")

        # ---- COMPARAISON ----
        if ot:
            print("=" * 60)
            print("COMPARAISON")
            print("=" * 60)
            print(f"  Débit lecture  : block {bt['read_mbps']:.0f} Mo/s "
                  f"vs object {ot['dl_mbps']:.0f} Mo/s "
                  f"(x{bt['read_mbps']/ot['dl_mbps']:.1f})")
            print(f"  Latence/op     : block {bs['per_op_ms']:.2f} ms "
                  f"vs object {os_['per_op_ms']:.2f} ms "
                  f"(x{os_['per_op_ms']/bs['per_op_ms']:.0f})")
            print("\n  -> Le block est bien plus rapide en latence/petites ops ;")
            print("     l'object scale en capacité/durabilité mais paie l'overhead réseau+HTTP.")

        return 0
    finally:
        if created_bucket:
            print(f"\nNettoyage du bucket temporaire gs://{created_bucket} ...")
            subprocess.run(["gcloud", "storage", "rm", "--recursive",
                            f"gs://{created_bucket}"], capture_output=True)
            subprocess.run(["gcloud", "storage", "buckets", "delete",
                            f"gs://{created_bucket}"], capture_output=True)
        shutil.rmtree(workdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
