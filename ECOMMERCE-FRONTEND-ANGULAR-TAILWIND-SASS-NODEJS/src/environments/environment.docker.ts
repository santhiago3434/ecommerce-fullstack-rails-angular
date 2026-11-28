/* Build para Docker: servido por Nginx, que faz proxy de /api -> Rails */
export const environment = {
  production: true,
  useHash: true,
  baseHref: '/',
  apiUrl: '/api',
  paypalClientId: 'ATgfRj4lnx0FpepVYx0S8-U20YA9qyZGP9Vx7Be260KyGKiLJsPPPda3mfn_Y72Lec-uwpBLvFxOzbR_',
  paypalCurrency: 'BRL',

  //CLOUDFLARE TURNSTILE:: KEY API RECONHECIMENTO ANTI ROBO

  recaptchaSiteKey: '0x4AAAAAAGL8YWf4_-gZIdx-'
};
