require "spec_helper"

RSpec.describe NotificationEngine::EmailChannel do
  let(:notification) do
    double("Notification",
      title: "Welcome",
      body: "Hello there",
      recipients: ["user@example.com"]
    )
  end

  before do
    NotificationEngine.configure do |config|
      config.default_email_from = "no-reply@app.com"
      config.default_email_to = ["fallback@app.com"]
    end
  end

  describe "#deliver" do
    it "builds an email via the Mailer" do
      mail_double = double("Mail", deliver_later: true)
      allow(NotificationEngine::Mailer).to receive(:notify_email).and_return(mail_double)

      described_class.new.deliver(notification)

      expect(NotificationEngine::Mailer).to have_received(:notify_email).with(
        to: ["user@example.com"],
        subject: "Welcome",
        body: a_string_including("Hello there")
      )
    end

    it "falls back to default_email_to when recipients is empty" do
      no_recipients = double("Notification",
        title: "Alert",
        body: "Oops",
        recipients: []
      )

      mail_double = double("Mail", deliver_later: true)
      allow(NotificationEngine::Mailer).to receive(:notify_email).and_return(mail_double)

      described_class.new.deliver(no_recipients)

      expect(NotificationEngine::Mailer).to have_received(:notify_email).with(
        to: ["fallback@app.com"],
        subject: anything,
        body: anything
      )
    end
  end
end
