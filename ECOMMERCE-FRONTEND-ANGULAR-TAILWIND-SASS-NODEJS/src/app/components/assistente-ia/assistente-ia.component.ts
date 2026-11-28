import { Component, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AssistenteService, ProdutoRecomendado } from '../../services/assistente.service';
import { CarrinhoService } from '../../services/carrinho.service';
import { ProdutosService } from '../../services/produtos.service';

interface Mensagem {
  autor: 'user' | 'ia';
  texto: string;
  produtos?: ProdutoRecomendado[];
}

@Component({
  selector: 'app-assistente-ia',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './assistente-ia.component.html',
  styleUrls: ['./assistente-ia.component.scss'],
})
export class AssistenteIaComponent {
  aberto = signal(false);
  carregando = signal(false);
  itensNoCarrinho = signal(0);
  entrada = '';

  mensagens = signal<Mensagem[]>([
    {
      autor: 'ia',
      texto:
        'Olá! Sou o assistente da Proway 🤖 Me diga o que você procura — ' +
        'ex.: "um notebook até R$ 3 mil" ou "um servidor para 50 usuários".',
    },
  ]);

  constructor(
    private assistente: AssistenteService,
    private carrinho: CarrinhoService,
    private produtos: ProdutosService,
    private router: Router,
  ) {}

  toggle(): void {
    this.aberto.update((v) => !v);
  }

  enviar(): void {
    const texto = this.entrada.trim();
    if (!texto || this.carregando()) return;

    this.mensagens.update((m) => [...m, { autor: 'user', texto }]);
    this.entrada = '';
    this.carregando.set(true);

    this.assistente.perguntar(texto).subscribe({
      next: (r) => {
        this.mensagens.update((m) => [
          ...m,
          { autor: 'ia', texto: r.resposta, produtos: r.produtos },
        ]);
        this.carregando.set(false);
      },
      error: () => {
        this.mensagens.update((m) => [
          ...m,
          { autor: 'ia', texto: 'Ops, tive um problema para responder agora. Tente novamente em instantes.' },
        ]);
        this.carregando.set(false);
      },
    });
  }

  // Busca o produto COMPLETO no catálogo do front (com imagem) e adiciona ao carrinho.
  adicionarAoCarrinho(produtoId: number): void {
    const produto = this.produtos.getById(produtoId);
    if (!produto) return;
    this.carrinho.adicionarAoCarrinho({ ...produto, quantidadeSelecionada: 1 });
    this.itensNoCarrinho.update((n) => n + 1);
    this.mensagens.update((m) => [
      ...m,
      { autor: 'ia', texto: '✅ "' + produto.nome + '" foi adicionado ao carrinho!' },
    ]);
  }

  finalizarCompra(): void {
    this.aberto.set(false);
    this.router.navigate(['/carrinho']);
  }
}
