import functions_framework
import json
from datetime import datetime


@functions_framework.http
def handler(request):
    data = request.get_json(silent=True) or {}

    nom = data.get("nom", "Inconnu")
    action = data.get("action", "saluer")

    if action == "saluer":
        message = f"Bonjour {nom} ! Il est {datetime.now().strftime('%H:%M')}"
    elif action == "calculer":
        nombre = data.get("nombre", 0)
        message = f"Le carré de {nombre} est {nombre ** 2}"
    else:
        message = f"Action inconnue : {action}"

    return json.dumps({
        "message": message,
        "timestamp": datetime.now().isoformat()
    }), 200, {"Content-Type": "application/json"}
