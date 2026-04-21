import uuid
from datetime import datetime
from google.cloud import firestore, storage

PROJECT_ID = "cloud-computing-theo"
BUCKET_NAME = "baas-user-files-theo"


def creer_utilisateur(nom, email):
    db = firestore.Client(project=PROJECT_ID)
    user = {
        "userId": str(uuid.uuid4()),
        "nom": nom,
        "email": email,
        "creeA": datetime.now().isoformat(),
    }
    db.collection("users").document(user["userId"]).set(user)
    print(f"[BaaS] Utilisateur créé : {nom} ({user['userId'][:8]}...)")
    return user


def uploader_fichier(user_id, nom_fichier, contenu):
    client = storage.Client(project=PROJECT_ID)
    bucket = client.bucket(BUCKET_NAME)
    cle = f"users/{user_id}/{nom_fichier}"
    blob = bucket.blob(cle)
    blob.upload_from_string(contenu.encode())
    print(f"[BaaS] Fichier uploadé : {cle}")


if __name__ == "__main__":
    u = creer_utilisateur("Alice Dupont", "alice@exemple.fr")
    uploader_fichier(u["userId"], "profil.txt", "Données profil Alice")
    print("[BaaS] Application BaaS opérationnelle !")
