class VehicleStudent < ApplicationRecord
  belongs_to :vehicle
  belongs_to :student

  after_update_commit :disconnect_affected_student_connections_after_update, if: :authorization_link_changed?
  after_destroy_commit :disconnect_affected_student_connections_after_destroy

  private
    def authorization_link_changed?
      saved_change_to_student_id? || saved_change_to_vehicle_id?
    end

    def disconnect_affected_student_connections_after_update
      disconnect_affected_student_connections
    end

    def disconnect_affected_student_connections_after_destroy
      disconnect_affected_student_connections
    end

    def disconnect_affected_student_connections
      student_ids = [ student_id, saved_change_to_student_id&.first ].compact.uniq
      Student.where(id: student_ids).includes(:user).each do |linked_student|
        ApplicationCable::Connection.disconnect_user(linked_student.user)
      end
    end
end
