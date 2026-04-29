variable "existing_instance_profile_name" {
  description = "Existing IAM instance profile provided by the AWS lab environment"
  type        = string
  default     = "LabInstanceProfile"
}
