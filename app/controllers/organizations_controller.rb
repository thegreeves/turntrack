class OrganizationsController < ApplicationController
  before_action :set_organization

  def edit
  end

  def update
    if @organization.update(organization_params)
      redirect_to dashboard_path, notice: "Settings saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_organization
      @organization = current_organization
      authorize @organization
    end

    def organization_params
      params.expect(organization: [ :name, :time_zone ])
    end
end
