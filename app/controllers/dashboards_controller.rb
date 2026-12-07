class DashboardsController < ApplicationController
  WINDOW = 14.days

  def show
    authorize current_organization, :show?

    if current_organization.host?
      properties = policy_scope(Property).active
      @property_count = properties.count
      @turnovers = Turnover.where(property: properties).not_cancelled
        .within(Date.current..(Date.current + WINDOW)).includes(:property, :cleaning_org)
      render "host"
    else
      render "cleaning"
    end
  end
end
