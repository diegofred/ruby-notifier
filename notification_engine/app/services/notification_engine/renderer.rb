module NotificationEngine
  class Renderer
    def initialize(notification)
      @notification = notification
    end

    def to_plain_text
      <<~TEXT
        #{@notification.title}

        #{@notification.body}
      TEXT
    end

    def to_slack
      {
        text: @notification.title,
        blocks: [
          {
            type: "section",
            text: {
              type: "mrkdwn",
              text: "*#{@notification.title}*"
            }
          },
          {
            type: "section",
            text: {
              type: "mrkdwn",
              text: @notification.body
            }
          }
        ]
      }
    end

    def to_email
      {
        subject: @notification.title,
        body: to_plain_text
      }
    end
  end
end
