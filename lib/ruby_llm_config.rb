require 'ruby_llm'

RubyLLM.configure do |config|
  config.gemini_api_key = ENV["GEMINI_API_KEY"]
  config.default_model = "gemini-2.5-flash"
  # config.default_image_model = "gemini-2.5-flash-image-preview"
end
