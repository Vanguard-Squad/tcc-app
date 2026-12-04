require "test_helper"

class ActionCableAccessRevocationTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    _owner, @company = create_company_with_owner!
  end

  test "deactivating an account disconnects its Action Cable connections" do
    user = create_driver!(company: @company)

    assert_broadcasts(internal_channel(user), 1) do
      user.update!(is_active: false)
    end
  end

  test "removing a student vehicle link disconnects its Action Cable connections" do
    user = create_student!(company: @company)
    link = create_vehicle_student!(vehicle: create_vehicle!(company: @company), student: user.student)

    assert_broadcasts(internal_channel(user), 1) do
      link.destroy!
    end
  end

  test "changing a driver vehicle link disconnects its Action Cable connections" do
    user = create_driver!(company: @company)
    first_vehicle = create_vehicle!(company: @company)
    second_vehicle = create_vehicle!(company: @company)
    link = create_vehicle_driver!(vehicle: first_vehicle, driver: user.driver)

    assert_broadcasts(internal_channel(user), 1) do
      link.update!(vehicle: second_vehicle)
    end
  end

  test "changing a student contract status disconnects its Action Cable connections" do
    user = create_student!(company: @company, contract: nil)
    contract = user.student.create_contract!

    assert_broadcasts(internal_channel(user), 1) do
      contract.submit!(signed_contract_upload)
    end
  end

  private
    def internal_channel(user)
      "action_cable/#{user.to_gid_param}"
    end
end
