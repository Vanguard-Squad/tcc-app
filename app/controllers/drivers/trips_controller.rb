module Drivers
  class TripsController < ApplicationController
    require_role :driver

    def create
      driver = current_user.driver
      vehicle = driver.current_vehicle

      if vehicle.nil? || vehicle.route.nil?
        return redirect_to drivers_route_path, alert: "Você não tem ônibus com rota atribuída."
      end

      trip = Trip.new(vehicle: vehicle, driver: driver, direction: params[:direction], status: :active, started_at: Time.current)

      created = Trip.transaction do
        if trip.save
          audit("trip.started", trip)
          true
        else
          false
        end
      end

      if created
        trip.broadcast_state("started")
        redirect_to drivers_route_path, notice: "Viagem iniciada."
      else
        redirect_to drivers_route_path, alert: trip.errors.full_messages.to_sentence
      end
    rescue ActiveRecord::RecordNotUnique
      redirect_to drivers_route_path, alert: "Este ônibus já tem uma viagem em andamento. Atualize a tela e tente novamente."
    rescue ArgumentError
      redirect_to drivers_route_path, alert: "Direção da viagem inválida."
    end

    def destroy
      trip = current_user.driver.active_trip
      if trip
        trip.finish! { audit("trip.finished", trip) }
      end
      redirect_to drivers_route_path, notice: "Viagem finalizada."
    end
  end
end
