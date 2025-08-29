# frozen_string_literal: true

begin
  require 'sidekiq/web'
rescue LoadError
  # client-only usage
end

require 'sidekiq/api'
require 'sidekiq/statistic/configuration'
require 'sidekiq/statistic/statistic/metric'
require 'sidekiq/statistic/statistic/metrics/cache_keys'
require 'sidekiq/statistic/statistic/metrics/store'
require 'sidekiq/statistic/middleware'
require 'sidekiq/statistic/base'
require 'sidekiq/statistic/statistic/charts'
require 'sidekiq/statistic/statistic/realtime'
require 'sidekiq/statistic/statistic/runtime'
require 'sidekiq/statistic/statistic/workers'
require 'sidekiq/statistic/version'
require 'sidekiq/statistic/views'
require 'sidekiq/statistic/web_extension'
require 'sidekiq/statistic/web_api_extension'
require 'sidekiq/statistic/helpers/color'
require 'sidekiq/statistic/helpers/date'

module Sidekiq
  module Statistic
    class << self
      attr_writer :configuration
    end

    def self.configuration
      @configuration ||= Configuration.new
    end

    def self.configure
      yield(configuration)
    end
  end
end

Sidekiq.configure_server do |config|
  config.server_middleware do |chain|
    chain.add Sidekiq::Statistic::Middleware
  end
end

if defined?(Sidekiq::Web)
  # Support for Sidekiq 8.0+ configure API
  if Sidekiq::Web.respond_to?(:configure)
    Sidekiq::Web.configure do |config|
      config.register(Sidekiq::Statistic::WebApiExtension, 
                     name: 'statistic_api', 
                     tab: nil, 
                     index: nil)
      config.register(Sidekiq::Statistic::WebExtension, 
                     name: 'statistic', 
                     tab: 'Statistic', 
                     index: 'statistic',
                     root_dir: File.expand_path("statistic/views", File.dirname(__FILE__)),
                     asset_paths: ["stylesheets", "js"])
    end
  else
    # Fallback for older Sidekiq versions
    Sidekiq::Web.register Sidekiq::Statistic::WebApiExtension
    Sidekiq::Web.register Sidekiq::Statistic::WebExtension
    Sidekiq::Web.tabs['Statistic'] = 'statistic'
  end
end
