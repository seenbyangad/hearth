# Version 6: the safety net. Every time it steps in, the parent sees an alert in the Parent corner.
class CreateSafetyAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :safety_alerts do |t|
      t.references :kid, null: false, foreign_key: true
      t.references :chat, null: false, foreign_key: true
      t.references :message, foreign_key: true   # what the child said (or the answer that was replaced)
      t.string :level, null: false                 # "watch" (worth a hug) or "serious" (the child may be in danger)
      t.string :source, null: false                # "child" (something the child said) or "friend" (an answer we blocked)
      t.text :note                                 # one calm sentence for the parent
      t.datetime :seen_at                          # when the parent pressed "Seen"
      t.timestamps
    end

    # How Hearth's safety net answered: nil (a normal AI answer), "grown_up" (the pre-written
    # "tell a grown-up" answer) or "replaced" (the AI's answer failed the check and was swapped)
    add_column :messages, :safety, :string
  end
end
