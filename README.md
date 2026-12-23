# Django App Stack Terraform Module (Dockerized)

Manage a "standardized" Django application's stack.

* Runs all components on a dedicated bridge network
* Creates a web container (Uvicorn ASGI), a Celery beat scheduler, and Celery workers, via the
  `django-app` sub-module
* Provisions a PostgreSQL database, a Redis broker/cache, and an Nginx reverse proxy
* Supports sudoless local development by running all containers as the current host user

[TOC]


## Examples

### Server deployment (default)

See [examples/default](examples/default) for a complete working configuration.

Runs all containers as their default service-account users (e.g. `postgres:999`, `redis:999`) on
standard ports. Intended for server deployments where the host user is root or has the necessary
privileges to provision services and change files ownership.

```hcl
module "myapp" {
  source = "git::https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack.git?ref=1.8.3"

  identifier = "myapp"

  # Process

  app_image_name = "your-registry.io/myapp:latest"

  # Networking

  https_port = 443
  http_port  = 80

  # Reverse Proxy

  ssl_crt = join("", [acme_certificate.myapp.certificate_pem, acme_certificate.myapp.issuer_pem])
  ssl_key = acme_certificate.myapp.private_key_pem

  # Storage

  data_directory = "/data/myapp"

  # Django Application

  project_name         = "MyApp"
  project_app          = "myapp"
  site_name            = "My Application"
  admin_name           = "Admin User"
  admin_email          = "admin@example.com"
  csrf_trusted_origins = ["https://myapp.example.com"]
  default_from_email   = "noreply@example.com"
  domains              = ["myapp.example.com"]
  email_subject_prefix = "[My Application] "

  # Broker Container

  redis_image_name = "redis:7.4.2"

  # Database Container

  postgresql_image_name = "postgres:15.10"

  # Reverse Proxy Container

  nginx_image_name = "nginx:1.28.0"

  # Web Container

  web = { concurrency = 4, log_level = "info" }

  # Workers Containers

  beat    = { log_level = "info" }
  workers = {
    default = { name = "default", queues = ["default"], log_level = "info" }

    # A worker whose tasks drive hardware takes what it needs alone, rather than the stack taking it
    # on every container. Bluetooth over BlueZ wants the system bus and NET_ADMIN.
    domotic = {
      name          = "domotic"
      queues        = ["domotic"]
      log_level     = "info"
      extra_options = ["--concurrency", "1"]
      cap_add       = ["NET_ADMIN"]
      security_opt  = ["apparmor=docker-estate-domotic"]
      extra_volumes = {
        dbus = { container_path = "/run/dbus", host_path = "/run/dbus", read_only = false }
      }
    }
  }
}
```

### Local development (sudoless)

See [examples/current-user](examples/current-user) for a complete working configuration.

Runs all containers as the current host user via `data.external.current_user`, stores data under
`~/.apps/myapp`, and binds unprivileged ports (`8080`/`8443`) so no `sudo` is required.
Nginx automatically receives `NET_BIND_SERVICE` when `nginx_uid` is non-zero.

```hcl
data "external" "current_user" {
  program = ["sh", "-c", "printf '{\"uid\":\"%s\",\"gid\":\"%s\"}' \"$(id -u)\" \"$(id -g)\""]
}

module "myapp" {
  source = "git::https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack.git?ref=1.8.3"

  identifier = "myapp"

  # Networking

  https_port = 8443
  http_port  = 8080

  # Storage

  data_directory = pathexpand("~/.apps/myapp")

  # ...

  # Process: run all containers as the current host user

  app_uid        = tonumber(data.external.current_user.result.uid)
  app_gid        = tonumber(data.external.current_user.result.gid)
  redis_uid      = tonumber(data.external.current_user.result.uid)
  redis_gid      = tonumber(data.external.current_user.result.gid)
  postgresql_uid = tonumber(data.external.current_user.result.uid)
  postgresql_gid = tonumber(data.external.current_user.result.gid)
  nginx_uid      = tonumber(data.external.current_user.result.uid)
  nginx_gid      = tonumber(data.external.current_user.result.gid)

  # ...
}
```


## Data layout

All persistent data lives under `data_directory`:

```
data_directory/
├── app/
│   ├── config/       # Generated settings.env
│   ├── media/        # User-uploaded media files
│   ├── protected/    # Protected files (served via X-Accel-Redirect)
│   │   └── android/  # The Android app's APK, when `android_app` is set
│   ├── static/       # Collected static files
│   └── workers/      # Celery beat and worker state databases
├── broker/           # Redis data
├── database/         # PostgreSQL data, and backup/ for the dumps of its backup action
└── reverse-proxy/    # Nginx configuration, certificates, dhparam
```


## Passwords

The Redis broker and PostgreSQL database passwords are **generated automatically** by Terraform
(`random_password`) and stored in the state file. They are never exposed as output variables.

To rotate a password, taint the corresponding resource and re-apply:

```
terraform taint 'module.myapp.random_password.broker'
terraform taint 'module.myapp.random_password.database'
terraform apply
```


## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `identifier` | `string` | required | Unique name for resources (must match `^[a-z]+(-[a-z0-9]+)*$`). |
| `enabled` | `bool` | `true` | Start or stop the containers. |
| `wait` | `bool` | `true` | Wait for containers to reach a healthy state after creation (applies to Nginx, PostgreSQL, Redis). |
| `app_image_name` | `string` | required | Django application Docker image name. |
| `app_uid` | `number` | `1001` | UID of the user running the application containers and owning the data. |
| `app_gid` | `number` | `1001` | GID of the user running the application containers and owning the data. |
| `hosts` | `map(string)` | `{}` | Extra `/etc/hosts` entries for the containers. |
| `listener_address` | `string` | `"127.0.0.1"` | Address the reverse proxy's published ports bind to. |
| `https_port` | `number` | required | Reverse proxy HTTPS port, `null` for none. |
| `http_port` | `number` | required | Reverse proxy HTTP port, `null` for none. |
| `dhparam_use_dsa` | `bool` | `false` | Use DSA instead of DH params (faster to generate but weaker). |
| `ssl_crt` | `string` | required | SSL certificate (PEM). |
| `ssl_key` | `string` | required | SSL private key (PEM, sensitive). |
| `max_body_size` | `string` | `"20M"` | Largest request body the reverse proxy accepts, on every path. |
| `slow_routes` | `list(object({ path = string, read_timeout = string }))` | `[]` | Exact paths given their own read timeout, for answers slower than nginx's 60 s default. |
| `websocket` | `object({ path = string, read_timeout = optional(string, "1h") })` | `null` | Path prefix upgraded to WebSocket, and its idle timeout. With `null`, no WebSocket is proxied. |
| `data_directory` | `string` | required | Host path for persistent volumes. |
| `project_name` | `string` | required | Django project directory name (e.g. `MyApp`). |
| `project_app` | `string` | required | Django project's main application name (e.g. `myapp`). |
| `site_name` | `string` | required | Django site display name. |
| `settings` | `map(string)` | `{}` | Additional environment variables for the application. |
| `admin_name` | `string` | required | Admin display name. |
| `admin_email` | `string` | required | Admin email address. |
| `admin_url` | `string` | `"admin"` | Admin URL prefix. |
| `csrf_trusted_origins` | `list(string)` | required | CSRF trusted origins. |
| `debug` | `bool` | `false` | Enable Django debug mode, and the reverse proxy's listings of `/static/` and `/media/`. |
| `debug_toolbar` | `bool` | `false` | Enable Django Debug Toolbar. |
| `default_from_email` | `string` | required | Default sender email address. |
| `domains` | `list(string)` | required | Allowed domains (`ALLOWED_HOSTS`). |
| `email_backend` | `string` | `"django.core.mail.backends.dummy.EmailBackend"` | Email backend class. |
| `email_file_path` | `string` | `""` | File path for file-based email backend. |
| `email_host` | `string` | `""` | SMTP host. |
| `email_host_password` | `string` | `""` | SMTP password (sensitive). |
| `email_host_user` | `string` | `""` | SMTP username. |
| `email_port` | `number` | `465` | SMTP port. |
| `email_subject_prefix` | `string` | required | Email subject prefix. |
| `email_use_ssl` | `bool` | `true` | Use SSL for SMTP. |
| `email_use_tls` | `bool` | `false` | Use TLS for SMTP. |
| `managers` | `list(string)` | `[]` | Django `MANAGERS` setting. |
| `android_app` | `object({ api_url = string, name = optional(string), project = string, version = string })` | `null` | Android app to serve: the host applying Terraform downloads `<name>.apk` of the generic package `<name>-android` (`name` is `identifier` by default) at the package version `version`, from the GitLab project `project` (its path, e.g. `group/myapp`) through the API `api_url` (e.g. `https://gitlab.example.com/api/v4`), into `protected/android/`, and again when its URL or directory changes. Needs `curl` on that host. With `null`, nothing is downloaded, and an APK downloaded before is removed. |
| `android_package_read_token` | `string` | `null` | Deploy token with the `read_package_registry` scope, sent to download the Android app (sensitive). Required when `android_app` is set. |
| `redis_image_name` | `string` | `"redis:latest"` | [Redis](https://hub.docker.com/_/redis/tags) Docker image name. |
| `redis_uid` | `number` | `999` | UID of the user running the broker container and owning the data. |
| `redis_gid` | `number` | `999` | GID of the user running the broker container and owning the data. |
| `postgresql_image_name` | `string` | `"postgres:latest"` | [PostgreSQL](https://hub.docker.com/_/postgres/tags) Docker image name. |
| `postgresql_uid` | `number` | `999` | UID of the user running the database container and owning the data. |
| `postgresql_gid` | `number` | `0` | GID of the user running the database container and owning the data. |
| `postgresql_max_connections` | `number` | `100` | PostgreSQL max connections. |
| `nginx_image_name` | `string` | `"nginx:latest"` | [Nginx](https://hub.docker.com/_/nginx/tags) Docker image name. |
| `nginx_uid` | `number` | `0` | UID of the user running the reverse-proxy container. Non-zero automatically adds `NET_BIND_SERVICE`. |
| `nginx_gid` | `number` | `0` | GID of the user running the reverse-proxy container. |
| `nginx_log_level` | `string` | `"warn"` | Nginx error log level. |
| `nginx_modules` | `list(string)` | `[]` | Extra Nginx modules to load. |
| `app_conf_template` | `string` | `null` | Path to a custom Jinja2 nginx site template. Defaults to the built-in `sites/app.conf.j2`. |
| `with_spa` | `bool` | `false` | Serve a bundled React SPA from Nginx (`try_files` fallback to `index.html`). |
| `django_paths` | `list(string)` | `null` | Additional path prefixes to proxy to Django (besides `/api` and `admin_url`, which are always included). Required when `with_spa = true`. Typical values: `"i18n"`, `"avatar"`, `"en"`, `"fr"`. Use `[]` for a pure SPA with no extra Django paths. |
| `web` | `object` | required | Web container settings, see django-app's [Web](https://github.com/davidfischer-ch/terraform-module-dockerized-django-app#web). |
| `beat` | `object` | required | Celery beat settings, see django-app's [Beat](https://github.com/davidfischer-ch/terraform-module-dockerized-django-app#beat). |
| `workers` | `map(object)` | required | Celery workers settings, see django-app's [Workers](https://github.com/davidfischer-ch/terraform-module-dockerized-django-app#workers). |


## Requirements

* Terraform >= 1.17
* [kreuzwerker/docker](https://github.com/kreuzwerker/terraform-provider-docker) >= 4.7.0
* [hashicorp/random](https://github.com/hashicorp/terraform-provider-random) >= 3.6.0
* `curl` on the host applying Terraform, when `android_app` is set


## Tests

```bash
terraform init -backend=false
terraform test
```

The tests render the reverse proxy's site template (`sites/app.conf.j2`) through the Jinja provider,
with the templates module `terraform init` installs, and assert on the configuration it gives.
`tests/android.tftest.hcl` plans the whole stack, the Docker, local, null and random providers
mocked, and asserts on the Android app's download: its URL, its file, its directory, the names it
accepts and the token it requires.
The tests need Terraform >= 1.17, the module's own floor. They do not run nginx, which applies that
configuration (request size limits, response headers, name resolution), nor `curl`, nor the stack's
containers. They run on every push, in the GitHub workflow (with the newest providers and with their
minimums) and in the GitLab pipeline.


## Actions

Examples are based on the following configuration (application called `myapp`):

### Migrate the database and collect the static files

The application module's actions run `manage.py` in the web container, as the containers' user,
after deploying an image:

```bash
terraform apply -invoke='module.myapp.module.app.action.docker_exec.migrate'
terraform apply -invoke='module.myapp.module.app.action.docker_exec.collectstatic'
```

`collectstatic` writes into `/data/myapp/app/static`. Replace `module.myapp` with the stack's
address.

### Backup and restore database

The database module's actions dump the database into `/data/myapp/database/backup` and restore the
newest dump:

```bash
terraform apply -invoke='module.myapp.module.database.action.docker_exec.backup'
terraform apply -invoke='module.myapp.module.database.action.docker_exec.restore'
```

Replace `module.myapp` with the stack's address. The others (`analyze`, `check`, `reindex`,
`update_extensions`) are listed in the README of the
[PostgreSQL Terraform Module (Dockerized)](https://github.com/davidfischer-ch/terraform-module-dockerized-postgresql).

### Backup media assets

```
BACKUP_PATH=/my/backup/myapp-dev/
rsync -ah -lH --delete --progress /data/myapp-dev/app/media/ "$BACKUP_PATH/media/"
rsync -ah -lH --delete --progress /data/myapp-dev/app/protected/ "$BACKUP_PATH/protected/"
```

### Restore media assets

```
BACKUP_PATH=/my/backup/myapp-dev/
rsync -ah -lH --delete --progress "$BACKUP_PATH/media/" /data/myapp-dev/app/media/
rsync -ah -lH --delete --progress "$BACKUP_PATH/protected/" /data/myapp-dev/app/protected/
```
