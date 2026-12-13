# frozen_string_literal: true
# ════════════════════════════════════════════════════════════════════════
# LEGENDA:  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = bata o olho e siga
# ════════════════════════════════════════════════════════════════════════
#
# ⭐ LÓGICA — FailureApp customizado do Warden/Devise.
#   Problema que ele resolve: por padrão, quando a autenticação falha
#   (senha errada, conta BLOQUEADA, e-mail não confirmado...), o Devise às
#   vezes responde em HTML/texto puro — e o Angular, que espera JSON, não
#   acha a mensagem e mostra o fallback "E-mail ou senha inválidos".
#
#   Aqui a gente FORÇA toda falha de auth a sair como JSON:
#       { "error": "mensagem traduzida" }
#   Assim o front sempre encontra a mensagem em `e.error.error`.
class JsonFailureApp < Devise::FailureApp
  def respond
    self.status        = 401
    self.content_type  = 'application/json'
    # ⭐ code = o MOTIVO da falha (:locked, :invalid, :unconfirmed...). O Angular usa
    #    code == 'locked' pra saber a hora de mostrar o botão de desbloqueio (2D).
    self.response_body = { error: i18n_message, code: warden_message }.to_json
  end
end