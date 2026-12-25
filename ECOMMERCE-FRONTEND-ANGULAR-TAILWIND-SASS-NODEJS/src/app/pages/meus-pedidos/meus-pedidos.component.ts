import { Component, OnInit, Inject, PLATFORM_ID } from '@angular/core';
import { CommonModule, isPlatformBrowser } from '@angular/common';
import { PedidoService } from '../../services/pedido.service';
import { environment } from '../../../environments/environment';
import { forkJoin, of } from 'rxjs';
import { map, catchError } from 'rxjs/operators';

@Component({
  selector: 'app-meus-pedidos',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './meus-pedidos.component.html'
})
export class MeusPedidosComponent implements OnInit {
  pedidos: any[] = [];
  carregando = true;
  erro = '';

  // Seleção múltipla para exclusão em massa
  selecionados = new Set<number>();
  excluindoEmMassa = false;

  // Pedidos com o painel "Ver detalhes" aberto
  expandidos = new Set<number>();

  // PIX pendente: painel aberto e estado de carregamento por pedido
  pixAberto = new Set<number>();
  pixCarregando = new Set<number>();

  constructor(
    private pedidoService: PedidoService,
    @Inject(PLATFORM_ID) private platformId: Object
  ) { }

  ngOnInit(): void {
    if (!isPlatformBrowser(this.platformId)) return;

    this.pedidoService.listarPedidos().subscribe({
      next: (res) => {
        this.pedidos = res || [];
        this.carregando = false;
      },
      error: () => {
        this.erro = 'Não foi possível carregar seus pedidos.';
        this.carregando = false;
      }
    });
  }

  rastreio(p: any): string {
    return `PED-${p.id}`;
  }

  excluir(p: any, event: Event): void {
    event.stopPropagation();
    if (!confirm(`Excluir o pedido #${p.id}?`)) return;

    this.pedidoService.excluirPedido(p.id).subscribe({
      next: () => {
        this.pedidos = this.pedidos.filter(x => x.id !== p.id);
        this.selecionados.delete(p.id);
      },
      error: () => {
        alert('Não foi possível excluir o pedido.');
      }
    });
  }

  cancelar(p: any, event: Event): void {
    event.stopPropagation();
    if (!confirm(`Cancelar o pedido #${p.id}?`)) return;

    this.pedidoService.cancelarPedido(p.id).subscribe({
      next: () => { p.status = 'cancelado'; },        // o badge vira CANCELADO na hora
      error: (e) => { alert(e?.error?.error || 'Não foi possível cancelar o pedido.'); }
    });
  }

  continuarPix(p: any, event: Event): void {
    event.stopPropagation();
    if (p._pix) {                 // ja gerado: so alterna o painel
      this.pixAberto.has(p.id) ? this.pixAberto.delete(p.id) : this.pixAberto.add(p.id);
      return;
    }
    this.pixCarregando.add(p.id);
    this.pedidoService.regerarPix(p.id).subscribe({
      next: (res) => {
        p._pix = { copiaECola: res.pix_copia_e_cola, qrBase64: res.pix_qr_base64 };
        this.pixAberto.add(p.id);
        this.pixCarregando.delete(p.id);
      },
      error: () => {
        this.pixCarregando.delete(p.id);
        alert('Nao foi possivel gerar o PIX deste pedido.');
      }
    });
  }

  pixEstaAberto(p: any): boolean {
    return this.pixAberto.has(p.id);
  }

  copiarPix(p: any): void {
    navigator.clipboard.writeText(p?._pix?.copiaECola || '')
      .then(() => alert('Codigo PIX copiado!'));
  }

  continuarPagamento(p: any, event: Event): void {
    event.stopPropagation();
    if (p.url_pagamento) {
      window.location.href = p.url_pagamento;   // volta pro checkout do Mercado Pago
    } else {
      alert('Link de pagamento indisponível para este pedido.');
    }
  }

  // ---------- Ver detalhes (accordion) ----------

  estaExpandido(p: any): boolean {
    return this.expandidos.has(p.id);
  }

  toggleDetalhes(p: any, event: Event): void {
    event.stopPropagation();
    if (this.expandidos.has(p.id)) {
      this.expandidos.delete(p.id);
      return;
    }
    // Monta os detalhes só na primeira vez que abre (e guarda no próprio pedido).
    if (!p._detalhe) p._detalhe = this.montarDetalhe(p);
    this.expandidos.add(p.id);
  }

  // Link do PDF real da DANFE (backend). Ex.: /api/danfe/<chave>
  danfeUrl(p: any): string {
    return `${environment.apiUrl}/danfe/${p.nfe_chave_acesso}`;
  }

  // Parseia cart/address/delivery (que vêm como JSON string) e calcula o extrato.
  // depois
  // ⭐ LÓGICA — monta o extrato. Agora usa o desconto GUARDADO no pedido (e o código);
  //    se for pedido antigo (sem o campo), deduz por subtração. O arredondamento
  //    mata o "R$ 0,00" que vinha de resíduo de ponto flutuante.
  private montarDetalhe(p: any): any {
    const itens = this.parse(p.cart) || [];
    const endereco = this.parse(p.address) || {};
    const entrega = this.parse(p.delivery) || {};

    const subtotal = itens.reduce(
      (acc: number, it: any) => acc + (Number(it.preco) || 0) * (Number(it.quantidadeSelecionada || it.quantidade) || 1),
      0
    );
    const frete = Number(entrega?.valor) || 0;
    const total = Number(p.total) || 0;

    const bruto = Number(p.desconto) > 0 ? Number(p.desconto) : (subtotal + frete - total);
    const desconto = Math.max(0, Math.round(bruto * 100) / 100);
    const cupomCodigo = p.cupom_codigo || '';

    return { itens, endereco, entrega, subtotal, frete, desconto, cupomCodigo };
  }

  // Parse seguro: aceita objeto já parseado, string JSON ou nulo.
  private parse(valor: any): any {
    if (!valor) return null;
    if (typeof valor === 'object') return valor;
    try { return JSON.parse(valor); } catch { return null; }
  }

  // ---------- Seleção múltipla / exclusão em massa ----------

  estaSelecionado(p: any): boolean {
    return this.selecionados.has(p.id);
  }

  toggleSelecionado(p: any): void {
    if (this.selecionados.has(p.id)) {
      this.selecionados.delete(p.id);
    } else {
      this.selecionados.add(p.id);
    }
  }

  get algumSelecionado(): boolean {
    return this.selecionados.size > 0;
  }

  // true quando TODOS os pedidos da tela estão marcados (controla o "Selecionar todos")
  get todosSelecionados(): boolean {
    return this.pedidos.length > 0 && this.selecionados.size === this.pedidos.length;
  }

  toggleTodos(event: Event): void {
    const marcado = (event.target as HTMLInputElement).checked;
    this.selecionados.clear();
    if (marcado) {
      this.pedidos.forEach(p => this.selecionados.add(p.id));
    }
  }

  // Exclui apenas os pedidos marcados via checkbox.
  excluirSelecionados(): void {
    const ids = Array.from(this.selecionados);
    this.excluirVarios(ids, `Excluir ${ids.length} pedido(s) selecionado(s)? Esta ação não pode ser desfeita.`);
  }

  // Exclui TODOS os pedidos da tela, independente da seleção.
  excluirTodos(): void {
    const ids = this.pedidos.map(p => p.id);
    this.excluirVarios(ids, `Excluir TODOS os ${ids.length} pedido(s)? Esta ação não pode ser desfeita.`);
  }

  // Núcleo da exclusão em massa: uma chamada DELETE por pedido, em paralelo.
  // Uma falha isolada não aborta as demais; ao final removemos os que deram certo.
  private excluirVarios(ids: number[], mensagemConfirmacao: string): void {
    if (ids.length === 0 || this.excluindoEmMassa) return;
    if (!confirm(mensagemConfirmacao)) return;

    this.excluindoEmMassa = true;

    forkJoin(
      ids.map(id =>
        this.pedidoService.excluirPedido(id).pipe(
          map(() => ({ id, ok: true })),
          catchError(() => of({ id, ok: false }))
        )
      )
    ).subscribe((resultados) => {
      const removidos = resultados.filter(r => r.ok).map(r => r.id);
      this.pedidos = this.pedidos.filter(p => !removidos.includes(p.id));
      removidos.forEach(id => this.selecionados.delete(id));
      this.excluindoEmMassa = false;

      const falhas = resultados.length - removidos.length;
      if (falhas > 0) alert(`${falhas} pedido(s) não puderam ser excluídos. Tente novamente.`);
    });
  }
}