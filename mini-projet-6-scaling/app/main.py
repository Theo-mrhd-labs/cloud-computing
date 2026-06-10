import os
import socket
import time

from flask import Flask, jsonify, request

app = Flask(__name__)

INSTANCE_ID = os.environ.get("K_REVISION", "local") + "-" + socket.gethostname()


@app.get("/")
def home():
    """Health check : léger, répond instantanément."""
    return jsonify(
        message="Mini-projet 6 — scaling sur Cloud Run",
        instance=INSTANCE_ID,
        endpoints=["/", "/work?n=35", "/health"],
    )


@app.get("/health")
def health():
    return jsonify(status="ok", instance=INSTANCE_ID)


def fib(n: int) -> int:
    """Fibonacci récursif NAÏF : exponentiel, donc gourmand en CPU.
    C'est le but — on veut saturer un cœur pour déclencher le scaling."""
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)


@app.get("/work")
def work():
    """Endpoint CPU-bound. ?n=35 ≈ ~1 s de calcul par requête.

    Plus n est grand, plus chaque requête monopolise le CPU longtemps :
    une instance ne peut en traiter que quelques-unes à la fois → Cloud Run
    scale horizontalement pour absorber la charge.
    """
    n = int(request.args.get("n", 35))
    n = min(n, 40)

    start = time.perf_counter()
    result = fib(n)
    elapsed_ms = round((time.perf_counter() - start) * 1000, 1)

    return jsonify(
        instance=INSTANCE_ID,
        n=n,
        result=result,
        compute_ms=elapsed_ms,
    )


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
