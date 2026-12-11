# frozen_string_literal: true

module Kubik
  module PreviewCapturesAdminHelper
    def kubik_preview_captures_show_panel?(record)
      return false unless record
      return false unless record.class.respond_to?(:kubik_preview_screenshots_configured?)
      return false unless record.class.kubik_preview_screenshots_configured?
      return false unless ::KubikPreviewable.config.preview_screenshots_enabled?

      true
    end

    def kubik_preview_captures_available?(record)
      record.kubik_preview_captures.any?(&:displayable?)
    end

    def kubik_preview_captures_in_progress?(record)
      record.kubik_preview_captures.in_progress.exists?
    end

    def kubik_preview_captures_stream_name(record)
      "kubik_preview_captures:#{record.class.name}:#{record.id}"
    end

    def kubik_preview_captures_dom_id(record)
      "kubik_preview_captures_#{dom_id(record)}"
    end

    def kubik_preview_captures_inner_dom_id(record)
      "kubik_preview_captures_inner_#{dom_id(record)}"
    end

    def kubik_render_preview_captures_panel(record)
      render partial: "kubik_previewable/admin/preview_captures_panel", locals: { record: record }
    end

    def kubik_preview_capture_variant_label(record, variant_key)
      record.class.kubik_preview_variant_config(variant_key)[:label] || variant_key.to_s.humanize
    end

    def kubik_regenerate_preview_capture_path(record, variant_key)
      route_key = record.model_name.singular_route_key
      send(:"regenerate_preview_capture_admin_#{route_key}_path", record, variant: variant_key)
    rescue StandardError
      nil
    end

    def kubik_regenerate_all_preview_captures_path(record)
      route_key = record.model_name.singular_route_key
      send(:"regenerate_preview_captures_admin_#{route_key}_path", record)
    rescue StandardError
      nil
    end

    def kubik_admin_preview_path(record)
      return unless record.class.respond_to?(:kubik_previewable_opts)

      opts = record.class.kubik_previewable_opts
      return unless opts && ActiveModel::Type::Boolean.new.cast(opts[:preview_enabled])

      route_key = record.model_name.singular_route_key
      send(:"preview_#{route_key}_admin_#{route_key}_path", record)
    rescue StandardError
      nil
    end

    def kubik_admin_preview_enabled?(record)
      kubik_admin_preview_path(record).present?
    end

    def kubik_preview_capture_dimensions(capture, record)
      width = capture.viewport_width
      height = capture.viewport_height
      if width.blank? || height.blank?
        config = record.class.kubik_preview_variant_config(capture.variant)
        width = config[:width]
        height = config[:height]
      end
      [width.to_i, height.to_i]
    end

    def kubik_preview_capture_variant_dimensions(record, variant_key, capture: nil)
      return kubik_preview_capture_dimensions(capture, record) if capture

      config = record.class.kubik_preview_variant_config(variant_key)
      [config[:width].to_i, config[:height].to_i]
    end

    def kubik_preview_capture_viewport_width_percent(record, variant_key)
      widths = record.class.kubik_preview_screenshot_variant_keys.map do |key|
        record.class.kubik_preview_variant_config(key)[:width].to_i
      end
      max_width = widths.max.to_i
      return 100 if max_width <= 0

      current = record.class.kubik_preview_variant_config(variant_key)[:width].to_i
      ((current.to_f / max_width) * 100).round
    end

    def kubik_preview_capture_viewport_pixel_size(record, variant_key, capture: nil)
      if capture&.viewport_width.present?
        [capture.viewport_width.to_i, capture.viewport_height.to_i]
      else
        kubik_preview_capture_variant_dimensions(record, variant_key, capture: capture)
      end
    end

    def kubik_preview_capture_viewport_style(record, variant_key, capture: nil)
      width_px, height_px = kubik_preview_capture_viewport_pixel_size(record, variant_key, capture: capture)
      percent = kubik_preview_capture_viewport_width_percent(record, variant_key)
      [
        "--kubik-preview-captures-viewport-width: #{percent}%",
        "--kubik-preview-captures-aspect-ratio: #{width_px} / #{height_px}"
      ].join("; ")
    end

    def kubik_preview_capture_active_tab(record, captures_by_variant:, variant_keys:)
      preview_variant = params[:preview_variant].presence if respond_to?(:params)
      return preview_variant.to_s if preview_variant.present?

      in_progress = variant_keys.find { |k| captures_by_variant[k.to_s]&.in_progress? }
      return in_progress.to_s if in_progress

      displayable = variant_keys.find { |k| captures_by_variant[k.to_s]&.displayable? }
      return displayable.to_s if displayable

      variant_keys.first&.to_s
    end

    def kubik_preview_capture_regenerate_form_attrs(**attrs)
      data = { turbo: true, turbo_stream: true }.merge(attrs.delete(:data) || {})
      attrs.merge(data: data)
    end

    def kubik_preview_capture_image_tag(capture, record:, **options)
      source = Kubik::PreviewCaptureFiles.adapter.image_tag_source(capture)
      source = Kubik::PreviewCapturesAdminHelper.normalize_preview_capture_image_url(source)
      options = options.dup
      extra_class = options.delete(:class)
      options[:class] = ["kubik-preview-captures__image", extra_class].compact.join(" ")
      options[:style] = [options[:style], "max-width: 100%; height: auto;"].compact.join("; ")
      image_tag(source, **options)
    end

    def absolute_preview_capture_image_url(source)
      Kubik::PreviewCapturesAdminHelper.normalize_preview_capture_image_url(source)
    end

    module_function

    def normalize_preview_capture_image_url(source)
      return source if source.blank?
      return source if source.start_with?("/")

      if source.start_with?("//")
        path = URI.parse("http:#{source}").path
        return path if path.present?
      end

      if source.is_a?(String) && source.match?(%r{\Ahttps?://}i)
        path = URI.parse(source).path
        return path if path.present?
      end

      source
    rescue URI::InvalidURIError
      source
    end

    def broadcast_preview_captures_panel(record)
      return unless defined?(Turbo::StreamsChannel)
      return unless record.is_a?(ActiveRecord::Base)

      record = record.class.find(record.id)
      record.association(:kubik_preview_captures).reset

      helper = Object.new.extend(ActionView::RecordIdentifier).extend(Kubik::PreviewCapturesAdminHelper)
      stream = helper.kubik_preview_captures_stream_name(record)
      target = helper.kubik_preview_captures_inner_dom_id(record)

      Turbo::StreamsChannel.broadcast_replace_to(
        stream,
        target: target,
        partial: "kubik_previewable/admin/preview_captures_inner",
        locals: { record: record },
        helpers: [Kubik::PreviewCapturesAdminHelper]
      )
    rescue StandardError => e
      Rails.logger.error("[kubik_preview_capture] Turbo broadcast failed: #{e.class}: #{e.message}")
      raise if Rails.env.test?
    end
  end
end
