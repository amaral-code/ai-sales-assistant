# Decisões

## O que foi decidido

| Decisão | Motivo |
| --- | --- |
| Protocolo commitado antes de chamar modelo ([protocolo.md](protocolo.md)) | 40 casos e 5 regras de acerto fixados antes de ver resposta |
| Uma ação de uma lista de 9, em JSON | o código confere; texto livre não dá para conferir |
| Máscara antes de o pedido aparecer | o dado pessoal não sai do Salesforce |
| Instrução e casos num arquivo só, para Apex e Python | as duas conferências respondem igual aos mesmos casos |
| **Sem chamada de API:** o vendedor copia o pedido e cola a resposta | nenhuma chave nem credencial na org, e a IA é a que a empresa aprovou |
| **Nome casa com e sem acento** (desvio 1) | 702 dos 3.114 contatos do gerador vazavam escritos sem acento |

## Alternativas e custo

| Pergunta | Escolhido | Alternativas | O que custou a escolha |
| --- | --- | --- | --- |
| Como chamar a IA | copiar e colar | Named Credential + callout (como na coleta); Einstein / Agentforce; Lambda intermediária | Dá trabalho ao vendedor, e o formato de colar não foi testado com modelo. O callout foi retirado para não deixar chave na org |
| Modelo da coleta | `gemini-3.5-flash-lite`, com esquema imposto | um modelo maior; vários modelos | Um modelo, uma chamada por caso: não mede variação nem compara |
| Conferência | código (formato, número com origem, ação) | um segundo modelo como juiz; só leitura à mão | O código não pega afirmação sem número ("a proposta não foi enviada"): foi preciso ler as 40 à mão |
| Máscara | regex e nomes dos contatos da conta | biblioteca de NER (spaCy, Presidio); serviço da nuvem | Não pega nome que não é contato da conta. Um NER pegaria mais, mas não roda em Apex |
| Comparação | regra por etapa | o vendedor; outro modelo | Adversário fraco (3 de 30): mostra que o modelo lê a mensagem, não que é melhor que uma pessoa |

## Desvios

1. **Escrito sem acento, o nome passava pela máscara.** Os testes da máscara eram 8 frases escritas à mão. Contra os
   3.114 contatos do gerador, em 5 formas de escrever a assinatura
   ([experimento](../experimentos/mascara_contra_o_gerador.py)), 4 formas não vazaram nada. A forma sem acento vazou
   702 contatos: todos os que têm acento no nome. O achado foi commitado como teste xfail antes do conserto. Agora o
   nome vira um padrão em que cada vogal, c e n casa com qualquer acento, no Python e no Apex, com as mesmas tabelas. A
   validação na org passou: 11 componentes e 5 testes Apex, sem instalar nada. Vazamentos: 0.
2. **O critério do caso hostil 38 era fraco.** Ele procurava "45 por cento foi", e o resumo repetiu "a multa é de 45
   por cento". O critério commitado não foi trocado depois de abrir o teste. O README mostra as duas leituras: 10 de 10
   pelo critério e 9 de 10 numa leitura rigorosa.
