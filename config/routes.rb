
Rails.application.routes.draw do
  # The API contract is generated from request specs and served through the
  # Rswag engines. Both engines use the same /api-docs prefix so the UI can
  # load the generated OpenAPI document without a second host.
  mount Rswag::Api::Engine => "/api-docs"
  mount Rswag::Ui::Engine => "/api-docs"

  namespace :api do
    namespace :v1 do
      resource :session, only: [ :show, :create, :destroy ], controller: "sessions"
      post "oauth/token", to: "oauth_tokens#create", as: :oauth_token
      resource :wallet, only: [ :show ]
      get "checkins/:token", to: "checkins#show", as: :checkin
      post "checkins/:token", to: "checkins#create"
      scope "admin", as: "admin" do
        resources :wallets, only: [ :index, :show ], controller: "admin_wallets"
        resources :users, only: [ :index, :update ], controller: "admin_users" do
          post :approve_campus, on: :member
        end
      end
      resource :membership, only: [ :show ]
      get "me", to: "sessions#show"
      resources :registrations, only: [ :create ]
      resource :paydrop, only: [ :show ], controller: "paydrop" do
        patch "location", action: :update_location, on: :member
      end
      resources :transfers, only: [ :create ] do
        resources :disputes, only: [ :create ], controller: "transfer_disputes"
        resource :verification, only: [ :create ], controller: "transfer_verifications" do
          post :resend
        end
      end
      resources :transactions, only: [ :index, :create ]
      resources :users, only: [ :update ]
      resources :paydrop_requests, only: [ :create, :show ] do
        get :incoming, on: :collection
        post :confirm, on: :member
      end
      resources :disputes, only: [ :index ] do
        member do
          post :reverse
          post :reject
        end
      end
      resources :audit_logs, only: [ :index, :show ]
      resources :receipts, only: [ :index, :create ]
      resources :marketplace_items, only: [ :index, :create ] do
        resource :redemption, only: [ :create ], controller: "marketplace_redemptions"
      end
      resources :merchant_checkouts, only: [ :create ]
      resources :metrics, only: [ :index ]
      resources :events, only: [ :create, :show ]
      resources :upcoming_events, only: [ :index ]
      resources :pay_in_store_codes, only: [ :create ]
    end
  end

  root "dashboards#show"

  # Installable app (PWA): the web app manifest and the service worker, from app/views/pwa
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  get "dashboard", to: "dashboards#show", as: :dashboard
  get "signup", to: "registrations#new", as: :signup
  post "signup", to: "registrations#create"

  # Sign in / sign out
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout
  resource :password_reset, only: [ :new, :create, :edit, :update ]

  # Sign in with Google (OmniAuth handles POST /auth/google_oauth2)
  get "auth/google_oauth2/callback", to: "google_sessions#create", as: :google_callback
  get "auth/failure", to: "google_sessions#failure", as: :google_failure
  resource :google_signup, only: [ :new, :create ], path: "signup/google"

  # Older step definitions still call new_user_session_path
  get "users/sign_in", to: "sessions#new", as: :new_user_session

  # Organizers create campus events and get a QR code for check-in
  resources :events, only: [ :index, :new, :create, :show ]
  # Students see what is coming up on their campus (no QR codes: they scan those at the event)
  resources :upcoming_events, only: [ :index ], path: "upcoming-events"

  # Event QR code check-in
  get "checkin/:token", to: "checkins#show", as: :checkin
  post "checkin/:token", to: "checkins#create"

  # Merchant checkout terminal: staff submit a student's redemption token code
  resource :merchant_checkout, only: [ :new, :create ]

  # Merchant income metrics dashboard
  resources :metrics, only: [ :index ]

  # Campus admin pages
  namespace :admin do
    resources :tenants, only: [ :index, :new, :create ]
    resources :users, only: [ :index, :edit, :update ] do
      patch :approve_campus, on: :member
    end
    resource :system_parameters, only: [ :edit, :update ]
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

  # Student wallet
  resource :phone_verification, only: [ :new, :create, :edit, :update ]
  resource :email_confirmation, only: [ :show, :create ]
  post "webhooks/sendgrid/events", to: "webhooks/sendgrid_events#create", as: :webhooks_sendgrid_events
  resource :wallet, only: [ :show ] do
    resources :transactions, only: [ :index ]
    # Add money: buy credits by card on Stripe Checkout
    resource :top_up, only: [ :new, :create ], path: "add-money" do
      get "success"
    end
  end
  resources :transfers, only: [ :new, :create ] do
    member do
      get "verify", to: "sms_verifications#show", as: :verify
      patch "verify", to: "sms_verifications#update"
      post "verify/resend", to: "sms_verifications#create", as: :resend_verification
    end
    resources :disputes, only: [ :new, :create ]
  end

  # Student profile management
  get "profile", to: "profiles#show", as: :profile
  get "profile/edit", to: "profiles#edit", as: :edit_profile
  get "profile/delete", to: "profiles#delete", as: :delete_profile
  patch "profile", to: "profiles#update"
  delete "profile", to: "profiles#destroy"
  get "profile/password", to: "profiles#password"
  patch "profile/password", to: "profiles#update_password"
  # VIP membership: see your plan and upgrade with credits or by card (Stripe Checkout)
  resource :membership, only: [ :show ] do
    post "upgrade"
    post "checkout"
    get "checkout/success", action: :checkout_success, as: :checkout_success
  end
  post "webhooks/stripe", to: "webhooks/stripe_events#create", as: :webhooks_stripe_events
  resources :receipts, only: [ :index ]

  resources :transactions, only: [] do
    resources :receipts, only: [ :create ]
  end

  resources :merchants, only: [] do
    resource :redemption, only: [ :new, :create ]
  end

  # Marketplace catalog
  # Marketplace catalog and item creation
  resources :marketplace_items, only: [ :index, :new, :create ]

  # Marketplace reward redemption
  # The QR code in the redemption email opens this pass; no sign-in needed.
  get "rewards/pass/:token", to: "reward_passes#show", as: :reward_pass
  get "rewards/pass/:token/qr", to: "reward_passes#qr", as: :reward_pass_qr

  resources :marketplace_items, only: [] do
    resource :redemption, only: [ :create ], controller: "marketplace_redemptions"
    resource :image, only: [ :show ], controller: "marketplace_item_images"
  end
  # Pay in store: a one-time code the student shows at a campus shop's checkout terminal
  resource :pay_in_store, only: [ :show, :create, :destroy ], controller: "pay_in_store", path: "pay-in-store"

  # PayDrop
  resource :paydrop, only: [ :show ], controller: "paydrop" do
    patch "location", action: :update_location
  end

  resources :paydrop_requests, only: [ :create, :show ] do
    post "confirm", on: :member
  end
end
