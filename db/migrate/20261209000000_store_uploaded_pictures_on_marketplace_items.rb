# Pictures are uploaded now instead of linked. They live in the database because
# Heroku wipes files written to disk every time the app restarts.
class StoreUploadedPicturesOnMarketplaceItems < ActiveRecord::Migration[8.1]
  def change
    remove_column :marketplace_items, :image_url, :string
    add_column :marketplace_items, :image_data, :binary
    add_column :marketplace_items, :image_content_type, :string
  end
end
