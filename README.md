# Assistente de vendas com IA no Salesforce · NovaTech

[![CI](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml) [![Release](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml)

[English](README.en.md)

Um botão na oportunidade que monta um pedido para a IA sem dado pessoal e confere a resposta: um resumo e **um** próximo passo de uma lista de 9. Foi avaliado em 40 casos com respostas definidas antes. **Não chama API nenhuma:** o vendedor copia o pedido para a IA aprovada pela empresa e cola a resposta. Os dados são sintéticos, do [gerador](https://github.com/amaral-code/novatech-data-generator) (01); a NovaTech é fictícia. É o projeto 20 da série.

## Como explicar em 1 minuto

1. **Problema:** o vendedor perde tempo relendo o histórico. Uma IA resume em segundos, mas pode inventar número, expor dado pessoal ou obedecer a uma ordem escondida no e-mail do cliente.
2. **Decisão:** a IA escolhe **uma** ação de uma lista de 9, em JSON que o código confere; o dado pessoal é mascarado antes; não há chave nem chamada de API na org. Alternativas e custo em [docs/decisoes.md](docs/decisoes.md).
3. **Engenharia:** Apex e Python com a mesma instrução e os mesmos casos de conferência; protocolo e 40 casos commitados antes da primeira chamada; 10 casos hostis; validação do pacote numa org com 5 testes Apex.
4. **Prova:** 30 de 30 ações aceitáveis (a regra por etapa acerta 3); 39 de 40 respostas com todo número rastreável; máscara com 0 vazamentos nos 3.114 contatos do gerador, em 5 formas de escrever.
5. **O que deu errado:** a leitura à mão achou o que o código não pega (uma afirmação sem base, um número plantado repetido). E, escrito sem acento, o nome do contato passava pela máscara em 702 contatos: agora casa com e sem acento.

## Onde ele entra

```mermaid
flowchart LR
    O["oportunidade<br/>Salesforce"] --> C["contexto<br/>Apex"]
    C --> M["máscara<br/>e-mail, telefone, CPF, nomes"]
    M --> P["pedido copiado"]
    P --> IA["IA aprovada<br/>pela empresa"]
    IA --> V["resposta colada<br/>conferida pelo Apex"]
    V --> S["sugestão ao vendedor"]
```

## O que rodou e onde

| Peça | Ferramenta | Onde roda | Por quê |
| --- | --- | --- | --- |
| Botão | LWC, ação rápida na oportunidade | Salesforce | o vendedor não sai da tela |
| Contexto, máscara e conferência | Apex (5 testes) | Salesforce; validado numa org sem instalar | o dado pessoal não sai mascarado só no Python |
| Avaliação | Python, as mesmas regras | local e CI | 40 casos, refeitos das respostas salvas |
| Coleta das respostas | `gemini-3.5-flash-lite`, esquema imposto | uma vez, em 02/12/2026; código retirado | o CI não chama modelo nenhum |
| Máscara contra o gerador | `experimentos/mascara_contra_o_gerador.py` | local e CI | 3.114 contatos reais do gerador |

## Problema

O vendedor perde tempo relendo o histórico. Um modelo de linguagem resume em segundos, mas pode inventar número, expor dado pessoal ou obedecer a uma ordem escondida no e-mail do cliente.

## Solução

| Risco | O que foi feito |
| --- | --- |
| Dado pessoal | e-mail, telefone, CPF, CNPJ e nomes de contato (com ou sem acento) são trocados por marcas **antes** de o pedido aparecer |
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

**A máscara contra o gerador.** Os testes da máscara eram 8 frases escritas à mão. Contra os 3.114 contatos do gerador ([experimento](experimentos/mascara_contra_o_gerador.py), [números](resultados/mascara_contra_o_gerador.csv)):

| Como o cliente escreveu | Vazava antes | Vaza agora |
| --- | ---: | ---: |
| assinatura como no cadastro | 0 | 0 |
| telefone (DD) 9XXXX-XXXX | 0 | 0 |
| telefone DD 9XXXX XXXX | 0 | 0 |
| nome em minúsculas | 0 | 0 |
| **nome sem acento** | **702** | **0** |

## Recomendações

1. **Começar com poucos vendedores, só sugerindo**, e anotar quando a sugestão é ignorada.
2. **Mandar para o modelo a lista de propostas enviadas.** Isso ataca o erro dos casos 06 e 07.
3. **Testar históricos longos e mensagens ambíguas** antes de ampliar: aqui só houve mensagem única e clara.

## Falhas e achados

| O que aconteceu | Como apareceu | O que mudou |
| --- | --- | --- |
| Resumo repetiu um número plantado (caso 38) | leitura à mão das 40 | o critério commitado ficou; o README mostra 10 de 10 e 9 de 10 |
| "A proposta ainda não foi enviada", sem base (06 e 07) | leitura à mão | recomendação de mandar as propostas enviadas |
| "Abril" virou "abril de 2027" (caso 23) | conferência de números | contado como falha: 39 de 40 |
| Nome sem acento passava pela máscara: 702 contatos | 3.114 contatos do gerador; teste xfail antes do conserto | padrão com e sem acento no Python e no Apex: 0 |

## Limites

- **Não mede venda.** Isso exige um teste com vendedores.
- As mensagens, as respostas aceitáveis e a instrução foram escritas pela mesma pessoa.
- Os 12 casos de ajuste deram 12 de 12: a instrução foi para o teste sem mudança, e o ajuste não mostrou onde ela falha.
- **O jeito de usar não é o avaliado.** Na coleta, a API impunha o esquema; no botão, o pedido traz um texto de formato que não foi testado com modelo nenhum.
- **Copiar e colar dá trabalho**, e ninguém mediu se ainda economiza tempo.
- Cada caso foi chamado uma vez; o modelo pode responder diferente na próxima.
- A máscara não pega nome que não é contato da conta (o de outra pessoa citada no e-mail, por exemplo): a IA usada precisa ser aprovada pela empresa.
- **Salesforce:** o pacote passou na validação contra uma org (11 componentes, 5 testes Apex), mas não foi instalado, e a tela não foi vista em uso. As respostas acima vieram da avaliação em Python.

## CI/CD

| Workflow | Quando | O que faz |
| --- | --- | --- |
| CI | push e pull request | ruff, 31 testes, máscara contra o gerador e relatório refeito das respostas salvas |
| Release | tag `v*` | testa de novo e publica o pacote do Salesforce, as respostas e o relatório |
| Dependabot | todo mês | pull request de dependências, testado pelo CI |

## Como usar

```bash
python -m venv .venv
source .venv/Scripts/activate        # Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
pytest -q                            # 31 testes
python -m assistente relatorio       # refaz docs/resultados.md
python -m assistente pedido teste-01 # mostra o texto que o vendedor copia

# validar no Salesforce, sem instalar
sf project deploy validate --source-dir force-app --test-level RunSpecifiedTests --tests AssistenteTest
```

Depois de instalar, o permission set `NovaTech_Assistente` vai para quem usa o botão.

Instalar, mudar a instrução e sintomas: [docs/runbook.md](docs/runbook.md).

## Licença

MIT
