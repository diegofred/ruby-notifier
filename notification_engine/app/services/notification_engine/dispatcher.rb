module NotificationEngine
  class Dispatcher
    def initialize(event, params)
      @event = event
      @params = params
    end

    def call
      notification = resolve_notification.with(@params)
      deliver(notification)
    end

    def deliver(notification)
      errors = []

      channels.each do |channel|
        channel.deliver(notification)
      rescue => e
        errors << { channel: channel.class.name, error: e }
      end

      if errors.any?
        errors.each do |err|
          Rails.logger.error(
            "[NotificationEngine] #{err[:channel]} failed: #{err[:error].message}"
          )
        end
      end
    end

    private

    def resolve_notification
      case @event
      when String
        @event.constantize
      when Class
        @event
      else
        "#{@event.to_s.camelize}Notification".constantize
      end
    end

    def channels
      config = NotificationEngine.configuration
      channel_names = config.channels_for(@event)

      channel_names.map { |name| config.resolve_channel(name) }
    end
  end
end
