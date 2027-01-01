# Automatio for OpenProject

A plugin for [OpenProject](https://www.openproject.org). Write `@automatio` and a question in a comment of a work package. An AI agent at [automatio.ai](https://automatio.ai), a large language model with a web search, looks it up, and the answer with its sources appears as the next comment.

![A question in a comment and the answer with its sources below it](docs/answer.png)

It is useful for questions whose answer is on the public web and not in your project: does this version need a special step, which rule applies to this, what changed in the release we want to use, is this statement in the ticket still true.

## How it works

1. A person with the permission *Ask Automatio in comments* writes a comment that starts with `@automatio` or `/automatio`, for example `@automatio Does pg_upgrade need a special step here?`
2. The comment gets the reaction 👀. The question is on its way.
3. The answer comes as a comment of the account *Automatio*, from some seconds to a few minutes later. It repeats the question, so two questions in a row are no problem.

A question in an internal comment gets an internal answer. Changing an old comment asks nothing again.

## Install

The plugin is a gem, [openproject-automatio](https://rubygems.org/gems/openproject-automatio). It has no frontend part. The steps are the ones OpenProject describes for every plugin.

**Docker** ([their page](https://www.openproject.org/docs/installation-and-operations/installation/docker/#openproject-plugins)): build your own image from a `Gemfile.plugins`

```ruby
group :opf_plugins do
  gem "openproject-automatio"
end
```

and a `Dockerfile`

```dockerfile
FROM openproject/openproject:18
COPY Gemfile.plugins /app/
RUN bundle config unset deployment && bundle install && bundle config set deployment 'true'
```

**DEB and RPM packages** ([their page](https://www.openproject.org/docs/installation-and-operations/configuration/plugins/)): write the same three lines in a file of your own, then

```sh
openproject config:set CUSTOM_PLUGIN_GEMFILE=/etc/openproject/Gemfile.custom
openproject configure
```

## Set up

1. Make an API key at [automatio.ai](https://automatio.ai) under Integrations, API keys, and switch on agent runs for it. It is free to start, with 1,000 credits and no card; paid plans start at $18 a month. The question in the picture cost 84 credits.
2. In OpenProject open *Administration, Integrations, Automatio* and save the key. The plugin checks it and tells you whether Automatio accepts it.
3. In the project open *Project settings, Modules* and switch on *Automatio*.
4. Under *Administration, Users and permissions, Roles and permissions* give the roles that may ask the permission *Ask Automatio in comments*.

![The settings](docs/settings.png)

| Setting | What it does |
| --- | --- |
| API key | Encrypted in the database. The environment variable `AUTOMATIO_API_KEY` is used when the field is empty. |
| Send the subject and the description along | On by default, so that a short question is understood. Without it the agent gets only the words of the question. |
| Questions per day | 30 for all projects together, counted in UTC. |

## What leaves your server

To `https://automatio.ai`, over HTTPS, and only when someone asks:

- the words of the question,
- the subject and the description of that work package, unless you switch it off.

Mentions of people and groups are replaced with "a colleague". Other comments, attachments, custom fields, users and projects stay on your server. A name that someone typed as plain text is part of the words, so it is sent.

The answer is text from a language model that read public web pages. Check its sources before you rely on it. The plugin treats it as text: macros, mentions, links to work packages by number and pictures in an answer do nothing. The agent changes nothing in OpenProject.

## Limits

- Tested by [CI](.github/workflows/ci.yml) in real OpenProject 17 and 18 with their Docker images: the settings, the permission, the question and the answer in the browser. The calls go to a stand-in there. The DEB and RPM packages are not tested.
- The agent reads public web pages only. It cannot open your intranet or other work packages.
- An answer that takes longer than an hour is given up, and a comment says so.

## Remove

Delete the gem from `Gemfile.plugins` and build the image or configure the package again. The answers stay in the work packages. The plugin has no tables of its own.

## Help

support@automatio.ai or an [issue](https://github.com/automatio-co/openproject-automatio/issues). The licence is [GPL 3](LICENSE), as for OpenProject.
