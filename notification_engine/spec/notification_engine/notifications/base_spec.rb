require "spec_helper"

RSpec.describe NotificationEngine::Base do
  let(:notification_class) do
    Class.new(described_class) do
      def title
        "Test Title"
      end

      def body
        "Hello #{params[:name]}"
      end

      def recipients
        ["user@example.com"]
      end

      def metadata
        { severity: :warning }
      end
    end
  end

  describe ".with" do
    it "creates a new instance with params" do
      notification = notification_class.with(name: "Diego")
      expect(notification.params).to eq({ name: "Diego" })
    end
  end

  describe "#title / #body" do
    it "returns the defined title and body" do
      notification = notification_class.with(name: "Diego")
      expect(notification.title).to eq("Test Title")
      expect(notification.body).to eq("Hello Diego")
    end
  end

  describe "abstract methods" do
    it "raises NotImplementedError for title on base class" do
      expect { described_class.new.title }.to raise_error(NotImplementedError)
    end

    it "raises NotImplementedError for body on base class" do
      expect { described_class.new.body }.to raise_error(NotImplementedError)
    end
  end

  describe "#metadata defaults" do
    it "returns empty hash by default" do
      bare = Class.new(described_class) do
        def title; "t"; end
        def body; "b"; end
      end
      expect(bare.new.metadata).to eq({})
    end
  end

  describe "#recipients defaults" do
    it "returns empty array by default" do
      bare = Class.new(described_class) do
        def title; "t"; end
        def body; "b"; end
      end
      expect(bare.new.recipients).to eq([])
    end
  end
end
