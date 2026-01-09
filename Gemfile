source "https://rubygems.org"

gem "puma", ">= 5.0"
gem "ruby_llm", "~> 1.9"
gem "sinatra", "~> 4.2"
gem "dotenv", "~> 3.2"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "brakeman", require: false
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end

