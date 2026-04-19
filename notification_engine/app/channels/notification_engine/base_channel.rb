module NotificationEngine
  class BaseChannel
    def deliver(notification)
      raise NotImplementedError, "#{self.class} must implement #deliver"
    end
  end
end
