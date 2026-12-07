class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user, :current_organization
  around_action :use_organization_time_zone, if: :authenticated?

  rescue_from Pundit::NotAuthorizedError, with: :forbidden

  private
    def current_user
      Current.user
    end

    def current_organization
      current_user&.organization
    end

    def pundit_user
      current_user
    end

    def use_organization_time_zone(&block)
      Time.use_zone(current_organization&.time_zone || Time.zone, &block)
    end

    def forbidden
      redirect_back_or_to dashboard_path, alert: "You don't have access to that."
    end
end
