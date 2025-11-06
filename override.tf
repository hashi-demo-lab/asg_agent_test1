terraform {
  cloud {
    organization = "hashi-demos-apj"

    workspaces {
      name    = "sandbox_asg_agent_test1"
      project = "sandbox"
    }
  }
}
