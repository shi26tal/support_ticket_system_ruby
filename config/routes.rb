Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  # /users POST users#create
  # resources :users, only: [ :create ]
  # register

  post "register", to: "users#create", as: "register"

  # Authentication
  post "login", to: "auth#create", as: :login
  delete "logout", to: "auth#destroy", as: :logout
  # refresh token
  post "refresh", to: "auth#refresh"

  # tickets
  resources :tickets, only: [ :index, :create, :update ] do
    resources :messages, only: [ :index, :create ]
  end
  resources :categories, only: [ :index, :create, :update ]

  # to displat the list of customers for admin and agents. Admin can see all customers, agents can see only the customers assigned to them. Customers can see only themselves.
  resources :customers, only: [ :index ]

  # POST /agents/:id/categories
  # categories_agent POST   /agents/:id/categories(.:format)        agents#categories
  resources :agents, only: [ :index, :create, :update ] do
    post :categories, to: "agents#assign_categories", on: :member
  end
  # get "register", to: "users#new", as: "register"

  get "activities", to: "activities#index"
end
