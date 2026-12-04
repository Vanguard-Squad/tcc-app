module Dashboards
  # Painel do dono e da secretaria: o que está rodando agora, o que precisa
  # de atenção e o movimento de hoje.
  class Management
    Alert = Struct.new(:count, :message, :path, :issue, keyword_init: true)
    LiveTrip = Struct.new(:trip, :boarded, :total, keyword_init: true)

    attr_reader :company

    def initialize(company)
      @company = company
    end

    def live_trips
      @live_trips ||= Trip.active.where(vehicle: company.vehicles)
        .includes(vehicle: { route: { stops: :address } }, driver: :user).order(:started_at).map do |trip|
          boarded, total = trip.vehicle.route ? RoutePassengerGrouping.new(route: trip.vehicle.route, vehicle: trip.vehicle).boarding_counts(trip.direction) : [ 0, 0 ]
          LiveTrip.new(trip: trip, boarded: boarded, total: total)
        end
    end

    def active_vehicles_count
      @active_vehicles_count ||= company.vehicles.where(is_active: true).count
    end

    def checkins_today
      @checkins_today ||= Checkin.where(vehicle: company.vehicles, date: Time.current.beginning_of_day)
    end

    def boarded_today_count
      checkins_today.where.not(boarded_initial: nil).or(checkins_today.where.not(boarded_college: nil)).count
    end

    def students_count
      @students_count ||= active_students_count
    end

    # Último registro de cada check-in de hoje, do mais recente para o mais antigo.
    def recent_checkins(limit: 6)
      checkins_today.includes(:vehicle, student: :user).order(updated_at: :desc).limit(limit).filter_map do |checkin|
        step = Checkin::STEPS.select { |name| checkin[name] }.max_by { |name| checkin[name] }
        step && { checkin: checkin, step: step, at: checkin[step] }
      end
    end

    def alerts
      active_vehicles = company.vehicles.where(is_active: true)
      active_students = Student.joins(:user).where(users: { company_id: company.id, is_active: true })

      [
        Alert.new(count: active_vehicles.where(route_id: nil).count, message: "ônibus ativo(s) sem rota", path: :vehicles_path, issue: "sem-rota"),
        Alert.new(count: active_vehicles.left_outer_joins(:vehicle_drivers).where(vehicle_drivers: { id: nil }).count, message: "ônibus sem motorista na escala", path: :vehicles_path, issue: "sem-motorista"),
        Alert.new(count: active_students.left_outer_joins(:vehicle_students).where(vehicle_students: { id: nil }).count, message: "aluno(s) sem ônibus", path: :members_path, issue: "sem-onibus"),
        Alert.new(count: active_students.left_outer_joins(:address).where("addresses.latitude IS NULL OR addresses.longitude IS NULL").count, message: "aluno(s) com endereço sem localização no mapa", path: :members_path, issue: "sem-localizacao"),
        Alert.new(count: company.contract_template.attached? ? 0 : 1, message: "modelo de contrato não anexado", path: :contracts_path, issue: nil),
        Alert.new(count: Contract.for_company(company).under_review.count, message: "contrato(s) aguardando análise", path: :contracts_path, issue: nil),
        Alert.new(count: company.routes.left_outer_joins(:stops).where(stops: { id: nil }).count, message: "rota(s) sem paradas", path: :routes_path, issue: "sem-paradas"),
        Alert.new(count: company.routes.left_outer_joins(:vehicles).where(vehicles: { id: nil }).count, message: "rota(s) sem ônibus", path: :routes_path, issue: "sem-onibus")
      ].select { |alert| alert.count.positive? }
    end

    private
      def active_students_count
        Student.joins(:user).where(users: { company_id: company.id, is_active: true }).count
      end
  end
end
