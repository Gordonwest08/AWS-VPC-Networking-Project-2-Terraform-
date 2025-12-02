##############
#VPC

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true



  tags = merge(local.common_tags, {
    Name = "${var.environment}-vpc"
  })

}

########
# public subnets

resource "aws_subnet" "public" {
  count                   = length(var.public_subnets)
  cidr_block              = var.public_subnets[count.index]
  vpc_id                  = aws_vpc.main.id
  map_public_ip_on_launch = true
  availability_zone       = var.availability_zones[count.index]

  tags = merge(local.common_tags, {
    Name = "${var.environment}-public-subnet${count.index + 1}"
  })

}

######
#Private subnets

resource "aws_subnet" "private" {
  count                   = length(var.private_subnets)
  cidr_block              = var.private_subnets[count.index]
  vpc_id                  = aws_vpc.main.id
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${var.environment}-private-subnet${count.index + 1}"
  })
}

#####
#Internet Gateway

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id


  tags = merge(local.common_tags, {
    Name = "${var.environment}-igw"
  })

}


#######
#Public route table

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${var.environment}-public-rt"
  })

}

#####
#Route to internet

resource "aws_route" "public" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id

}

#######
#Associate public route table with public internet

resource "aws_route_table_association" "public_assoc" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id

}

#####
#EIP for NAT -Allocate one Elastic IP per NAT Gateway
resource "aws_eip" "nat" {
  count  = length(var.availability_zones)
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "${var.environment}-nat-eip-${count.index}"
  })
}


######
#NAT gateway  -NAT gateway for each az/public subnet

resource "aws_nat_gateway" "nat" {
  count = length(var.availability_zones)

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(local.common_tags, {
    Name = "${var.environment}-nat-gw-${count.index}"
  })

  depends_on = [aws_internet_gateway.igw]
}


#####
#Private route table

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id


  tags = merge(local.common_tags, {
    Name = "${var.environment}-private-rt"
  })

}



#####
#Route to internet -for each az


resource "aws_route" "private_nat_route" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat[0].id
}


###
#Associate both private subnets with the same route table

resource "aws_route_table_association" "private_assoc" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}


