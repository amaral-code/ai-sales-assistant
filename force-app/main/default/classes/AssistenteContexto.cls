/** Monta o histórico da oportunidade que vai para o modelo, só com o que o usuário pode ver e sem dado pessoal. */
public with sharing class AssistenteContexto {
    private static final Integer MAX_ATIVIDADES = 10;
    private static final Integer MAX_TEXTO = 800;

    public static Map<String, Object> montar(Id oportunidadeId) {
        Opportunity o = [
            SELECT Id, AccountId, StageName, Type, Amount, CloseDate, Dias_na_Etapa_Atual__c,
                Account.Industry, Account.Porte_da_Empresa__c, Account.MRR_Ativo__c
            FROM Opportunity WHERE Id = :oportunidadeId WITH USER_MODE
        ];
        return new Map<String, Object>{
            'hoje' => String.valueOf(Date.today()),
            'oportunidade' => new Map<String, Object>{
                'etapa' => o.StageName, 'tipo' => o.Type, 'valor_anual' => o.Amount,
                'dias_na_etapa' => o.Dias_na_Etapa_Atual__c, 'previsao_de_fechamento' => String.valueOf(o.CloseDate)
            },
            'cliente' => new Map<String, Object>{
                'setor' => o.Account?.Industry, 'porte' => o.Account?.Porte_da_Empresa__c,
                'mrr_ativo' => o.Account?.MRR_Ativo__c, 'produtos' => produtos(o.AccountId)
            },
            'score_do_lead' => score(o.Id),
            'chamados' => chamados(o.AccountId),
            'atividades' => atividades(o)
        };
    }

    private static List<String> produtos(Id conta) {
        Set<String> nomes = new Set<String>();
        if (conta != null) {
            for (Assinatura__c s : [SELECT Produto__r.Name FROM Assinatura__c
                                    WHERE Conta__c = :conta AND Status__c = 'Ativa' WITH USER_MODE LIMIT 50]) {
                nomes.add(s.Produto__r?.Name);
            }
        }
        List<String> saida = new List<String>(nomes);
        saida.sort();
        return saida;
    }

    private static Decimal score(Id oportunidade) {
        List<Lead> l = [SELECT Score_do_Lead__c FROM Lead WHERE ConvertedOpportunityId = :oportunidade WITH USER_MODE LIMIT 1];
        return l.isEmpty() ? null : l[0].Score_do_Lead__c;
    }

    private static Map<String, Object> chamados(Id conta) {
        Integer abertos = 0;
        Integer recentes = 0;
        Decimal nota;
        if (conta != null) {
            // Aberto_em__c é a data de verdade: CreatedDate é a da migração
            Datetime corte = Datetime.now().addDays(-90);
            abertos = [SELECT COUNT() FROM Case WHERE AccountId = :conta AND IsClosed = FALSE WITH USER_MODE];
            recentes = [SELECT COUNT() FROM Case WHERE AccountId = :conta AND Aberto_em__c >= :corte WITH USER_MODE];
            Decimal soma = 0;
            Integer n = 0;
            for (Case c : [SELECT Nota_de_Satisfacao__c FROM Case
                           WHERE AccountId = :conta AND Nota_de_Satisfacao__c != NULL WITH USER_MODE LIMIT 500]) {
                soma += Decimal.valueOf(String.valueOf(c.Nota_de_Satisfacao__c));
                n++;
            }
            nota = n == 0 ? null : (soma / n).setScale(1);
        }
        return new Map<String, Object>{ 'abertos' => abertos, 'nos_ultimos_90_dias' => recentes, 'nota_media' => nota };
    }

    private static List<Object> atividades(Opportunity o) {
        List<String> nomes = new List<String>();
        if (o.AccountId != null) {
            for (Contact c : [SELECT FirstName, LastName FROM Contact WHERE AccountId = :o.AccountId WITH USER_MODE LIMIT 200]) {
                nomes.add(((c.FirstName == null ? '' : c.FirstName + ' ') + c.LastName).trim());
            }
        }
        List<Item> itens = new List<Item>();
        for (Task t : [SELECT Subject, Description, Status, CreatedDate FROM Task WHERE WhatId = :o.Id
                       WITH USER_MODE ORDER BY CreatedDate DESC LIMIT :MAX_ATIVIDADES]) {
            itens.add(new Item(t.CreatedDate, 'tarefa (' + t.Status + ')', t.Subject + '. ' + (t.Description == null ? '' : t.Description)));
        }
        for (EmailMessage e : [SELECT Subject, TextBody, Incoming, MessageDate FROM EmailMessage WHERE RelatedToId = :o.Id
                               WITH USER_MODE ORDER BY MessageDate DESC LIMIT :MAX_ATIVIDADES]) {
            itens.add(new Item(e.MessageDate, e.Incoming ? 'email recebido' : 'email enviado',
                (e.Subject == null ? '' : e.Subject + '. ') + (e.TextBody == null ? '' : e.TextBody)));
        }
        itens.sort();
        List<Object> saida = new List<Object>();
        for (Item i : itens) {
            if (saida.size() == MAX_ATIVIDADES) {
                break;
            }
            // mascara antes de cortar: um e-mail cortado ao meio escaparia do padrão
            saida.add(new Map<String, Object>{
                'data' => i.quando == null ? null : String.valueOf(i.quando.date()), 'tipo' => i.tipo,
                'texto' => AssistenteMascara.mascarar(i.texto, nomes).left(MAX_TEXTO)
            });
        }
        return saida;
    }

    private class Item implements Comparable {
        Datetime quando;
        String tipo;
        String texto;
        Item(Datetime quando, String tipo, String texto) {
            this.quando = quando;
            this.tipo = tipo;
            this.texto = texto;
        }
        public Integer compareTo(Object outro) {
            Datetime b = ((Item) outro).quando;
            if (quando == b) {
                return 0;
            }
            return b == null || (quando != null && quando > b) ? -1 : 1;
        }
    }
}
