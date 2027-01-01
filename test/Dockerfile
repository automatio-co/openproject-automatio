# OpenProject with the plugin, built as https://www.openproject.org/docs/installation-and-operations/installation/docker/ describes it.
ARG OPENPROJECT=18
FROM openproject/openproject:${OPENPROJECT}
COPY . /app/vendor/plugins/openproject-automatio
RUN printf 'group :opf_plugins do\n  gem "openproject-automatio", path: "vendor/plugins/openproject-automatio"\nend\n' > /app/Gemfile.plugins
RUN bundle config unset deployment && bundle install && bundle config set deployment 'true'
# Only for the tests: the calls go to test/stand-in.mjs.
COPY test/stand_in.rb /app/config/initializers/zz_automatio_stand_in.rb
