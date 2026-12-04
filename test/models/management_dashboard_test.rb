require "test_helper"

class ManagementDashboardTest < ActiveSupport::TestCase
  test "SQL counts preserve management dashboard totals and alerts" do
    _owner, company = create_company_with_owner!
    create_route!(company: company)
    create_vehicle!(company: company)
    create_student!(company: company)

    dashboard = Dashboards::Management.new(company)

    assert_equal 1, dashboard.active_vehicles_count
    assert_equal 1, dashboard.students_count
    assert_equal [
      [ "ônibus ativo(s) sem rota", 1 ],
      [ "ônibus sem motorista na escala", 1 ],
      [ "aluno(s) sem ônibus", 1 ],
      [ "aluno(s) com endereço sem localização no mapa", 1 ],
      [ "modelo de contrato não anexado", 1 ],
      [ "rota(s) sem paradas", 1 ],
      [ "rota(s) sem ônibus", 1 ]
    ], dashboard.alerts.map { |alert| [ alert.message, alert.count ] }
  end
end
