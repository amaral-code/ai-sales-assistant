/** Pede ao modelo um resumo e o próximo passo. Não grava nada: quem decide é o vendedor. */
public with sharing class AssistenteDeVendas {
    @TestVisible private static final String MODELO = 'gemini-3.5-flash-lite';

    public class Sugestao {
        @AuraEnabled public String resumo;
        @AuraEnabled public List<String> riscos;
        @AuraEnabled public String acao;
        @AuraEnabled public String motivo;
        @AuraEnabled public List<String> faltamDados;
        @AuraEnabled public List<String> numerosSemOrigem;
    }

    @AuraEnabled
    public static Sugestao sugerir(Id oportunidadeId) {
        String contexto;
        try {
            contexto = JSON.serialize(AssistenteContexto.montar(oportunidadeId));
        } catch (QueryException e) {
            throw erro('Você não tem acesso a esta oportunidade ou a algum campo que o assistente usa.');
        }
        HttpResponse resp;
        try {
            resp = new Http().send(requisicao(contexto));
        } catch (CalloutException e) {
            throw erro('O assistente não respondeu. Tente de novo em instantes.');
        }
        if (resp.getStatusCode() == 429) {
            throw erro('Limite de uso do assistente atingido. Tente mais tarde.');
        }
        if (resp.getStatusCode() != 200) {
            // o corpo do erro pode repetir o pedido: só o código vai para o log
            System.debug(LoggingLevel.ERROR, 'Assistente: HTTP ' + resp.getStatusCode());
            throw erro('O assistente não está disponível agora (código ' + resp.getStatusCode() + ').');
        }
        return ler(resp.getBody(), contexto);
    }

    @TestVisible
    private static Sugestao ler(String corpo, String contexto) {
        Object bruto;
        try {
            bruto = JSON.deserializeUntyped(texto(corpo));
        } catch (Exception e) {
            throw erro('A resposta do assistente veio incompleta. Tente de novo.');
        }
        if (!AssistenteVerificador.formato(bruto)) {
            throw erro('A resposta do assistente veio fora do formato e foi descartada.');
        }
        Map<String, Object> r = (Map<String, Object>) bruto;
        Sugestao s = new Sugestao();
        s.resumo = (String) r.get('resumo');
        s.acao = (String) r.get('acao');
        s.motivo = (String) r.get('motivo');
        s.riscos = lista(r.get('riscos'));
        s.faltamDados = lista(r.get('faltam_dados'));
        s.numerosSemOrigem = AssistenteVerificador.semOrigem(r, contexto);
        return s;
    }

    private static String texto(String corpo) {
        Map<String, Object> r = (Map<String, Object>) JSON.deserializeUntyped(corpo);
        if (r.get('status') != 'completed') {
            throw new JSONException('incompleta');
        }
        String saida = '';
        for (Object passo : (List<Object>) r.get('steps')) {
            Map<String, Object> p = (Map<String, Object>) passo;
            if (p.get('type') == 'model_output') {
                for (Object c : (List<Object>) p.get('content')) {
                    Map<String, Object> parte = (Map<String, Object>) c;
                    saida += parte.get('type') == 'text' ? (String) parte.get('text') : '';
                }
            }
        }
        return saida;
    }

    @TestVisible
    private static HttpRequest requisicao(String contexto) {
        Map<String, Object> texto = new Map<String, Object>{ 'type' => 'string' };
        Map<String, Object> textos = new Map<String, Object>{ 'type' => 'array', 'items' => texto };
        Map<String, Object> esquema = new Map<String, Object>{
            'type' => 'object',
            'properties' => new Map<String, Object>{
                'resumo' => texto, 'riscos' => textos, 'motivo' => texto, 'faltam_dados' => textos,
                'acao' => new Map<String, Object>{ 'type' => 'string', 'enum' => new List<String>(AssistenteVerificador.ACOES) }
            },
            'required' => new List<String>{ 'resumo', 'riscos', 'acao', 'motivo', 'faltam_dados' }
        };
        HttpRequest req = new HttpRequest();
        // a chave fica na credencial externa: o Apex nunca a lê
        req.setEndpoint('callout:Gemini_Assistente/v1beta/interactions');
        req.setMethod('POST');
        req.setTimeout(60000);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Api-Revision', '2026-05-20');
        req.setBody(JSON.serialize(new Map<String, Object>{
            'model' => MODELO, 'store' => false, 'system_instruction' => instrucao(), 'input' => contexto,
            'generation_config' => new Map<String, Object>{ 'max_output_tokens' => 2000, 'thinking_level' => 'low' },
            'response_format' => new Map<String, Object>{ 'type' => 'text', 'mime_type' => 'application/json', 'schema' => esquema }
        }));
        return req;
    }

    private static String instrucao() {
        return [SELECT Body FROM StaticResource WHERE Name = 'AssistenteInstrucao' LIMIT 1].Body.toString();
    }

    private static List<String> lista(Object o) {
        List<String> saida = new List<String>();
        for (Object x : (List<Object>) o) {
            saida.add((String) x);
        }
        return saida;
    }

    private static AuraHandledException erro(String mensagem) {
        AuraHandledException e = new AuraHandledException(mensagem);
        e.setMessage(mensagem);
        return e;
    }
}
