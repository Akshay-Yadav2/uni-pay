Rails.application.routes.draw do
  # Set the home page to target the Courses index view
  root "courses#index"

  # Standard full RESTful routes generated for the resources
  resources :courses
  resources :students
  resources :enrollments

  # Student wallet (singular resource: /wallet)
  resource :wallet, only: [ :show ]

  # Restrict routes for Instructor to specific targeted actions only (e.g., only index and show)
  resources :instructors, only: [ :index, :show ]
end
