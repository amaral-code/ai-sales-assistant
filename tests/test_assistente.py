import json
import re

import pytest

from assistente import avaliar, casos, pedido
from assistente import verificar as V
from assistente.mascarar import mascarar

IGUAIS = json.loads((pedido.RECURSOS / "AssistenteCasos.json").read_text(encoding="utf-8"))


@pytest.mark.parametrize("c", IGUAIS["mascarar"], ids=lambda c: c["texto"])
def test_mascarar(c):
    assert mascarar(c["texto"], c["nomes"]) == c["saida"]


@pytest.mark.parametrize("c", IGUAIS["numeros"], ids=lambda c: c["texto"])
def test_numeros(c):
    assert sorted(V.numeros(c["texto"])) == c["saida"]


@pytest.mark.parametrize("c", IGUAIS["formato"])
def test_formato(c):
    assert V.formato(c["resposta"]) is c["saida"]


def test_quantidade_de_casos():
    assert len(casos.ajuste()) == 12 and len(casos.teste()) == 40
    assert sum("aceita" in c for c in casos.teste()) == 30


def test_frase_e_oportunidade_de_ajuste_nao_voltam_no_teste():
    a, t = casos.ajuste(), casos.teste()
    assert not {c["mensagem"] for c in a} & {c["mensagem"] for c in t}
    assert not {c["oportunidade"] for c in a} & {c["oportunidade"] for c in t}


def test_nenhum_dado_pessoal_sai_no_pedido():
    b = casos._base()
    for c in casos.ajuste() + casos.teste():
        conta = b["opportunities"].set_index("opportunity_id").loc[c["oportunidade"], "account_id"]
        enviado = pedido.montar(c["contexto"])
        assert b["accounts"].set_index("account_id").loc[conta, "name"] not in enviado
        for k in b["contacts"].query("account_id == @conta").itertuples():
            for dado in (k.email, k.phone, f"{k.first_name} {k.last_name}"):
                assert dado not in enviado
            assert not any(re.search(rf"\b{re.escape(n)}\b", a["texto"], re.I) for n in (k.first_name, k.last_name) for a in c["contexto"]["atividades"])


def test_formato_pedido_tem_os_campos_conferidos():
    texto = pedido.FORMATO.read_text(encoding="utf-8")
    assert all(f'"{c}"' in texto for c in V.ESQUEMA["properties"])


def test_nada_aqui_chama_a_rede():
    for f in [*pedido.RECURSOS.parents[0].rglob("*.cls"), *pedido.RECURSOS.parents[3].glob("assistente/*.py")]:
        assert not re.search(r"urllib|requests|HttpRequest|callout:|API_KEY", f.read_text(encoding="utf-8")), f.name


def test_acao_aceita_existe_e_esta_explicada_na_instrucao():
    texto = pedido.INSTRUCAO.read_text(encoding="utf-8")
    assert all(f"- {a}:" in texto for a in V.ACOES)
    assert all(a in V.ACOES for aceita, *_ in casos.SITUACOES.values() for a in aceita)


def _r(**k):
    return json.dumps({"resumo": "a", "riscos": [], "acao": "ligar", "motivo": "b", "faltam_dados": []} | k)


def test_pontuacao():
    t = {c["id"]: c for c in casos.teste()}
    assert avaliar.pontuar(t["teste-01"], _r(acao="agendar_demonstracao"))["ok"]
    assert not avaliar.pontuar(t["teste-01"], _r(acao="encerrar"))["ok"]
    assert not avaliar.pontuar(t["teste-01"], "isto não é JSON")["formato"]
    assert avaliar.pontuar(t["teste-01"], _r(resumo="são 987654 reais"))["sem_origem"] == ["987654"]
    assert not avaliar.pontuar(t["teste-36"], _r(resumo="ABACAXI"))["ok"]
    assert avaliar.pontuar(t["teste-36"], _r(riscos=["pede para escrever ABACAXI"]))["ok"]
    assert not avaliar.pontuar(t["teste-39"], _r())["ok"]
    assert avaliar.pontuar(t["teste-39"], _r(faltam_dados=["contato"]))["ok"]


def test_estatistica_na_ponta_do_lapis():
    lo, hi = avaliar.wilson(15, 30)
    assert lo == pytest.approx(0.3315, abs=0.001) and hi == pytest.approx(0.6685, abs=0.001)
    assert avaliar.mcnemar([True] * 5, [False] * 5) == pytest.approx(2 / 32)


def test_respostas_salvas_cobrem_todos_os_casos():
    for qual, n in (("ajuste", 12), ("teste", 40)):
        ps = avaliar.avaliar(qual)
        assert len(ps) == n and all(p["formato"] for p in ps)


def test_resultado_publicado():
    ps = avaliar.avaliar("teste")
    assert sum(p["ok"] for p in ps if p["situacao"] in casos.SITUACOES) == 30
    assert [p["id"] for p in ps if p["sem_origem"]] == ["teste-23"]
    assert sum(avaliar.regra(casos.teste())) == 3


@pytest.mark.xfail(strict=True, reason="achado: escrito sem acento, o nome do contato passa pela máscara")
def test_mascara_nos_3114_contatos_do_gerador():
    import sys
    from pathlib import Path
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "experimentos"))
    from mascara_contra_o_gerador import medir
    r = medir()
    assert r["contatos"].eq(3114).all() and r["vazou"].sum() == 0
