/** Monta o pedido sem dado pessoal e confere a resposta da IA. Não chama nenhum serviço: quem decide é o vendedor. */
public with sharing class AssistenteDeVendas {
    public class Sugestao {
        @AuraEnabled public String resumo;
        @AuraEnabled public List<String> riscos;
        @AuraEnabled public String acao;
        @AuraEnabled public String motivo;
        @AuraEnabled public List<String> faltamDados;
        @AuraEnabled public List<String> numerosSemOrigem;
    }

    /** Texto para o vendedor copiar: instrução, formato e histórico já mascarado. */
    @AuraEnabled
    public static String pedido(Id oportunidadeId) {
        return recurso('AssistenteInstrucao') + '\n' + recurso('AssistenteFormato') + '\nHistórico:\n' + contexto(oportunidadeId);
    }

    /** Confere a resposta colada contra o histórico atual. Não grava nada. */
    @AuraEnabled
    public static Sugestao conferir(Id oportunidadeId, String resposta) {
        String contexto = contexto(oportunidadeId);
        Object bruto;
        try {
            bruto = JSON.deserializeUntyped(semCerca(resposta));
        } catch (Exception e) {
            throw erro('A resposta do assistente não está no formato pedido. Copie a resposta inteira.');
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

    private static String contexto(Id oportunidadeId) {
        try {
            return JSON.serialize(AssistenteContexto.montar(oportunidadeId));
        } catch (QueryException e) {
            throw erro('Você não tem acesso a esta oportunidade ou a algum campo que o assistente usa.');
        }
    }

    /** O chat costuma devolver o JSON dentro de ```json ... ```. */
    private static String semCerca(String texto) {
        String t = texto == null ? '' : texto.trim();
        return t.replaceFirst('^```(json)?\\s*', '').replaceFirst('\\s*```$', '');
    }

    private static String recurso(String nome) {
        return [SELECT Body FROM StaticResource WHERE Name = :nome LIMIT 1].Body.toString();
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
