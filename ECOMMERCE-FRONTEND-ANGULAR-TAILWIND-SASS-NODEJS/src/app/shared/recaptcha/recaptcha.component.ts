import { Component, EventEmitter, Output, Inject, PLATFORM_ID, AfterViewInit, ElementRef, ViewChild } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { environment } from '../../../environments/environment';

declare const turnstile: any;

@Component({
  selector: 'app-recaptcha',   // mantém o selector — login não precisa mudar
  standalone: true,
  template: '<div #box></div>'
})
export class RecaptchaComponent implements AfterViewInit {
  @ViewChild('box', { static: true }) box!: ElementRef;
  @Output() resolved = new EventEmitter<string | null>();

  // environment.recaptchaSiteKey agora guarda a SITE KEY do Turnstile
  readonly habilitado = !!environment.recaptchaSiteKey;
  private widgetId: any = null;

  constructor(@Inject(PLATFORM_ID) private platformId: Object) { }

  ngAfterViewInit(): void {
    if (!this.habilitado || !isPlatformBrowser(this.platformId)) return;
    this.carregarScript().then(() => this.renderizar());
  }

  private carregarScript(): Promise<void> {
    return new Promise((resolve) => {
      if (typeof turnstile !== 'undefined' && turnstile.render) { resolve(); return; }
      const existente = document.getElementById('turnstile-api');
      if (existente) { existente.addEventListener('load', () => resolve()); return; }
      const s = document.createElement('script');
      s.id = 'turnstile-api';
      s.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
      s.async = true;
      s.defer = true;
      s.onload = () => resolve();
      document.body.appendChild(s);
    });
  }

  private renderizar(): void {
    const tentar = () => {
      if (typeof turnstile === 'undefined' || !turnstile.render) { setTimeout(tentar, 200); return; }
      this.widgetId = turnstile.render(this.box.nativeElement, {
        sitekey: environment.recaptchaSiteKey,
        callback: (token: string) => this.resolved.emit(token),
        'expired-callback': () => this.resolved.emit(null),
        'error-callback': () => this.resolved.emit(null)
      });
    };
    tentar();
  }

  reset(): void {
    if (this.widgetId !== null && typeof turnstile !== 'undefined') {
      turnstile.reset(this.widgetId);
      this.resolved.emit(null);
    }
  }
}