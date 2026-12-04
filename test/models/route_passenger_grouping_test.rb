require "test_helper"

class RoutePassengerGroupingTest < ActiveSupport::TestCase
  test "preloads stop addresses once for all students on a route" do
    _owner, company = create_company_with_owner!
    college = create_college!(company: company)
    route = create_route!(company: company)
    stops = 2.times.map { |index| create_stop!(route: route, step: index + 1) }
    stops.each_with_index { |stop, index| stop.address.update!(latitude: -23.55 + index * 0.01, longitude: -46.65) }
    vehicle = create_vehicle!(company: company)
    vehicle.update!(route: route)
    3.times do |index|
      student = create_student!(company: company, college: college).student
      student.address.update!(latitude: -23.55 + index * 0.01, longitude: -46.65)
      create_vehicle_student!(vehicle: vehicle, student: student)
    end
    route.reload
    vehicle.reload

    address_queries = []
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |_name, _start, _finish, _id, payload|
      address_queries << payload[:sql] if !payload[:cached] && payload[:sql].match?(/FROM\s+"addresses"/)
    end

    RoutePassengerGrouping.new(route: route, vehicle: vehicle).outbound

    assert_equal 2, address_queries.size, "expected one preload for student addresses and one for stop addresses"

    route_with_preloaded_stops = Route.includes(stops: :address).find(route.id)
    vehicle.reload
    address_queries.clear
    stop_queries = []
    address_subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |_name, _start, _finish, _id, payload|
      stop_queries << payload[:sql] if !payload[:cached] && payload[:sql].match?(/FROM\s+"stops"/)
    end

    ActiveRecord::Base.uncached do
      RoutePassengerGrouping.new(route: route_with_preloaded_stops, vehicle: vehicle).outbound
    end

    assert_equal 1, address_queries.size, "expected only the student address preload when route stops are already loaded"
    assert_empty stop_queries, "expected no additional stop query when route stops are preloaded"
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber) if subscriber
    ActiveSupport::Notifications.unsubscribe(address_subscriber) if address_subscriber
  end
end
