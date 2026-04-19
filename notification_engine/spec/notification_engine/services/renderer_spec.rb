require "spec_helper"

RSpec.describe NotificationEngine::Renderer do
  let(:notification) do
    double("Notification", title: "Deploy Complete", body: "Version 2.0 is live")
  end

  subject(:renderer) { described_class.new(notification) }

  describe "#to_plain_text" do
    it "includes title and body" do
      text = renderer.to_plain_text
      expect(text).to include("Deploy Complete")
      expect(text).to include("Version 2.0 is live")
    end
  end

  describe "#to_slack" do
    it "returns a valid Slack payload with blocks" do
      payload = renderer.to_slack

      expect(payload[:text]).to eq("Deploy Complete")
      expect(payload[:blocks].length).to eq(2)
      expect(payload[:blocks][0][:type]).to eq("section")
      expect(payload[:blocks][0][:text][:text]).to eq("*Deploy Complete*")
      expect(payload[:blocks][1][:text][:text]).to eq("Version 2.0 is live")
    end
  end

  describe "#to_email" do
    it "returns subject and body" do
      result = renderer.to_email

      expect(result[:subject]).to eq("Deploy Complete")
      expect(result[:body]).to include("Version 2.0 is live")
    end
  end
end
