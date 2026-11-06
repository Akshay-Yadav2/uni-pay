
Rails.application.routes.draw do
  # Set the home page to target the Courses index view
  root "courses#index"

  # Standard full RESTful routes generated for the resources
  resources :courses
  resources :students
  resources :enrollments

  # Sign in / sign out
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  # Older step definitions still call new_user_session_path, so keep that name working.
  get "users/sign_in", to: "sessions#new", as: :new_user_session

  # Event QR code check-in (the QR code links to GET /checkin/:token)
  get "checkin/:token", to: "checkins#show", as: :checkin
  post "checkin/:token", to: "checkins#create"

  # Campus admin pages, always scoped to the admin's tenant
  namespace :admin do
    resources :wallets, only: [ :index, :show ]
    resources :audit_logs, only: [ :index, :show ]
    resources :disputes, only: [ :index, :show ] do
      member do
        post "reverse"
        post "reject"
      end
    end
    resources :transfers, only: [ :show ]
  end

  # Student wallet (singular resource: /wallet)
  post "webhooks/sendgrid/events", to: "webhooks/sendgrid_events#create", as: :webhooks_sendgrid_events

  resource :wallet, only: [ :show ] do
    resources :transactions, only: [ :index ]
  end

  resources :transfers, only: [ :new, :create ] do
    member do
      get "verify", to: "sms_verifications#show", as: :verify
      patch "verify", to: "sms_verifications#update"
    end
    resources :disputes, only: [ :new, :create ]
  end

  # Student profile management
  get "profile", to: "profiles#show", as: :profile
  get "profile/edit", to: "profiles#edit", as: :edit_profile
  patch "profile", to: "profiles#update"
  get "profile/password", to: "profiles#password"
  patch "profile/password", to: "profiles#update_password"

  # VIP membership: see your plan and upgrade with credits
  resource :membership, only: [ :show ] do
    post "upgrade"
  end

  resources :receipts, only: [ :index ]

  resources :transactions, only: [] do
    resources :receipts, only: [ :create ]
  end

  resources :merchants, only: [] do
    resource :redemption, only: [ :new, :create ]
  end

  # PayDrop: send credits to a VIP's nearby users, confirmed with the recipient's code
  resource :paydrop, only: [ :show ], controller: "paydrop" do
    patch "location", action: :update_location
  end

  resources :paydrop_requests, only: [ :create, :show ] do
    post "confirm", on: :member
  end

  # Restrict routes for Instructor to specific targeted actions only (e.g., only index and show)
  resources :instructors, only: [ :index, :show ]
end
