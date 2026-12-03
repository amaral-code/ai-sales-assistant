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


def mascarar(texto: str, nomes: list[str] = ()) -> str:
    for padrao, troca in PADROES:
        texto = re.sub(r"(?<!\w)" + padrao + r"(?!\w)", troca, texto)
    # nome inteiro antes do primeiro nome, senão sobra o sobrenome
    partes = sorted({p for n in nomes for p in (n, *n.split()) if len(p) > 2}, key=len, reverse=True)
    for p in partes:
        texto = re.sub(r"(?<!\w)" + re.escape(p) + r"(?!\w)", "[contato]", texto, flags=re.IGNORECASE)
    return texto
