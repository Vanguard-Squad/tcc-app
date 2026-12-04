class VehicleDriver < ApplicationRecord
  belongs_to :driver
  belongs_to :vehicle

  after_update_commit :disconnect_affected_driver_connections_after_update, if: :authorization_link_changed?
  after_destroy_commit :disconnect_affected_driver_connections_after_destroy

  private
    def authorization_link_changed?
      saved_change_to_driver_id? || saved_change_to_vehicle_id?
    end

    def disconnect_affected_driver_connections_after_update
      disconnect_affected_driver_connections
    end

    def disconnect_affected_driver_connections_after_destroy
      disconnect_affected_driver_connections
    end

    def disconnect_affected_driver_connections
      driver_ids = [ driver_id, saved_change_to_driver_id&.first ].compact.uniq
      Driver.where(id: driver_ids).includes(:user).each do |linked_driver|
        ApplicationCable::Connection.disconnect_user(linked_driver.user)
      end
    end
end
