require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1000 ] do |options|
    options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"]
    options.add_argument("--no-sandbox") if Process.uid.zero?
    options.add_argument("--disable-dev-shm-usage") if Process.uid.zero?
  end

  include RegistrationTestHelpers

  private
    def sign_in_as(user, password: RegistrationTestHelpers::PASSWORD)
      visit login_path
      fill_in "E-mail", with: user.email
      fill_in "Senha", with: password
      click_button "Entrar"
      assert_text "Login realizado com sucesso."
    end
end
