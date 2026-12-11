# frozen_string_literal: true

require "test_helper"

class KubikPreviewable::RegeneratePreviewScreenshotsJobTest < ActiveSupport::TestCase
  test "perform fans out multiple variant keys into separate jobs" do
    enqueued = []
    job_class = KubikPreviewable::RegeneratePreviewScreenshotsJob
    job_class.singleton_class.define_method(:perform_later) { |*args| enqueued << args }

    job_class.new.perform("Page", 1, %w[desktop mobile])

    assert_equal 2, enqueued.size
    assert_equal [["Page", 1, ["desktop"]], ["Page", 1, ["mobile"]]], enqueued
  end
end