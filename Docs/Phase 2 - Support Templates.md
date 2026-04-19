🧠 Objetivo

Agregar un sistema de templates por canal, con:

soporte ERB (Rails native)
layouts
override desde la app host
fallback inteligente
opcional: métodos Ruby custom por canal
🧱 1. Estructura de templates

Dentro del engine:

app/views/notification_engine/
  user_created/
    slack.json.erb
    email.html.erb
    email.text.erb
    teams.json.erb

  layouts/
    email.html.erb
Override en app host

Rails automáticamente permite override si el host define:

app/views/notification_engine/user_created/email.html.erb

👉 Esto es clave: tu engine queda extensible sin tocar código

🎨 2. Renderer V2 (template-aware)

Reemplazamos el renderer simple por uno basado en ActionView.

app/services/notification_engine/renderer.rb
module NotificationEngine
  class Renderer
    def initialize(notification, channel)
      @notification = notification
      @channel = channel
    end

    def render
      return custom_render if custom_template?

      render_template
    end

    private

    def render_template
      ApplicationController.render(
        template: template_path,
        layout: layout,
        assigns: assigns,
        formats: formats
      )
    end

    def template_path
      "notification_engine/#{notification_name}/#{template_name}"
    end

    def notification_name
      @notification.class.name.demodulize
        .underscore
        .remove("_notification")
    end

    def template_name
      case @channel
      when :slack then "slack"
      when :email then "email"
      when :teams then "teams"
      else raise "Unknown channel #{@channel}"
      end
    end

    def formats
      case @channel
      when :slack, :teams then [:json]
      when :email then [:html]
      end
    end

    def layout
      return nil unless @channel == :email
      "notification_engine/layouts/email"
    end

    def assigns
      {
        notification: @notification,
        params: @notification.params
      }
    end

    def custom_template?
      @notification.respond_to?("to_#{@channel}")
    end

    def custom_render
      @notification.send("to_#{@channel}")
    end
  end
end

📧 3. Email templates (real)
email.html.erb
<h1><%= notification.title %></h1>

<p><%= notification.body %></p>

<% if params[:user] %>
  <p>User: <%= params[:user].email %></p>
<% end %>
email.text.erb
<%= notification.title %>

<%= notification.body %>

<% if params[:user] %>
User: <%= params[:user].email %>
<% end %>
Layout
<!-- app/views/notification_engine/layouts/email.html.erb -->

<html>
  <body style="font-family: Arial;">
    <%= yield %>
  </body>
</html>
💬 4. Slack template
slack.json.erb
{
  "text": "<%= notification.title %>",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*<%= notification.title %>*"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "<%= notification.body %>"
      }
    }
  ]
}

5. Teams template
teams.json.erb
{
  "@type": "MessageCard",
  "@context": "http://schema.org/extensions",
  "summary": "<%= notification.title %>",
  "themeColor": "0076D7",
  "title": "<%= notification.title %>",
  "text": "<%= notification.body.gsub("\n", "<br>") %>"
}
🔌 6. Actualizar canales para usar renderer
Slack
def payload(notification)
  json = Renderer.new(notification, :slack).render
  JSON.parse(json)
end
Teams
def payload(notification)
  json = Renderer.new(notification, :teams).render
  JSON.parse(json)
end
Email
def deliver(notification)
  html = Renderer.new(notification, :email).render

  NotificationEngine::Mailer.notify_email(
    to: recipients(notification),
    subject: notification.title,
    body: html
  ).deliver_later
end
⚡ 7. Override con métodos (modo power-user)

Si querés bypass templates:

class PaymentFailedNotification < NotificationEngine::Base
  def to_slack
    {
      text: "🔥 Payment failed",
      blocks: [...]
    }
  end
end

👉 Esto tiene prioridad sobre templates

🧠 8. Fallback strategy

Podés agregar fallback automático:

def render
  render_template
rescue ActionView::MissingTemplate
  fallback_render
end

def fallback_render
  {
    title: @notification.title,
    body: @notification.body
  }.to_json
end
⚠️ 9. Problemas reales que estás resolviendo

✔ Diferentes formatos por canal
✔ Layouts reutilizables
✔ Override sin tocar engine
✔ Separación de contenido vs lógica

🚨 10. Problemas que vas a tener (y es mejor saberlo ahora)
Templates JSON con ERB son frágiles (coma mal puesta = crash)
HTML email real requiere inline CSS
Slack blocks tienen límites
Teams es inconsistente

👉 Esto es normal en sistemas multi-canal