# frozen_string_literal: true

require 'jsonapi/formatter'
require 'jsonapi/processor'
require 'concurrent'

module JSONAPI
  class Configuration
    attr_accessor :raise_if_parameters_not_allowed, :warn_on_route_setup_issues, :warn_on_missing_routes,
                  :warn_on_performance_issues, :default_allow_include_to_one, :default_allow_include_to_many, :allow_sort, :allow_filter, :default_paginator, :default_page_size, :maximum_page_size, :use_text_errors, :top_level_links_include_pagination, :top_level_meta_include_record_count, :top_level_meta_record_count_key, :top_level_meta_include_page_count, :top_level_meta_page_count_key, :include_backtraces_in_errors, :include_application_backtraces_in_errors, :exception_class_allowlist, :allow_all_exceptions, :always_include_to_one_linkage_data, :always_include_to_many_linkage_data, :resource_cache, :default_caching, :default_resource_cache_field, :resource_cache_digest_function, :resource_cache_usage_report_function, :default_exclude_links, :use_related_resource_records_for_joins, :resource_key_type
    attr_reader :json_key_format, :route_format, :default_processor_klass_name, :cache_formatters

    def initialize
      # :underscored_key, :camelized_key, :dasherized_key, or custom
      self.json_key_format = :dasherized_key

      # :underscored_route, :camelized_route, :dasherized_route, or custom
      self.route_format = :dasherized_route

      # :integer, :uuid, :string, or custom (provide a proc)
      self.resource_key_type = :integer

      # optional request features
      self.default_allow_include_to_one = true
      self.default_allow_include_to_many = true
      self.allow_sort = true
      self.allow_filter = true

      self.raise_if_parameters_not_allowed = true

      self.warn_on_route_setup_issues = true
      self.warn_on_missing_routes = true
      self.warn_on_performance_issues = true

      # :none, :offset, :paged, or a custom paginator name
      self.default_paginator = :none

      # Output pagination links at top level
      self.top_level_links_include_pagination = true

      self.default_page_size = 10
      self.maximum_page_size = 20

      # Metadata
      # Output record count in top level meta for find operation
      self.top_level_meta_include_record_count = false
      self.top_level_meta_record_count_key = :record_count

      self.top_level_meta_include_page_count = false
      self.top_level_meta_page_count_key = :page_count

      self.use_text_errors = false

      # Whether or not to include exception backtraces in JSONAPI error
      # responses.  Defaults to `false` in anything other than development or test.
      self.include_backtraces_in_errors = (Rails.env.development? || Rails.env.test?)

      # Whether or not to include exception application backtraces in JSONAPI error
      # responses.  Defaults to `false` in anything other than development or test.
      self.include_application_backtraces_in_errors = (Rails.env.development? || Rails.env.test?)

      # List of classes that should not be rescued by the operations processor.
      self.exception_class_allowlist = []

      # If enabled, will override configuration option `exception_class_allowlist`
      # and allow all exceptions.
      self.allow_all_exceptions = false

      # Resource Linkage
      # Controls the serialization of resource linkage for non compound documents
      self.always_include_to_one_linkage_data = false
      self.always_include_to_many_linkage_data = false

      # The default Operation Processor to use if one is not defined specifically
      # for a Resource.
      self.default_processor_klass_name = 'JSONAPI::Processor'

      # Formatter Caching
      # Set to false to disable caching of string operations on keys and links.
      self.cache_formatters = true

      # Resource cache
      # An ActiveSupport::Cache::Store or similar, used by Resources with caching enabled.
      self.resource_cache = nil

      # Cache resources by default
      self.default_caching = false

      # Default resource cache field
      self.default_resource_cache_field = :updated_at

      # Resource cache digest function
      self.resource_cache_digest_function = Digest::SHA2.new.method(:base64digest)

      # Resource cache usage reporting
      self.resource_cache_usage_report_function = nil

      # Global configuration for links exclusion
      self.default_exclude_links = :none

      # Use a related resource's `records` when performing joins.
      self.use_related_resource_records_for_joins = true
    end

    def cache_formatters=(bool)
      @cache_formatters = bool
      if bool
        @key_formatter_tlv = Concurrent::ThreadLocalVar.new
        @route_formatter_tlv = Concurrent::ThreadLocalVar.new
      else
        @key_formatter_tlv = nil
        @route_formatter_tlv = nil
      end
    end

    def json_key_format=(format)
      @json_key_format = format
      return unless defined?(@cache_formatters)

      @key_formatter_tlv = Concurrent::ThreadLocalVar.new
    end

    def route_format=(format)
      @route_format = format
      return unless defined?(@cache_formatters)

      @route_formatter_tlv = Concurrent::ThreadLocalVar.new
    end

    def key_formatter
      if cache_formatters
        formatter = @key_formatter_tlv.value
        return formatter if formatter
      end

      formatter = JSONAPI::Formatter.formatter_for(json_key_format)

      formatter = @key_formatter_tlv.value = formatter.cached if cache_formatters

      formatter
    end

    def route_formatter
      if cache_formatters
        formatter = @route_formatter_tlv.value
        return formatter if formatter
      end

      formatter = JSONAPI::Formatter.formatter_for(route_format)

      formatter = @route_formatter_tlv.value = formatter.cached if cache_formatters

      formatter
    end

    def exception_class_allowed?(e)
      @allow_all_exceptions ||
        @exception_class_allowlist.flatten.any? { |k| e.class.ancestors.map(&:to_s).include?(k.to_s) }
    end

    def default_processor_klass
      @default_processor_klass ||= default_processor_klass_name.safe_constantize
    end

    def default_processor_klass_name=(default_processor_klass_name)
      @default_processor_klass = nil
      @default_processor_klass_name = default_processor_klass_name
    end
  end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end
  end

  def self.configure
    yield(configuration)
  end

  def self.polymorphic_types(name)
    @poly_hash ||= {}.tap do |hash|
      ActiveRecord::Base.descendants.each do |klass|
        klass.reflect_on_all_associations(:has_many).select { |r| r.options[:as] }.each do |reflection|
          (hash[reflection.options[:as]] ||= []) << klass.name.underscore
        end
      end
    end
    @poly_hash[name.to_sym]
  end
end
