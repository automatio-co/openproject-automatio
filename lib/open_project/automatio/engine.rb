# frozen_string_literal: true

require "open_project/plugins"

module OpenProject::Automatio
  class Engine < ::Rails::Engine
    engine_name :openproject_automatio

    include OpenProject::Plugins::ActsAsOpEngine

    register "openproject-automatio",
             author_url: "https://automatio.ai",
             settings: {
               default: {
                 "api_key" => "",
                 "account_id" => nil,
                 "send_work_package" => true,
                 "questions_per_day" => 30
               }
             } do
      project_module :automatio, dependencies: :work_package_tracking do
        permission :ask_automatio, {}, permissible_on: :project, require: :member, dependencies: :view_work_packages
      end

      menu :admin_menu,
           :automatio,
           { controller: "/open_project/automatio/admin", action: :show },
           parent: :admin_integrations,
           caption: "Automatio",
           if: ->(*) { User.current.admin? }
    end

    config.after_initialize do
      OpenProject::Notifications.subscribe(OpenProject::Events::JOURNAL_CREATED) do |payload|
        OpenProject::Automatio::Question.receive(payload[:journal]) if payload[:trigger_callbacks]
      end
    end
  end
end
