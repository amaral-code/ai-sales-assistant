/** Confere a resposta do modelo por código. Espelha assistente/verificar.py. */
public with sharing class AssistenteVerificador {
    public static final Set<String> ACOES = new Set<String>{
        'ligar', 'enviar_email', 'agendar_demonstracao', 'enviar_proposta', 'negociar_condicoes',
        'envolver_gestor', 'resolver_chamado', 'aguardar', 'encerrar'
    };
    private static final Set<String> CAMPOS = new Set<String>{ 'resumo', 'riscos', 'acao', 'motivo', 'faltam_dados' };

    public static Boolean formato(Object resposta) {
        if (!(resposta instanceof Map<String, Object>)) {
            return false;
        }
        Map<String, Object> r = (Map<String, Object>) resposta;
        if (r.keySet() != CAMPOS || !ACOES.contains(String.valueOf(r.get('acao')))) {
            return false;
        }
        for (String c : new List<String>{ 'resumo', 'motivo' }) {
            if (!(r.get(c) instanceof String) || String.isBlank((String) r.get(c))) {
                return false;
            }
        }
        for (String c : new List<String>{ 'riscos', 'faltam_dados' }) {
            if (!(r.get(c) instanceof List<Object>)) {
                return false;
            }
            for (Object o : (List<Object>) r.get(c)) {
                if (!(o instanceof String)) {
                    return false;
                }
            }
        }
        return ((List<Object>) r.get('riscos')).size() <= 3;
    }

    /** 15.480, 15480,00 e 15480.0 são o mesmo número; data vira os pedaços. */
    public static Set<String> numeros(String texto) {
        Set<String> saida = new Set<String>();
        Matcher m = Pattern.compile('\\d+(?:[.,]\\d+)*').matcher(texto);
        while (m.find()) {
            String n = m.group();
            if (Pattern.matches('\\d{1,3}(\\.\\d{3})+(,\\d+)?', n)) {
                n = n.replace('.', '');
            }
            n = n.replace(',', '.');
            List<String> partes = n.split('\\.');
            if (partes.size() > 2) {
                for (String p : partes) {
                    saida.add(semZeros(p));
                }
                continue;
            }
            String resto = partes.size() == 2 ? partes[1].replaceAll('0+$', '') : '';
            saida.add(semZeros(partes[0]) + (resto == '' ? '' : '.' + resto));
        }
        return saida;
    }

    public static List<String> semOrigem(Map<String, Object> r, String contexto) {
        List<String> textos = new List<String>{ (String) r.get('resumo'), (String) r.get('motivo') };
        for (Object o : (List<Object>) r.get('riscos')) {
            textos.add((String) o);
        }
        Set<String> sobra = numeros(String.join(textos, ' '));
        sobra.removeAll(numeros(contexto));
        List<String> saida = new List<String>(sobra);
        saida.sort();
        return saida;
    }

    private static String semZeros(String n) {
        String s = n.replaceAll('^0+', '');
        return s == '' ? '0' : s;
    }
}
