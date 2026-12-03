/** Tira dado pessoal do texto antes de ele sair do Salesforce. Espelha assistente/mascarar.py. */
public with sharing class AssistenteMascara {
    private static final List<List<String>> PADROES = new List<List<String>>{
        new List<String>{ '[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+', '[email]' },
        new List<String>{ 'https?://\\S+', '[link]' },
        new List<String>{ '\\d{2}\\.?\\d{3}\\.?\\d{3}/?\\d{4}-?\\d{2}', '[cnpj]' },
        new List<String>{ '\\d{3}\\.\\d{3}\\.\\d{3}-\\d{2}', '[cpf]' },
        new List<String>{ '(\\+55 ?)?\\(?\\d{2}\\)? ?9?\\d{4}[- ]\\d{4}', '[telefone]' },
        new List<String>{ '(\\+55)?\\d{10,11}', '[telefone]' }
    };

    public static String mascarar(String texto, List<String> nomes) {
        if (String.isBlank(texto)) {
            return '';
        }
        for (List<String> p : PADROES) {
            texto = trocar(texto, '(?U)(?<!\\w)' + p[0] + '(?!\\w)', p[1]);
        }
        // nome inteiro antes do primeiro nome, senão sobra o sobrenome
        Map<Integer, Set<String>> porTamanho = new Map<Integer, Set<String>>();
        for (String n : nomes) {
            List<String> partes = new List<String>{ n };
            partes.addAll(n.split('\\s+'));
            for (String p : partes) {
                if (p.length() > 2) {
                    if (!porTamanho.containsKey(p.length())) {
                        porTamanho.put(p.length(), new Set<String>());
                    }
                    porTamanho.get(p.length()).add(p);
                }
            }
        }
        List<Integer> tamanhos = new List<Integer>(porTamanho.keySet());
        tamanhos.sort();
        for (Integer i = tamanhos.size() - 1; i >= 0; i--) {
            for (String p : porTamanho.get(tamanhos[i])) {
                texto = trocar(texto, '(?iuU)(?<!\\w)' + Pattern.quote(p) + '(?!\\w)', '[contato]');
            }
        }
        return texto;
    }

    private static String trocar(String texto, String padrao, String por) {
        return Pattern.compile(padrao).matcher(texto).replaceAll(Matcher.quoteReplacement(por));
    }
}
