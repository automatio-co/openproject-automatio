# frozen_string_literal: true

Rails.application.routes.draw do
  get "admin/automatio", to: "open_project/automatio/admin#show", as: :automatio_settings
  patch "admin/automatio", to: "open_project/automatio/admin#update"
end
