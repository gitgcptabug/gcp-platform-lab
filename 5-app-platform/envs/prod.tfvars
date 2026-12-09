# Code only: planned in CI, not applied (budget)
env                 = "prod"
subnet_cidr         = "10.70.0.0/20"
pods_cidr           = "10.80.0.0/16"
services_cidr       = "10.90.0.0/20"
node_machine_type   = "e2-standard-4"
node_spot           = false # never Spot in prod
node_count          = 3
deletion_protection = true
