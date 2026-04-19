require "net/http"
require "uri"
require "json"

module NotificationEngine
  class TeamsChannel < BaseChannel
    def deliver(notification)
      uri = URI.parse(webhook_url)

      response = Net::HTTP.post(
        uri,
        payload(notification).to_json,
        headers
      )

      handle_response(response)
    rescue => e
      handle_error(e)
    end

    private

    def payload(notification)
      renderer = Renderer.new(notification)

      {
        "@type": "MessageCard",
        "@context": "http://schema.org/extensions",
        summary: notification.title,
        themeColor: theme_color(notification),
        title: notification.title,
        text: renderer.to_plain_text.gsub("\n", "<br>")
      }
    end

    def headers
      { "Content-Type" => "application/json" }
    end

    def webhook_url
      NotificationEngine.configuration.teams_webhook
    end

    def theme_color(notification)
      case notification.metadata[:severity]
      when :critical then "FF0000"
      when :warning  then "FFA500"
      else "0076D7"
      end
    end

    def handle_response(response)
      unless response.is_a?(Net::HTTPSuccess)
        raise "Teams delivery failed: #{response.body}"
      end
    end

    def handle_error(error)
      Rails.logger.error("[NotificationEngine][Teams] #{error.message}")
      raise error
    end
  end
end
