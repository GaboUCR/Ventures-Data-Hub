resource "aws_subnet" "database" {
  count             = 3
  vpc_id            = aws_vpc.cluster.id
  availability_zone = data.aws_availability_zones.available.names[count.index]
  cidr_block        = cidrsubnet(aws_vpc.cluster.cidr_block, 8, count.index + 10)
  tags              = { Name = "ventures-db-${count.index + 1}" }
}

resource "aws_db_subnet_group" "database" {
  name       = "ventures-production-db"
  subnet_ids = aws_subnet.database[*].id
}

resource "aws_security_group" "database" {
  name        = "ventures-production-db"
  description = "PostgreSQL access from cluster nodes"
  vpc_id      = aws_vpc.cluster.id

  ingress {
    description     = "PostgreSQL from K3s nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.nodes.id]
  }
}

resource "aws_db_instance" "postgres" {
  identifier                  = "ventures-production-postgres"
  engine                      = "postgres"
  instance_class              = var.db_instance_class
  allocated_storage           = 20
  max_allocated_storage       = 100
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "ventures"
  username                    = "ventures_admin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.database.name
  vpc_security_group_ids      = [aws_security_group.database.id]
  publicly_accessible         = false
  multi_az                    = true
  backup_retention_period     = 14
  deletion_protection         = true
  skip_final_snapshot         = false
  final_snapshot_identifier   = var.db_final_snapshot_identifier
  auto_minor_version_upgrade  = true
  copy_tags_to_snapshot       = true

  lifecycle {
    prevent_destroy = true
  }
}

output "database_endpoint" {
  description = "Private RDS PostgreSQL endpoint."
  value       = aws_db_instance.postgres.address
}

output "database_master_secret_arn" {
  description = "ARN of the RDS-managed master credential in Secrets Manager; do not use it as an application account."
  value       = aws_db_instance.postgres.master_user_secret[0].secret_arn
}
