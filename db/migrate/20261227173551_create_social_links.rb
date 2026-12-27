class CreateSocialLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :social_links do |t|
      t.string :instagram
      t.string :facebook
      t.string :whatsapp
      t.string :tiktok
      t.string :youtube
      t.string :x
      t.string :linkedin
      t.string :pinterest
      t.string :telegram
      t.string :threads
      t.string :google_maps

      t.timestamps
    end
  end
end
