module NotificationEngine
  class Configuration
    attr_accessor :event_map,
                  :teams_webhook,
                  :slack_webhook,
                  :default_email_from,
                  :default_email_to

    def initialize
      @channel_registry = {}
      @active_channels = []
      @event_map = {}
    end

    # Register a channel class under a symbolic name
    def register_channel(name, klass)
      @channel_registry[name.to_sym] = klass
    end

    # Set which registered channels are active for delivery
    def channels=(list)
      @active_channels = list.map(&:to_sym)
    end

    # Returns the list of active channel names
    def channels
      @active_channels
    end

    # Instantiate a channel by its registered name
    def resolve_channel(name)
      klass = @channel_registry[name.to_sym]
      raise "Unknown channel: #{name}. Did you forget to register it?" unless klass

      klass.new
    end

    # Map an event to specific channels
    def map_event(name)
      event_config = EventConfig.new
      yield(event_config)
      @event_map[name.to_sym] = event_config
    end

    # Resolve channels for a specific event (falls back to active channels)
    def channels_for(event)
      config = @event_map[event.to_sym]
      config ? config.channels : @active_channels
    end
  end

  class EventConfig
    attr_accessor :channels

    def initialize
      @channels = []
    end
  end
end
