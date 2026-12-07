class Organization < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :properties, dependent: :destroy

  enum :kind, { host: "host", cleaning: "cleaning" }, validate: true

  validates :name, presence: true, length: { maximum: 100 }
  validates :time_zone, inclusion: { in: ActiveSupport::TimeZone.all.map(&:name) }

  def owner
    users.find_by(role: :owner)
  end

  def kind_label
    host? ? "Host" : "Cleaning business"
  end
end
