require "test_helper"

class SecurityHeadersTest < ActionDispatch::IntegrationTest
  test "content security policy allows only the app and required service origins" do
    get login_path

    assert_response :success
    policy = response.headers.fetch("Content-Security-Policy")
    assert_includes policy, "default-src 'self'"
    assert_includes policy, "connect-src 'self'"
    assert_includes policy, "https://router.project-osrm.org"
    assert_includes policy, "https://routing.openstreetmap.de"
    assert_includes policy, "https://viacep.com.br"
    assert_includes policy, "https://ga.jspm.io"
    assert_includes policy, "https://cdn.jsdelivr.net"
    assert_includes policy, "'sha256-WAyOw4V+FqDc35lQPyRADLBWbuNK8ahvYEaQIYF1+Ps='"
    assert_includes policy, "script-src-attr 'none'"
    assert_includes policy, "style-src-attr 'none'"
    assert_includes policy, "'nonce-"
    assert_not_includes policy, "'unsafe-inline'"
    assert_not_includes policy, "https:;"
  end

  test "default Active Storage routes are not exposed" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/rails/active_storage/blobs/redirect/not-a-signed-id/contract.pdf")
    end
  end
end
