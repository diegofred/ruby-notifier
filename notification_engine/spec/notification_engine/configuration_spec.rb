require "spec_helper"

RSpec.describe NotificationEngine::Configuration do
  subject(:config) { described_class.new }

  describe "#register_channel / #resolve_channel" do
    it "registers and resolves a channel class" do
      dummy_channel = Class.new(NotificationEngine::BaseChannel)
      config.register_channel(:sms, dummy_channel)

      resolved = config.resolve_channel(:sms)
      expect(resolved).to be_a(dummy_channel)
    end

    it "accepts string keys and resolves with symbols" do
      dummy_channel = Class.new(NotificationEngine::BaseChannel)
      config.register_channel("webhook", dummy_channel)

      expect(config.resolve_channel(:webhook)).to be_a(dummy_channel)
    end

    it "raises for unregistered channels" do
      expect { config.resolve_channel(:unknown) }
        .to raise_error(RuntimeError, /Unknown channel: unknown/)
    end
  end

  describe "#channels" do
    it "defaults to empty" do
      expect(config.channels).to eq([])
    end

    it "stores active channels as symbols" do
      config.channels = ["slack", :email]
      expect(config.channels).to eq([:slack, :email])
    end
  end

  describe "#map_event / #channels_for" do
    before do
      config.channels = [:slack, :email]
    end

    it "returns event-specific channels when mapped" do
      config.map_event(:alert) { |e| e.channels = [:slack] }

      expect(config.channels_for(:alert)).to eq([:slack])
    end

    it "falls back to active channels when event is not mapped" do
      expect(config.channels_for(:unmapped)).to eq([:slack, :email])
    end
  end
end
