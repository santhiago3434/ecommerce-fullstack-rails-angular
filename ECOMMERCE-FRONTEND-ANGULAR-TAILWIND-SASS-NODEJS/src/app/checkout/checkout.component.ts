import { Component, OnInit, Inject, PLATFORM_ID } from '@angular/core';
import { CommonModule, isPlatformBrowser } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../environments/environment';
import { CarrinhoService } from '../services/carrinho.service';

// Componentes dos Steps
import { ProgressBarComponent } from './progress-bar/progress-bar.component';
import { StepCartComponent } from './step-cart/step-cart.component';
import { StepAddressComponent } from './step-address/step-address.component';
import { StepDeliveryComponent } from './step-delivery/step-delivery.component';
import { StepPaymentComponent } from './step-payment/step-payment.component';
import { StepReviewComponent } from './step-review/step-review.component';
import { StepCompleteComponent } from './step-complete/step-complete.component';

@Component({
  selector: 'app-checkout',
  standalone: true,
  imports: [
    CommonModule,
    ProgressBarComponent,
    StepCartComponent,
    StepAddressComponent,
    StepDeliveryComponent,
    StepPaymentComponent,
    StepReviewComponent,
    StepCompleteComponent
  ],
  templateUrl: './checkout.component.html',
  styleUrls: []
})
export class CheckoutComponent implements OnInit {
  currentStep = 1;

  orderData: any = {
    total: 0,
    subtotal: 0,
    frete: 0,
    desconto: 0,
    cupomCodigo: '',
    user_id: null,
    status: 'pendente',
    emailCliente: '',
    address: {},
    cart: [] as any[],
    delivery: {},
    payment: '',
    cpf: ''
  };

  constructor(
    private http: HttpClient,
    private carrinhoService: CarrinhoService,
    @Inject(PLATFORM_ID) private platformId: Object
  ) { }

  ngOnInit(): void {
    if (isPlatformBrowser(this.platformId)) {
      this.orderData.cart = this.carrinhoService.obterCarrinho() || [];
      this.recalcularTotal();
    }
  }

  // Total a pagar = subtotal (produtos) + frete (entrega escolhida) − desconto (cupom do carrinho).
  recalcularTotal(): void {
    const itens: any[] = this.orderData.cart || [];

    // 1) Subtotal dos produtos
    this.orderData.subtotal = itens.reduce(
      (acc, item) => acc + (Number(item.preco) || 0) * (Number(item.quantidadeSelecionada || item.quantidade) || 1),
      0
    );

    // 2) Frete da entrega escolhida no checkout (step-delivery)
    this.orderData.frete = Number(this.orderData.delivery?.valor) || 0;

    // 3) Desconto do cupom aplicado no carrinho (guardado no localStorage)
    const cupom = this.lerCupom();
    this.orderData.cupomCodigo = cupom?.codigo || '';
    this.orderData.desconto = Math.min(Number(cupom?.desconto) || 0, this.orderData.subtotal);

    // 4) Total a pagar (nunca negativo)
    const total = this.orderData.subtotal + this.orderData.frete - this.orderData.desconto;
    this.orderData.total = total > 0 ? total : 0;
  }

  // Lê o cupom aplicado no carrinho (se houver), de forma segura.
  private lerCupom(): any {
    if (!isPlatformBrowser(this.platformId)) return null;
    try {
      return JSON.parse(localStorage.getItem('cupom_checkout') || 'null');
    } catch {
      return null;
    }
  }

  setCart(cart: any[]) {
    this.orderData.cart = cart || [];
    this.recalcularTotal();
  }

  setAddress(event: any) {
    // ⭐ separa o CPF do resto do endereço: CPF é campo próprio do pedido (NF-e/PIX)
    const { cpf, ...endereco } = event || {};
    this.orderData.cpf = cpf || '';
    this.orderData.address = endereco;
    this.currentStep = 3;
  }

  setDelivery(event: any) {
    this.orderData.delivery = event;
    this.recalcularTotal(); // o frete mudou → recalcula o total
    this.currentStep = 4;
  }

  setPayment(event: any) {
    // StepPayment emite { metodo, dados }
    this.orderData.payment = event?.metodo ?? event;
    this.currentStep = 5;
  }

  // Cria o pedido no backend (Rails)
  finalizarPedido() {
    const payload = {
      checkout: {
        total: this.orderData.total,
        user_id: this.orderData.user_id,
        status: 'pendente',
        payment: this.orderData.payment,
        emailCliente: this.orderData.emailCliente,
        address: JSON.stringify(this.orderData.address),
        cart: JSON.stringify(this.orderData.cart),
        delivery: JSON.stringify(this.orderData.delivery),
        cupom_codigo: this.orderData.cupomCodigo,
        desconto: this.orderData.desconto,
        cpf: this.orderData.cpf
      }
    };

    this.http.post<any>(`${environment.apiUrl}/checkouts`, payload).subscribe({
      next: (res) => {
        // Mercado Pago retorna a URL de pagamento -> redireciona
        if (res.url_pagamento) {
          if (isPlatformBrowser(this.platformId)) {
            window.location.href = res.url_pagamento;
          }
        } else {
          this.currentStep = 6;
        }
      },
      error: (err) => {
        console.error('Erro ao finalizar:', err);
        alert('Erro ao processar o pedido no servidor.');
      }
    });
  }

  goToStep(step: number) {
    this.currentStep = step;
  }
}