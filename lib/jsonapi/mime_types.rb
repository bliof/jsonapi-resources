# frozen_string_literal: true

require 'json'

module JSONAPI
  MEDIA_TYPE = 'application/vnd.api+json'

  module MimeTypes
    def self.install
      Mime::Type.register JSONAPI::MEDIA_TYPE, :api_json

      parsers = ActionDispatch::Request.parameter_parsers.merge(
        Mime::Type.lookup(JSONAPI::MEDIA_TYPE).symbol => parser
      )
      ActionDispatch::Request.parameter_parsers = parsers
    end

    def self.parser
      lambda do |body|
        
          data = JSON.parse(body)
          raise JSONAPI::Exceptions::InvalidRequestFormat unless data.is_a?(Hash)
            data.with_indifferent_access
          
            
          
        rescue JSON::ParserError => e
          { _parser_exception: JSONAPI::Exceptions::BadRequest.new(e.to_s) }
        rescue StandardError => e
          { _parser_exception: e }
        
      end
    end
  end

  MimeTypes.install
end
