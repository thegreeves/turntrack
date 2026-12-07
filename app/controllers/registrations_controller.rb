class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: "Try again later." }

  def new
    @registration = Registration.new(kind: params[:kind].presence_in(Organization.kinds.keys) || "host")
  end

  def create
    @registration = Registration.new(registration_params)
    if @registration.save
      start_new_session_for @registration.user
      redirect_to dashboard_path, notice: "Welcome to TurnTrack, #{@registration.user.first_name}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def registration_params
      params.expect(registration: [ :kind, :name, :organization_name, :email_address, :password, :time_zone ])
    end
end
