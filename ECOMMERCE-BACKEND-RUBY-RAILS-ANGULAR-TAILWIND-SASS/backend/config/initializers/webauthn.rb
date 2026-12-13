# ⭐ LÓGICA: configuração do WebAuthn.
#   allowed_origins = lista de URLs de onde o navegador faz a cerimônia.
#                     Dev/docker = http://localhost:4200. Via ngrok, acrescente o
#                     domínio https (separe por vírgula em WEBAUTHN_ORIGINS no .env).
#   rp_name        = nome que aparece no prompt de biometria do sistema.
# O "rp_id" (domínio dono das passkeys) sai sozinho do host -> "localhost".
WebAuthn.configure do |config|
  config.allowed_origins = ENV.fetch('WEBAUTHN_ORIGINS', 'http://localhost:4200').split(',')
  config.rp_name = ENV.fetch('WEBAUTHN_RP_NAME', 'Proway Computers')
end
