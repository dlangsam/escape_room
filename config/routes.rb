Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  resources :time_slots, only: [ :index ] do
    member do
      post :hold
      post :confirm
      post :release
    end
  end

  resources :bookings, only: [ :index ]
end
