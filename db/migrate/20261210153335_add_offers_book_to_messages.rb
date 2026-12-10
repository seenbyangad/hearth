# "📖 Shall we turn our chat into a picture book?": the friend's reply that shows this invitation
class AddOffersBookToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :offers_book, :boolean, default: false, null: false
  end
end
