require_relative "lib/notification_engine/version"

Gem::Specification.new do |spec|
  spec.name        = "notification_engine"
  spec.version     = NotificationEngine::VERSION
  spec.authors     = ["Diego"]
  spec.summary     = "A flexible, multi-channel notification engine for Rails"
  spec.description = "Mountable Rails engine for sending notifications via Slack, Email, Teams, and custom channels."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.0"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 7.0"
end
