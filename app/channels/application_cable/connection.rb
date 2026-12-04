module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def self.disconnect_user(user)
      ActionCable.server.remote_connections.where(current_user: user).disconnect
    end

    def connect
      self.current_user = User.find_by(id: request.session[:user_id], is_active: true) || reject_unauthorized_connection
    end
  end
end
