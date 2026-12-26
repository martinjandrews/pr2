source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.3.1'

gem 'rails', '~> 7.2.0'
gem 'minitest', '~> 5.25'
gem 'sprockets-rails'
gem 'pg', '~> 1.5'
gem 'puma', '~> 7.2'
gem 'sassc-rails'
gem 'bootstrap-sass', '~> 3.4'
gem 'jquery-rails'
gem 'turbolinks', '~> 5'
gem 'jbuilder'
gem 'devise', '~> 5.0'
gem 'simple_form', '~> 5.2'
gem 'rack-cors'

group :development, :test do
  gem 'debug', platforms: %i[mri windows]
  gem 'capybara', '~> 3.39'
  gem 'selenium-webdriver'
end

group :development do
  gem 'web-console', '~> 4.2'
end

# Matrix maths for the Bradley-Terry rating scripts (load_matches.rb).
# Optional so production installs skip it; enable locally with:
#   bundle config set --local with rating
group :rating, optional: true do
  gem 'csv'
  gem 'numo-narray-alt'
  gem 'numo-linalg-alt'
end
