variable "name" {
  description = "Cluster name; also used to name the resource group."
  type        = string
  default     = "kubestronaut"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "eastus2"
}

variable "kubernetes_version" {
  description = "Minor version, for example 1.37. AKS picks the patch release."
  type        = string
  default     = "1.37"
}

variable "node_count" {
  description = "Number of worker nodes. Two is the minimum for useful scheduling and networking labs."
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "Node VM size. Needs at least 2 vCPUs and 4 GiB."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "api_authorized_ip_ranges" {
  description = "CIDRs allowed to reach the API server. Empty means any address (credentials are still required)."
  type        = list(string)
  default     = []
}

variable "budget_email" {
  description = "If set, creates a monthly budget on the resource group that alerts this address."
  type        = string
  default     = ""
}

variable "budget_amount" {
  description = "Monthly budget in the subscription's billing currency."
  type        = number
  default     = 25
}
