require "spec_helper"

RSpec.describe NotificationEngine::BaseChannel do
  it "raises NotImplementedError on #deliver" do
    expect { described_class.new.deliver(double) }
      .to raise_error(NotImplementedError)
  end
end
