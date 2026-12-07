class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :property, null: false, foreign_key: true
      t.references :calendar_feed, null: false, foreign_key: true
      t.string :uid, null: false
      t.date :check_in, null: false
      t.date :check_out, null: false
      t.string :status, null: false, default: "reserved"
      t.string :summary
      t.datetime :last_seen_at
      t.jsonb :raw, null: false, default: {}
      t.timestamps
    end
    add_index :bookings, [ :calendar_feed_id, :uid ], unique: true
    add_index :bookings, [ :property_id, :check_out ]
  end
end
