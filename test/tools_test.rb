require 'minitest/autorun'
require_relative '../lib/tools'

class ToolsTest < Minitest::Test

  # Image generation is EXPENSIVE. Only uncomment if you need to quickly run tests.
  # def test_preview_image
  #   image = PreviewImage.new.execute(name: "Test", description: "A very small banana", details: "A very small banana for purposes of testing image generation.")
  #   assert_equal true, image[:success]
  #   assert_equal "images/Test.png", image[:image_url]
  # end
end
