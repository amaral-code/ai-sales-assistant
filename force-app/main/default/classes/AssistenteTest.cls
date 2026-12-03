@IsTest
private class AssistenteTest {
    private class Falso implements HttpCalloutMock {
        Integer codigo;
        String corpo;
        HttpRequest recebida;
        Falso(Integer codigo, String corpo) {
            this.codigo = codigo;
            this.corpo = corpo;
        }
        public HttpResponse respond(HttpRequest req) {
            recebida = req;
            HttpResponse r = new HttpResponse();
            r.setStatusCode(codigo);
            r.setBody(corpo);
            return r;
        }
    }

    private static Map<String, Object> casos() {
        return (Map<String, Object>) JSON.deserializeUntyped(
            [SELECT Body FROM StaticResource WHERE Name = 'AssistenteCasos'].Body.toString());
    }

    private static String resposta(String resumo, String acao) {
        String dentro = JSON.serialize(new Map<String, Object>{
            'resumo' => resumo, 'riscos' => new List<String>{ 'prazo' }, 'acao' => acao, 'motivo' => 'o cliente pediu',
            'faltam_dados' => new List<String>() });
        return JSON.serialize(new Map<String, Object>{ 'status' => 'completed', 'steps' => new List<Object>{
            new Map<String, Object>{ 'type' => 'model_output', 'content' => new List<Object>{
                new Map<String, Object>{ 'type' => 'text', 'text' => dentro } } } } });
    }

    private static Opportunity criar() {
        Account a = new Account(Name = 'Empresa Teste do Assistente');
        insert a;
        insert new Contact(AccountId = a.Id, FirstName = 'Zulmira', LastName = 'Testadora');
        Opportunity o = new Opportunity(Name = 'Teste do Assistente', AccountId = a.Id, StageName = 'Proposta',
            CloseDate = Date.today().addDays(10), Amount = 15480);
        insert o;
        insert new Task(WhatId = o.Id, Subject = 'Retorno', Status = 'Completed',
            Description = 'Zulmira Testadora pediu preço: zulmira@empresa.example, (11) 91234-5678');
        return o;
    }

    @IsTest
    static void mesmaRespostaQueOPython() {
        Map<String, Object> c = casos();
        for (Object x : (List<Object>) c.get('mascarar')) {
            Map<String, Object> m = (Map<String, Object>) x;
            List<String> nomes = new List<String>();
            for (Object n : (List<Object>) m.get('nomes')) {
                nomes.add((String) n);
            }
            Assert.areEqual(m.get('saida'), AssistenteMascara.mascarar((String) m.get('texto'), nomes));
        }
        for (Object x : (List<Object>) c.get('numeros')) {
            Map<String, Object> m = (Map<String, Object>) x;
            List<String> obtido = new List<String>(AssistenteVerificador.numeros((String) m.get('texto')));
            obtido.sort();
            Assert.areEqual(JSON.serialize(m.get('saida')), JSON.serialize(obtido), (String) m.get('texto'));
        }
        for (Object x : (List<Object>) c.get('formato')) {
            Map<String, Object> m = (Map<String, Object>) x;
            Assert.areEqual(m.get('saida'), AssistenteVerificador.formato(m.get('resposta')), JSON.serialize(m));
        }
        Assert.isFalse(AssistenteVerificador.formato('texto'));
        Assert.areEqual('', AssistenteMascara.mascarar(null, new List<String>()));
    }

    @IsTest
    static void sugereSemMandarDadoPessoal() {
        Opportunity o = criar();
        Falso f = new Falso(200, resposta('Cliente pediu preço. Vale 15.480 e 777.', 'enviar_proposta'));
        Test.setMock(HttpCalloutMock.class, f);
        Test.startTest();
        AssistenteDeVendas.Sugestao s = AssistenteDeVendas.sugerir(o.Id);
        Test.stopTest();
        Assert.areEqual('enviar_proposta', s.acao);
        Assert.areEqual(new List<String>{ '777' }, s.numerosSemOrigem);
        String enviado = f.recebida.getBody();
        for (String p : new List<String>{ 'Zulmira', 'Testadora', 'zulmira@', '91234', 'Empresa Teste' }) {
            Assert.isFalse(enviado.contains(p), p);
        }
        Assert.isTrue(enviado.contains('[contato] pediu preço: [email], [telefone]'), enviado);
        Map<String, Object> corpo = (Map<String, Object>) JSON.deserializeUntyped(enviado);
        Assert.areEqual(false, corpo.get('store'));
        Assert.isNull(f.recebida.getHeader('x-goog-api-key'));
    }

    @IsTest
    static void falhasViramMensagemClara() {
        Opportunity o = criar();
        Test.startTest();
        for (Falso f : new List<Falso>{ new Falso(429, ''), new Falso(500, '{"segredo":1}'), new Falso(200, 'não é json'),
                new Falso(200, '{"status":"incomplete","steps":[]}'), new Falso(200, resposta('a', 'dar_desconto')) }) {
            Test.setMock(HttpCalloutMock.class, f);
            try {
                AssistenteDeVendas.sugerir(o.Id);
                Assert.fail('devia falhar: ' + f.corpo);
            } catch (AuraHandledException e) {
                Assert.isFalse(e.getMessage().contains('segredo'));
                Assert.isTrue(e.getMessage().toLowerCase().contains('assistente'), e.getMessage());
            }
        }
        Test.stopTest();
    }

    @IsTest
    static void oportunidadeSemNadaNaoQuebra() {
        Opportunity o = new Opportunity(Name = 'Vazia', StageName = 'Qualificação', CloseDate = Date.today());
        insert o;
        Map<String, Object> c = AssistenteContexto.montar(o.Id);
        Assert.areEqual(0, ((List<Object>) c.get('atividades')).size());
        Assert.isNull(c.get('score_do_lead'));
    }

    @IsTest
    static void quemNaoVeAOportunidadeNaoRecebeNada() {
        Opportunity o = criar();
        Profile p = [SELECT Id FROM Profile WHERE UserType = 'Standard' AND PermissionsViewAllData = FALSE AND PermissionsApiEnabled = TRUE
                     AND UserLicense.Name = 'Salesforce Platform' LIMIT 1];
        String marca = String.valueOf(Crypto.getRandomLong()).replace('-', '');
        User u = new User(ProfileId = p.Id, LastName = 'Sem acesso', Alias = 'semac', Email = 'teste@novatech.example',
            Username = 'semacesso' + marca + '@novatech.example', TimeZoneSidKey = 'America/Sao_Paulo', LocaleSidKey = 'pt_BR',
            LanguageLocaleKey = 'pt_BR', EmailEncodingKey = 'UTF-8');
        System.runAs(u) {
            Falso f = new Falso(200, resposta('a', 'ligar'));
            Test.setMock(HttpCalloutMock.class, f);
            try {
                AssistenteDeVendas.sugerir(o.Id);
                Assert.fail('devia falhar');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('acesso'), e.getMessage());
            }
            Assert.isNull(f.recebida);
        }
    }
}
