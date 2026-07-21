resource "aws_vpc" "vpc" {
  cidr_block = var.vpc_cidr

  tags = {
    Name = var.vpc_name
  }
}

resource "aws_subnet" "public_subnet1" {
    vpc_id = aws_vpc.vpc.id
    cidr_block = var.public_subnet1_cidr
    availability_zone = var.public_subnet1_az
    map_public_ip_on_launch = true

    tags= {
    Name="public_subnet1"
}
  
}

resource "aws_subnet" "public_subnet2" {
    vpc_id = aws_vpc.vpc.id
    cidr_block = var.public_subnet2_cidr
    availability_zone = var.public_subnet2_az
    map_public_ip_on_launch = true

    tags= {
    Name="public_subnet2"
}
  
}

resource "aws_subnet" "private_subnet1" {

  vpc_id = aws_vpc.vpc.id
  cidr_block = var.private_subnet1_cidr
  availability_zone = var.private_subnet1_az
  map_public_ip_on_launch = false

  tags = {
    Name = "Private-Subnet-1"
  }
}

resource "aws_subnet" "private_subnet2" {

  vpc_id = aws_vpc.vpc.id
  cidr_block = var.private_subnet2_cidr
  availability_zone = var.private_subnet2_az
  map_public_ip_on_launch = false

  tags = {
    Name = "Private-Subnet-2"
  }
}

resource "aws_internet_gateway" "igw" {

  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "Terraform-IGW"
  }
}

resource "aws_route_table" "public_rt" {

  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "Public-Route-Table"
  }

}

resource "aws_route" "public_internet_route" {

  route_table_id = aws_route_table.public_rt.id

  destination_cidr_block = "0.0.0.0/0"

  gateway_id = aws_internet_gateway.igw.id

}

resource "aws_route_table_association" "public_subnet1_association" {
  subnet_id = aws_subnet.public_subnet1.id
  route_table_id = aws_route_table.public_rt.id
  
}

resource "aws_route_table_association" "public_subnet2_association" {
  subnet_id = aws_subnet.public_subnet2.id
  route_table_id = aws_route_table.public_rt.id
  
}

resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "Private-Route-Table"
  }

}

resource "aws_eip" "nat_eip" {
  domain = "vpc"

  tags = {
    Name = "NAT-EIP"
  }
  
}

resource "aws_nat_gateway" "nat_gateway" {

  allocation_id = aws_eip.nat_eip.id

  subnet_id = aws_subnet.public_subnet1.id

  tags = {
    Name = "Terraform-NAT-Gateway"
  }

  depends_on = [aws_internet_gateway.igw]

}

resource "aws_route" "private_route" {

  route_table_id = aws_route_table.private_rt.id

  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = aws_nat_gateway.nat_gateway.id

}

resource "aws_route_table_association" "private_subnet1_association" {

  subnet_id = aws_subnet.private_subnet1.id

  route_table_id = aws_route_table.private_rt.id

}

resource "aws_route_table_association" "private_subnet2_association" {

  subnet_id = aws_subnet.private_subnet2.id

  route_table_id = aws_route_table.private_rt.id

}

resource "aws_security_group" "alb_sg" {

  name        = "ALB-Security-Group"
  description = "Allow HTTP and HTTPS"
  vpc_id      = aws_vpc.vpc.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "ALB-Security-Group"
  }

}

resource "aws_security_group" "ec2_sg" {

  name        = "EC2-Security-Group"
  description = "Allow traffic from ALB"
  vpc_id      = aws_vpc.vpc.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "EC2-Security-Group"
  }

}

resource "aws_launch_template" "launch_template" {

  name_prefix   = "terraform-launch-template-"

  image_id      = "ami-006f82a1d5a27da54"

  instance_type = "t3.micro"

  key_name      = "project-terraform"


  vpc_security_group_ids = [
    aws_security_group.ec2_sg.id
  ]

  user_data = base64encode(<<-EOF
#!/bin/bash

apt-get update -y
apt-get install -y docker.io

systemctl start docker
systemctl enable docker

docker pull kumar3276/portfolio:v1

docker run -d -p 80:80 --name portfolio kumar3276/portfolio:v1

EOF
)

  tags = {
    Name = "Terraform-Launch-Template"
  }

}

resource "aws_autoscaling_group" "asg" {

  name = "project-asg"

  desired_capacity = 2
  min_size         = 1
  max_size         = 2

  vpc_zone_identifier = [
    aws_subnet.private_subnet1.id,
    aws_subnet.private_subnet2.id
  ]

  launch_template {
    id      = aws_launch_template.launch_template.id
    version = "$Latest"
  }

  target_group_arns = [
    aws_lb_target_group.target_group.arn
  ]

  health_check_type = "EC2"

  tag {
    key                 = "Name"
    value               = "Terraform-EC2"
    propagate_at_launch = true
  }
}

resource "aws_lb_target_group" "target_group" {

  name     = "project-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.vpc.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    port                = "traffic-port"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    matcher             = "200"
  }

  tags = {
    Name = "project-target-group"
  }

}

resource "aws_lb" "alb" {

  name               = "project-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb_sg.id
  ]

  subnets = [
    aws_subnet.public_subnet1.id,
    aws_subnet.public_subnet2.id
  ]

  tags = {
    Name = "project-alb"
  }

}

resource "aws_lb_listener" "http_listener" {

  load_balancer_arn = aws_lb.alb.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.target_group.arn
  }

}

terraform {
  backend "s3" {
    bucket = "aravindhkumar-terraform-state-2026"
    key    = "terraform.tfstate"
    region = "ap-south-1"
  }
}

resource "aws_acm_certificate" "ssl_certificate" {

  domain_name = "aravindhkumar.xyz"

  subject_alternative_names = [
    "www.aravindhkumar.xyz"
  ]

  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "Portfolio-SSL-Certificate"
  }

}

resource "aws_route53_record" "certificate_validation" {

  for_each = {
    for dvo in aws_acm_certificate.ssl_certificate.domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  zone_id         = aws_route53_zone.main.zone_id

  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]

}

resource "aws_route53_zone" "main" {

  name = "aravindhkumar.xyz"

  tags = {
    Name = "Portfolio-Hosted-Zone"
  }

}

resource "aws_acm_certificate_validation" "certificate_validation" {

  certificate_arn = aws_acm_certificate.ssl_certificate.arn

  validation_record_fqdns = [
    for record in aws_route53_record.certificate_validation : record.fqdn
  ]

}

resource "aws_lb_listener" "https_listener" {

  load_balancer_arn = aws_lb.alb.arn

  port     = 443
  protocol = "HTTPS"

  ssl_policy = "ELBSecurityPolicy-2016-08"

  certificate_arn = aws_acm_certificate.ssl_certificate.arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.target_group.arn
  }

}

resource "aws_route53_record" "alb_record" {

  zone_id = aws_route53_zone.main.zone_id

  name = "aravindhkumar.xyz"

  type = "A"

  alias {
    name                   = aws_lb.alb.dns_name
    zone_id                = aws_lb.alb.zone_id
    evaluate_target_health = true
  }

}