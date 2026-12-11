terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
provider "aws" {
  region = "ap-south-1"
}
data "aws_ami" "ubuntu" {
  most_recent = true
  owners = ["099720109477"]
  filter {
    name = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}
resource "aws_vpc" "demo" {
  cidr_block = "10.0.0.0/16"
  enable_dns_support = true
  enable_dns_hostnames = true
  tags = { Name = "fastapi-vpc" }
}
resource "aws_subnet" "public" {
  vpc_id = aws_vpc.demo.id
  cidr_block = "10.0.1.0/24"
  map_public_ip_on_launch = true
}
resource "aws_internet_gateway" "demo" {
  vpc_id = aws_vpc.demo.id
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.demo.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.demo.id
  }
}
resource "aws_route_table_association" "public" {
  subnet_id = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
resource "aws_security_group" "fastapi" {
  name = "fastapi-security-group"
  vpc_id = aws_vpc.demo.id
  ingress {
    from_port = 8000
    to_port = 8000
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_instance" "fastapi" {
  ami = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
  subnet_id = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.fastapi.id]
  associate_public_ip_address = true
  user_data = local.startup
  user_data_replace_on_change = true
  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    delete_on_termination = true
  }
  metadata_options {
    http_tokens = "required"
  }
  depends_on = [aws_route_table_association.public]
  tags = { Name = "Terraform-FastAPI" }
}

locals {
  startup = templatefile("${path.module}/../app/startup.sh", {
    app_code = file("${path.module}/../app/main.py")
    requirements = file("${path.module}/../app/requirements.txt")
  })
}
output "public_ip" {
  value = aws_instance.fastapi.public_ip
}
output "api_url" {
  value = "http://${aws_instance.fastapi.public_ip}:8000"
}
output "swagger_url" {
  value = "http://${aws_instance.fastapi.public_ip}:8000/docs"
}
