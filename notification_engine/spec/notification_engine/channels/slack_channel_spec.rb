require "spec_helper"
require "net/http"

RSpec.describe NotificationEngine::SlackChannel do
  let(:notification) do
    double("Notification", title: "Alert", body: "Server is down")
  end

  before do
    NotificationEngine.configure do |config|
      config.slack_webhook = "https://hooks.slack.com/services/test"
    end
  end

  describe "#deliver" do
    it "posts to the configured webhook URL" do
      success_response = instance_double(Net::HTTPSuccess)
      allow(success_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
      allow(Net::HTTP).to receive(:post).and_return(success_response)

      expect { described_class.new.deliver(notification) }.not_to raise_error

      expect(Net::HTTP).to have_received(:post).with(
        URI.parse("https://hooks.slack.com/services/test"),
        anything,
        { "Content-Type" => "application/json" }
      )
    end

    it "raises on non-success response" do
      fail_response = instance_double(Net::HTTPServerError, body: "error")
      allow(fail_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)
      allow(Net::HTTP).to receive(:post).and_return(fail_response)

      expect { described_class.new.deliver(notification) }
        .to raise_error(RuntimeError, /Slack delivery failed/)
    end
  end
end
