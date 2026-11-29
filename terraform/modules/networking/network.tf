resource "aws_vpc" "clmb" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "clmb-yyc-vpc" }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_internet_gateway" "clmb" {
  vpc_id = aws_vpc.clmb.id
  tags   = { Name = "clmb-igw" }
}

resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.clmb.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false # ECS explicitly assigns its task public IPs.
  tags                    = { Name = each.value.name }
}

# Both public subnets share one route table. AWS supplies the local route.
# The main route table created by AWS is intentionally not separately managed.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.clmb.id
  tags   = { Name = "clmb-public-rt" }

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.clmb.id
  }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# No NAT gateway, private subnets, paid VPC endpoints or elastic IPs.
