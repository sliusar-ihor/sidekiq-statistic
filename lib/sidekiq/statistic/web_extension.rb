# frozen_string_literal: true

require 'tilt/erb'
require 'json'

module Sidekiq
  module Statistic
    module WebExtension
      JAVASCRIPT_CONTENT_TYPE = { "Content-Type" => "application/javascript" }
      CSS_CONTENT_TYPE = { "Content-Type" => "text/css" }

      def self.registered(app)
        # Configure locales - handle both Sidekiq 8.0+ and older versions
        locale_path = File.expand_path(File.dirname(__FILE__) + '/locales')
        if defined?(Sidekiq::Web.settings) && Sidekiq::Web.respond_to?(:settings)
          # Legacy Sidekiq versions
          Sidekiq::Web.settings.locales << locale_path
        else
          # Sidekiq 8.0+ - configure I18n directly
          I18n.load_path += Dir[File.join(locale_path, '*.yml')]
        end

        app.helpers Helpers::Color
        app.helpers Helpers::Date

        app.get '/statistic' do
          # Handle both Sidekiq 8.0+ url_params and older params access for query params
          query_params = respond_to?(:url_params) ? 
            { 'dateFrom' => url_params('dateFrom'), 'dateTo' => url_params('dateTo') }.compact :
            params
            
          statistic = Workers.new(*calculate_date_range(query_params))
          
          @all_workers = statistic.display

          render(:erb, Views.require_assets('statistic.erb').first)
        end

        app.get '/statistic/charts.json' do
          # Handle both Sidekiq 8.0+ url_params and older params access for query params
          query_params = respond_to?(:url_params) ? 
            { 'dateFrom' => url_params('dateFrom'), 'dateTo' => url_params('dateTo') }.compact :
            params
            
          charts = Charts.new(*calculate_date_range(query_params))
          date = {
            format: date_format,
            labels: charts.dates
          }

          json({
            date: date,
            failed_data: charts.information_for(:failed),
            passed_data: charts.information_for(:passed)
          })
        end

        app.get '/statistic/realtime' do
          @workers = Realtime.new.worker_names
          
          render(:erb, Views.require_assets('realtime.erb').first)
        end

        app.get '/statistic/realtime/charts.json' do
          realtime = Realtime.new

          # Handle both Sidekiq 8.0+ url_params and older params access for query params  
          query_params = respond_to?(:url_params) ? 
            { 'excluded' => url_params('excluded') }.compact :
            params
            
          json(realtime.statistic(query_params))
        end

        app.get '/statistic/realtime/charts_initializer.json' do
          json(Realtime.charts_initializer)
        end

        app.get '/statistic/:worker' do
          # Handle both Sidekiq 8.0+ route_params and older params access
          @name = respond_to?(:route_params) ? route_params(:worker) : params[:worker]

          # Handle both Sidekiq 8.0+ url_params and older params access for query params
          query_params = respond_to?(:url_params) ? 
            { 'dateFrom' => url_params('dateFrom'), 'dateTo' => url_params('dateTo') }.compact :
            params

          @worker_statistic = Workers.new(*calculate_date_range(query_params))
                                     .display_per_day(@name)

          render(:erb, Views.require_assets('worker.erb').first)
        end
      end
    end
  end
end
