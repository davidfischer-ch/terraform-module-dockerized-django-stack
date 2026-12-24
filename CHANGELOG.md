# Changelog


## Release v1.8.4 (2026-12-24)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.8.3...1.8.4

### Features

Reverse Proxy:

* Add the opt-in `slow_routes` input: each `{ path, read_timeout }` gets an exact `location` with its
  own `proxy_read_timeout`, under the API's rate and connection limits


## Release v1.8.3 (2026-12-12)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.8.2...1.8.3

### Features

Application:

* Add the opt-in `android_app.name`, the app the APK is named after (`<name>-android`, `<name>.apk`),
  `identifier` by default, for a stack whose identifier differs from the app's name


## Release v1.8.2 (2026-12-12)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.8.1...1.8.2

### Features

Application:

* Add the opt-in `android_app` input: the host applying Terraform downloads the app's Android APK
  from a GitLab generic package into `protected/android/<identifier>.apk`, for the app to serve
    * Downloaded again when its URL or directory changes, written beside then moved, and removed
      when `android_app` goes back to `null`
    * `android_package_read_token`, a deploy token that must not be empty, passed to `curl` on stdin

### Fix and enhancements

Docs:

* List `curl` in the requirements, drop the stale `hashicorp/local` line and fix five typos


## Release v1.8.1 (2026-11-20)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.8.0...1.8.1

### Fix and enhancements

Reverse Proxy:

* Upgrade `nginx` to 1.6.2, which leaves the cache's temporary files to its workers under a root master

Images:

* Replace each image only once its successor is pulled (`create_before_destroy`): the state keeps the image in use until then

CI:

* Test at both ends of `versions.tf`, every version read from it at run time: the newest Terraform and providers, and their floors


## Release v1.8.0 (2026-11-19)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.7.2...1.8.0

### Minor compatibility breaks

Reverse Proxy:

* Cap the request body at `max_body_size` on every path, WebSocket and SPA fallback included, which accepted any size
* List `/static/` and `/media/` only with `debug`

### Features

Application:

* Upgrade `django-app` to 1.3.7, its `migrate` and `collectstatic` actions replacing the README's `docker exec` steps
    * Uvicorn trusts the forwarded headers of the stack's network: Django sees the client's address and scheme
    * `settings.env` readable by the containers' user alone
    * The web, beat and worker containers are replaced once on upgrade

Database:

* Upgrade `postgresql` to 1.3.6, its backup, restore and maintenance actions documented in the README
    * The database container is replaced once on upgrade, to mount `{data_directory}/database/backup`

CI:

* Add CI: formatting, validation and the tests, in the GitHub workflow (with the newest providers and their minimums) and in the GitLab pipeline

### Fix and enhancements

Reverse Proxy:

* Reach a recreated web container, its name resolved per request through Docker's DNS
* Give the SPA's assets and fallback the server's security headers back
* Upgrade `nginx` to 1.6.1, with a healthcheck the stack's `wait` uses

Broker:

* Upgrade `redis` to 1.3.1, its password out of the process list and `redis.conf` readable by its user alone

Requirements:

* Require Terraform 1.17
* Require the Docker provider 4.7.0

Docs:

* Point the README and the examples at this release


## Release v1.7.2 (2026-11-14)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.7.1...1.7.2

### Fix and enhancements

Workers:

* Upgrade `django-app` to 1.3.6, running each worker under an init that reaps the processes its tasks orphan

## Release v1.7.1 (2026-11-10)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.7.0...1.7.1

### Features

Reverse Proxy:

* Add `websocket` to upgrade a path prefix to WebSocket, with its idle `read_timeout`

## Release v1.7.0 (2026-11-10)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.6.4...1.7.0

### Minor compatibility breaks

Reverse Proxy:

* Publish the reverse proxy's ports on `listener_address`, `127.0.0.1` by default instead of `0.0.0.0`
    * Set `listener_address = "0.0.0.0"` to keep them reachable from every network

### Features

Reverse Proxy:

* Allow `https_port` and `http_port` to be `null`, to publish no port

### Fix and enhancements

Reverse Proxy:

* Upgrade `nginx` module to 1.5.0

## Release v1.6.4 (2026-10-25)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.6.3...1.6.4

### Features

Beat:

* Upgrade `django-app` to 1.3.5, giving `beat` an optional `heartbeat`
    * Healthcheck beat on the age of a file in the workers directory
    * Label beat `autoheal=true` for autoheal to restart it once the file goes stale

### Fix and enhancements

Docs:

* Point the `web`, `beat` and `workers` rows of the variables table to django-app's README sections

## Release v1.6.3 (2026-09-04)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.6.2...1.6.3

### Features

* Upgrade `django-app` to 1.3.4, giving a `workers` entry its own `security_opt`

## Release v1.6.2 (2026-09-04)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.6.1...1.6.2

### Features

* Upgrade `django-app` to 1.3.3, giving a `workers` entry its own `cap_add` and `extra_volumes`

## Release v1.6.1 (2026-08-13)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/compare/1.6.0...1.6.1

### Features

* Trust the `app` Docker network on the app-level nginx reverse proxy (`real_ip_from`) so `$remote_addr` reflects the real client IP instead of the network gateway address

## Release v1.6.0 (2026-06-10)

Diff: https://github.com/davidfischer-ch/terraform-module-django-stack/compare/1.5.1...1.6.0

### Minor compatibility breaks

* `with_spa` sites now proxy all SPA fallback requests to Django (`@django_spa` named location) instead of serving `index.html` directly — requires the Django app to implement a `SPAView` that serves `index.html` with `window.__AUTH__` injected

### Features

* Add nginx regex location to proxy `user-*.js` and `admin-*.js` assets to Django for per-tier auth enforcement (three-tier frontend delivery)

## Release v1.5.1 (2026-05-01)

### Features

* Add `extra_volumes` variable to mount additional volumes in the web, beat and worker containers
* Upgrade django-app to 1.3.2

## Release v1.5.0 (2026-04-28)

### Minor compatibility breaks

* Upgrade nginx-templates to 1.1.0; internal nginx now requires TLS 1.2+ and AEAD-only ciphers (see nginx-templates CHANGELOG for full details)

## Release v1.4.0 (2026-04-28)

### Minor compatibility breaks

* Bump minimum `NikolaLohinski/jinja` provider version from `1.17.0` to `2.0.0`. Consumers must run `terraform init -upgrade` to refresh the provider.

### Fix and enhancements

* Upgrade nginx to 1.3.0 and redis to 1.3.0

## Release v1.3.1 (2026-03-21)

### Fix and enhancements

* Upgrade django-app to 1.3.1, nginx to 1.2.2, postgresql to 1.3.1, redis to 1.2.1

## Release v1.3.0 (2026-03-20)

### Minor compatibility breaks

* Require Terraform >= 1.11 (was >= 1.6) — enables cross-variable validation blocks
* Remove `compress_enabled`, `compress_offline`, `debug_toolbar_template_profiler` variables

### Features

* Add `django_paths` variable — configures extra path prefixes proxied to Django when `with_spa = true` (`/api` and `admin_url` are always included); mandatory when `with_spa = true`
* Add `app_conf_template` variable — override the built-in `sites/app.conf.j2` with a project-specific Jinja2 template

### Fix and enhancements

* Reorder variables for consistency
* Upgrade all sub-modules

## Release v1.2.1 (2026-03-13)

### Fix and enhancements

* Upgrade `nginx` module to 1.2.0

## Release v1.2.0 (2026-03-13)

### Minor compatibility breaks

* Change `extra_volumes` type from `list(object)` to `map(object)` — existing list usages must be converted to a map with named keys

### Fix and enhancements

* Upgrade `django-app` module to 1.1.1
* Upgrade `nginx` module to 1.1.3
* Upgrade `postgresql` module to 1.2.2
* Upgrade `redis` module to 1.1.1
* Set `enabled` and `wait` defaults to `true`
* Refine variable descriptions, validators, and attribute ordering
* Remove redundant default values from examples and README

## Release v1.1.2 (2026-03-13)

### Fix and enhancements

* Upgrade `nginx` module to 1.1.2

## Release v1.1.1 (2026-03-13)

### Features

* Add variable `wait` (default to `false`)

### Fix and enhancements

* Upgrade `postgresql` module version to 1.2.1
* Reorder variables to be consistent

## Release v1.1.0 (2026-03-13)

### Minor compatibility breaks

* Replace `data_owner` by `app_uid`, `app_gid` with the same default values of `1001`

### Features

* Add `app_uid`/`app_gid` process identity variables for the Django app & workers (default `1001`)
* Add `nginx_uid`/`nginx_gid` process identity variables for the reverse proxy (default `0`)
* Add `postgresql_uid`/`postgresql_gid` process identity variables for the database (default `999`/`0`)
* Add `redis_uid`/`redis_gid` process identity variables for the broker (default `999`)
* Automatically adds `NET_BIND_SERVICE` capability to nginx container if `uid` is not root (required for ports binding)

### Fix and enhancements

* Upgrade `django-app` module version to 1.1.0
* Upgrade `nginx` module version to 1.1.1
* Upgrade `postgresql` module version to 1.2.0
* Upgrade `redis` module version to 1.1.0
* Add `examples/default/` (server deployment) and `examples/current-user/` (local dev as current user)
* Update README accordingly

## Release v1.0.4 (2026-02-24)

### Features

* Add `with_spa` option

## Release v1.0.3 (2025-08-23)

### Fix and enhancements

* Upgrade `django-app` module version to 1.0.1
* Upgrade `postgresql` module version to 1.0.1
* Upgrade `redis` module version to 1.0.1

## Release v1.0.2 (2025-06-11)

### Features

* Add variable `dhparam_use_dsa` (default to `false`)

### Fix and enhancements

* Upgrade `nginx` module version 1.0.2

## Release v1.0.1 (2025-06-11)

### Fix and enhancements

* Update modules URLs

## Release v1.0.0 (2025-01-20)

Initial release
