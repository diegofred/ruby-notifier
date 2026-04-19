🧱 1. Configuración de retries
lib/notification_engine/configuration.rb
module NotificationEngine
  class Configuration
    attr_accessor :channels,
                  :event_map,
                  :teams_webhook,
                  :slack_webhook,
                  :default_email_from,
                  :default_email_to,
                  :retry_options

    def initialize
      @channels = []
      @event_map = {}
      @retry_options = {
        max_attempts: 5,
        base_delay: 5,   # seconds
        max_delay: 300,  # 5 minutes
        jitter: 0.3      # 30% randomness
      }
    end
  end
end
⚠️ 2. Errores tipados
lib/notification_engine/errors.rb
module NotificationEngine
  class Error < StandardError; end

  # Retryable
  class NetworkError < Error; end
  class TimeoutError < Error; end
  class RateLimitError < Error; end

  # No retry
  class ConfigurationError < Error; end
  class InvalidPayloadError < Error; end
end
📦 3. RetryableDeliveryJob (core)
app/jobs/notification_engine/retryable_delivery_job.rb
module NotificationEngine
  class RetryableDeliveryJob < ActiveJob::Base
    queue_as :default

    retry_on NotificationEngine::NetworkError,
             NotificationEngine::TimeoutError,
             NotificationEngine::RateLimitError,
             wait: :exponentially_longer,
             attempts: -> { NotificationEngine.configuration.retry_options[:max_attempts] }

    discard_on NotificationEngine::ConfigurationError,
               NotificationEngine::InvalidPayloadError

    def perform(notification_class, params, channel_name, attempt: 1)
      notification = notification_class.constantize.with(params)
      channel = build_channel(channel_name)

      channel.deliver(notification)

      log_success(notification_class, channel_name, attempt)
    rescue NotificationEngine::Error => e
      log_failure(notification_class, channel_name, attempt, e)
      raise e # ActiveJob maneja retry/discard
    rescue => e
      log_failure(notification_class, channel_name, attempt, e)
      raise NotificationEngine::NetworkError.new(e.message)
    end

    private

    def build_channel(channel_name)
      case channel_name.to_sym
      when :slack then NotificationEngine::SlackChannel.new
      when :email then NotificationEngine::EmailChannel.new
      when :teams then NotificationEngine::TeamsChannel.new
      else
        raise NotificationEngine::ConfigurationError, "Unknown channel #{channel_name}"
      end
    end

    def log_success(notification_class, channel, attempt)
      Rails.logger.info("[NotificationEngine][#{channel}] SUCCESS #{notification_class} (attempt #{attempt})")
    end

    def log_failure(notification_class, channel, attempt, error)
      Rails.logger.error("[NotificationEngine][#{channel}] FAILURE #{notification_class} (attempt #{attempt}) - #{error.class}: #{error.message}")
    end
  end
end
🔁 4. Backoff personalizado (mejor que el default)

Si querés control fino (recomendado), reemplazá wait: :exponentially_longer por cálculo manual:

def self.backoff(attempt)
  opts = NotificationEngine.configuration.retry_options

  base = opts[:base_delay]
  max  = opts[:max_delay]
  jitter = opts[:jitter]

  delay = [base * (2 ** (attempt - 1)), max].min

  # jitter ±%
  jitter_amount = delay * jitter
  delay + rand(-jitter_amount..jitter_amount)
end

Y en vez de retry_on, hacés re-enqueue manual:

rescue NotificationEngine::Error => e
  if attempt < max_attempts
    wait = self.class.backoff(attempt)
    self.class.set(wait: wait).perform_later(notification_class, params, channel_name, attempt: attempt + 1)
  else
    log_dead(notification_class, channel_name, attempt, e)
  end
end
🧵 5. Dispatcher actualizado (por canal async)
app/services/notification_engine/dispatcher.rb
def deliver(notification)
  channels.each do |channel_name|
    RetryableDeliveryJob.perform_later(
      notification.class.name,
      notification.params,
      channel_name,
      attempt: 1
    )
  end
end

def channels
  NotificationEngine.configuration.channels
end

👉 Ahora cada canal es independiente.

🔌 6. Adaptar canales para errores correctos
Slack
def handle_response(response)
  unless response.is_a?(Net::HTTPSuccess)
    case response.code.to_i
    when 429
      raise NotificationEngine::RateLimitError, response.body
    when 500..599
      raise NotificationEngine::NetworkError, response.body
    else
      raise NotificationEngine::InvalidPayloadError, response.body
    end
  end
end
Teams
def handle_response(response)
  unless response.is_a?(Net::HTTPSuccess)
    raise NotificationEngine::NetworkError, response.body
  end
end
Email
rescue Net::SMTPFatalError => e
  raise NotificationEngine::InvalidPayloadError, e.message
rescue Net::SMTPServerBusy, Net::OpenTimeout => e
  raise NotificationEngine::TimeoutError, e.message
end
☠️ 7. Dead letter handling (cuando ya no reintenta)
def log_dead(notification_class, channel, attempt, error)
  Rails.logger.fatal(
    "[NotificationEngine][#{channel}] DEAD #{notification_class} after #{attempt} attempts - #{error.class}: #{error.message}"
  )
end

👉 En V2 esto debería ir a DB.

📊 8. (Opcional pero PRO) Persistencia de intentos

Modelo:

rails g model notification_engine/delivery \
  notification_type:string \
  channel:string \
  status:string \
  attempts:integer \
  last_error:text

Uso:

Delivery.create!(
  notification_type: notification_class,
  channel: channel_name,
  status: "failed",
  attempts: attempt,
  last_error: error.message
)
🧠 9. Qué lograste con esto

✔ Retry independiente por canal
✔ Backoff realista
✔ Protección contra rate limits
✔ Separación de errores
✔ Escalable con Sidekiq sin cambiar código