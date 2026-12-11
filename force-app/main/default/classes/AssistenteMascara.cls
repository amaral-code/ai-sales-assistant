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
    // quem escreve nem sempre põe acento: "Cecilia" tem de casar com "Cecília" (as mesmas tabelas do Python)
    private static final Map<String, String> ACENTOS = new Map<String, String>{
        'a' => 'áàâãä', 'e' => 'éèêë', 'i' => 'íìîï', 'o' => 'óòôõö', 'u' => 'úùûü', 'c' => 'ç', 'n' => 'ñ'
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
                    porTamanho.get(p.length()).add(padrao(p));
                }
            }
        }
        List<Integer> tamanhos = new List<Integer>(porTamanho.keySet());
        tamanhos.sort();
        for (Integer i = tamanhos.size() - 1; i >= 0; i--) {
            for (String p : porTamanho.get(tamanhos[i])) {
                texto = trocar(texto, '(?iuU)(?<!\\w)' + p + '(?!\\w)', '[contato]');
            }
        }
        return texto;
    }

    @TestVisible
    private static String semAcento(String s) {
        String saida = '';
        for (Integer i = 0; i < s.length(); i++) {
            String ch = s.substring(i, i + 1);
            String base = ch;
            for (String b : ACENTOS.keySet()) {
                if (ACENTOS.get(b).contains(ch)) {
                    base = b;
                } else if (ACENTOS.get(b).toUpperCase().contains(ch)) {
                    base = b.toUpperCase();
                }
            }
            saida += base;
        }
        return saida;
    }

    /** O nome, sem acento, com cada vogal, c e n casando com qualquer acento. */
    private static String padrao(String nome) {
        String base = semAcento(nome).toLowerCase();
        String saida = '';
        for (Integer i = 0; i < base.length(); i++) {
            String ch = base.substring(i, i + 1);
            saida += ACENTOS.containsKey(ch) ? '[' + ch + ACENTOS.get(ch) + ']' : Pattern.quote(ch);
        }
        return saida;
    }

    private static String trocar(String texto, String padrao, String por) {
        return Pattern.compile(padrao).matcher(texto).replaceAll(Matcher.quoteReplacement(por));
    }
}
