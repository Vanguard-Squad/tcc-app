# Host de Action Cable segue a origem da página, preservando WS em HTTP local
# e WSS atrás de TLS em produção sem permitir WebSockets para qualquer host.
websocket_source = lambda do
  csp_request = respond_to?(:request) ? request : self
  "#{csp_request.protocol.sub(/\Ahttp/, 'ws')}#{csp_request.host_with_port}"
end

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri :self
    policy.connect_src :self, websocket_source,
      "https://fonts.googleapis.com", "https://fonts.gstatic.com",
      "https://ga.jspm.io", "https://cdn.jsdelivr.net",
      "https://router.project-osrm.org", "https://routing.openstreetmap.de",
      "https://viacep.com.br"
    policy.font_src :self, "https://fonts.gstatic.com", :data
    policy.form_action :self
    policy.frame_ancestors :self
    policy.frame_src :self
    policy.img_src :self, "https://tile.openstreetmap.org", :data
    policy.manifest_src :self
    policy.object_src :none
    policy.script_src :self, "https://ga.jspm.io", "https://cdn.jsdelivr.net"
    policy.script_src_attr :none
    # Hash do bloco estático da barra de progresso do Turbo; não permite atributos style.
    policy.style_src :self, "https://fonts.googleapis.com", "https://unpkg.com",
      "sha256-WAyOw4V+FqDc35lQPyRADLBWbuNK8ahvYEaQIYF1+Ps="
    policy.style_src_attr :none
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.hex(32) }
  config.content_security_policy_nonce_directives = %w[script-src]
  config.content_security_policy_nonce_auto = true
  config.content_security_policy_report_only = ENV["CSP_REPORT_ONLY"] == "true"
end
