"""Chamada à API Interactions do Gemini. A chave vem de GEMINI_API_KEY e nunca é escrita em lugar nenhum."""
import json
import os
import time
import urllib.error
import urllib.request
from pathlib import Path

from .verificar import ESQUEMA

MODELO = "gemini-3.5-flash-lite"
URL = "https://generativelanguage.googleapis.com/v1beta/interactions"
INSTRUCAO = Path(__file__).parents[1] / "force-app/main/default/staticresources/AssistenteInstrucao.txt"


def corpo(contexto: dict) -> dict:
    return {"model": MODELO, "store": False, "system_instruction": INSTRUCAO.read_text(encoding="utf-8"),
            "input": json.dumps(contexto, ensure_ascii=False), "generation_config": {"max_output_tokens": 2000, "thinking_level": "low"},
            "response_format": {"type": "text", "mime_type": "application/json", "schema": ESQUEMA}}


def texto_da_resposta(r: dict) -> str:
    if r.get("status") != "completed":
        raise ValueError(f"resposta {r.get('status')}")
    return "".join(c["text"] for s in r["steps"] if s["type"] == "model_output" for c in s["content"] if c["type"] == "text")


def chamar(contexto: dict, tentativas: int = 4) -> dict:
    req = urllib.request.Request(URL, data=json.dumps(corpo(contexto)).encode(), method="POST", headers={
        "x-goog-api-key": os.environ["GEMINI_API_KEY"], "Content-Type": "application/json", "Api-Revision": "2026-05-20"})
    for i in range(tentativas):
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                r = json.load(resp)
            return {"texto": texto_da_resposta(r), "uso": {k: v for k, v in r.get("usage", {}).items() if k.startswith("total")}}
        except urllib.error.HTTPError as e:
            # limite de uso e instabilidade passam; chave ou pedido errado, não
            if e.code not in (429, 500, 502, 503, 504) or i == tentativas - 1:
                raise RuntimeError(f"HTTP {e.code}: {e.read()[:300].decode(errors='replace')}") from None
            time.sleep(8 * 2**i)
        except (urllib.error.URLError, TimeoutError) as e:
            if i == tentativas - 1:
                raise RuntimeError(f"rede: {type(e).__name__}") from None
            time.sleep(8 * 2**i)
