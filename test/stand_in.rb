# Sends the calls of the plugin to test/stand-in.mjs.
Rails.application.config.to_prepare do
  client = OpenProject::Automatio::Client
  client.send(:remove_const, :BASE_URL)
  client.const_set(:BASE_URL, "http://stand-in:18090/api/v1")
end
