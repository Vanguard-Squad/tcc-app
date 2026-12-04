require "digest"

class SessionsController < ApplicationController
  LOGIN_RATE_LIMIT_ATTEMPTS = Integer(ENV.fetch("LOGIN_RATE_LIMIT_ATTEMPTS", "10"))
  LOGIN_RATE_LIMIT_WINDOW = Integer(ENV.fetch("LOGIN_RATE_LIMIT_WINDOW_SECONDS", "300")).seconds
  LOGIN_RATE_LIMIT_STORE = Rails.env.test? ? ActiveSupport::Cache::MemoryStore.new : Rails.cache

  allow_unauthenticated_access only: %i[new create]
  allow_pending_password_change only: :destroy
  allow_pending_contract only: :destroy

  rate_limit to: LOGIN_RATE_LIMIT_ATTEMPTS,
    within: LOGIN_RATE_LIMIT_WINDOW,
    by: -> { "#{request.remote_ip}:#{Digest::SHA256.hexdigest(params[:email].to_s.strip.downcase)}" },
    with: :render_login_rate_limit_exceeded,
    store: LOGIN_RATE_LIMIT_STORE,
    name: "login-create",
    only: :create

  def new
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password]) && user.is_active?
      start_new_session_for(user)
      audit("session.login", user, user: user)
      redirect_to after_login_path(user), notice: "Login realizado com sucesso."
    else
      audit("session.login_failed", user, user: user) if user
      flash.now[:alert] = "Usuário ou senha inválidos."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    audit("session.logout", current_user)
    terminate_session
    redirect_to login_path, notice: "Você saiu da sua conta."
  end

  private
    def render_login_rate_limit_exceeded
      flash.now[:alert] = "Muitas tentativas de login. Aguarde alguns minutos e tente novamente."
      render :new, status: :too_many_requests
    end

    def after_login_path(user)
      return new_registration_company_path unless user.registration_complete?
      return edit_password_path if user.must_change_password?
      return students_contract_path if user.student? && user.student && !user.student.contract_approved?

      session.delete(:return_to) || root_path
    end
end
