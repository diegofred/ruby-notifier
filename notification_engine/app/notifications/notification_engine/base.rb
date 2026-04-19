module NotificationEngine
  class Base
    attr_reader :params

    def self.with(params = {})
      new(params)
    end

    def initialize(params = {})
      @params = params
    end

    def deliver_now
      Dispatcher.new(self.class.name, params).deliver(self)
    end

    def deliver_later
      DeliveryJob.perform_later(self.class.name, params)
    end

    def title
      raise NotImplementedError, "#{self.class} must implement #title"
    end

    def body
      raise NotImplementedError, "#{self.class} must implement #body"
    end

    def metadata
      {}
    end

    def recipients
      []
    end
  end
end
