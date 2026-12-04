module CheckinSyncResponses
  extend ActiveSupport::Concern

  SYNC_HEADER = "X-Navway-Checkin-Sync"

  private
    def checkin_sync_request?
      request.headers[SYNC_HEADER] == "true"
    end

    def render_checkin_sync_result(result, message:, status: :ok)
      render json: { result: result, event_id: params[:event_id], message: message }.compact, status: status
    end

    def valid_checkin_sync_event_id?
      params[:event_id].to_s.match?(/\A[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/i)
    end
end
