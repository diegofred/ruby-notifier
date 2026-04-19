module NotificationEngine
  class DeliveryJob < ActiveJob::Base
    queue_as :default

    def perform(notification_class, params)
      notification = notification_class.constantize.with(params)
      Dispatcher.new(notification_class, params).deliver(notification)
    end
  end
end
