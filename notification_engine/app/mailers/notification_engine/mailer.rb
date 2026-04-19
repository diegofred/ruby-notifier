module NotificationEngine
  class Mailer < ActionMailer::Base
    default from: -> { NotificationEngine.configuration.default_email_from }

    def notify_email(to:, subject:, body:)
      @body = body

      mail(
        to: to,
        subject: subject
      ) do |format|
        format.text { render plain: @body }
        format.html { render html: "<pre>#{@body}</pre>".html_safe }
      end
    end
  end
end
