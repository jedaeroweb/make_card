Rails.application.routes.draw do
  get 'card_contents/new'
  get 'card_contents/edit'
  get 'card_contents/create'
  get 'card_contents/update'
  get 'card_contents/destroy'

  # 예전 규칙을 짐작해 들어온 /ko 는 접두어 없는 주소로
  get "ko(/*path)", to: redirect(status: 301) { |params, _| "/#{params[:path]}" }, format: false

  # 검색에 나올 공개 화면: 한국어는 /faqs, 다른 언어는 /en/faqs 처럼 앞에 언어가 붙는다 (LocalePaths)
  scope "(:locale)", locale: LocalePaths::PATTERN, format: false do
    root "home#index"
    get "cards/new", to: "cards#new", as: :new_card
    resources :faqs, only: [:index]
    resource :manual, only: [:show]
  end

  get 'feed',:to=>'home#feed'
  resources :comments, only: [:create, :destroy]
  resources :cards, except: [:new] do
    get :download, on: :member
    patch :sort_blocks, on: :member
    patch :sort_main, on: :member
    patch :main_spacing, on: :member
    patch :style, on: :member
    patch :main, to: "cards#update_main", on: :member
    patch "main_fields/:field", to: "cards#update_main_field", on: :member, as: :main_field,
                                constraints: { field: Regexp.union(%w[title event_time place address]) }
    resources :card_blocks, only: [:create]
    resources :card_pictures, only: [:update]
  end
  resources :card_contents
  resources :galleries
  resources :notices
  resources :card_blocks, only: [:update, :destroy] do
    patch :spacing, on: :member
  end

  get "maps/search", to: "maps#search"
  resources :maps

  # 관리자 로그인
  scope "/users", module: "users" do
    get "login", to: "sessions#new", as: :new_user_session
    post "login", to: "sessions#create", as: :user_session
    delete "logout", to: "sessions#destroy", as: :destroy_user_session
  end

  namespace :admin do
    root to: "home#index"
    resources :cards, only: [:index, :show, :destroy]
    resources :admins, except: [:show]
    resources :admin_login_logs, only: [:index]
    resource :profile, only: [:edit, :update]
  end
end