import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../services/auth.service';
import { WebauthnService } from '../../services/webauthn.service'; // 🆕 2C
import { FaceService } from '../../services/face.service'; // 🆕 Passo 3 (facial)

@Component({
  selector: 'app-change-password',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './change-password.component.html'
})
export class ChangePasswordComponent {
  senhaAtual = '';
  novaSenha = '';
  confirmacao = '';
  carregando = false;
  erro = '';
  mensagem = '';
  mostrarSenha = false;   // olhinho: alterna os campos de senha entre 'password' e 'text'

  // ⭐ 2C — estado do cadastro de biometria (WebAuthn)
  bioCarregando = false;
  bioErro = '';
  bioMensagem = '';

  // ⭐ Passo 3 — estado do cadastro facial
  rostoCarregando = false;
  rostoErro = '';
  rostoMsg = '';

  constructor(
    private auth: AuthService,
    private webauthn: WebauthnService, // 🆕 2C
    private face: FaceService // 🆕 Passo 3 (facial)
  ) {}

  alterar(): void {
    this.erro = '';
    this.mensagem = '';
    if (this.novaSenha !== this.confirmacao) {
      this.erro = 'As senhas não conferem.';
      return;
    }

    this.carregando = true;
    this.auth.changePassword(this.senhaAtual, this.novaSenha, this.confirmacao).subscribe({
      next: () => {
        this.carregando = false;
        this.mensagem = 'Senha alterada com sucesso.';
        this.senhaAtual = '';
        this.novaSenha = '';
        this.confirmacao = '';
      },
      error: (e) => {
        this.carregando = false;
        this.erro = e?.error?.errors?.[0] || 'Não foi possível alterar a senha. Confira a senha atual.';
      }
    });
  }

  // ⭐ Passo 3 — cadastra o rosto (abre a webcam)
  async cadastrarRosto(): Promise<void> {
    this.rostoErro = '';
    this.rostoMsg = '';
    if (!this.face.suportado) {
      this.rostoErro = 'Este dispositivo nao tem camera acessivel.';
      return;
    }
    this.rostoCarregando = true;
    try {
      await this.face.cadastrarRosto();
      this.rostoMsg = 'Rosto cadastrado! Agora voce pode entrar com reconhecimento facial.';
    } catch (e: any) {
      this.rostoErro = e?.name === 'cancelado'
        ? 'Cadastro cancelado.'
        : (e?.error?.error || e?.message || 'Nao foi possivel cadastrar o rosto.');
    } finally {
      this.rostoCarregando = false;
    }
  }

  // ⭐ 2C — cadastra o passkey deste aparelho (abre o Windows Hello / digital / PIN)
  async cadastrarBiometria(): Promise<void> {
    this.bioErro = '';
    this.bioMensagem = '';

    if (!this.webauthn.suportado) {
      this.bioErro = 'Este navegador/dispositivo não suporta biometria (WebAuthn).';
      return;
    }

    this.bioCarregando = true;
    try {
      await this.webauthn.registrarDispositivo('Meu dispositivo');
      this.bioMensagem = 'Dispositivo cadastrado! Se sua conta travar, você poderá desbloquear por aqui.';
    } catch (e: any) {
      // NotAllowedError = usuário fechou/cancelou o prompt de biometria
      this.bioErro = e?.name === 'NotAllowedError'
        ? 'Cadastro cancelado.'
        : (e?.error?.error || 'Não foi possível cadastrar a biometria.');
    } finally {
      this.bioCarregando = false;
    }
  }
}