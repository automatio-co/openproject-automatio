# frozen_string_literal: true

module OpenProject::Automatio
  class SettingsForm < ::ApplicationForm
    form do |f|
      f.text_field(
        name: :api_key,
        label: I18n.t("automatio.settings.api_key"),
        caption: I18n.t(Settings.api_key ? "automatio.settings.api_key_saved" : "automatio.settings.api_key_caption"),
        value: nil,
        type: :password,
        autocomplete: "new-password",
        input_width: :large
      )
      f.check_box(
        name: :send_work_package,
        label: I18n.t("automatio.settings.send_work_package"),
        caption: I18n.t("automatio.settings.send_work_package_caption"),
        checked: Settings.send_work_package?
      )
      f.text_field(
        name: :questions_per_day,
        label: I18n.t("automatio.settings.questions_per_day"),
        caption: I18n.t("automatio.settings.questions_per_day_caption"),
        value: Settings.questions_per_day,
        type: :number,
        min: 0,
        input_width: :xsmall
      )
      f.submit(name: :submit, label: I18n.t(:button_save), scheme: :primary)
    end
  end
end
