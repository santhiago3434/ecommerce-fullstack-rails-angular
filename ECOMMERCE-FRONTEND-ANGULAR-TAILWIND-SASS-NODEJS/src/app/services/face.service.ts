import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { environment } from '../../environments/environment';

// ════════════════════════════════════════════════════════════════
//  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = boilerplate
// ════════════════════════════════════════════════════════════════
// Reconhecimento facial (POC) com face-api.js (CDN).
// Moldura oval com cores AO VIVO + captura automática:
//   branca = procurando | amarela = aproxime | verde = captura sozinho
// ⚠️ POC de vitrine: burlável por foto/vídeo, mexe com biometria (LGPD).
@Injectable({ providedIn: 'root' })
export class FaceService {
  private readonly apiUrl = environment.apiUrl;
  private readonly LIB = 'https://cdn.jsdelivr.net/npm/@vladmandic/face-api@1.7.15/dist/face-api.js';
  private readonly MODELS = 'https://cdn.jsdelivr.net/npm/@vladmandic/face-api@1.7.15/model';
  private modelosProntos = false;

  constructor(private http: HttpClient) {}

  get suportado(): boolean {
    return typeof navigator !== 'undefined' && !!navigator.mediaDevices?.getUserMedia;
  }

  // ⭐ carrega a lib (via <script>) e os 3 modelos de IA — só na 1ª vez
  private async carregarFaceApi(): Promise<any> {
    if (!(window as any).faceapi) {
      await new Promise<void>((resolve, reject) => {
        const s = document.createElement('script');
        s.src = this.LIB;
        s.onload = () => resolve();
        s.onerror = () => reject(new Error('Falha ao carregar a biblioteca de rosto (CDN).'));
        document.head.appendChild(s);
      });
    }
    const faceapi = (window as any).faceapi;
    if (!this.modelosProntos) {
      await faceapi.nets.tinyFaceDetector.loadFromUri(this.MODELS);
      await faceapi.nets.faceLandmark68Net.loadFromUri(this.MODELS);
      await faceapi.nets.faceRecognitionNet.loadFromUri(this.MODELS);
      this.modelosProntos = true;
    }
    return faceapi;
  }

  // ⭐ webcam com moldura oval que muda de cor AO VIVO + captura automática
  private async capturarDescriptor(titulo: string): Promise<number[]> {
    const faceapi = await this.carregarFaceApi();

    const overlay = document.createElement('div');
    overlay.style.cssText = 'position:fixed;inset:0;z-index:9999;background:rgba(0,0,0,.9);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;padding:16px;';
    const h = document.createElement('p');
    h.textContent = titulo;
    h.style.cssText = 'color:#fff;font:600 16px system-ui;text-align:center;';

    const wrap = document.createElement('div');
    wrap.style.cssText = 'position:relative;width:min(84vw,360px);aspect-ratio:3/4;border-radius:20px;overflow:hidden;background:#000;box-shadow:0 10px 40px rgba(0,0,0,.5);';
    const video = document.createElement('video');
    video.autoplay = true; video.muted = true; (video as any).playsInline = true;
    video.style.cssText = 'width:100%;height:100%;object-fit:cover;transform:scaleX(-1);';
    // ⭐ o oval: a cor da borda muda ao vivo; box-shadow gigante escurece o resto
    const oval = document.createElement('div');
    const BRANCO = 'rgba(255,255,255,.95)', AMARELO = '#fbbf24', VERDE = '#22c55e';
    oval.style.cssText = 'position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);width:62%;height:74%;border:3px solid ' + BRANCO + ';border-radius:50%;box-shadow:0 0 0 2000px rgba(0,0,0,.5);pointer-events:none;transition:border-color .2s;';
    wrap.append(video, oval);

    const status = document.createElement('p');
    status.style.cssText = 'color:#fde68a;font:500 14px system-ui;min-height:20px;text-align:center;';
    status.textContent = 'Centralize o rosto na moldura';

    const btns = document.createElement('div');
    btns.style.cssText = 'display:flex;gap:12px;';
    const bCap = document.createElement('button');
    bCap.textContent = 'Capturar';
    bCap.style.cssText = 'background:#1f2937;color:#fff;font:600 15px system-ui;padding:10px 22px;border:0;border-radius:12px;cursor:pointer;';
    const bCan = document.createElement('button');
    bCan.textContent = 'Cancelar';
    bCan.style.cssText = 'background:#e5e7eb;color:#111;font:600 15px system-ui;padding:10px 22px;border:0;border-radius:12px;cursor:pointer;';
    btns.append(bCap, bCan);
    overlay.append(h, wrap, status, btns);
    document.body.appendChild(overlay);

    let stream: MediaStream;
    try {
      stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'user' } });
    } catch {
      overlay.remove();
      throw new Error('Não consegui acessar a câmera. Dê permissão no navegador.');
    }
    video.srcObject = stream;
    try { await video.play(); } catch { /* autoplay cobre */ }

    return new Promise<number[]>((resolve, reject) => {
      let concluido = false;   // 🔁 trava pra não capturar/resolver duas vezes
      let bons = 0;            // 🔁 leituras boas consecutivas (p/ auto-captura)
      let loopTimer: any;

      const parar = () => { clearTimeout(loopTimer); stream.getTracks().forEach(t => t.stop()); overlay.remove(); };

      // ⭐ captura "de verdade" (extrai os 128 números). Chamada no clique OU no auto.
      const capturar = async () => {
        if (concluido) return;
        clearTimeout(loopTimer);
        status.textContent = 'Capturando...';
        bCap.disabled = true;
        try {
          const det = await faceapi
            .detectSingleFace(video, new faceapi.TinyFaceDetectorOptions())
            .withFaceLandmarks()
            .withFaceDescriptor();
          if (!det) {
            status.textContent = 'Rosto saiu da moldura. Centralize e aguarde.';
            bCap.disabled = false; bons = 0; loopTimer = setTimeout(loop, 350); return;
          }
          concluido = true; parar();
          resolve(Array.from(det.descriptor as Float32Array).map(Number));
        } catch {
          status.textContent = 'Erro ao analisar. Tente de novo.';
          bCap.disabled = false; bons = 0; loopTimer = setTimeout(loop, 350);
        }
      };

      // ⭐ loop AO VIVO: só detecta se existe rosto e quão perto está -> cor + auto
      const loop = async () => {
        if (concluido) return;
        try {
          const d = await faceapi.detectSingleFace(video, new faceapi.TinyFaceDetectorOptions({ inputSize: 224 }));
          if (d && video.videoWidth) {
            const rel = d.box.width / video.videoWidth; // fração da largura = "quão perto"
            if (rel > 0.20) {
              oval.style.borderColor = VERDE; bons++;
              status.textContent = bons >= 3 ? 'Perfeito! Capturando...' : 'Rosto no ponto — segure assim';
              if (bons >= 3) { capturar(); return; } // 🟢 auto-captura após ~1s no ponto
            } else {
              oval.style.borderColor = AMARELO; bons = 0;
              status.textContent = 'Aproxime um pouco o rosto';
            }
          } else {
            oval.style.borderColor = BRANCO; bons = 0;
            status.textContent = 'Centralize o rosto na moldura';
          }
        } catch { /* ignora frame com erro */ }
        loopTimer = setTimeout(loop, 350);
      };

      bCan.onclick = () => { if (concluido) return; concluido = true; parar(); reject({ name: 'cancelado' }); };
      bCap.onclick = () => capturar();
      loopTimer = setTimeout(loop, 500); // dá um tempinho pro vídeo começar
    });
  }

  // CADASTRO (logado) — salva o rosto na conta
  async cadastrarRosto(): Promise<void> {
    const descriptor = await this.capturarDescriptor('Cadastro do rosto');
    await firstValueFrom(this.http.post(`${this.apiUrl}/face/enroll`, { descriptor }));
  }

  // LOGIN (público) — compara o rosto e, se bater, loga sem senha
  async entrarComRosto(email: string): Promise<void> {
    const descriptor = await this.capturarDescriptor('Entrar com o rosto');
    const resp: any = await firstValueFrom(
      this.http.post(`${this.apiUrl}/face/login`, { email, descriptor }, { observe: 'response' })
    );
    const auth = resp.headers.get('Authorization');
    if (auth) localStorage.setItem('auth_token', auth.replace(/^Bearer\s+/i, ''));
    const user = resp.body?.user;
    if (user) localStorage.setItem('auth_user', JSON.stringify(user));
  }
}
