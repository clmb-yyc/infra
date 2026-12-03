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
  tags   = { Name = "clmb-yyc-igw" }
}

resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.clmb.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = each.value.map_public_ip_on_launch
  tags                    = { Name = each.value.name }
}

# Model the public route table with the internet gateway route. AWS supplies
# the local route. On adoption this can be the main table if it carries that route.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.clmb.id
  tags   = { Name = "clmb-yyc-rtb-public" }

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.clmb.id
  }
}

resource "aws_route_table_association" "public" {
  for_each = {
    for key, subnet in var.public_subnets : key => subnet if subnet.explicit_route_association
  }

  subnet_id      = aws_subnet.public[each.key].id
  route_table_id = aws_route_table.public.id
}

# No NAT gateway, private subnets, paid VPC endpoints or elastic IPs.
