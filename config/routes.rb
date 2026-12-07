Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resource :registration, only: %i[ new create ], path: "signup", path_names: { new: "" }
  resource :dashboard, only: :show
  resource :organization, only: %i[ edit update ], path: "settings"

  resources :properties do
    resources :calendar_feeds, only: :create, shallow: true
  end
  resources :calendar_feeds, only: :destroy do
    post :sync, on: :member
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "pages#home"
end
