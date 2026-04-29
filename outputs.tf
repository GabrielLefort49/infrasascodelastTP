output "public_ip" {
  description = "Public IP address of the phase 2 web server"
  value       = aws_instance.web.public_ip
}

output "application_url" {
  description = "URL to test the student records web application"
  value       = "http://${aws_instance.web.public_ip}"
}

output "phase1_private_ip" {
  description = "Private IP of the web instance"
  value       = aws_instance.web.private_ip
}

output "rds_endpoint" {
  description = "Private RDS MySQL endpoint"
  value       = aws_db_instance.students.address
}

output "database_secret_name" {
  description = "Secrets Manager secret used by the web application"
  value       = aws_secretsmanager_secret.db.name
}

output "ecr_repository_url" {
  description = "ECR repository URL for the container image"
  value       = aws_ecr_repository.student_records.repository_url
}
