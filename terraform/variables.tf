# Input variables for Phase 2. Every value has a default that matches
# the fixed infrastructure in the project brief, so a plain
# `terraform apply` (via a reviewed plan file, see the execution guide)
# creates exactly the specified setup. Override a variable only with
# -var="name=value" on the plan command, never by editing main.tf.

variable "aws_region" {
  description = "AWS region for all resources. Fixed by the project brief."
  type        = string
  default     = "eu-north-1"
}

variable "instance_type" {
  description = "EC2 type for campus-devops-server. Use m7i-flex.xlarge only if 8 GiB RAM proves too small."
  type        = string
  default     = "m7i-flex.large"

  validation {
    condition     = contains(["m7i-flex.large", "m7i-flex.xlarge"], var.instance_type)
    error_message = "instance_type must be m7i-flex.large (default) or m7i-flex.xlarge (the brief's optional size)."
  }
}

variable "volume_size" {
  description = "Root EBS volume size in GiB. Fixed by the project brief (30 GiB, gp3)."
  type        = number
  default     = 30

  validation {
    condition     = var.volume_size >= 30
    error_message = "volume_size must be at least 30 GiB."
  }
}

variable "key_name" {
  description = "Name of the AWS key pair Terraform creates from the generated private key."
  type        = string
  default     = "campus-devops-key"
}

variable "use_elastic_ip" {
  description = "Set to true to attach a static Elastic IP to campus-devops-server, so its public IP never changes across stop/start. Default false: the instance keeps the public IP AWS assigns at launch, which can change after a stop/start. An Elastic IP attached to a running instance is free; an unattached one is charged."
  type        = bool
  default     = false
}

# Amendment 1 (Phase 8A): a real kubeadm cluster and a separate
# monitoring instance. The original campus-devops-server (Jenkins
# host) is unchanged; the three resources below are ADDED alongside
# it. Nothing in Phase 2 is renamed, so a plain `terraform plan`
# shows only additions, never replacements of the existing server.
variable "worker_count" {
  description = "Number of Kubernetes worker nodes. Default 2 (the lab pattern: 1 master + 2 workers). Set to 1 with -var=\"worker_count=1\" if AWS reports a vCPU limit or to conserve credits; the cluster still proves scheduling on a separate worker node."
  type        = number
  default     = 2

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 3
    error_message = "worker_count must be 1, 2, or 3."
  }
}

variable "cluster_instance_type" {
  description = "EC2 type for the Kubernetes control-plane (master) and worker nodes. Same default as the Jenkins host; kubeadm needs at least 2 vCPUs per node, which m7i-flex.large provides."
  type        = string
  default     = "m7i-flex.large"

  validation {
    condition     = contains(["m7i-flex.large", "m7i-flex.xlarge"], var.cluster_instance_type)
    error_message = "cluster_instance_type must be m7i-flex.large (default) or m7i-flex.xlarge."
  }
}

variable "monitoring_instance_type" {
  description = "EC2 type for campus-monitoring-server (Grafana, Prometheus, SonarQube, Trivy server). Same default as the Jenkins host: SonarQube needs its JVM heap plus room for Prometheus and Grafana on the same host."
  type        = string
  default     = "m7i-flex.large"

  validation {
    condition     = contains(["m7i-flex.large", "m7i-flex.xlarge"], var.monitoring_instance_type)
    error_message = "monitoring_instance_type must be m7i-flex.large (default) or m7i-flex.xlarge."
  }
}
