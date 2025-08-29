# frozen_string_literal: true

require 'json'

module Sidekiq
  module Statistic
    module WebApiExtension
      def self.registered(app)
        app.helpers Helpers::Color
        app.helpers Helpers::Date

        app.get '/api/statistic.json' do
          content_type :json
          
          # Handle both Sidekiq 8.0+ url_params and older params access for query params
          query_params = respond_to?(:url_params) ? 
            { 'dateFrom' => url_params('dateFrom'), 'dateTo' => url_params('dateTo') }.compact :
            params
            
          statistic = Sidekiq::Statistic::Workers.new(*calculate_date_range(query_params))
          Sidekiq.dump_json(workers: statistic.display)
        end

        app.get '/api/statistic/:worker.json' do
          content_type :json
          
          # Handle both Sidekiq 8.0+ route_params and older params access
          worker_name = respond_to?(:route_params) ? route_params(:worker) : params[:worker]
          
          # Handle both Sidekiq 8.0+ url_params and older params access for query params
          query_params = respond_to?(:url_params) ? 
            { 'dateFrom' => url_params('dateFrom'), 'dateTo' => url_params('dateTo') }.compact :
            params

          worker_statistic =
            Sidekiq::Statistic::Workers
              .new(*calculate_date_range(query_params))
              .display_per_day(worker_name)

          Sidekiq.dump_json(days: worker_statistic)
        end
      end
    end
  end
end
