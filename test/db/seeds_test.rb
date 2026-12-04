require "test_helper"
require "demo_seed_guard"

class SeedsTest < ActiveSupport::TestCase
  test "demo seeds refuse to run in production" do
    production_environment = Class.new do
      def production?
        true
      end
    end.new

    error = assert_raises(RuntimeError) do
      DemoSeedGuard.ensure_non_production!(environment: production_environment)
    end

    assert_includes error.message, "Demo seeds are disabled in production"
  end
end
