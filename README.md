# JSONAPI::Resources (Read-Only Fork)

`JSONAPI::Resources`, or "JR", provides a high-performance framework for serving **read-only** JSON:API compliant responses in Rails 7.1+ applications.

Like JSON:API itself, JR's design is focused on the resources served by an API. JR needs little more than a definition
of your resources, including their attributes and relationships, to make your server compliant with JSON API.

**Note: This version of JR is strictly read-only. Mutation operations (create, update, destroy) have been removed to streamline the library for high-scale reading purposes.**

## Installation

Add JR to your application's `Gemfile`:

```ruby
gem 'jsonapi-resources'
```

And then execute:

```bash
bundle
```

## Usage

Define your resources in `app/resources`. They are immutable by default.

```ruby
class PostResource < JSONAPI::Resource
  attribute :title
  attribute :body
  has_one :author
  has_many :comments
end
```

Define your routes in `config/routes.rb`:

```ruby
jsonapi_resources :posts
```

This will automatically generate only the read-only routes (`index`, `show`, `show_relationship`, `show_related_resource`, `index_related_resources`).

## License

Copyright 2014-2024 Cerebris Corporation. MIT License (see LICENSE for details).
