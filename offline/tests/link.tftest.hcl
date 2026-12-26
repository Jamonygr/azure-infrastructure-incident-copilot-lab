run "healthy" {
  command = plan
  assert {
    condition     = output.lab.link_present && output.lab.endpoint_ip == "10.20.2.4" && !output.lab.public_access
    error_message = "The simulated endpoint must be private and linked by default."
  }
}

run "fault" {
  command = plan
  variables { inject_dns_fault = true }
  assert {
    condition     = length(terraform_data.zone_link) == 0 && !output.lab.link_present && !output.lab.public_access && output.lab.endpoint_ip == "10.20.2.4"
    error_message = "Remove just the link."
  }
}

run "restored" {
  command = plan
  variables { inject_dns_fault = false }
  assert {
    condition     = length(terraform_data.zone_link) == 1 && output.lab.link_present && !output.lab.public_access
    error_message = "Repair must restore exactly one private link."
  }
}
