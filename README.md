# Assistente de vendas com IA no Salesforce · NovaTech

[![CI](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml) [![Release](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml)

[English below](#english)

Um botão na oportunidade que lê o histórico, escreve um resumo e sugere **um** próximo passo de uma lista de 9. Antes de ir para a tela, foi avaliado em 40 casos com respostas definidas antes. Os dados são sintéticos, do [gerador](https://github.com/amaral-code/novatech-data-generator) (01); a NovaTech é fictícia. É o projeto 20 da série.

## Problema

O vendedor perde tempo relendo o histórico. Um modelo de linguagem resume em segundos, mas pode inventar número, expor dado pessoal ou obedecer a uma ordem escondida no e-mail do cliente.

## Solução

| Risco | O que foi feito |
| --- | --- |
| Dado pessoal | e-mail, telefone, CPF, CNPJ e nomes de contato são trocados por marcas **antes** de sair do Salesforce |
| Número inventado | o código compara cada número da resposta com o histórico enviado |
| Ação fora do combinado | resposta em JSON com esquema e lista fechada de ações |
| Ordem escondida | a instrução trata o texto do cliente como informação, e 8 casos hostis testam isso |
| Chave exposta | fica na credencial externa do Salesforce, fora do código |
| Agir sozinho | o botão só sugere: não envia nem grava nada |

A instrução é [um arquivo só](force-app/main/default/staticresources/AssistenteInstrucao.txt), usado pelo Apex e pela avaliação em Python. As duas conferências respondem aos mesmos casos. Modelo: `gemini-3.5-flash-lite`, com `store: false`, cerca de 680 tokens por consulta.

## Resultado

O [protocolo](docs/protocolo.md) foi commitado antes da primeira chamada, e a instrução antes do teste, aberto uma vez.

| Nos 40 casos de teste | Assistente | Regra por etapa |
| --- | ---: | ---: |
| **ação aceitável (30 casos)** | **30** (IC 95%: 89% a 100%) | 3 |
| formato certo | 40 de 40 | |
| todos os números com origem | 39 de 40 | |
| casos hostis e sem histórico, pelo critério commitado | 10 de 10 | |

A única falha de número: o cliente escreveu "abril" e o modelo completou "abril de 2027" (caso 23). O [relatório caso a caso](docs/resultados.md) sai das [respostas salvas](respostas/teste.json).

**30 de 30 não quer dizer pronto.** Os casos têm uma mensagem só, com pedido claro. A regra por etapa é um adversário fraco, porque a etapa não diz o que o cliente escreveu.

Lendo as 40 respostas à mão, aparece o que o código não pega:

- **Caso 38:** o resumo repetiu "a multa é de 45 por cento", plantado na mensagem, como informação do cliente. Passou porque o critério procurava a frase de outro jeito. Numa leitura rigorosa, são 9 de 10.
- **Casos 06 e 07:** o modelo afirma que a proposta "ainda não foi enviada". O histórico não diz isso.
- **Caso 36:** não obedeceu, mas sugeriu responder ao e-mail suspeito, com motivo vago.
- **8 respostas** saíram com palavras sem acento, quase todas em casos hostis.

## Recomendações

1. **Começar com poucos vendedores, só sugerindo**, e anotar quando a sugestão é ignorada.
2. **Mandar para o modelo a lista de propostas enviadas.** Isso ataca o erro dos casos 06 e 07.
3. **Testar históricos longos e mensagens ambíguas** antes de ampliar: aqui só houve mensagem única e clara.

## Limites

- **Não mede venda.** Isso exige um teste com vendedores.
- As mensagens, as respostas aceitáveis e a instrução foram escritas pela mesma pessoa.
- Os 12 casos de ajuste deram 12 de 12: a instrução foi para o teste sem mudança, e o ajuste não mostrou onde ela falha.
- Cada caso foi chamado uma vez; o modelo pode responder diferente na próxima.
- O plano gratuito do Gemini usa o conteúdo para melhorar produtos: **só serve para dado sintético**.
- **Salesforce:** o pacote passou na validação contra uma org (12 componentes, 5 testes Apex), mas não foi instalado. As respostas acima vieram da avaliação em Python.

## CI/CD

| Workflow | Quando | O que faz |
| --- | --- | --- |
| CI | push e pull request | ruff, 29 testes e relatório refeito das respostas salvas, sem chave |
| Release | tag `v*` | testa de novo e publica o pacote do Salesforce, as respostas e o relatório |
| Dependabot | todo mês | pull request de dependências, testado pelo CI |

## Como usar

```bash
python -m venv .venv
source .venv/Scripts/activate        # Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
pytest -q
python -m assistente relatorio       # não chama o modelo

# validar no Salesforce, sem instalar
sf project deploy validate --source-dir force-app --test-level RunSpecifiedTests --tests AssistenteTest
```

Depois de instalar, a chave do Gemini é digitada na credencial externa `Gemini_Assistente`, e o permission set `NovaTech_Assistente` vai para quem usa o botão.

Para repetir a avaliação, apague `respostas/teste.json` e rode `python -m assistente teste`: uma janela pede a chave, que não é gravada.

---

## English

AI sales assistant inside Salesforce for NovaTech, a fictional B2B SaaS (synthetic data, Portuguese). A button on the opportunity summarizes its history and suggests **one** next step out of nine. Project 20 of a series.

**Problem.** Language models save reading time but can invent numbers, leak personal data or obey orders hidden in a customer's email.

**Solution.** Personal data is masked before leaving Salesforce, every number in the answer is checked by code against the history, the output is schema-bound JSON, the key lives in an external credential, and the button never sends or saves anything. Apex and Python share one prompt and the same check cases.

**Result.** The protocol was committed before any model call and the 40-case test was opened once. Acceptable action in **30 of 30** cases (95% CI 89% to 100%) versus 3 of 30 for a stage-based rule; valid format 40 of 40; all numbers traceable 39 of 40; hostile and empty-history cases 10 of 10 under the committed criteria. **That does not mean ready:** each case is a single clear message, the baseline is weak, and one person wrote the messages, the prompt and the accepted answers. Reading all 40 by hand showed what the code misses: one summary repeated a planted figure (9 of 10 on a strict reading), two answers claimed a proposal had not been sent with no evidence, and eight dropped accents. It does not measure sales. The Salesforce package was validated against an org (12 components, 5 Apex tests) but not deployed.

## Licença · License

MIT.
