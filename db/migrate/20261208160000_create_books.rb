# Version 6, "Make a book together": a 4-page picture book, written and drawn from a chat
class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.references :kid, null: false, foreign_key: true
      t.references :mentor, null: false, foreign_key: true
      t.string :title
      t.string :status, null: false, default: "writing" # writing, drawing, ready or failed
      t.timestamps
    end

    create_table :book_pages do |t|
      t.references :book, null: false, foreign_key: true
      t.integer :position, null: false # 1 to 4
      t.text :text, null: false
      t.text :picture_description      # what the picture shows (for the image model)
      t.boolean :drawing_failed, null: false, default: false # Hearth couldn't draw it (the words still show)
      t.timestamps
    end
  end
end
