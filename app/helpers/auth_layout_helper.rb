module AuthLayoutHelper
  COVERS = %w[cover.webp cover.jpg].freeze

  def auth_cover
    COVERS.find { |name| Rails.public_path.join(name).file? }
  end
end
