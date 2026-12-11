mock_provider "docker" {}
mock_provider "local" {}
mock_provider "null" {}
mock_provider "random" {}

variables {
  identifier     = "myapp"
  app_image_name = "registry.example.com/myapp:latest"
  https_port     = 443
  http_port      = 80
  ssl_crt        = "certificate"
  ssl_key        = "key"
  data_directory = "/data/myapp"

  project_name         = "MyApp"
  project_app          = "myapp"
  site_name            = "My Application"
  admin_name           = "Admin User"
  admin_email          = "admin@example.com"
  csrf_trusted_origins = ["https://myapp.example.com"]
  default_from_email   = "noreply@example.com"
  domains              = ["myapp.example.com"]
  email_subject_prefix = "[My Application] "

  web     = {}
  beat    = {}
  workers = {}
}

run "downloads_no_apk_by_default" {
  command = plan

  assert {
    condition     = length(terraform_data.android_app) == 0
    error_message = "Without android_app, the stack must download no APK."
  }
}

run "downloads_the_apk_of_the_version_into_the_protected_directory" {
  command = plan

  variables {
    android_app = {
      api_url = "https://gitlab.example.com/api/v4"
      project = "group/apps/myapp"
      version = "main-0123abcd"
    }
    android_package_read_token = "token"
  }

  assert {
    condition     = length(terraform_data.android_app) == 1
    error_message = "With android_app, the stack must download one APK."
  }

  assert {
    condition = local.android_app_url == join("", [
      "https://gitlab.example.com/api/v4/projects/group%2Fapps%2Fmyapp",
      "/packages/generic/myapp-android/main-0123abcd/myapp.apk",
    ])
    error_message = "The URL must name the encoded project, the package, the version and the file."
  }

  assert {
    condition     = local.android_app_directory == "/data/myapp/app/protected/android"
    error_message = "The APK must land in android/ of the app's protected directory."
  }

  assert {
    condition = terraform_data.android_app[0].triggers_replace == [
      local.android_app_url,
      "/data/myapp/app/protected/android",
    ]
    error_message = "A new URL or directory must download the APK again."
  }

  assert {
    condition = (
      terraform_data.android_app[0].input == "/data/myapp/app/protected/android/myapp.apk"
    )
    error_message = "The served file, the one removed on destroy, must be android/<identifier>.apk."
  }
}

run "names_the_apk_after_the_app_name_when_set" {
  command = plan

  variables {
    android_app = {
      api_url = "https://gitlab.example.com/api/v4"
      name    = "app"
      project = "group/apps/myapp"
      version = "main-0123abcd"
    }
    android_package_read_token = "token"
  }

  assert {
    condition = local.android_app_url == join("", [
      "https://gitlab.example.com/api/v4/projects/group%2Fapps%2Fmyapp",
      "/packages/generic/app-android/main-0123abcd/app.apk",
    ])
    error_message = "The URL must name the package and the file after android_app.name."
  }

  assert {
    condition = (
      terraform_data.android_app[0].input == "/data/myapp/app/protected/android/app.apk"
    )
    error_message = "The served file must be android/<name>.apk."
  }
}

run "rejects_a_name_outside_the_identifier_pattern" {
  command = plan

  variables {
    android_app = {
      api_url = "https://gitlab.example.com/api/v4"
      name    = "../app"
      project = "group/apps/myapp"
      version = "main-0123abcd"
    }
    android_package_read_token = "token"
  }

  expect_failures = [var.android_app]
}

run "requires_the_token_with_the_app" {
  command = plan

  variables {
    android_app = {
      api_url = "https://gitlab.example.com/api/v4"
      project = "group/apps/myapp"
      version = "main-0123abcd"
    }
  }

  expect_failures = [var.android_package_read_token]
}

run "rejects_an_empty_token" {
  command = plan

  variables {
    android_app = {
      api_url = "https://gitlab.example.com/api/v4"
      project = "group/apps/myapp"
      version = "main-0123abcd"
    }
    android_package_read_token = ""
  }

  expect_failures = [var.android_package_read_token]
}
