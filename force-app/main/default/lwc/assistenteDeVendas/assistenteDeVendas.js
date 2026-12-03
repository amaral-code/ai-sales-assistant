import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import sugerir from '@salesforce/apex/AssistenteDeVendas.sugerir';

const ACOES = {
    ligar: 'Ligar para o cliente',
    enviar_email: 'Enviar um e-mail',
    agendar_demonstracao: 'Agendar uma demonstração',
    enviar_proposta: 'Enviar a proposta',
    negociar_condicoes: 'Negociar condições',
    envolver_gestor: 'Envolver o gestor',
    resolver_chamado: 'Resolver o chamado de suporte',
    aguardar: 'Aguardar a data combinada',
    encerrar: 'Encerrar a oportunidade'
};

export default class AssistenteDeVendas extends LightningElement {
    @api recordId;
    sugestao;
    erro;
    carregando = false;

    // só chama o modelo no clique: abrir a tela não gasta uso nem envia dado
    async gerar() {
        this.carregando = true;
        this.erro = undefined;
        this.sugestao = undefined;
        try {
            this.sugestao = await sugerir({ oportunidadeId: this.recordId });
        } catch (e) {
            this.erro = e?.body?.message ?? 'Não foi possível gerar a sugestão.';
        } finally {
            this.carregando = false;
        }
    }

    fechar() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    get acao() {
        return ACOES[this.sugestao?.acao];
    }

    get temRiscos() {
        return this.sugestao?.riscos?.length > 0;
    }

    get temFaltas() {
        return this.sugestao?.faltamDados?.length > 0;
    }

    get semOrigem() {
        return this.sugestao?.numerosSemOrigem?.length ? this.sugestao.numerosSemOrigem.join(', ') : undefined;
    }

    get rotulo() {
        return this.sugestao ? 'Gerar de novo' : 'Gerar sugestão';
    }
}
