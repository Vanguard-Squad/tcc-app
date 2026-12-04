require "test_helper"

module Students
  class TripsControllerTest < ActionDispatch::IntegrationTest
    setup do
      _owner, @company = create_company_with_owner!
      @driver = create_driver!(company: @company).driver
      @vehicle = create_vehicle!(company: @company)
      @route = create_route!(company: @company)
      @stop = create_stop!(route: @route)
      @vehicle.update!(route: @route)
      create_vehicle_driver!(driver: @driver, vehicle: @vehicle)

      @student_user = create_student!(company: @company)
      @student = @student_user.student
      create_vehicle_student!(vehicle: @vehicle, student: @student, is_return: false)
    end

    test "student sees the boarding point and the empty trip state" do
      sign_in(@student_user)
      get students_trip_url

      assert_response :success
      assert_match @route.name, response.body
      assert_match "Nenhuma viagem em andamento", response.body
      assert_select "form[action='#{students_checkins_path}']", count: 0
    end

    test "student without a vehicle sees an empty state" do
      other = create_student!(company: @company)
      sign_in(other)

      get students_trip_url
      assert_response :success
      assert_match "não está vinculado", response.body
    end

    test "check-in button appears only with an active trip and walks through the outbound steps" do
      trip = create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      sign_in(@student_user)

      get students_trip_url
      assert_select "form[action='#{students_checkins_path}'] button", text: "Embarquei no ônibus"
      assert_select "meta[name='navway-user-id'][content='#{@student_user.id}']"
      assert_select "form[action='#{students_checkins_path}'] input[name='trip_id'][value='#{trip.id}']"

      post students_checkins_url, params: { step: "boarded_initial" }
      assert_redirected_to students_trip_path
      follow_redirect!
      assert_select "form[action='#{students_checkins_path}'] button", text: "Cheguei na faculdade"

      post students_checkins_url, params: { step: "disembarked_college" }
      checkin = Checkin.today_for(student: @student, vehicle: @vehicle)
      assert_not_nil checkin.boarded_initial
      assert_not_nil checkin.disembarked_college
    end

    test "a check-in broadcasts so the driver's screen refreshes" do
      create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      sign_in(@student_user)

      assert_broadcasts Trip.stream_name_for(@vehicle.id), 1 do
        post students_checkins_url, params: { step: "boarded_initial" }
      end
    end

    test "offline sync confirms a matching trip and treats a repeated step as already confirmed" do
      trip = create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      sign_in(@student_user)
      event_id = SecureRandom.uuid
      params = {
        trip_id: trip.id, step: "boarded_initial", event_id: event_id,
        recorded_at: (trip.started_at + 1.minute).iso8601
      }
      server_received_at = trip.started_at + 30.minutes

      travel_to server_received_at do
        post students_checkins_url, params: params, headers: checkin_sync_headers

        assert_response :success
        assert_equal "confirmed", response.parsed_body.fetch("result")
        assert_equal event_id, response.parsed_body.fetch("event_id")
        recorded_at = Checkin.today_for(student: @student, vehicle: @vehicle).boarded_initial
        assert_equal server_received_at.to_i, recorded_at.to_i

        post students_checkins_url, params: params, headers: checkin_sync_headers

        assert_response :success
        assert_equal "already_confirmed", response.parsed_body.fetch("result")
        assert_equal recorded_at.to_i, Checkin.today_for(student: @student, vehicle: @vehicle).reload.boarded_initial.to_i
        assert_nil Checkin.today_for(student: @student, vehicle: @vehicle).disembarked_college
      end
    end

    test "offline sync rejects an event from a different trip" do
      trip = create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      sign_in(@student_user)

      assert_no_difference "Checkin.count" do
        post students_checkins_url,
          params: { trip_id: trip.id + 1_000_000, step: "boarded_initial", event_id: SecureRandom.uuid },
          headers: checkin_sync_headers
      end

      assert_response :conflict
      assert_equal "rejected", response.parsed_body.fetch("result")
    end

    test "offline sync reports an expired session as JSON" do
      post students_checkins_url,
        params: { trip_id: 1, step: "boarded_initial", event_id: SecureRandom.uuid },
        headers: checkin_sync_headers

      assert_response :unauthorized
      assert_equal "authentication_required", response.parsed_body.fetch("result")
    end

    test "check-in without an active trip is rejected" do
      sign_in(@student_user)

      assert_no_difference "Checkin.count" do
        post students_checkins_url, params: { step: "boarded_initial" }
      end
      assert_redirected_to students_trip_path
      assert_equal "Não há viagem em andamento no seu ônibus.", flash[:alert]
    end

    test "out of order and wrong-direction steps are rejected" do
      create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      sign_in(@student_user)

      post students_checkins_url, params: { step: "disembarked_college" }
      assert_equal "Etapa fora de ordem.", flash[:alert]

      post students_checkins_url, params: { step: "boarded_college" }
      assert_equal "Etapa inválida para esta viagem.", flash[:alert]
      assert_nil Checkin.today_for(student: @student, vehicle: @vehicle)&.boarded_college
    end

    test "a trip in a direction the student is not assigned to does not enable check-in" do
      create_trip!(vehicle: @vehicle, driver: @driver, direction: :return_trip)
      sign_in(@student_user)

      post students_checkins_url, params: { step: "boarded_college" }
      assert_equal "Não há viagem em andamento no seu ônibus.", flash[:alert]
    end

    test "a student from another vehicle cannot check in on this trip" do
      create_trip!(vehicle: @vehicle, driver: @driver, direction: :outbound)
      outsider = create_student!(company: @company)
      sign_in(outsider)

      assert_no_difference "Checkin.count" do
        post students_checkins_url, params: { step: "boarded_initial" }
      end
    end

    test "drivers and managers cannot access the student area" do
      manager = create_manager!(company: @company)

      [ create_driver!(company: @company), manager ].each do |user|
        sign_in(user)
        get students_trip_url
        assert_redirected_to root_path
      end
    end

    private
      def checkin_sync_headers
        { "X-Navway-Checkin-Sync" => "true", "Accept" => "application/json" }
      end
  end
end
