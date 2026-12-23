run "gives_a_slow_route_its_own_read_timeout" {
  command = plan

  module {
    source = "./tests/site"
  }

  variables {
    site = {
      slow_routes  = [{ path = "/api/recipes/read/", read_timeout = "600s" }]
      with_spa     = true
      django_paths = ["i18n"]
    }
  }

  assert {
    condition = length(regexall(
      "location = /api/recipes/read/ \\{[^}]*proxy_read_timeout 600s;[^}]*proxy_pass\\s+\\$app_upstream;",
      output.config,
    )) == 1
    error_message = "The slow route must get an exact location, its read timeout and the upstream."
  }

  assert {
    condition     = length(regexall("proxy_read_timeout", output.config)) == 1
    error_message = "Only the slow route may carry a read timeout."
  }
}

run "renders_no_slow_route_by_default" {
  command = plan

  module {
    source = "./tests/site"
  }

  assert {
    condition     = !strcontains(output.config, "location = ")
    error_message = "With no slow route, no exact location may be rendered."
  }
}
