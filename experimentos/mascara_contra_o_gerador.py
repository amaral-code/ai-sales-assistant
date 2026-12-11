"""A máscara tira o dado pessoal de todos os contatos do gerador?

Os testes da máscara são 8 frases escritas à mão. O gerador (projeto 01) tem 3.114 contatos com nome, e-mail e
telefone. Para cada um, monta a assinatura de várias formas que um cliente escreveria e confere o que sobra depois de
`mascarar`, com os nomes dos contatos da própria conta, como o Apex faz.

    python experimentos/mascara_contra_o_gerador.py      # grava resultados/mascara_contra_o_gerador.csv
"""
import re
import sys
import unicodedata
from pathlib import Path

import pandas as pd

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ))
from assistente.casos import _base  # noqa: E402
from assistente.mascarar import mascarar  # noqa: E402


def sem_acento(s: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


def formas(x) -> dict[str, tuple[str, list[str]]]:
    """Texto escrito e o que não pode sobrar nele."""
    nome, ddd, num = f"{x.first_name} {x.last_name}", x.phone[3:5], x.phone[5:]
    pedacos = [*nome.split()]
    return {
        "como no cadastro": (f"Att, {nome}, {x.email}, {x.phone}", [*pedacos, x.email, x.phone]),
        "telefone (DD) 9XXXX-XXXX": (f"Me ligue no ({ddd}) {num[:5]}-{num[5:]}.", [num[:5], num[5:]]),
        "telefone DD 9XXXX XXXX": (f"Whats {ddd} {num[:5]} {num[5:]}", [num[:5], num[5:]]),
        "nome sem acento": (f"Falei com {sem_acento(nome)} ontem.", [sem_acento(p) for p in pedacos]),
        "nome em minúsculas": (f"falei com {nome.lower()} ontem.", [p.lower() for p in pedacos]),
    }


def medir() -> pd.DataFrame:
    c = _base()["contacts"]
    nomes = c.groupby("account_id").apply(lambda g: [f"{x.first_name} {x.last_name}" for x in g.itertuples()])
    linhas = []
    for x in c.itertuples():
        for forma, (texto, proibidos) in formas(x).items():
            saida = mascarar(texto, nomes[x.account_id])
            vazou = [p for p in proibidos if re.search(r"(?<!\w)" + re.escape(p) + r"(?!\w)", saida)]
            linhas.append({"forma": forma, "contato": x.contact_id, "vazou": bool(vazou)})
    d = pd.DataFrame(linhas)
    return d.groupby("forma", sort=False)["vazou"].agg(contatos="size", vazou="sum").reset_index()


if __name__ == "__main__":
    r = medir()
    print(r.to_string(index=False))
    (RAIZ / "resultados").mkdir(exist_ok=True)
    r.to_csv(RAIZ / "resultados" / "mascara_contra_o_gerador.csv", index=False, lineterminator="\n")
