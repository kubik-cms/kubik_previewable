# frozen_string_literal: true

module KubikPreviewable
  class RegeneratePreviewScreenshotsJob < ApplicationJob
    queue_as :default

    def perform(class_name, record_id, variant_keys = nil)
      record = class_name.constantize.find_by(id: record_id)
      return unless record
      return unless record.class.kubik_preview_screenshots_configured?

      keys = Array(variant_keys).map(&:to_s).reject(&:blank?)
      keys = record.class.kubik_preview_screenshot_variant_keys.map(&:to_s) if keys.empty?

      if keys.size > 1
        keys.each { |variant_key| self.class.perform_later(class_name, record_id, [variant_key]) }
        return
      end

      variant_key = keys.first
      return unless variant_key

      Kubik::PreviewCaptureService::Regenerator.capture_single_variant!(record, variant_key)
    end
  end
end
