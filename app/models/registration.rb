# Signs up a new account: creates the organization (a host account or a
# cleaning business) and its owner in one transaction.
class Registration
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :kind, :string, default: "host"
  attribute :name, :string
  attribute :organization_name, :string
  attribute :email_address, :string
  attribute :password, :string
  attribute :time_zone, :string, default: "Eastern Time (US & Canada)"

  validates :kind, inclusion: { in: Organization.kinds.keys }
  validates :name, :organization_name, :email_address, :password, presence: true

  attr_reader :user

  def save
    return false unless valid?

    ActiveRecord::Base.transaction do
      organization = Organization.create!(name: organization_name, kind: kind, time_zone: time_zone)
      @user = organization.users.create!(name: name, email_address: email_address,
        password: password, role: :owner)
    end
    true
  rescue ActiveRecord::RecordInvalid => e
    e.record.errors.each do |error|
      attribute = e.record.is_a?(Organization) && error.attribute == :name ? :organization_name : error.attribute
      errors.add(attribute, error.message)
    end
    false
  end
end
