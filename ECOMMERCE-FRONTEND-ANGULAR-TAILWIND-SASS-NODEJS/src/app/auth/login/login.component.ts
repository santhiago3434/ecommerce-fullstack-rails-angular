import { Component, OnInit, ViewChild } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { AuthService } from '../../services/auth.service';
import { WebauthnService } from '../../services/webauthn.service'; // 🆕 2D
import { FaceService } from '../../services/face.service'; // 🆕 Passo 3 (facial)
import { environment } from '../../../environments/environment';
import { RecaptchaComponent } from '../../shared/recaptcha/recaptcha.component';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [CommonModule, FormsModule, RouterLink, RecaptchaComponent],
  templateUrl: './login.component.html'
})
export class LoginComponent implements OnInit {
  email = '';
  senha = '';
  carregando = false;
  erro = '';
  mostrarSenha = false;   // olhinho: alterna o input entre 'password' e 'text'

  captchaToken: string | null = null;
  readonly recaptchaAtivo = !!environment.recaptchaSiteKey;

  // ⭐ 2D — estado do desbloqueio por dispositivo (WebAuthn)
  contaBloqueada = false;
  desbloqueando = false;
  desbloqueioMsg = '';

  @ViewChild(RecaptchaComponent) recaptcha?: RecaptchaComponent;

  private returnUrl = '/home';

  constructor(
    private auth: AuthService,
    private router: Router,
    private route: ActivatedRoute,
    private webauthn: WebauthnService, // 🆕 2D
    private face: FaceService // 🆕 Passo 3 (facial)
  ) {}

  ngOnInit(): void {
    this.returnUrl = this.route.snapshot.queryParamMap.get('returnUrl') || '/home';
  }

  entrar(): void {
    this.erro = '';
    this.desbloqueioMsg = '';

    if (this.recaptchaAtivo && !this.captchaToken) {
      this.erro = 'Confirme que você não é um robô.';
      return;
    }

    this.carregando = true;
    this.auth.login(this.email, this.senha, this.captchaToken || undefined).subscribe({
      next: () => {
        this.carregando = false;
        this.router.navigateByUrl(this.returnUrl);
      },
      error: (e) => {
        this.carregando = false;
        // ⭐ 2D: conta travada -> o backend manda code:'locked' -> oferecemos o desbloqueio
        this.contaBloqueada = e?.error?.code === 'locked';
        // mostra a mensagem do backend (ex.: "confirme seu e-mail" / "conta bloqueada")
        this.erro = e?.error?.error || e?.error?.errors?.[0] || 'E-mail ou senha inválidos.';
        this.captchaToken = null;
        this.recaptcha?.reset();
      }
    });
  }

  // ⭐ Login por biometria (passwordless): a digital/PIN substitui a senha
  async entrarComBiometria(): Promise<void> {
    this.erro = '';
    this.desbloqueioMsg = '';

    if (!this.email) {
      this.erro = 'Informe seu e-mail no campo acima primeiro.';
      return;
    }
    if (!this.webauthn.suportado) {
      this.erro = 'Este navegador/dispositivo nao suporta biometria (WebAuthn).';
      return;
    }

    this.carregando = true;
    try {
      await this.webauthn.loginComBiometria(this.email);
      this.router.navigateByUrl(this.returnUrl);
    } catch (e: any) {
      this.erro = e?.name === 'NotAllowedError'
        ? 'Login por biometria cancelado.'
        : (e?.error?.error || 'Nao foi possivel entrar por biometria. Este aparelho tem biometria cadastrada nesta conta?');
    } finally {
      this.carregando = false;
    }
  }

  // ⭐ Passo 3 — login por reconhecimento facial (sem senha)
  async entrarComRosto(): Promise<void> {
    this.erro = '';
    this.desbloqueioMsg = '';
    if (!this.email) {
      this.erro = 'Informe seu e-mail no campo acima primeiro.';
      return;
    }
    if (!this.face.suportado) {
      this.erro = 'Este dispositivo nao tem camera acessivel.';
      return;
    }
    this.carregando = true;
    try {
      await this.face.entrarComRosto(this.email);
      this.router.navigateByUrl(this.returnUrl);
    } catch (e: any) {
      this.erro = e?.name === 'cancelado'
        ? 'Login facial cancelado.'
        : (e?.error?.error || e?.message || 'Rosto nao reconhecido ou nao cadastrado nesta conta.');
    } finally {
      this.carregando = false;
    }
  }

  // ⭐ 2D — destrava a conta provando que é o dono do aparelho (passa a biometria)
  async desbloquearComDispositivo(): Promise<void> {
    this.erro = '';
    this.desbloqueioMsg = '';

    if (!this.email) {
      this.erro = 'Informe seu e-mail no campo acima primeiro.';
      return;
    }
    if (!this.webauthn.suportado) {
      this.erro = 'Este navegador/dispositivo não suporta biometria (WebAuthn).';
      return;
    }

    this.desbloqueando = true;
    try {
      await this.webauthn.desbloquear(this.email);
      this.contaBloqueada = false;
      this.erro = '';
      this.desbloqueioMsg = 'Conta desbloqueada! Pode entrar com sua senha agora.';
    } catch (e: any) {
      // NotAllowedError = usuário cancelou/fechou o prompt de biometria
      this.erro = e?.name === 'NotAllowedError'
        ? 'Desbloqueio cancelado.'
        : (e?.error?.error || 'Não foi possível desbloquear. Este aparelho tem biometria cadastrada nesta conta?');
    } finally {
      this.desbloqueando = false;
    }
  }
}
