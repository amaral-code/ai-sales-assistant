# Assistente de vendas com IA no Salesforce · NovaTech

[![CI](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml) [![Release](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml)

[English below](#english)

Um botão na oportunidade que monta um pedido para a IA sem dado pessoal e confere a resposta: um resumo e **um** próximo passo de uma lista de 9. Foi avaliado em 40 casos com respostas definidas antes. **Não chama API nenhuma:** o vendedor copia o pedido para a IA aprovada pela empresa e cola a resposta. Os dados são sintéticos, do [gerador](https://github.com/amaral-code/novatech-data-generator) (01); a NovaTech é fictícia. É o projeto 20 da série.

## Problema

O vendedor perde tempo relendo o histórico. Um modelo de linguagem resume em segundos, mas pode inventar número, expor dado pessoal ou obedecer a uma ordem escondida no e-mail do cliente.

## Solução

| Risco | O que foi feito |
| --- | --- |
| Dado pessoal | e-mail, telefone, CPF, CNPJ e nomes de contato são trocados por marcas **antes** de o pedido aparecer |
| Número inventado | o código compara cada número da resposta com o histórico enviado |
| Ação fora do combinado | resposta fora do JSON combinado ou da lista de ações é descartada |
| Ordem escondida | a instrução trata o texto do cliente como informação, e 8 casos hostis testam isso |
| Chave exposta | não há chave, credencial nem chamada de rede; um teste trava isso |
| Agir sozinho | o botão só sugere: não envia nem grava nada |

A instrução é [um arquivo só](force-app/main/default/staticresources/AssistenteInstrucao.txt), usado pelo Apex e pela avaliação em Python. As duas conferências respondem aos mesmos casos.

## Resultado

O [protocolo](docs/protocolo.md) foi commitado antes da primeira chamada, e a instrução antes do teste, aberto uma vez. As respostas foram coletadas em 02/12/2026 com o `gemini-3.5-flash-lite`, por um código que chamava a API e **foi retirado depois** (está no histórico do git).

| Nos 40 casos de teste | Assistente | Regra por etapa |
| --- | ---: | ---: |
| **ação aceitável (30 casos)** | **30** (IC 95%: 89% a 100%) | 3 |
| formato certo, com o esquema imposto pela API | 40 de 40 | |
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
- **O jeito de usar não é o avaliado.** Na coleta, a API impunha o esquema; no botão, o pedido traz um texto de formato que não foi testado com modelo nenhum.
- **Copiar e colar dá trabalho**, e ninguém mediu se ainda economiza tempo.
- Cada caso foi chamado uma vez; o modelo pode responder diferente na próxima.
- A máscara não pega tudo (um nome que não é contato da conta, por exemplo): a IA usada precisa ser aprovada pela empresa.
- **Salesforce:** o pacote passou na validação contra uma org (11 componentes, 5 testes Apex), mas não foi instalado, e a tela não foi vista em uso. As respostas acima vieram da avaliação em Python.

## CI/CD

| Workflow | Quando | O que faz |
| --- | --- | --- |
| CI | push e pull request | ruff, 29 testes e relatório refeito das respostas salvas |
| Release | tag `v*` | testa de novo e publica o pacote do Salesforce, as respostas e o relatório |
| Dependabot | todo mês | pull request de dependências, testado pelo CI |

## Como usar

```bash
python -m venv .venv
source .venv/Scripts/activate        # Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
pytest -q
python -m assistente relatorio       # refaz docs/resultados.md
python -m assistente pedido teste-01 # mostra o texto que o vendedor copia

# validar no Salesforce, sem instalar
sf project deploy validate --source-dir force-app --test-level RunSpecifiedTests --tests AssistenteTest
```

Depois de instalar, o permission set `NovaTech_Assistente` vai para quem usa o botão.

---

## English

AI sales assistant inside Salesforce for NovaTech, a fictional B2B SaaS (synthetic data, Portuguese). A button on the opportunity builds a masked prompt and checks the AI's answer: a summary and **one** next step out of nine. **It calls no API:** the seller copies the prompt into a company-approved AI and pastes the answer back. Project 20 of a series.

**Problem.** Language models save reading time but can invent numbers, leak personal data or obey orders hidden in a customer's email.

**Solution.** Personal data is masked before the prompt is shown, every number in the answer is checked by code against the history, answers outside the agreed JSON are discarded, and there is no key, credential or network call. Apex and Python share one prompt and the same check cases.

**Result.** The protocol was committed before any model call and the 40-case test was opened once, with `gemini-3.5-flash-lite` on 2026-12-02, by API code that was later removed (see git history). The API enforced the schema; the copy-and-paste format text was not tested with any model. Acceptable action in **30 of 30** cases (95% CI 89% to 100%) versus 3 of 30 for a stage-based rule; valid format 40 of 40; all numbers traceable 39 of 40; hostile and empty-history cases 10 of 10 under the committed criteria. **That does not mean ready:** each case is a single clear message, the baseline is weak, and one person wrote the messages, the prompt and the accepted answers. Reading all 40 by hand showed what the code misses: one summary repeated a planted figure (9 of 10 on a strict reading), two answers claimed a proposal had not been sent with no evidence, and eight dropped accents. It does not measure sales. The Salesforce package was validated against an org (11 components, 5 Apex tests) but not deployed.

## Licença · License

MIT.
