class User < ApplicationRecord
  has_secure_password

  belongs_to :company, optional: true
  has_one :owned_company, class_name: "Company", foreign_key: "user_id"
  has_one :student
  has_one :driver
  has_many :archives
  has_many :logs

  normalizes :email, with: ->(email) { email.strip.downcase }

  accepts_nested_attributes_for :student
  accepts_nested_attributes_for :driver

  enum :role, { owner: "owner", manager: "manager", student: "student", driver: "driver" }

  PASSWORD_FORMAT = /\A(?=.*[a-z])(?=.*[A-Z])(?=.*[^A-Za-z0-9\s]).{8,}\z/

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, format: {
    with: PASSWORD_FORMAT,
    message: "precisa ter no mínimo 8 caracteres, com letra maiúscula, minúscula e caractere especial"
  }, allow_nil: true
  validates :role, presence: true

  after_update_commit :disconnect_trip_tracking_connections, if: :trip_tracking_authorization_changed?

  # Papéis que este usuário pode editar e desativar dentro da empresa.
  def manageable_roles
    case role
    when "owner" then %w[manager driver student]
    when "manager" then %w[driver student]
    else []
    end
  end

  def can_manage?(member)
    member != self && member.company_id == company_id && manageable_roles.include?(member.role)
  end

  def registration_complete?
    company_id.present?
  end

  def eligible_for_trip_tracking?
    return false unless is_active? && registration_complete? && !must_change_password?
    return true unless student?

    student&.contract_approved? || false
  end

  private
    def trip_tracking_authorization_changed?
      saved_change_to_is_active? || saved_change_to_company_id? || saved_change_to_role? || saved_change_to_must_change_password?
    end

    def disconnect_trip_tracking_connections
      ApplicationCable::Connection.disconnect_user(self)
    end
end
