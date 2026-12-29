# frozen_string_literal: true

source 'https://rubygems.org'

git_source(:github) { |repo_name| "https://github.com/#{repo_name}" }

# Specify your gem's dependencies in zerobounce.gemspec
gemspec

# Transitive dependency floors (security advisories: REXML DoS/ReDoS, Addressable ReDoS).
gem 'rexml', '>= 3.5.1'
gem 'addressable', '>= 2.9.1'

# Coverage, on the Rubies that simplecov 1.x runs on: 0.22, the last one for Ruby 3.0,
# has a security advisory (GHSA-v34c-wjr3-v6v9) that only 1.3.3 fixes.
gem 'simplecov', '~> 1.3', '>= 1.3.3' if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('3.3')
