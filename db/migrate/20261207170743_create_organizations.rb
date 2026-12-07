class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :name, null: false
      t.string :kind, null: false
      t.string :time_zone, null: false, default: "Eastern Time (US & Canada)"

      t.timestamps
    end
  end
end
