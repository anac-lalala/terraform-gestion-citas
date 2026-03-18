data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  azs = [
    data.aws_availability_zones.available.names[0],
    data.aws_availability_zones.available.names[1]
  ]

  tags = merge(
    var.common_tags,
    {
      Project     = var.project_name
    }
  )
}

# -----------------------------
# VPC
# -----------------------------
resource "aws_vpc" "vpc-gestor-citas" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpc"
  })
}

resource "aws_internet_gateway" "igw-gestor-citas" {
  vpc_id = aws_vpc.vpc-gestor-citas.id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-igw"
  })
}

# -----------------------------
# Public subnets
# -----------------------------
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.vpc-gestor-citas.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-public-${count.index + 1}"
    Tier = "public"
  })
}

# -----------------------------
# App subnets
# -----------------------------
resource "aws_subnet" "app" {
  count = length(var.app_subnet_cidrs)

  vpc_id            = aws_vpc.vpc-gestor-citas.id
  cidr_block        = var.app_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-app-${count.index + 1}"
    Tier = "app"
  })
}

# -----------------------------
# DB subnets
# -----------------------------
resource "aws_subnet" "db" {
  count = length(var.db_subnet_cidrs)

  vpc_id            = aws_vpc.vpc-gestor-citas.id
  cidr_block        = var.db_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-db-${count.index + 1}"
    Tier = "db"
  })
}

# -----------------------------
# Route tables
# -----------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc-gestor-citas.id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-public-rt"
  })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw-gestor-citas.id
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "app" {
  vpc_id = aws_vpc.vpc-gestor-citas.id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-app-rt"
  })
}

resource "aws_route_table_association" "app" {
  count = length(aws_subnet.app)

  subnet_id      = aws_subnet.app[count.index].id
  route_table_id = aws_route_table.app.id
}

resource "aws_route_table" "db" {
  vpc_id = aws_vpc.vpc-gestor-citas.id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-db-rt"
  })
}

resource "aws_route_table_association" "db" {
  count = length(aws_subnet.db)

  subnet_id      = aws_subnet.db[count.index].id
  route_table_id = aws_route_table.db.id
}

# -----------------------------
# DB subnet group
# -----------------------------
# resource "aws_db_subnet_group" "this" {
#   name       = lower("${local.name_prefix}-db-subnet-group")
#   subnet_ids = aws_subnet.db[*].id

#   tags = merge(local.tags, {
#     Name = lower("${local.name_prefix}-db-subnet-group")
#   })
# }