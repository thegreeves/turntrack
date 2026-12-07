class CalendarFeedPolicy < ApplicationPolicy
  def create? = property_policy.update?
  def destroy? = property_policy.update?
  def sync? = property_policy.sync?

  private
    def property_policy
      PropertyPolicy.new(user, record.property)
    end
end
