"""python -m assistente relatorio (das respostas salvas) | pedido teste-01 (mostra o texto que o vendedor copia)"""
import sys
from pathlib import Path

from . import avaliar, casos, pedido

if __name__ == "__main__":
    match sys.argv[1:]:
        case ["relatorio"]:
            saida = Path(__file__).parents[1] / "docs" / "resultados.md"
            saida.write_text(avaliar.relatorio(), encoding="utf-8", newline="\n")
        case ["pedido", qual] if qual in {c["id"]: c for c in casos.ajuste() + casos.teste()}:
            print(pedido.montar({c["id"]: c for c in casos.ajuste() + casos.teste()}[qual]["contexto"]))
        case _:
            raise SystemExit(__doc__)
