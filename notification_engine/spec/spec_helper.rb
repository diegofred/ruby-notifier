require "notification_engine"

# Stub Rails dependencies for unit testing outside a Rails app
unless defined?(Rails)
  module Rails
    def self.logger
      @logger ||= Logger.new($stdout)
    end
  end
end

unless defined?(ActiveJob)
  module ActiveJob
    class Base
      def self.queue_as(_queue); end

      def self.perform_later(*args)
        new.perform(*args)
      end
    end
  end
end

unless defined?(ActionMailer)
  module ActionMailer
    class Base
      def self.default(_opts = {}); end
    end
  end
end

RSpec.configure do |config|
  config.before(:each) do
    NotificationEngine.configuration = nil
  end
end
