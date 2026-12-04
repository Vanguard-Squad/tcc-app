module DemoSeedGuard
  def self.ensure_non_production!(environment: Rails.env)
    return unless environment.production?

    raise "Demo seeds are disabled in production. Use an isolated development or demo database."
  end
end
