# Runbook

## Rodar

```bash
pytest -q                                        # 31 testes
python -m assistente relatorio                   # refaz docs/resultados.md das respostas salvas
python -m assistente pedido teste-01             # o texto que o vendedor copia
python experimentos/mascara_contra_o_gerador.py  # máscara contra os 3.114 contatos do gerador
sf project deploy validate --source-dir force-app --test-level RunSpecifiedTests --tests AssistenteTest --target-org <org>
```

## Instalar numa org (decisão do dono da org)

1. Confirme que a IA a ser usada foi aprovada pela empresa para dado de cliente mascarado.
2. `sf project deploy start --source-dir force-app --test-level RunSpecifiedTests --tests AssistenteTest`.
3. Dê o permission set `NovaTech_Assistente` a poucos vendedores.
4. Coloque a ação `Assistente de Vendas` no layout da oportunidade.

## Mudar a instrução

1. Mude `AssistenteInstrucao.txt` e rode de novo os 12 casos de ajuste, nunca os de teste.
2. Se precisar reabrir o teste, registre antes no protocolo, com data.

## Algo deu errado

| Sintoma | O que fazer |
| --- | --- |
| O vendedor colou e o botão recusou | formato fora do JSON ou ação fora da lista; peça para colar de novo a resposta inteira |
| Número sem origem | o botão mostra qual; trate como invenção até achar no histórico |
| Dado pessoal no pedido | acrescente o caso em `AssistenteCasos.json` (Python e Apex respondem a ele) e corrija a máscara |
