module NotificationEngine
  class EmailChannel < BaseChannel
    def deliver(notification)
      renderer = Renderer.new(notification)
      email_data = renderer.to_email

      NotificationEngine::Mailer.notify_email(
        to: recipients(notification),
        subject: email_data[:subject],
        body: email_data[:body]
      ).deliver_later
    rescue => e
      handle_error(e)
    end

    private

    def recipients(notification)
      notification.recipients.presence ||
        NotificationEngine.configuration.default_email_to
    end

    def handle_error(error)
      Rails.logger.error("[NotificationEngine][Email] #{error.message}")
      raise error
    end
  end
end
