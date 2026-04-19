require "spec_helper"
require "net/http"

RSpec.describe NotificationEngine::TeamsChannel do
  let(:notification) do
    double("Notification",
      title: "Incident",
      body: "DB connection lost",
      metadata: { severity: :critical }
    )
  end

  before do
    NotificationEngine.configure do |config|
      config.teams_webhook = "https://outlook.office.com/webhook/test"
    end
  end

  describe "#deliver" do
    it "posts a MessageCard to the configured webhook" do
      success_response = instance_double(Net::HTTPSuccess)
      allow(success_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
      allow(Net::HTTP).to receive(:post).and_return(success_response)

      expect { described_class.new.deliver(notification) }.not_to raise_error

      expect(Net::HTTP).to have_received(:post).with(
        URI.parse("https://outlook.office.com/webhook/test"),
        anything,
        { "Content-Type" => "application/json" }
      )
    end

    it "uses red theme color for critical severity" do
      success_response = instance_double(Net::HTTPSuccess)
      allow(success_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
      allow(Net::HTTP).to receive(:post).and_return(success_response)

      described_class.new.deliver(notification)

      payload = JSON.parse(Net::HTTP).to_s rescue nil
      # Verify through the post call args
      expect(Net::HTTP).to have_received(:post) do |_uri, body, _headers|
        parsed = JSON.parse(body)
        expect(parsed["themeColor"]).to eq("FF0000")
      end
    end
  end
end
