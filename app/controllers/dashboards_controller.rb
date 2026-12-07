class DashboardsController < ApplicationController
  def show
    authorize current_organization, :show?
    render current_organization.host? ? "host" : "cleaning"
  end
end
