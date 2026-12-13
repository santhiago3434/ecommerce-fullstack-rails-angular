import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { environment } from '../../environments/environment';

// ⭐ LÓGICA: fala com o backend e traduz os dados do WebAuthn.
// O navegador trabalha com ArrayBuffer; o Rails manda/espera base64url.
// Este service faz a ponte (converter pra lá e pra cá) nas duas pontas:
// cadastro (create) e desbloqueio (get).
@Injectable({ providedIn: 'root' })
export class WebauthnService {
  private readonly apiUrl = environment.apiUrl;

  constructor(private http: HttpClient) {}

  // 🔁 o aparelho/navegador suporta WebAuthn? (precisa de https ou localhost)
  get suportado(): boolean {
    return typeof window !== 'undefined' && !!window.PublicKeyCredential;
  }

  // ── CADASTRO (usuário logado) — usado no 2C ─────────────────────
  async registrarDispositivo(nickname: string): Promise<void> {
    // 1) pede o desafio ao backend
    const options: any = await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/register/options`, {})
    );
    // 2) converte os campos base64url -> ArrayBuffer que o navegador exige
    options.challenge = this.paraBuffer(options.challenge);
    options.user.id = this.paraBuffer(options.user.id);
    (options.excludeCredentials || []).forEach((c: any) => (c.id = this.paraBuffer(c.id)));
    // 3) ⭐ aqui ABRE o Windows Hello / digital / PIN e cria o passkey
    const cred: any = await navigator.credentials.create({ publicKey: options });
    // 4) devolve assinado -> backend verifica e salva
    await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/register/verify`, {
        credential: this.credParaJson(cred),
        nickname
      })
    );
  }

  // ── DESBLOQUEIO (público) — já deixo pronto pro 2D ──────────────
  async desbloquear(email: string): Promise<void> {
    const options: any = await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/unlock/options`, { email })
    );
    options.challenge = this.paraBuffer(options.challenge);
    (options.allowCredentials || []).forEach((c: any) => (c.id = this.paraBuffer(c.id)));
    const cred: any = await navigator.credentials.get({ publicKey: options });
    await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/unlock/verify`, {
        email,
        credential: this.credParaJson(cred)
      })
    );
  }

  // ── LOGIN SEM SENHA (passwordless) — usado na tela de login ──
  async loginComBiometria(email: string): Promise<void> {
    const options: any = await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/login/options`, { email })
    );
    options.challenge = this.paraBuffer(options.challenge);
    (options.allowCredentials || []).forEach((c: any) => (c.id = this.paraBuffer(c.id)));

    const cred: any = await navigator.credentials.get({ publicKey: options });

    const resp: any = await firstValueFrom(
      this.http.post(`${this.apiUrl}/webauthn/login/verify`,
        { email, credential: this.credParaJson(cred) },
        { observe: 'response' })
    );

    // ⭐ salva a sessao (mesmas chaves do AuthService). Aqui e sempre browser.
    const auth = resp.headers.get('Authorization');
    if (auth) localStorage.setItem('auth_token', auth.replace(/^Bearer\s+/i, ''));
    const user = resp.body?.user;
    if (user) localStorage.setItem('auth_user', JSON.stringify(user));
  }

  // ── helpers base64url <-> ArrayBuffer (🔁 boilerplate) ──────────
  private paraBuffer(b64url: string): ArrayBuffer {
    const b64 = b64url.replace(/-/g, '+').replace(/_/g, '/');
    const pad = b64.length % 4 ? '='.repeat(4 - (b64.length % 4)) : '';
    const bin = atob(b64 + pad);
    const bytes = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
    return bytes.buffer;
  }

  private paraB64url(buf: ArrayBuffer): string {
    const bytes = new Uint8Array(buf);
    let bin = '';
    for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
    return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '');
  }

  // monta o JSON que o webauthn-ruby espera (campos em base64url)
  private credParaJson(cred: any): any {
    const r = cred.response;
    const json: any = {
      id: cred.id,
      rawId: this.paraB64url(cred.rawId),
      type: cred.type,
      response: { clientDataJSON: this.paraB64url(r.clientDataJSON) }
    };
    if (r.attestationObject) {                 // cadastro (create)
      json.response.attestationObject = this.paraB64url(r.attestationObject);
    } else {                                   // desbloqueio (get)
      json.response.authenticatorData = this.paraB64url(r.authenticatorData);
      json.response.signature = this.paraB64url(r.signature);
      json.response.userHandle = r.userHandle ? this.paraB64url(r.userHandle) : null;
    }
    return json;
  }
}
