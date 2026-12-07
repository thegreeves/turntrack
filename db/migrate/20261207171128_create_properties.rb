class CreateProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :properties do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :address
      t.string :time_zone, null: false
      t.time :checkout_time, null: false, default: "11:00"
      t.time :checkin_time, null: false, default: "15:00"
      t.text :access_notes
      t.references :default_cleaning_org, foreign_key: { to_table: :organizations }
      t.string :color, null: false, default: "emerald"
      t.datetime :archived_at
      t.timestamps
    end
  end
end
