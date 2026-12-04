require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "logs in with valid credentials and redirects to root when registration is complete" do
    owner, = create_company_with_owner!

    sign_in(owner)

    assert_redirected_to root_path
  end

  test "logs in but redirects to the company step when registration is incomplete" do
    owner = User.create!(name: "Sem Empresa", email: "semempresa_#{SecureRandom.hex(4)}@example.com", password: RegistrationTestHelpers::PASSWORD, role: :owner, is_active: true)

    sign_in(owner)

    assert_redirected_to new_registration_company_path
  end

  test "preserves the requested path for unauthenticated HEAD requests" do
    owner, = create_company_with_owner!

    head routes_url
    assert_redirected_to login_path
    assert_equal routes_path, session[:return_to]

    post login_url, params: { email: owner.email, password: RegistrationTestHelpers::PASSWORD }

    assert_redirected_to routes_path
  end

  test "rejects an invalid password" do
    owner, = create_company_with_owner!

    post login_url, params: { email: owner.email, password: "senha_errada" }

    assert_response :unprocessable_entity
    assert_select ".flash-alert", text: "Usuário ou senha inválidos."
  end

  test "rejects a deactivated user" do
    owner, = create_company_with_owner!
    owner.update!(is_active: false)

    post login_url, params: { email: owner.email, password: RegistrationTestHelpers::PASSWORD }

    assert_response :unprocessable_entity
  end

  test "rate limits repeated attempts for one email without blocking other accounts on a shared IP" do
    email = "limited_#{SecureRandom.hex(4)}@example.com"
    attempts = SessionsController::LOGIN_RATE_LIMIT_ATTEMPTS

    attempts.times { post_login(email) }
    post_login(email)
    assert_response :too_many_requests
    assert_select ".flash-alert", text: "Muitas tentativas de login. Aguarde alguns minutos e tente novamente."

    post_login("other_#{SecureRandom.hex(4)}@example.com")
    assert_response :unprocessable_entity
  end

  test "login rate limit expires after its configured window" do
    email = "expires_#{SecureRandom.hex(4)}@example.com"
    attempts = SessionsController::LOGIN_RATE_LIMIT_ATTEMPTS
    attempts.times { post_login(email) }
    post_login(email)
    assert_response :too_many_requests

    travel SessionsController::LOGIN_RATE_LIMIT_WINDOW + 1.second do
      post_login(email)
    end
    assert_response :unprocessable_entity
  end

  test "logs out and requires login again" do
    owner, = create_company_with_owner!
    sign_in(owner)

    delete logout_url
    assert_redirected_to login_path

    get root_url
    assert_redirected_to login_path
  end

  private
    def post_login(email)
      post login_url,
        params: { email: email, password: "senha_incorreta" },
        env: { "REMOTE_ADDR" => "192.0.2.44" }
    end
end
