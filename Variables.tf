variable "aws_region" {
  description = "This variable is for AWS_Region"
  type = string
}

variable "vpc_cidr" {
  description = "This cidr value is for vpc_cidr"
  type = string
}

variable "vpc_name" {
  description = "This name is for vpc_name"
  type = string
}

variable "public_subnet1_cidr" {
    description = "cidr block for public subnet 1"
    type = string
  
}

variable "public_subnet1_az" {
    description = "Avaliability Zone for public subnet 1"
    type = string
  
}

variable "public_subnet2_cidr" {
    description = "cidr block for public subnet 2"
    type = string
  
}

variable "public_subnet2_az" {
    description = "Avaliability Zone for public subnet 2"
    type = string
  
}

variable "private_subnet1_cidr" {
  description = "CIDR block for Private Subnet 1"
  type        = string
}

variable "private_subnet1_az" {
  description = "Availability Zone for Private Subnet 1"
  type        = string
}

variable "private_subnet2_cidr" {
  description = "CIDR block for Private Subnet 2"
  type        = string
}

variable "private_subnet2_az" {
  description = "Availability Zone for Private Subnet 2"
  type        = string
}