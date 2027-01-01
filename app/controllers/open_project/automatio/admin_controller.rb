# frozen_string_literal: true

module OpenProject::Automatio
  class AdminController < ::ApplicationController
    layout "admin"
    menu_item :automatio

    before_action :require_admin

    def show; end

    def update
      Settings.write("send_work_package" => values[:send_work_package] == "1",
                     "questions_per_day" => values[:questions_per_day].to_i.clamp(0, 10_000))
      flash[:notice] = t(:notice_successful_update)
      save_key(values[:api_key].strip) if values[:api_key].present?
      redirect_to automatio_settings_path, status: :see_other
    end

    private

    def values = params.expect(automatio: %i[api_key send_work_package questions_per_day])

    # A key is saved only when Automatio accepts it.
    def save_key(key)
      Client.new(key).check_key
      Settings.api_key = key
      flash[:notice] = t("automatio.settings.key_works")
    rescue Client::Error => e
      flash.delete(:notice)
      flash[:error] = t("automatio.settings.key_not_saved", reason: e.message)
    end
  end
end
