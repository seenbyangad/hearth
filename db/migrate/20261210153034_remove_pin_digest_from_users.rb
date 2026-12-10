# The parent PIN is gone: the account password opens the Parent corner (simpler: one secret, nothing to set up)
class RemovePinDigestFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :pin_digest, :string
  end
end
