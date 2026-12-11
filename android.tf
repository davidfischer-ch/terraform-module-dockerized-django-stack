# Android app
#
# The APK of a generic package of the GitLab package registry, downloaded into the protected
# directory for the app to serve, and again when its URL or directory changes. The APK is removed
# when the resource is destroyed.

locals {
  android_app_directory = "${module.app.protected_directory}/android"
  android_app_name = (
    var.android_app == null ? null : coalesce(var.android_app.name, var.identifier)
  )
  android_app_url = var.android_app == null ? null : format(
    "%s/projects/%s/packages/generic/%s-android/%s/%s.apk",
    var.android_app.api_url,
    urlencode(var.android_app.project),
    local.android_app_name,
    var.android_app.version,
    local.android_app_name,
  )
}

# Replaced destroy first, then created: the old instance removes its APK, then the new one
# downloads. Under create_before_destroy, the old instance's removal would not run.
resource "terraform_data" "android_app" {
  count = var.android_app == null ? 0 : 1

  triggers_replace = [local.android_app_url, local.android_app_directory]
  input            = "${local.android_app_directory}/${local.android_app_name}.apk"

  provisioner "local-exec" {
    # Written beside the served file, then moved over it: the served file is never half an APK.
    # The token reaches curl on its standard input, out of the process list.
    command = <<-EOT
      set -e
      umask 022
      mkdir -p "$DIRECTORY"
      trap 'rm -f "$FILE.part"' EXIT
      printf 'DEPLOY-TOKEN: %s\n' "$TOKEN" | curl --fail --silent --show-error --location \
        --header @- --output "$FILE.part" "$URL"
      mv "$FILE.part" "$FILE"
    EOT
    environment = {
      DIRECTORY = local.android_app_directory
      FILE      = self.input
      TOKEN     = var.android_package_read_token
      URL       = local.android_app_url
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "rm -f \"$FILE\""
    environment = {
      FILE = self.output
    }
  }
}
