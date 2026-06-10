import os
import uuid
import logging
from datetime import datetime, timezone

from google.cloud import firestore, storage

PROJECT_ID = os.environ.get("GCP_PROJECT", "cloud-computing-theo")
BUCKET_NAME = os.environ.get("BAAS_BUCKET", "baas-user-files-theo")

logger = logging.getLogger("baas")
logger.setLevel(logging.INFO)
try:
    import google.cloud.logging

    _client = google.cloud.logging.Client(project=PROJECT_ID)
    _client.setup_logging()
    logger.info("Cloud Logging activé")
except Exception:
    logging.basicConfig(
        level=logging.INFO,
        format='{"severity":"%(levelname)s","message":"%(message)s"}',
    )


def _init_tracing():
    try:
        from opentelemetry import trace
        from opentelemetry.sdk.trace import TracerProvider
        from opentelemetry.sdk.trace.export import BatchSpanProcessor
        from opentelemetry.exporter.cloud_trace import CloudTraceSpanExporter

        provider = TracerProvider()
        provider.add_span_processor(
            BatchSpanProcessor(CloudTraceSpanExporter(project_id=PROJECT_ID))
        )
        trace.set_tracer_provider(provider)
        return trace.get_tracer(__name__)
    except Exception:
        return None


_tracer = _init_tracing()


def _span(name):
    if _tracer:
        return _tracer.start_as_current_span(name)
    from contextlib import nullcontext

    return nullcontext()


def creer_utilisateur(nom, email):
    with _span("creer_utilisateur"):
        db = firestore.Client(project=PROJECT_ID)
        user = {
            "userId": str(uuid.uuid4()),
            "nom": nom,
            "email": email,
            "creeA": datetime.now(timezone.utc).isoformat(),
        }
        db.collection("users").document(user["userId"]).set(user)
        logger.info("Utilisateur créé id=%s", user["userId"][:8])
        return user


def uploader_fichier(user_id, nom_fichier, contenu):
    with _span("uploader_fichier"):
        client = storage.Client(project=PROJECT_ID)
        bucket = client.bucket(BUCKET_NAME)
        cle = f"users/{user_id}/{nom_fichier}"
        blob = bucket.blob(cle)
        blob.upload_from_string(contenu.encode())
        logger.info("Fichier uploadé cle=%s", cle)


if __name__ == "__main__":
    u = creer_utilisateur("Alice Dupont", "alice@exemple.fr")
    uploader_fichier(u["userId"], "profil.txt", "Données profil Alice")
    logger.info("Application BaaS sécurisée opérationnelle")
