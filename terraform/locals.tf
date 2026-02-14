# =============================================================================
# LOCAL VALUES AND DATA SOURCES
# =============================================================================

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

# Local computed values
locals {
  # Cluster configuration with unique suffix to avoid conflicts
  cluster_name = "${var.cluster_name}-${random_string.suffix.result}"
  
  # Network configuration

  #                 slice(list, start_index, end_index).   slice(["ap-south-1a","b","c","d"], 0, 3)
  
  azs             = slice(data.aws_availability_zones.available.names, 0, 3) # result = ["ap-south-1a","b","c"]
  private_subnets = [for k, v in local.azs : cidrsubnet(var.vpc_cidr, 8, k + 10)] # for k=0, v="ap-south-1a"  in  results 
  public_subnets  = [for k, v in local.azs : cidrsubnet(var.vpc_cidr, 8, k)]  # cidrsubnet(10.0.0.0/16, 8, k)

  
  # Common tags applied to all resources
  common_tags = {
    Environment   = var.environment
    Project       = "retail-store"
    ManagedBy     = "terraform"
    CreatedBy     = "Saurabh"
    Owner         = data.aws_caller_identity.current.user_id
    CreatedDate   = formatdate("YYYY-MM-DD", timestamp())
  }
  
  # Kubernetes subnet tags
  # These subnets belong to this EKS cluster
  # else EKS cannot auto-discover subnets
  public_subnet_tags = {
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                      = "1"
  }
  
  private_subnet_tags = {
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"             = "1"
  }
}
