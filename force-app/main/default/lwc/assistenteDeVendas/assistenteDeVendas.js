import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import montarPedido from '@salesforce/apex/AssistenteDeVendas.pedido';
import conferirResposta from '@salesforce/apex/AssistenteDeVendas.conferir';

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
    aviso;
    pedido;
    resposta = '';
    carregando = false;

    async copiar() {
        await this.executar(async () => {
            this.pedido = await montarPedido({ oportunidadeId: this.recordId });
            try {
                await navigator.clipboard.writeText(this.pedido);
                this.aviso = 'Pedido copiado.';
            } catch {
                // sem permissão de área de transferência, o texto fica na tela
                this.aviso = 'Selecione o pedido abaixo e copie.';
            }
        });
    }

    async conferir() {
        this.sugestao = undefined;
        await this.executar(async () => {
            this.sugestao = await conferirResposta({ oportunidadeId: this.recordId, resposta: this.resposta });
        });
    }

    // resposta alterada invalida a conferência anterior
    mudar(evento) {
        this.resposta = evento.detail.value;
        this.sugestao = undefined;
        this.erro = undefined;
    }

    async executar(tarefa) {
        this.carregando = true;
        this.erro = undefined;
        try {
            await tarefa();
        } catch (e) {
            this.erro = e?.body?.message ?? 'Não foi possível concluir.';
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

    get semResposta() {
        return this.carregando || !this.resposta?.trim();
    }
}
