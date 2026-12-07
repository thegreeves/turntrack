class CreateTurnovers < ActiveRecord::Migration[8.1]
  def change
    create_table :turnovers do |t|
      t.references :property, null: false, foreign_key: true
      t.references :departing_booking, null: false, foreign_key: { to_table: :bookings }, index: { unique: true }
      t.references :arriving_booking, foreign_key: { to_table: :bookings }
      t.date :date, null: false
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.boolean :same_day, null: false, default: false
      t.references :cleaning_org, foreign_key: { to_table: :organizations }
      t.references :assignee, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "unassigned"
      t.text :notes
      t.datetime :started_at
      t.datetime :completed_at
      t.timestamps
    end
    add_index :turnovers, [ :property_id, :date ]
    add_index :turnovers, [ :cleaning_org_id, :date ]

    create_table :turnover_events do |t|
      t.references :turnover, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.string :action, null: false
      t.jsonb :data, null: false, default: {}
      t.datetime :created_at, null: false
    end
  end
end
