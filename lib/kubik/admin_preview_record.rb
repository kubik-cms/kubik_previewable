# frozen_string_literal: true

module Kubik
  module AdminPreviewRecord
    extend ActiveSupport::Concern

    def kubik_admin_preview_record
      return resource unless resource.respond_to?(:admin_content_snapshot_for)
      return resource unless resource.respond_to?(:default_admin_content_version_key)

      key = params[:content_version_id].presence || resource.default_admin_content_version_key
      resource.admin_content_snapshot_for(key)
    end
  end
end
