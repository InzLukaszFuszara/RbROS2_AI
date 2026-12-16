# frozen_string_literal: true

source 'https://rubygems.org'

gemspec

gem 'cucumber', '~> 10.2', require: false
gem 'minitest', '~> 5.20'
gem 'rake', '~> 13.0'
gem 'rake-compiler', '~> 1.2'
gem 'rdoc', '>= 6.6'
gem 'rubocop', '~> 1.60'
gem 'rubocop-minitest', require: false
gem 'rubocop-rake', require: false
# Cucumber needs sys-uname, which loads win32ole on Windows; Ruby 4.0 no
# longer ships win32ole as a default gem.
gem 'win32ole', install_if: -> { Gem.win_platform? }, require: false
