require "test_helper"

class VehicleStudentTest < ActiveSupport::TestCase
  test "student must belong to the vehicle company" do
    _owner, company = create_company_with_owner!
    _other_owner, other_company = create_company_with_owner!
    vehicle = create_vehicle!(company: company)
    student = create_student!(company: other_company).student
    link = VehicleStudent.new(vehicle: vehicle, student: student, is_return: false)

    assert_not link.valid?
    assert_includes link.errors[:student], "não pertence à empresa deste ônibus"
  end

  test "the same student may use one vehicle for both trip directions" do
    _owner, company = create_company_with_owner!
    vehicle = create_vehicle!(company: company)
    student = create_student!(company: company).student

    outbound = VehicleStudent.create!(vehicle: vehicle, student: student, is_return: false)
    return_trip = VehicleStudent.create!(vehicle: vehicle, student: student, is_return: true)

    assert outbound.persisted?
    assert return_trip.persisted?
  end
end
