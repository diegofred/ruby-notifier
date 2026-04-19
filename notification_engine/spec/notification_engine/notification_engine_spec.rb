require "spec_helper"

RSpec.describe NotificationEngine do
  describe ".configure" do
    it "yields a Configuration instance" do
      described_class.configure do |config|
        expect(config).to be_a(NotificationEngine::Configuration)
      end
    end

    it "persists configuration" do
      described_class.configure do |config|
        config.slack_webhook = "https://test.slack.com"
      end

      expect(described_class.configuration.slack_webhook).to eq("https://test.slack.com")
    end
  end

  describe ".notify" do
    it "dispatches through the Dispatcher" do
      dispatcher = instance_double(NotificationEngine::Dispatcher, call: true)
      allow(NotificationEngine::Dispatcher).to receive(:new).and_return(dispatcher)

      described_class.configure do |config|
        config.channels = []
      end

      described_class.notify(:test_event, user: "Diego")

      expect(NotificationEngine::Dispatcher).to have_received(:new)
        .with(:test_event, { user: "Diego" })
    end
  end
end
