require "test_helper"

class ContractTest < ActiveSupport::TestCase
  setup do
    _owner, company = create_company_with_owner!
    @student = create_student!(company: company, contract: nil).student
    @contract = @student.create_contract!
    @reviewer = create_manager!(company: company)
  end

  test "pending contracts cannot be approved or rejected" do
    assert_raises(Contract::InvalidTransition) { @contract.approve!(@reviewer) }
    assert_raises(Contract::InvalidTransition) { @contract.reject!(@reviewer, "Motivo") }
    assert_not @contract.update(status: :approved)
    assert_includes @contract.errors[:status], "não permite essa transição"
    assert @contract.reload.pending?
  end

  test "only an under-review contract can be approved once" do
    @contract.submit!(signed_contract_upload)

    @contract.approve!(@reviewer)

    assert @contract.reload.approved?
    assert_raises(Contract::InvalidTransition) { @contract.reject!(@reviewer, "Motivo") }
    assert @contract.reload.approved?
  end

  test "a rejected contract awaits upload and an under-review contract cannot be resubmitted" do
    @contract.submit!(signed_contract_upload)
    @contract.reject!(@reviewer, "Corrigir assinatura")

    assert @contract.awaiting_upload?

    @contract.submit!(signed_contract_upload)
    assert_raises(Contract::InvalidTransition) { @contract.submit!(nil) }
    assert @contract.reload.under_review?
  end

  test "an approval rolls back when its audit entry violates a database constraint" do
    @contract.submit!(signed_contract_upload)

    assert_raises(ActiveRecord::InvalidForeignKey) do
      Contract.transaction do
        @contract.approve!(@reviewer)
        Log.insert_all!([ {
          user_id: -1,
          action: "contract.approved",
          created_at: Time.current,
          updated_at: Time.current
        } ])
      end
    end

    assert @contract.reload.under_review?
  end
end
