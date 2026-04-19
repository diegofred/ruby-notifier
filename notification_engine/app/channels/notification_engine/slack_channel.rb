require "net/http"
require "uri"
require "json"

module NotificationEngine
  class SlackChannel < BaseChannel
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
      Renderer.new(notification).to_slack
    end

    def headers
      { "Content-Type" => "application/json" }
    end

    def webhook_url
      NotificationEngine.configuration.slack_webhook
    end

    def handle_response(response)
      unless response.is_a?(Net::HTTPSuccess)
        raise "Slack delivery failed: #{response.body}"
      end
    end

    def handle_error(error)
      Rails.logger.error("[NotificationEngine][Slack] #{error.message}")
      raise error
    end
  end
end
