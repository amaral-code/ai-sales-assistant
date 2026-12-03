"""python -m assistente ajuste | teste (chamam o modelo) | relatorio (só lê o que foi salvo)"""
import json
import sys
from pathlib import Path

from . import avaliar, casos, gemini

RAIZ = Path(__file__).parents[1]


def rodar(qual: str) -> None:
    arq = RAIZ / "respostas" / f"{qual}.json"
    if qual == "teste" and arq.exists():
        raise SystemExit("o teste já foi aberto: respostas/teste.json existe")
    feitos = {}
    arq.parent.mkdir(exist_ok=True)
    for c in getattr(casos, qual)():
        feitos[c["id"]] = gemini.chamar(c["contexto"])
        print(c["id"], c["situacao"])
    arq.write_text(json.dumps(feitos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    qual = sys.argv[1] if len(sys.argv) == 2 else ""
    if qual in ("ajuste", "teste"):
        rodar(qual)
    elif qual == "relatorio":
        (RAIZ / "docs" / "resultados.md").write_text(avaliar.relatorio(), encoding="utf-8", newline="\n")
    else:
        raise SystemExit(__doc__)
