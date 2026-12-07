ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

class CalendarSync
  # Test helper: make every CalendarSync use a canned response instead of HTTP.
  def self.stub_any_instance_fetch(response)
    original = instance_method(:http_fetch)
    define_method(:http_fetch) { |*_args| response }
    yield
  ensure
    define_method(:http_fetch, original)
  end
end
