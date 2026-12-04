require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  test "connects an active user from the session" do
    user = User.create!(name: "Owner", email: "owner_#{SecureRandom.hex(4)}@example.com", password: RegistrationTestHelpers::PASSWORD, role: :owner, is_active: true)

    connect session: { user_id: user.id }

    assert_equal user, connection.current_user
  end

  test "rejects a deactivated user from the session" do
    user = User.create!(name: "Owner", email: "owner_#{SecureRandom.hex(4)}@example.com", password: RegistrationTestHelpers::PASSWORD, role: :owner, is_active: false)

    assert_reject_connection { connect session: { user_id: user.id } }
  end
end
