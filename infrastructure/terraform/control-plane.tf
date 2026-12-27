resource "aws_security_group" "control_plane_lb" {
  name        = "ventures-k3s-api-lb"
  description = "Internal K3s API load balancer"
  vpc_id      = aws_vpc.cluster.id

  ingress {
    description     = "K3s API from cluster nodes"
    from_port       = 6443
    to_port         = 6443
    protocol        = "tcp"
    security_groups = [aws_security_group.nodes.id]
  }
  egress {
    description     = "K3s API and health checks to nodes"
    from_port       = 6443
    to_port         = 6443
    protocol        = "tcp"
    security_groups = [aws_security_group.nodes.id]
  }
}

resource "aws_vpc_security_group_ingress_rule" "node_from_api_lb" {
  security_group_id            = aws_security_group.nodes.id
  referenced_security_group_id = aws_security_group.control_plane_lb.id
  ip_protocol                  = "tcp"
  from_port                    = 6443
  to_port                      = 6443
  description                  = "K3s API from internal load balancer"
}

resource "aws_lb" "control_plane" {
  name                             = "ventures-k3s-api"
  internal                         = true
  load_balancer_type               = "network"
  subnets                          = aws_subnet.nodes[*].id
  security_groups                  = [aws_security_group.control_plane_lb.id]
  enable_cross_zone_load_balancing = true
  enable_deletion_protection       = true
}

resource "aws_lb_target_group" "control_plane" {
  name        = "ventures-k3s-api"
  port        = 6443
  protocol    = "TCP"
  target_type = "instance"
  vpc_id      = aws_vpc.cluster.id
  health_check {
    protocol = "TCP"
    port     = "traffic-port"
  }
}

resource "aws_lb_target_group_attachment" "control_plane" {
  count            = 3
  target_group_arn = aws_lb_target_group.control_plane.arn
  target_id        = aws_instance.nodes[count.index].id
  port             = 6443
}

resource "aws_lb_listener" "control_plane" {
  load_balancer_arn = aws_lb.control_plane.arn
  port              = 6443
  protocol          = "TCP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.control_plane.arn
  }
}

output "control_plane_endpoint" {
  description = "Internal K3s API DNS name, accessible only within the VPC."
  value       = aws_lb.control_plane.dns_name
}
