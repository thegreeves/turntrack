class PropertyPolicy < ApplicationPolicy
  def index? = user.host?
  def show? = owns?
  def create? = user.host? && (user.owner? || user.manager?)
  def update? = owns? && (user.owner? || user.manager?)
  def destroy? = owns? && user.owner?
  def sync? = owns?

  class Scope < ApplicationPolicy::Scope
    def resolve
      user.host? ? scope.where(organization: user.organization) : scope.none
    end
  end

  private
    def owns?
      user.host? && record.organization_id == user.organization_id
    end
end
