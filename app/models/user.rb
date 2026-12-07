class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  belongs_to :organization

  # owner: runs the host account or the cleaning business.
  # manager: helps a host run properties (later phase).
  # cleaner: a team member of a cleaning business.
  enum :role, { owner: "owner", manager: "manager", cleaner: "cleaner" }, validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validate :role_fits_organization

  delegate :host?, :cleaning?, to: :organization

  def first_name
    name.split.first
  end

  private
    def role_fits_organization
      return unless organization && role
      if organization.host? && cleaner?
        errors.add(:role, "cleaner is only for cleaning businesses")
      elsif organization.cleaning? && manager?
        errors.add(:role, "manager is only for host accounts")
      end
    end
end
