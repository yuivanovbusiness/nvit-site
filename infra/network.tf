# network.tf: 1. The network. A private address space with one public subnet.

# Read (not create) the list of availability zones in the region
data "aws_availability_zones" "available" {
  state = "available" # only zones that are working now
}

# The VPC: our own private network inside AWS
resource "aws_vpc" "main" {
  cidr_block           = "10.20.0.0/16" # 65,536 private addresses, 10.20.0.0 to 10.20.255.255
  enable_dns_support   = true           # servers can look up names like ecr.amazonaws.com
  enable_dns_hostnames = true           # servers get DNS names, not only IP addresses

  tags = { Name = "${var.project}-vpc" } # the name shown in the console
}

# The internet gateway: the door between the VPC and the internet
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id # attach it to our VPC (a reference to the block above)
  tags   = { Name = "${var.project}-igw" }
}

# One subnet in the first availability zone; servers here get a public IP
resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.20.1.0/24" # 256 addresses, 10.20.1.0 to 10.20.1.255

  # The first zone in the list, for example us-east-1a
  availability_zone = data.aws_availability_zones.available.names[0]

  # Every new server in this subnet gets a public IP
  map_public_ip_on_launch = true

  tags = { Name = "${var.project}-public" }
}
}

# The route table: "anything not inside the VPC goes out through the gateway"
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"                  # any address on the internet...
    gateway_id = aws_internet_gateway.main.id # ...goes through the door
  }

  tags = { Name = "${var.project}-public" }
}

# Put the route table on our subnet (without this, the subnet would be private)
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
