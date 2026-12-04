require "test_helper"

class StudentTest < ActiveSupport::TestCase
  test "valid fixture" do
    assert students(:one).valid?
  end

  test "requires a unique cpf" do
    _owner, company = create_company_with_owner!
    student_user = create_student!(company: company)
    another_user = User.create!(name: "Outro", email: "outro_#{SecureRandom.hex(4)}@example.com", password: "Senha@segura123", role: :student, company: company)

    duplicate = Student.new(
      user: another_user, address: student_user.student.address, college: student_user.student.college,
      cpf: student_user.student.cpf, birthdate: 18.years.ago.to_date, gender: "M"
    )
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:cpf], "já está em uso"
  end

  test "active_trip requires the assignment direction to match the trip" do
    _owner, company = create_company_with_owner!
    student = create_student!(company: company).student
    vehicle = create_vehicle!(company: company)
    driver = create_driver!(company: company).driver
    create_vehicle_student!(vehicle: vehicle, student: student, is_return: true)

    outbound_trip = create_trip!(vehicle: vehicle, driver: driver, direction: :outbound)
    assert_nil student.active_trip

    outbound_trip.update!(status: :finished, finished_at: Time.current)
    return_trip = create_trip!(vehicle: vehicle, driver: driver, direction: :return_trip)

    assert_equal return_trip, student.active_trip
  end

  test "builds and saves a nested address" do
    _owner, company = create_company_with_owner!
    college = create_college!(company: company)
    user = User.new(name: "Aluno", email: "aluno_#{SecureRandom.hex(4)}@example.com", password: "Senha@segura123", role: :student, company: company)
    user.build_student(cpf: SecureRandom.hex(6), birthdate: 18.years.ago.to_date, gender: "F", college: college)
    user.student.build_address(street: "Rua X", number: 1, neighborhood: "Bairro", city: "Cidade Teste", country: "Brasil", zip_code: "00000-000")

    assert user.save
    assert user.student.address.persisted?
  end

  test "rejects a college from another company" do
    _owner, company = create_company_with_owner!
    _other_owner, other_company = create_company_with_owner!
    student = create_student!(company: company).student
    student.college = create_college!(company: other_company)

    assert_not student.valid?
    assert_includes student.errors[:college], "não pertence à sua empresa"
  end

  test "a new address inherits the user's company and cannot belong to another one" do
    _owner, company = create_company_with_owner!
    _other_owner, other_company = create_company_with_owner!
    student = create_student!(company: company).student
    assert_equal company, student.address.company

    student.address.update!(company: other_company)
    assert_not student.valid?
    assert_includes student.errors[:address], "não pertence à sua empresa"
  end

  test "nearest_stop_for returns nil when the student's address is not geocoded" do
    _owner, company = create_company_with_owner!
    student_user = create_student!(company: company)
    route = create_route!(company: company)
    stop = create_stop!(route: route)
    stop.address.update!(latitude: -19.75, longitude: -47.93)

    assert_nil student_user.student.nearest_stop_for(route)
  end

  test "nearest_stop_for returns nil when no stop on the route is geocoded" do
    _owner, company = create_company_with_owner!
    student_user = create_student!(company: company)
    student_user.student.address.update!(latitude: -19.75, longitude: -47.93)
    route = create_route!(company: company)
    create_stop!(route: route)

    assert_nil student_user.student.nearest_stop_for(route)
  end

  test "nearest_stop_for picks the geographically closest stop" do
    _owner, company = create_company_with_owner!
    student_user = create_student!(company: company)
    student_user.student.address.update!(latitude: -19.7500, longitude: -47.9300)

    route = create_route!(company: company)
    near_stop = create_stop!(route: route, step: 1)
    near_stop.address.update!(latitude: -19.7510, longitude: -47.9310)

    mid_stop = create_stop!(route: route, step: 2)
    mid_stop.address.update!(latitude: -19.8000, longitude: -47.9800)

    far_stop = create_stop!(route: route, step: 3)
    far_stop.address.update!(latitude: -20.5000, longitude: -48.5000)

    assert_equal near_stop, student_user.student.nearest_stop_for(route)
  end
end
