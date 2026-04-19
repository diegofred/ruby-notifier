require "notification_engine/engine"
require "notification_engine/configuration"

module NotificationEngine
  class << self
    attr_accessor :configuration

    def configure
      self.configuration ||= Configuration.new
      yield(configuration)
    end

    def notify(event, params = {})
      Dispatcher.new(event, params).call
    end
  end
end
