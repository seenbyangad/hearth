Rails.application.routes.draw do
  # Serves character pictures saved in the database (on Heroku, see config/storage.yml)
  mount ActiveStorageDB::Engine => "/active_storage_db"

  # Our own small versions of Devise's log in and sign up pages: they start parent mode (see app/controllers/users)
  devise_for :users, controllers: { sessions: "users/sessions", registrations: "users/registrations" }

  # Version 6, Hearth for Kids (see docs/specs/v6-hearth-for-kids.md)
  get "play", to: "kids#index", as: :play     # "Who's playing?"
  get "parent", to: "parent#show", as: :parent # the Parent corner
  resources :kids, only: [:show, :new, :create, :edit, :update, :destroy] do
    member do
      post :play # a child taps their face: kid mode starts
    end
  end
  # "Grown-ups only": the account password leaves kid mode and opens the Parent corner
  get "grown-ups", to: "grown_ups#new", as: :grown_ups
  post "grown-ups", to: "grown_ups#create"
  # Every minute in kid mode, the page says "still playing" (for the daily time and wiggle breaks)
  resource :playtime, only: [:create]
  # When the time is up or it's bedtime
  get "goodnight", to: "goodnight#show", as: :goodnight
  # The parent's family settings (bedtime)
  patch "parent", to: "parent#update"
  get "parent/chats/:id", to: "parent#chat", as: :parent_chat # reading a child's chat
  resources :safety_alerts, only: [:update]                     # "Seen" on an alert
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
      post :approve # a grown-up says ✅ to a character their child made
    end
  end

  resources :chats, only: [:index, :show, :destroy] do
    resources :messages, only: [:create]
    # The big microphone button: a recording in, the words out
    resources :transcriptions, only: [:create]
    # "📖 Make a book" from this chat
    resources :books, only: [:create]
    # ⚡ Live call (bonus): a short-lived key for the browser, and the call's words for the safety net
    resource :live_call, only: [:create] do
      post :line
    end
    member do
      get :call # the call screen: talk out loud, no reading needed
    end
  end

  # The microphone outside a chat (saying the idea for a new friend)
  resources :transcriptions, only: [:create]

  # The bookshelf and reading a book
  resources :books, only: [:index, :show] do
    member do
      post :make_colouring # 🖍️ turn the book into a colouring book
      get :colouring       # the colouring pages, ready to print
    end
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
