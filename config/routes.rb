Rails.application.routes.draw do
  get 'card_contents/new'
  get 'card_contents/edit'
  get 'card_contents/create'
  get 'card_contents/update'
  get 'card_contents/destroy'
  root 'home#index'
  get 'feed',:to=>'home#feed'
  resources :comments, only: [:create, :destroy]
  resources :cards do
    patch :sort_blocks, on: :member
    patch :sort_main, on: :member
    patch :main, to: "cards#update_main", on: :member
    patch "main_fields/:field", to: "cards#update_main_field", on: :member, as: :main_field,
                                constraints: { field: Regexp.union(%w[title event_time place address]) }
    resources :card_pictures, only: [:create, :update, :destroy]
  end
  resources :card_contents
  resources :galleries do
    resources :gallery_pictures, only: [:create, :update, :destroy]
  end
  resources :notices
  resources :card_blocks, only: [:update]

  get "maps/search", to: "maps#search"
  resources :maps
end