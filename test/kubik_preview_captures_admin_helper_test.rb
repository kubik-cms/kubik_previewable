# frozen_string_literal: true

require "test_helper"

class KubikPreviewCapturesAdminHelperTest < ActiveSupport::TestCase
  include Kubik::PreviewCapturesAdminHelper

  test "show panel requires screenshots configured on model" do
    model = Class.new do
      def self.kubik_preview_screenshots_configured?
        false
      end

      def kubik_preview_captures
        []
      end
    end
    record = model.new
    KubikPreviewable.config.preview_screenshots_enabled = true

    assert_not kubik_preview_captures_show_panel?(record)
  end

  test "normalize_preview_capture_image_url strips absolute hosts to path-only" do
    url = Kubik::PreviewCapturesAdminHelper.normalize_preview_capture_image_url(
      "http://example.org:31000/uploads/store/x.png"
    )
    assert_equal "/uploads/store/x.png", url
  end
end
