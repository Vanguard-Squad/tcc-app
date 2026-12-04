module Students
  class CheckinsController < ApplicationController
    include CheckinSyncResponses

    require_role :student

    def create
      student = current_user.student
      trip = student&.active_trip
      step = params[:step].to_s

      if checkin_sync_request?
        unless valid_checkin_sync_event_id?
          return render_checkin_sync_result("rejected", message: "Identificador de check-in inválido.", status: :unprocessable_entity)
        end

        unless trip && params[:trip_id].to_s == trip.id.to_s
          return render_checkin_sync_result("rejected", message: "A viagem mudou ou não está mais em andamento. Confira seu check-in.", status: :conflict)
        end
      end

      return redirect_to students_trip_path, alert: "Não há viagem em andamento no seu ônibus." unless trip
      unless Checkin.steps_for(trip.direction).include?(step)
        return render_checkin_sync_result("rejected", message: "Etapa inválida para esta viagem.", status: :unprocessable_entity) if checkin_sync_request?

        return redirect_to students_trip_path, alert: "Etapa inválida para esta viagem."
      end

      if checkin_sync_request?
        outcome = Checkin.transaction do
          checkin = Checkin.today_for!(student: student, vehicle: trip.vehicle)
          recorded = checkin.record_step!(step, trip.direction, at: Checkin.recorded_time(params[:recorded_at], trip: trip))
          audit("checkin.registered", trip, etapa: Checkin::STEP_LABELS.fetch(step)) if recorded == :recorded
          recorded
        end

        trip.broadcast_state("checkin") if outcome == :recorded
        result = outcome == :recorded ? "confirmed" : "already_confirmed"
        message = outcome == :recorded ? "Check-in registrado." : "Esta etapa já estava registrada."
        return render_checkin_sync_result(result, message: message)
      end

      Checkin.transaction do
        checkin = Checkin.today_for!(student: student, vehicle: trip.vehicle)
        checkin.advance!(step, trip.direction, at: Checkin.recorded_time(params[:recorded_at], trip: trip))
        audit("checkin.registered", trip, etapa: Checkin::STEP_LABELS.fetch(step))
      end
      trip.broadcast_state("checkin")
      redirect_to students_trip_path, notice: "#{Checkin::STEP_LABELS.fetch(step)}: registrado."
    rescue Checkin::InvalidStep => error
      if checkin_sync_request?
        render_checkin_sync_result("rejected", message: error.message, status: :unprocessable_entity)
      else
        redirect_to students_trip_path, alert: error.message
      end
    end
  end
end
