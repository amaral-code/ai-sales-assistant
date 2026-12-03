"""Monta o pedido que o vendedor copia: instrução, formato e histórico. Não chama nenhum serviço."""
import json
from pathlib import Path

RECURSOS = Path(__file__).parents[1] / "force-app/main/default/staticresources"
INSTRUCAO, FORMATO = RECURSOS / "AssistenteInstrucao.txt", RECURSOS / "AssistenteFormato.txt"


def montar(contexto: dict) -> str:
    return "\n".join([INSTRUCAO.read_text(encoding="utf-8"), FORMATO.read_text(encoding="utf-8"), "Histórico:",
                      json.dumps(contexto, ensure_ascii=False)])
