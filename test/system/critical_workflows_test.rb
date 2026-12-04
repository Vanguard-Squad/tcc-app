require "application_system_test_case"

class CriticalWorkflowsTest < ApplicationSystemTestCase
  test "a manager creates a route, vehicle, and driver" do
    _owner, company = create_company_with_owner!
    manager = create_manager!(company: company)
    reference_route = create_route!(company: company, name: "Rota de referência")
    reference_stop = create_stop!(route: reference_route)

    sign_in_as(manager)

    visit new_route_path
    fill_in "Nome da rota", with: "Rota do navegador"
    select reference_stop.address.label_with_city, from: "Endereço da parada"
    click_button "Cadastrar rota"
    assert_text "Rota cadastrada com sucesso."

    route = company.routes.find_by!(name: "Rota do navegador")
    assert_equal reference_stop.address_id, route.stops.sole.address_id

    visit new_vehicle_path
    license_plate = "SYS#{SecureRandom.hex(2).upcase}"
    fill_in "Placa", with: license_plate
    fill_in "Quantidade de assentos", with: "24"
    select route.name, from: "Rota"
    click_button "Cadastrar ônibus"
    assert_text license_plate

    driver_name = "Motorista do navegador"
    driver_email = "driver_#{SecureRandom.hex(4)}@example.com"
    visit new_member_driver_path
    fill_in "Nome", with: driver_name
    fill_in "E-mail", with: driver_email
    fill_in "Senha", with: RegistrationTestHelpers::PASSWORD
    fill_in "Confirmar senha", with: RegistrationTestHelpers::PASSWORD
    fill_in "Data de nascimento", with: 30.years.ago.to_date.iso8601
    fill_in "CNH", with: "SYS-#{SecureRandom.hex(5)}"
    click_button "Cadastrar motorista"

    assert_text driver_name
    assert company.employees.exists?(email: driver_email, role: :driver)
  end

  test "a student changes the provisional password and submits a signed contract" do
    _owner, company = create_company_with_owner!
    File.open(Rails.root.join("test/fixtures/files/signed_contract.pdf")) do |template|
      company.contract_template.attach(io: template, filename: "modelo.pdf", content_type: "application/pdf")
    end
    student_user = create_student!(company: company, contract: nil)
    student_user.update!(must_change_password: true)
    new_password = "Nova@Senha123"

    sign_in_as(student_user)
    assert_text "Crie sua senha"

    fill_in "Senha provisória", with: RegistrationTestHelpers::PASSWORD
    fill_in "Nova senha", with: new_password
    fill_in "Confirmar nova senha", with: new_password
    click_button "Salvar senha"
    assert_text "Contrato de transporte"

    attach_file "Arquivo assinado (PDF, até 10 MB)", Rails.root.join("test/fixtures/files/signed_contract.pdf")
    click_button "Enviar contrato"
    assert_text "Contrato enviado! Agora é só aguardar a análise da secretaria."
    assert student_user.student.current_contract.reload.under_review?
  end

  test "a driver starts a trip and a student records boarding" do
    _owner, company = create_company_with_owner!
    college = create_college!(company: company)
    route = create_route!(company: company, name: "Rota do embarque")
    create_stop!(route: route)
    vehicle = create_vehicle!(company: company)
    vehicle.update!(route: route)
    driver_user = create_driver!(company: company)
    create_vehicle_driver!(driver: driver_user.driver, vehicle: vehicle)
    student_user = create_student!(company: company, college: college)
    create_vehicle_student!(vehicle: vehicle, student: student_user.student)

    using_session(:driver) do
      sign_in_as(driver_user)
      visit drivers_route_path
      click_button "Iniciar ida"
      assert_button "Finalizar viagem"
      assert_text "Viagem de ida"
    end

    using_session(:student) do
      sign_in_as(student_user)
      visit students_trip_path
      assert_button "Embarquei no ônibus"
      click_button "Embarquei no ônibus"
      assert_button "Cheguei na faculdade"
    end

    assert Checkin.today_for(student: student_user.student, vehicle: vehicle).boarded_initial
  end

  test "a student sees when the bus GPS position is stale" do
    _owner, company = create_company_with_owner!
    vehicle = create_vehicle!(company: company)
    vehicle.update!(route: create_route!(company: company))
    driver = create_driver!(company: company).driver
    student_user = create_student!(company: company)
    create_vehicle_student!(vehicle: vehicle, student: student_user.student)
    trip = create_trip!(vehicle: vehicle, driver: driver)
    trip.update_columns(latitude: -23.55, longitude: -46.65, position_at: 10.minutes.ago)

    sign_in_as(student_user)
    visit students_trip_path

    assert_text "GPS sem atualização há 10 minutos. O mapa pode estar desatualizado."
  end

  test "a driver sees when the route service is unavailable" do
    _owner, company = create_company_with_owner!
    route = create_route!(company: company)
    stops = 2.times.map { |index| create_stop!(route: route, step: index + 1) }
    stops.each_with_index { |stop, index| stop.address.update!(latitude: -23.55 + index * 0.01, longitude: -46.65) }
    vehicle = create_vehicle!(company: company)
    vehicle.update!(route: route)
    driver = create_driver!(company: company)
    create_vehicle_driver!(driver: driver.driver, vehicle: vehicle)
    sign_in_as(driver)
    page.driver.browser.execute_cdp("Network.enable")
    page.driver.browser.execute_cdp("Network.setBlockedURLs", urls: [ "https://router.project-osrm.org/*" ])

    visit drivers_route_path

    assert_text "Serviço de rotas indisponível. A linha e o tempo são estimativas em linha reta."
  end

  test "a manual check-in saved offline syncs when the student reopens the app online" do
    _owner, company = create_company_with_owner!
    college = create_college!(company: company)
    route = create_route!(company: company, name: "Rota com instabilidade")
    create_stop!(route: route)
    vehicle = create_vehicle!(company: company)
    vehicle.update!(route: route)
    driver = create_driver!(company: company).driver
    create_vehicle_driver!(driver: driver, vehicle: vehicle)
    student_user = create_student!(company: company, college: college)
    create_vehicle_student!(vehicle: vehicle, student: student_user.student)
    create_trip!(vehicle: vehicle, driver: driver)

    sign_in_as(student_user)
    visit students_trip_path
    page.execute_script("Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => false })")

    click_button "Embarquei no ônibus"
    assert_text "Check-in salvo neste aparelho."
    queue_count = "JSON.parse(localStorage.getItem('navway:pending-checkins:#{student_user.id}') || '[]').length"
    assert_equal 1, page.evaluate_script(queue_count)

    visit students_trip_path

    assert_button "Cheguei na faculdade"
    assert Checkin.today_for(student: student_user.student, vehicle: vehicle).boarded_initial
    assert_equal 0, page.evaluate_script(queue_count)
  end
end
