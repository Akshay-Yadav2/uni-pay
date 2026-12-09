
class MarketplaceItem < ApplicationRecord
  belongs_to :tenant
  has_many :marketplace_redemptions, dependent: :destroy

  validates :name, presence: true
  validates :credit_cost, numericality: { only_integer: true, greater_than: 0 }
  validates :required_tier, inclusion: { in: User::TIERS }, allow_nil: true

  IMAGE_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze
  MAX_IMAGE_BYTES = 2.megabytes

  validate :uploaded_image_is_a_picture

  # Takes an uploaded file and keeps its bytes in the database (Heroku wipes files on disk
  # at every restart). The type comes from the file's contents, not the name the browser sent.
  def image=(upload)
    @image_error = nil
    return if upload.blank?

    data = upload.read
    type = Marcel::MimeType.for(StringIO.new(data))

    if data.bytesize > MAX_IMAGE_BYTES
      @image_error = "must be smaller than 2 MB"
    elsif !IMAGE_TYPES.include?(type)
      @image_error = "must be a PNG, JPG, GIF or WebP picture"
    else
      self.image_data = data
      self.image_content_type = type
    end
  end

  def image?
    image_content_type.present?
  end

  def available_to?(user)
    return true if required_tier.nil?

    User::TIERS.index(user.tier) >= User::TIERS.index(required_tier)
  end

  private

  def uploaded_image_is_a_picture
    errors.add(:image, @image_error) if @image_error
  end
end
