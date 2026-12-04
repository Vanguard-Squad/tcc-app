require "test_helper"

class VehicleDriverTest < ActiveSupport::TestCase
  test "driver must belong to the vehicle company" do
    _owner, company = create_company_with_owner!
    _other_owner, other_company = create_company_with_owner!
    vehicle = create_vehicle!(company: company)
    driver = create_driver!(company: other_company).driver
    link = VehicleDriver.new(vehicle: vehicle, driver: driver)

    assert_not link.valid?
    assert_includes link.errors[:driver], "não pertence à empresa deste ônibus"
  end

  test "a driver may have separate weekday links for one vehicle" do
    _owner, company = create_company_with_owner!
    vehicle = create_vehicle!(company: company)
    driver = create_driver!(company: company).driver

    monday = VehicleDriver.create!(vehicle: vehicle, driver: driver, week_day: "segunda")
    tuesday = VehicleDriver.create!(vehicle: vehicle, driver: driver, week_day: "terca")

    assert monday.persisted?
    assert tuesday.persisted?
  end
end
