# Runs inside a real OpenProject: bundle exec rails runner test/checks.rb
include OpenProject::Automatio
OURS = OpenProject::Automatio::Settings # Settings alone is a part of OpenProject

def ok(what, is_true, more = nil)
  abort "  NOT OK: #{what} #{more}" unless is_true
  puts "  ok: #{what}"
end

Rails.application.eager_load!
project = Project.find_by!(identifier: "demo-project")
work_package = project.work_packages.first
admin = User.find_by!(login: "admin")
say = lambda do |text, user: admin, internal: false|
  work_package.add_journal(user:, notes: text, internal:)
  work_package.journal_skip_aggregation = true if work_package.respond_to?(:journal_skip_aggregation=)
  User.execute_as(user) { work_package.save_journals }
  Journal.uncached { work_package.journals.reload.last }
end
# The worker of this OpenProject must not answer in between: the jobs of these checks stay here.
AskJob.queue_adapter = ActiveJob::QueueAdapters::TestAdapter.new
waiting = -> { AskJob.queue_adapter.enqueued_jobs.size }

# 1. What counts as a question, and what stays here
words = ->(text) { Question.new(Journal.new(notes: text)).words }
ok "a mention starts a question", words.("@automatio Why?\nReally") == "Why?\nReally"
ok "a slash does too", words.("/Automatio: why?") == "why?"
ok "a name in the middle does not", words.("I asked @automatio yesterday") == ""
ok "a longer word does not", words.("@automation why?") == ""
ok "a call without words does not", words.("@automatio  ") == ""
ok "names of people stay here", words.('@automatio is <mention class="mention" data-id="4" data-type="user" data-text="@Jane Doe">@Jane Doe</mention> right?') == "is a colleague right?"
ok "the backslashes of the editor go", words.('@automatio Is pg\\_upgrade \\*faster\\*, in C:\\Windows?') == 'Is pg_upgrade *faster*, in C:\\Windows?'
ok "numbers of work packages are kept", words.('@automatio see <mention class="mention" data-id="4" data-type="work_package" data-text="#4">#4</mention>') == "see #4"

# 2. Text from the web
html = ->(text) { OpenProject::TextFormatting::Renderer.format_text(Answer.harmless(text), format: :markdown) }
ok "a macro is text", html.('<macro class="toc"></macro>').include?("&lt;macro")
ok "a mention is text", html.("<mention class=\"mention\" data-id=\"#{admin.id}\" data-type=\"user\">@x</mention>").include?("&lt;mention")
ok "a number is no work package", !html.("See ##{work_package.id}").include?("<a")
ok "a picture is a link", !html.("![x](https://example.com/a.png)").include?("<img")
ok "a link is a link", html.("[x](https://example.com/a)").include?('href="https://example.com/a"')

# 3. Who may ask
project.enabled_module_names -= ["automatio"]
before = waiting.call
say.("@automatio Is the module off?")
ok "without the module nothing is asked", waiting.call == before
project.enabled_module_names += ["automatio"]
project.reload
role = ProjectRole.create!(name: "No questions #{SecureRandom.hex(3)}", permissions: %i[view_work_packages add_work_package_comments])
person = User.new(login: "jane#{SecureRandom.hex(3)}", firstname: "Jane", lastname: "Doe", mail: "jane#{SecureRandom.hex(3)}@example.com", status: :active)
person.password = person.password_confirmation = "Correct-horse-1#{SecureRandom.hex(4)}"
person.save!
Member.create!(project:, principal: person, roles: [role])
work_package.reload
say.("@automatio May I?", user: person)
ok "without the permission nothing is asked", waiting.call == before
role.add_permission!(:ask_automatio)
RequestStore.clear!
person = User.find(person.id)
mine = say.("@automatio May I now?", user: person)
ok "with the permission it is asked", waiting.call == before + 1
ok "the question gets a reaction", mine.emoji_reactions.reload.map { |one| [one.user.name, one.reaction] } == [%w[Automatio eyes]]
Question.receive(mine)
ok "the same comment is asked once", waiting.call == before + 1
say.("A plain comment")
ok "other comments start nothing", waiting.call == before + 1

# 4. The key
OURS.api_key = "test-key"
ok "the key is encrypted", Setting.where(name: "plugin_openproject_automatio").pick(:value).exclude?("test-key") && OURS.api_key == "test-key"
ok "the account cannot sign in", OURS.account.is_a?(ServiceAccount) && User.active.where(type: "User").exclude?(OURS.account)
ok "there is one account", ServiceAccount.where(lastname: "Automatio").count == 1
begin
  Client.new("wrong").check_key
  ok "a wrong key is refused", false
rescue Client::WrongKey
  ok "a wrong key is refused", true
end

# 5. What is sent
work_package.update_columns(subject: "Printer jams", description: "Ask <mention class=\"mention\" data-id=\"4\" data-type=\"user\">@Jane Doe</mention>")
goal = Question.new(mine.reload).goal
ok "the work package goes along", goal.include?("May I now?") && goal.include?("Printer jams") && goal.exclude?("Jane")
OURS.write("send_work_package" => false)
ok "it stays here when the setting is off", Question.new(mine).goal.exclude?("Printer jams")
OURS.write("send_work_package" => true)

# 6. Answers
hidden = say.("@automatio An internal one?", internal: true)
Answer.write(hidden, "Yes, see #1")
last = Journal.uncached { work_package.journals.reload.last }
ok "the answer to an internal comment is internal", last.internal? && last.user == OURS.account
ok "the answer repeats the question", last.notes.start_with?("> An internal one?\n\nYes, see #\u200B1")
OURS.write("questions_per_day" => 1)
AskJob.perform_now(hidden)
ok "the limit holds", Journal.uncached { work_package.journals.reload.last }.notes.include?("The limit of 1 questions")
OURS.write("questions_per_day" => 30)
OURS.write("api_key" => "")
AskJob.perform_now(mine)
ok "a missing key is said", Journal.uncached { work_package.journals.reload.last }.notes.include?("There is no API key")
puts "PASS"
