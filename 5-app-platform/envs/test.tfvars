# Code only: planned in CI, not applied (budget)
env                 = "test"
subnet_cidr         = "10.40.0.0/20"
pods_cidr           = "10.50.0.0/16"
services_cidr       = "10.60.0.0/20"
node_machine_type   = "e2-standard-2"
node_spot           = true
node_count          = 0
deletion_protection = false
