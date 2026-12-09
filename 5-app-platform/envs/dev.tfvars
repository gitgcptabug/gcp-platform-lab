env                 = "dev"
subnet_cidr         = "10.10.0.0/20"
pods_cidr           = "10.20.0.0/16"
services_cidr       = "10.30.0.0/20"
node_machine_type   = "e2-standard-2"
node_spot           = true  # cheap, can be reclaimed
node_count          = 0     # $0 compute until make dev-up
deletion_protection = false # lab teardown allowed in dev
