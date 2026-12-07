Rails.application.routes.draw do
  # Serves character pictures saved in the database (on Heroku, see config/storage.yml)
  mount ActiveStorageDB::Engine => "/active_storage_db"

  devise_for :users
  root to: "mentors#index" # the village is the home page (anyone can look around)

  resources :mentors, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
    resources :chats, only: [:create]
    # "✨ Write the rest": fills in the Create a character form from one line (nothing is saved)
    collection do
      post :write
    end
    # "Draw again" on a character's page: POST /mentors/:id/redraw
    member do
      post :redraw
    end
  end

  resources :chats, only: [:index, :show, :destroy] do
    resources :messages, only: [:create]
  end

  # "Forget" button on a mentor's page
  resources :memories, only: [:destroy]
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
