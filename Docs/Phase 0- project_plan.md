# NotificationEngine (Rails Engine) – Full Implementation Guide

## Overview

**NotificationEngine** is a mountable Rails engine designed to provide a **flexible, reusable, and multi-channel notification system**.

It aims to:

* Replace or complement `ActionMailer`
* Support multiple delivery channels (Slack, Email, Teams, etc.)
* Provide a clean, developer-friendly API
* Be easily pluggable into any Rails application

---

## Core Philosophy

The system is built around three main concepts:

1. **Event** → What happened
2. **Notification** → How the message is constructed
3. **Channel** → Where/how it is delivered

---

## Engine Setup

```bash
rails plugin new notification_engine --mountable
```

---

## Project Structure

```
notification_engine/
  app/
    jobs/
      notification_engine/delivery_job.rb

    models/
      notification_engine/notification.rb
      notification_engine/delivery.rb (optional)

    services/
      notification_engine/dispatcher.rb
      notification_engine/renderer.rb

    notifications/
      notification_engine/base.rb

    channels/
      notification_engine/base_channel.rb
      notification_engine/slack_channel.rb
      notification_engine/email_channel.rb
      notification_engine/teams_channel.rb

    mailers/
      notification_engine/mailer.rb

  lib/
    notification_engine.rb
    notification_engine/engine.rb
    notification_engine/configuration.rb
```

---

## Core Entry Point

### `lib/notification_engine.rb`

```ruby
module NotificationEngine
  class << self
    attr_accessor :configuration

    def configure
      self.configuration ||= Configuration.new
      yield(configuration)
    end

    def notify(event, params = {})
      Dispatcher.new(event, params).call
    end
  end
end
```

---

## Configuration

### `lib/notification_engine/configuration.rb`

```ruby
module NotificationEngine
  class Configuration
    attr_accessor :channels,
                  :event_map,
                  :teams_webhook,
                  :slack_webhook,
                  :default_email_from,
                  :default_email_to

    def initialize
      @channels = []
      @event_map = {}
    end

    def map_event(name)
      event_config = EventConfig.new
      yield(event_config)
      @event_map[name] = event_config
    end
  end

  class EventConfig
    attr_accessor :channels

    def initialize
      @channels = []
    end
  end
end
```

---

## Engine Definition

### `lib/notification_engine/engine.rb`

```ruby
module NotificationEngine
  class Engine < ::Rails::Engine
    isolate_namespace NotificationEngine
  end
end
```

---

## Notification Base Class

### `app/notifications/notification_engine/base.rb`

```ruby
module NotificationEngine
  class Base
    attr_reader :params

    def self.with(params = {})
      new(params)
    end

    def initialize(params = {})
      @params = params
    end

    def deliver_now
      Dispatcher.new(self.class.name, params).deliver(self)
    end

    def deliver_later
      DeliveryJob.perform_later(self.class.name, params)
    end

    def title
      raise NotImplementedError
    end

    def body
      raise NotImplementedError
    end

    def metadata
      {}
    end

    def recipients
      []
    end
  end
end
```

---

## Dispatcher (Core Logic)

### `app/services/notification_engine/dispatcher.rb`

```ruby
module NotificationEngine
  class Dispatcher
    def initialize(event, params)
      @event = event
      @params = params
    end

    def call
      notification_class = resolve_notification_class
      notification = notification_class.with(@params)

      deliver(notification)
    end

    def deliver(notification)
      channels.each do |channel|
        channel.deliver(notification)
      end
    end

    private

    def resolve_notification_class
      if @event.is_a?(String)
        @event.constantize
      else
        "#{@event.to_s.camelize}Notification".constantize
      end
    end

    def channels
      NotificationEngine.configuration.channels.map do |channel|
        case channel
        when :slack
          NotificationEngine::SlackChannel.new
        when :email
          NotificationEngine::EmailChannel.new
        when :teams
          NotificationEngine::TeamsChannel.new
        else
          raise "Unknown channel: #{channel}"
        end
      end
    end
  end
end
```

---

## Renderer (Multi-Channel Formatting)

### `app/services/notification_engine/renderer.rb`

```ruby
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
```

---

## Channels

### Base Channel

```ruby
module NotificationEngine
  class BaseChannel
    def deliver(notification)
      raise NotImplementedError
    end
  end
end
```

---

### Slack Channel

```ruby
# app/channels/notification_engine/slack_channel.rb

require 'net/http'
require 'uri'
require 'json'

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
```

---




### Team Channel
```ruby 
# app/channels/notification_engine/teams_channel.rb

require 'net/http'
require 'uri'
require 'json'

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
``



### Email Channel (Using ActionMailer)

```ruby
# app/channels/notification_engine/email_channel.rb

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
```

---

## Mailer

### `app/mailers/notification_engine/mailer.rb`

```ruby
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
```

---

## ActiveJob Integration

### `app/jobs/notification_engine/delivery_job.rb`

```ruby
module NotificationEngine
  class DeliveryJob < ActiveJob::Base
    queue_as :default

    def perform(notification_class, params)
      notification = notification_class.constantize.with(params)
      Dispatcher.new(notification_class, params).deliver(notification)
    end
  end
end
```

---

## Example Notification

```ruby
class UserCreatedNotification < NotificationEngine::Base
  def title
    "New User Created"
  end

  def body
    "User #{params[:user].email} has been created"
  end

  def recipients
    ["admin@company.com"]
  end
end
```

---

## Configuration in Host App

```ruby
NotificationEngine.configure do |config|
  config.channels = [:slack, :email]

  config.slack_webhook = ENV['SLACK_WEBHOOK']

  config.default_email_from = "no-reply@yourapp.com"
  config.default_email_to   = ["alerts@yourapp.com"]
end
```

---

## Usage

### Mailer-style API

```ruby
UserCreatedNotification.with(user: user).deliver_later
```

### Event-based API

```ruby
NotificationEngine.notify(:user_created, user: user)
```

---

## Optional Persistence (Future Enhancement)

Generate model:

```bash
rails g model notification_engine/notification event:string payload:jsonb
```

Possible usage:

```ruby
Notification.create!(event: @event, payload: @params)
```

---

## Key Features Achieved

* Multi-channel delivery (Slack + Email)
* ActionMailer integration
* Async delivery via ActiveJob
* Extensible architecture
* Clean developer experience
* Configurable channels
* Reusable renderer

---

## Known Limitations (Current Version)

* No retry system
* No delivery tracking
* No per-channel templating
* No rate limiting
* No UI/dashboard
* No multi-tenant configuration

---

## Recommended Next Steps

1. Add retry logic per channel
2. Add delivery persistence and logs
3. Add channel-specific templates
4. Implement rate limiting / throttling
5. Add observability (logs, metrics)
6. Add multi-tenant support
7. Build admin dashboard

---

## Final Notes

This implementation already:

* Covers ~70% of real-world notification needs
* Replaces many `ActionMailer` use cases
* Provides a strong foundation for scaling into a full notification system

The remaining work is mainly around **resilience, observability, and advanced customization**.
