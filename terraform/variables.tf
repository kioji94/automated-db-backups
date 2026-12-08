variable "region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "advanced-cicd"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.36"
}

variable "node_instance_type" {
  description = "Instance type for EKS worker nodes"
  type        = string
  default     = "t3.medium"
}

variable "node_desired_size" {
  description = "Desired number of EKS worker nodes"
  type        = number
  default     = 2
}

variable "jenkins_instance_type" {
  description = "Instance type for the Jenkins master EC2 instance"
  type        = string
  default     = "t3.medium"
}

variable "agent_instance_type" {
  description = "Instance type for the Jenkins agent EC2 instance"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "Name of an existing AWS key pair for SSH access to EC2 instances"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "CIDR block allowed to SSH into the Jenkins servers. Restrict this to your own IP, e.g. 203.0.113.10/32"
  type        = string
}

variable "jenkins_allowed_cidr" {
  description = "CIDR block allowed to reach the Jenkins web UI on port 8080"
  type        = string
}
