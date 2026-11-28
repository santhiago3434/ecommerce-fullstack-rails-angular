require "logger"
require_relative "boot"

require "rails/all"

require "logger"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Backend
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.0

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
     config.autoload_paths << Rails.root.join("lib")

    # ----- i18n: português do Brasil como idioma padrão -----
    config.i18n.default_locale = :'pt-BR'   # ⭐ faz o Devise responder em PT
    config.i18n.fallbacks = [:en]           # se faltar alguma tradução, cai no inglês

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
