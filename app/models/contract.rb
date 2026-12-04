# Contrato de transporte do aluno. O aluno baixa o modelo anexado pela
# secretaria da empresa, assina pelo gov.br e anexa o arquivo assinado; a secretaria confere a
# assinatura e aprova. Só com o contrato aprovado o aluno usa o sistema.
class Contract < ApplicationRecord
  class InvalidTransition < StandardError; end

  belongs_to :student
  belongs_to :reviewed_by, class_name: "User", optional: true
  has_one_attached :signed_file

  enum :status, { pending: "pending", under_review: "under_review", approved: "approved", rejected: "rejected" }

  after_update_commit :disconnect_student_trip_tracking_connections_after_update, if: :saved_change_to_status?
  after_destroy_commit :disconnect_student_trip_tracking_connections_after_destroy

  STATUS_LABELS = {
    "pending" => "Aguardando assinatura", "under_review" => "Em análise",
    "approved" => "Aprovado", "rejected" => "Recusado"
  }.freeze

  validates :rejection_reason, presence: true, if: :rejected?
  validates :signed_file, pdf_attachment: { label: "O contrato assinado" }
  validate :valid_status_transition, on: :update, if: :will_save_change_to_status?
  validate :signed_file_required_for_review, on: :update, if: :will_save_change_to_status?

  scope :for_company, ->(company) { joins(student: :user).where(users: { company_id: company.id }) }

  def status_label
    STATUS_LABELS.fetch(status)
  end

  # Aluno ainda pode (re)enviar o arquivo: antes do primeiro envio ou depois de recusado.
  def awaiting_upload?
    pending? || rejected?
  end

  def submit!(file)
    with_lock do
      raise InvalidTransition, "O contrato não pode ser reenviado nessa situação. Atualize a página e tente novamente." unless awaiting_upload?

      signed_file.attach(file)
      update_transition!(status: :under_review, submitted_at: Time.current, rejection_reason: nil, reviewed_at: nil, reviewed_by: nil)
    end
  end

  def approve!(reviewer)
    with_lock do
      raise InvalidTransition, "O contrato mudou de situação. Atualize a página antes de aprovar." unless under_review?

      update_transition!(status: :approved, reviewed_at: Time.current, reviewed_by: reviewer, rejection_reason: nil)
    end
  end

  def reject!(reviewer, reason)
    with_lock do
      raise InvalidTransition, "O contrato mudou de situação. Atualize a página antes de recusar." unless under_review?

      update_transition!(status: :rejected, reviewed_at: Time.current, reviewed_by: reviewer, rejection_reason: reason)
    end
  end

  private
    def valid_status_transition
      allowed_statuses = case attribute_in_database("status")
      when "pending", "rejected" then [ "under_review" ]
      when "under_review" then %w[approved rejected]
      else []
      end

      return if @status_transition_authorized && allowed_statuses.include?(status)

      errors.add(:status, "não permite essa transição")
    end

    def signed_file_required_for_review
      return unless under_review? || approved? || rejected?
      return if signed_file.attached?

      errors.add(:signed_file, "precisa ser anexado antes da análise")
    end

    def update_transition!(attributes)
      @status_transition_authorized = true
      update!(attributes)
    ensure
      @status_transition_authorized = false
    end

    def disconnect_student_trip_tracking_connections_after_update
      disconnect_student_trip_tracking_connections
    end

    def disconnect_student_trip_tracking_connections_after_destroy
      disconnect_student_trip_tracking_connections
    end

    def disconnect_student_trip_tracking_connections
      ApplicationCable::Connection.disconnect_user(student.user) if student&.user
    end
end
