terraform {
  required_version = ">= 1.6.0, < 2.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags { tags = { Project = "ventures-data-hub", ManagedBy = "terraform" } }
}

data "aws_availability_zones" "available" { state = "available" }
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_vpc" "cluster" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "ventures-k3s" }
}
resource "aws_internet_gateway" "cluster" { vpc_id = aws_vpc.cluster.id }
resource "aws_subnet" "nodes" {
  count                   = 3
  vpc_id                  = aws_vpc.cluster.id
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  cidr_block              = cidrsubnet(aws_vpc.cluster.cidr_block, 8, count.index)
  map_public_ip_on_launch = true
  tags                    = { Name = "ventures-k3s-${count.index + 1}" }
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.cluster.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cluster.id
  }
}
resource "aws_route_table_association" "nodes" {
  count          = 3
  subnet_id      = aws_subnet.nodes[count.index].id
  route_table_id = aws_route_table.public.id
}
resource "aws_security_group" "nodes" {
  name        = "ventures-k3s-nodes"
  description = "K3s node traffic and restricted administration"
  vpc_id      = aws_vpc.cluster.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_instance" "nodes" {
  count                       = 3
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.nodes[count.index].id
  vpc_security_group_ids      = [aws_security_group.nodes.id]
  key_name                    = var.ssh_key_name
  iam_instance_profile        = aws_iam_instance_profile.nodes.name
  associate_public_ip_address = true
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_gib
    encrypted             = true
    delete_on_termination = true
  }
  tags = { Name = "ventures-k3s-${count.index + 1}" }
}
output "nodes" {
  value = [for node in aws_instance.nodes : {
    name       = node.tags.Name
    public_ip  = node.public_ip
    private_ip = node.private_ip
  }]
}
