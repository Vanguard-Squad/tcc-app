ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "stringio"

Geocoder.configure(lookup: :test, ip_lookup: :test)

module RegistrationTestHelpers
  PASSWORD = "Senha@segura123"

  def signed_contract_upload
    {
      io: StringIO.new(Rails.root.join("test/fixtures/files/signed_contract.pdf").binread),
      filename: "signed_contract.pdf",
      content_type: "application/pdf"
    }
  end

  def create_company_with_owner!(name: "Empresa #{SecureRandom.hex(4)}")
    address = Address.create!(
      street: "Rua Teste", number: 1, neighborhood: "Centro", city: "Cidade Teste",
      country: "Brasil", zip_code: "00000-000"
    )
    owner = User.create!(
      name: "Owner #{SecureRandom.hex(2)}", email: "owner_#{SecureRandom.hex(4)}@example.com",
      password: PASSWORD, role: :owner, is_active: true
    )
    company = Company.create!(name: name, cnpj: SecureRandom.hex(7), owner: owner, address: address)
    owner.update!(company: company)
    [ owner, company ]
  end

  def create_manager!(company:)
    User.create!(
      name: "Manager #{SecureRandom.hex(2)}", email: "manager_#{SecureRandom.hex(4)}@example.com",
      password: PASSWORD, role: :manager, is_active: true, company: company
    )
  end

  def create_driver!(company:)
    user = User.new(
      name: "Driver #{SecureRandom.hex(2)}", email: "driver_#{SecureRandom.hex(4)}@example.com",
      password: PASSWORD, role: :driver, is_active: true, company: company
    )
    user.build_driver(birthdate: 30.years.ago.to_date, drive_license: "CNH-#{SecureRandom.hex(5)}")
    user.save!
    user
  end

  def create_college!(company:, name: "Faculdade #{SecureRandom.hex(3)}", city: "Cidade Universitária", zip_code: "11111-#{SecureRandom.hex(3)}")
    address = Address.create!(
      street: "Rua Faculdade", number: 1, neighborhood: "Bairro Universitário", city: city,
      country: "Brasil", zip_code: zip_code, company: company
    )
    College.create!(name: name, address: address, is_active: true)
  end

  # Por padrão o aluno já tem o contrato aprovado; use contract: nil para o primeiro acesso.
  def create_student!(company:, college: create_college!(company: company), contract: :approved)
    address = Address.create!(
      street: "Rua Aluno", number: 1, neighborhood: "Bairro", city: "Cidade Teste",
      country: "Brasil", zip_code: "22222-000", company: company
    )
    user = User.new(
      name: "Student #{SecureRandom.hex(2)}", email: "student_#{SecureRandom.hex(4)}@example.com",
      password: PASSWORD, role: :student, is_active: true, company: company
    )
    user.build_student(cpf: SecureRandom.hex(6), birthdate: 18.years.ago.to_date, gender: "F", college: college, address: address)
    user.save!
    user.student.create_contract!(status: contract) if contract
    user
  end

  def create_vehicle!(company:)
    company.vehicles.create!(license_plate: "PLT-#{SecureRandom.hex(3).upcase}", seats: 20)
  end

  def create_route!(company:, name: "Rota #{SecureRandom.hex(3)}")
    company.routes.create!(name: name)
  end

  def create_stop!(route:, step: 1)
    address = Address.create!(
      street: "Rua Parada", number: 1, neighborhood: "Bairro", city: "Cidade Teste",
      country: "Brasil", zip_code: "33333-#{SecureRandom.hex(3)}", company: route.company
    )
    route.stops.create!(address: address, step: step)
  end

  def create_vehicle_driver!(driver:, vehicle:, week_day: nil)
    VehicleDriver.create!(driver: driver, vehicle: vehicle, week_day: week_day)
  end

  def create_trip!(vehicle:, driver:, direction: :outbound)
    VehicleDriver.find_or_create_by!(vehicle: vehicle, driver: driver)
    Trip.create!(vehicle: vehicle, driver: driver, direction: direction, status: :active, started_at: Time.current)
  end

  def create_vehicle_student!(vehicle:, student:, is_return: false)
    VehicleStudent.create!(vehicle: vehicle, student: student, is_return: is_return)
  end
end

module ActiveSupport
  class TestCase
    include RegistrationTestHelpers

    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors, with: :threads)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    def sign_in(user, password: RegistrationTestHelpers::PASSWORD)
      post login_url, params: { email: user.email, password: password }
    end
  end
end
