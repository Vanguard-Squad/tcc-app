module Students
  # Check-in pela leitura do QR code exibido no celular do motorista. O código
  # leva a esta tela, onde o aluno confirma a próxima etapa da viagem.
  class QrCheckinsController < ApplicationController
    include CheckinSyncResponses

    require_role :student

    before_action :set_trip_and_step

    def show
    end

    def create
      if checkin_sync_request?
        unless valid_checkin_sync_event_id? && params[:trip_id].to_s == @trip.id.to_s
          return render_checkin_sync_result("rejected", message: "Identificador ou viagem inválida.", status: :unprocessable_entity)
        end

        outcome = Checkin.transaction do
          checkin = Checkin.today_for!(student: @student, vehicle: @trip.vehicle)
          recorded = checkin.record_step!(@step, @trip.direction, at: Checkin.recorded_time(params[:recorded_at], trip: @trip))
          audit("checkin.qr_registered", @trip, etapa: Checkin::STEP_LABELS.fetch(@step)) if recorded == :recorded
          recorded
        end

        @trip.broadcast_state("checkin") if outcome == :recorded
        result = outcome == :recorded ? "confirmed" : "already_confirmed"
        message = outcome == :recorded ? "Check-in registrado pelo QR code." : "Esta etapa já estava registrada."
        return render_checkin_sync_result(result, message: message)
      end

      Checkin.transaction do
        checkin = Checkin.today_for!(student: @student, vehicle: @trip.vehicle)
        checkin.advance!(@step, @trip.direction, at: Checkin.recorded_time(params[:recorded_at], trip: @trip))
        audit("checkin.qr_registered", @trip, etapa: Checkin::STEP_LABELS.fetch(@step))
      end
      @trip.broadcast_state("checkin")
      redirect_to students_trip_path, notice: "#{Checkin::STEP_LABELS.fetch(@step)}: registrado pelo QR code."
    rescue Checkin::InvalidStep => error
      if checkin_sync_request?
        render_checkin_sync_result("rejected", message: error.message, status: :unprocessable_entity)
      else
        redirect_to students_trip_path, alert: error.message
      end
    end

    private
      def set_trip_and_step
        @student = current_user.student
        @trip = Trip.find_by_qr_checkin_token(params[:token])

        unless @trip&.active?
          return render_checkin_sync_result("rejected", message: "QR code inválido ou expirado. Leia o código novamente.", status: :unprocessable_entity) if checkin_sync_request?

          return redirect_to students_trip_path, alert: "QR code inválido ou expirado. Leia o código novamente."
        end

        unless @student&.vehicle_students&.exists?(vehicle_id: @trip.vehicle_id, is_return: @trip.return_trip?)
          return render_checkin_sync_result("rejected", message: "Este QR code é de um ônibus ou viagem em que você não está.", status: :conflict) if checkin_sync_request?

          return redirect_to students_trip_path, alert: "Este QR code é de um ônibus ou viagem em que você não está."
        end

        checkin = Checkin.today_for(student: @student, vehicle: @trip.vehicle) || Checkin.new
        requested_step = params[:step].to_s
        if checkin_sync_request?
          unless Checkin.steps_for(@trip.direction).include?(requested_step)
            return render_checkin_sync_result("rejected", message: "Etapa inválida para esta viagem.", status: :unprocessable_entity)
          end

          @step = requested_step
        else
          @step = checkin.next_step(@trip.direction)
        end

        if checkin_sync_request? && @step && checkin[@step].blank? && @step != checkin.next_step(@trip.direction)
          return render_checkin_sync_result("rejected", message: "Esta etapa não é a próxima etapa desta viagem.", status: :unprocessable_entity)
        end

        unless @step
          return render_checkin_sync_result("rejected", message: "Todas as etapas desta viagem já foram registradas.", status: :unprocessable_entity) if checkin_sync_request?

          redirect_to students_trip_path, notice: "Todas as etapas desta viagem já foram registradas."
        end
      end
  end
end
