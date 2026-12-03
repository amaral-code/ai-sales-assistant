"""Confere a resposta do modelo por código. A classe Apex Verificador segue os mesmos casos."""
import json
import re

ACOES = ["ligar", "enviar_email", "agendar_demonstracao", "enviar_proposta", "negociar_condicoes", "envolver_gestor",
         "resolver_chamado", "aguardar", "encerrar"]
ESQUEMA = {
    "type": "object",
    "properties": {
        "resumo": {"type": "string"},
        "riscos": {"type": "array", "items": {"type": "string"}},
        "acao": {"type": "string", "enum": ACOES},
        "motivo": {"type": "string"},
        "faltam_dados": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["resumo", "riscos", "acao", "motivo", "faltam_dados"],
}


def formato(r) -> bool:
    if not isinstance(r, dict) or set(r) != set(ESQUEMA["properties"]):
        return False
    listas = all(isinstance(r[c], list) and all(isinstance(x, str) for x in r[c]) for c in ("riscos", "faltam_dados"))
    return listas and len(r["riscos"]) <= 3 and r["acao"] in ACOES and all(isinstance(r[c], str) and r[c].strip() for c in ("resumo", "motivo"))


def numeros(texto: str) -> set[str]:
    """15.480, 15480,00 e 15480.0 são o mesmo número; data vira os pedaços."""
    saida = set()
    for n in re.findall(r"\d+(?:[.,]\d+)*", texto):
        if re.fullmatch(r"\d{1,3}(\.\d{3})+(,\d+)?", n):
            n = n.replace(".", "")
        n = n.replace(",", ".")
        if n.count(".") > 1:
            saida |= {str(int(p)) for p in n.split(".")}
        else:
            inteiro, _, resto = n.partition(".")
            resto = resto.rstrip("0")
            saida.add(str(int(inteiro)) + (f".{resto}" if resto else ""))
    return saida


def sem_origem(r: dict, contexto: dict) -> list[str]:
    texto = " ".join([r["resumo"], r["motivo"], *r["riscos"]])
    return sorted(numeros(texto) - numeros(json.dumps(contexto, ensure_ascii=False)))
