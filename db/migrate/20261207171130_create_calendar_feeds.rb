class CreateCalendarFeeds < ActiveRecord::Migration[8.1]
  def change
    create_table :calendar_feeds do |t|
      t.references :property, null: false, foreign_key: true
      t.string :source, null: false, default: "airbnb"
      t.text :url, null: false
      t.datetime :last_synced_at
      t.string :last_status
      t.text :last_error
      t.integer :failure_count, null: false, default: 0
      t.string :etag
      t.string :last_modified
      t.timestamps
    end
  end
end
