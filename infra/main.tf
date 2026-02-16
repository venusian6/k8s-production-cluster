resource "aws_vpc" "main" {
    cidr_block = var.vpc_cidr
  tags = {
    Name = "k8s-vpc"
  }

}


resource "aws_internet_gateway" "igw" {  
  vpc_id = aws_vpc.main.id
}


resource "aws_subnet" "public" {
  vpc_id = aws_vpc.main.id
  cidr_block = var.public_subnet_cidr
  map_public_ip_on_launch = true
    availability_zone       = var.availability_zone

tags={
       Name = "k8s-public-subnet"
}
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main.id
}


resource "aws_route" "internet_access" {
  
  route_table_id = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.igw.id

}

resource "aws_route_table_association" "public_association" {
  subnet_id = aws_subnet.public.id
  route_table_id =  aws_route_table.public_rt.id
}


// SG

resource "aws_security_group" "k8s_sg" {
  name   = "k8s-security-group"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

// ec2
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

resource "aws_instance" "control_plane" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public.id
  key_name      = var.key_name
  security_groups = [aws_security_group.k8s_sg.id]



user_data = file("${path.module}/../bootstrap/control-plane.sh")

  tags = {
    Name = "k8s-control-plane"
  }
}

resource "aws_instance" "worker_node" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public.id
  key_name      = var.key_name
  security_groups = [aws_security_group.k8s_sg.id]


user_data = file("${path.module}/../bootstrap/worker.sh")










  tags = {
    Name = "k8s-worker-node"
  }
}
