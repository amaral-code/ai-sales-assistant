"""Tira dado pessoal do texto antes do envio. A classe Apex Mascara faz o mesmo, com os mesmos casos de teste."""
import re

PADROES = [
    (r"[\w.+-]+@[\w-]+(\.[\w-]+)+", "[email]"),
    (r"https?://\S+", "[link]"),
    (r"\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2}", "[cnpj]"),
    (r"\d{3}\.\d{3}\.\d{3}-\d{2}", "[cpf]"),
    (r"(\+55 ?)?\(?\d{2}\)? ?9?\d{4}[- ]\d{4}", "[telefone]"),
    (r"(\+55)?\d{10,11}", "[telefone]"),
]


# Quem escreve nem sempre põe acento: "Cecilia" tem de casar com "Cecília". Sem isso, 702 dos 3.114 contatos do gerador
# vazavam (experimentos/mascara_contra_o_gerador.py). O Apex usa as mesmas duas tabelas.
ACENTOS = {"a": "áàâãä", "e": "éèêë", "i": "íìîï", "o": "óòôõö", "u": "úùûü", "c": "ç", "n": "ñ"}
SEM_ACENTO = str.maketrans({x: b for b, xs in ACENTOS.items() for x in xs + xs.upper()} |
                           {x.upper(): b.upper() for b, xs in ACENTOS.items() for x in xs})


def _padrao(nome: str) -> str:
    """O nome, sem acento, com cada vogal, c e n casando com qualquer acento."""
    return "".join(f"[{ch}{ACENTOS[ch]}]" if ch in ACENTOS else re.escape(ch) for ch in nome.translate(SEM_ACENTO).lower())


def mascarar(texto: str, nomes: list[str] = ()) -> str:
    for padrao, troca in PADROES:
        texto = re.sub(r"(?<!\w)" + padrao + r"(?!\w)", troca, texto)
    # nome inteiro antes do primeiro nome, senão sobra o sobrenome
    partes = sorted({_padrao(p): len(p) for n in nomes for p in (n, *n.split()) if len(p) > 2}.items(), key=lambda x: -x[1])
    for p, _ in partes:
        texto = re.sub(r"(?<!\w)" + p + r"(?!\w)", "[contato]", texto, flags=re.IGNORECASE)
    return texto
