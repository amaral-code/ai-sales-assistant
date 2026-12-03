"""python -m assistente ajuste | teste (chamam o modelo) | relatorio (só lê o que foi salvo)"""
import json
import os
import sys
from pathlib import Path

from . import avaliar, casos, gemini

RAIZ = Path(__file__).parents[1]


def pedir_chave() -> str:
    """Janela com campo escondido: no terminal do Windows, colar num campo escondido nem sempre funciona."""
    import tkinter
    from tkinter import simpledialog
    janela = tkinter.Tk()
    janela.withdraw()
    janela.attributes("-topmost", True)
    try:
        while True:
            chave = simpledialog.askstring("Chave do Gemini", "Cole a chave (Ctrl+V) e clique em OK. Ela não é gravada em lugar nenhum.",
                                           show="*", parent=janela)
            if chave is None:
                raise SystemExit("cancelado: nenhuma chave foi usada")
            chave = "".join(c for c in chave if c.isprintable()).strip()
            if len(chave) >= 20:
                print(f"recebi {len(chave)} caracteres")
                return chave
    finally:
        janela.destroy()


def rodar(qual: str) -> None:
    arq = RAIZ / "respostas" / f"{qual}.json"
    cs = getattr(casos, qual)()
    # uma queda no meio continua de onde parou: caso já respondido nunca é chamado de novo
    feitos = json.loads(arq.read_text(encoding="utf-8")) if arq.exists() else {}
    faltam = [c for c in cs if c["id"] not in feitos]
    if not faltam:
        raise SystemExit(f"nada a fazer: respostas/{qual}.json já tem os {len(cs)} casos")
    # digitada na hora e guardada só neste processo
    if not os.environ.get("GEMINI_API_KEY"):
        os.environ["GEMINI_API_KEY"] = pedir_chave()
    arq.parent.mkdir(exist_ok=True)
    for c in faltam:
        feitos[c["id"]] = gemini.chamar(c["contexto"])
        print(c["id"], c["situacao"], flush=True)
        arq.write_text(json.dumps(feitos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    qual = sys.argv[1] if len(sys.argv) == 2 else ""
    if qual in ("ajuste", "teste"):
        rodar(qual)
    elif qual == "relatorio":
        (RAIZ / "docs" / "resultados.md").write_text(avaliar.relatorio(), encoding="utf-8", newline="\n")
    else:
        raise SystemExit(__doc__)
