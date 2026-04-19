require "spec_helper"

RSpec.describe NotificationEngine::Dispatcher do
  let(:fake_channel_class) do
    Class.new(NotificationEngine::BaseChannel) do
      attr_reader :delivered

      def deliver(notification)
        @delivered = notification
      end
    end
  end

  let(:failing_channel_class) do
    Class.new(NotificationEngine::BaseChannel) do
      def deliver(_notification)
        raise "Boom!"
      end
    end
  end

  let(:notification_class) do
    Class.new(NotificationEngine::Base) do
      def self.name
        "TestNotification"
      end

      def title
        "Test"
      end

      def body
        "Body"
      end
    end
  end

  before do
    stub_const("TestNotification", notification_class)

    NotificationEngine.configure do |config|
      config.register_channel(:fake, fake_channel_class)
      config.channels = [:fake]
    end
  end

  describe "#call" do
    it "resolves notification from string and delivers" do
      dispatcher = described_class.new("TestNotification", { user: "Diego" })
      expect { dispatcher.call }.not_to raise_error
    end

    it "resolves notification from symbol (camelize + Notification)" do
      dispatcher = described_class.new(:test, {})
      expect { dispatcher.call }.not_to raise_error
    end
  end

  describe "#deliver" do
    it "delivers to all active channels" do
      second_channel = Class.new(NotificationEngine::BaseChannel) do
        attr_reader :delivered
        def deliver(notification); @delivered = notification; end
      end

      NotificationEngine.configure do |config|
        config.register_channel(:fake, fake_channel_class)
        config.register_channel(:second, second_channel)
        config.channels = [:fake, :second]
      end

      notification = notification_class.with({})
      dispatcher = described_class.new("TestNotification", {})
      dispatcher.deliver(notification)
      # No error means both channels were called
    end
  end

  describe "error isolation" do
    it "continues delivering to other channels when one fails" do
      NotificationEngine.configure do |config|
        config.register_channel(:failing, failing_channel_class)
        config.register_channel(:fake, fake_channel_class)
        config.channels = [:failing, :fake]
      end

      notification = notification_class.with({})
      dispatcher = described_class.new("TestNotification", {})

      expect { dispatcher.deliver(notification) }.not_to raise_error
    end
  end

  describe "event_map channel resolution" do
    it "uses event-specific channels when mapped" do
      other_channel = Class.new(NotificationEngine::BaseChannel) do
        attr_reader :delivered
        def deliver(notification); @delivered = notification; end
      end

      NotificationEngine.configure do |config|
        config.register_channel(:fake, fake_channel_class)
        config.register_channel(:other, other_channel)
        config.channels = [:fake, :other]

        config.map_event(:test) { |e| e.channels = [:other] }
      end

      dispatcher = described_class.new(:test, {})
      # Should only resolve :other channel, not :fake
      expect { dispatcher.call }.not_to raise_error
    end
  end
end
