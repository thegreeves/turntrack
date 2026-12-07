class OrganizationPolicy < ApplicationPolicy
  def show?
    record == user.organization
  end

  def update?
    show? && user.owner?
  end
end
