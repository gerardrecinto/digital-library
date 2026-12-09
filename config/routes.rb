Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "catalog#index"
  get "catalog", to: "catalog#index", as: :catalog
  resources :works, only: :show
end
