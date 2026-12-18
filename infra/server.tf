# server.tf: 3. The server, what it is allowed to do, and how it sets itself up

# Read the ID of the newest Amazon Linux 2023 image. AWS publishes it under this name.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# A role the server takes on: its own identity, with no keys stored on it
resource "aws_iam_role" "server" {
  name = "${var.project}-server"

  # The trust policy: WHO may take on this role (here: EC2 servers, nothing else)
  assume_role_policy = jsonencode({
    Version = "2012-10-17" # the policy language version, always this date
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" } # only EC2 servers may use it
      Action    = "sts:AssumeRole"                  # "take on the role"
    }]
  })
}

# What the role may DO, part 1: receive commands and console sessions from Systems Manager
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.server.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore" # made by AWS
}

# What the role may DO, part 2: download (pull) images from ECR, never upload
resource "aws_iam_role_policy_attachment" "ecr_pull" {
  role       = aws_iam_role.server.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# The holder that attaches the role to an EC2 server
resource "aws_iam_instance_profile" "server" {
  name = "${var.project}-server"
  role = aws_iam_role.server.name
}

# The server itself
resource "aws_instance" "web" {
  ami                    = data.aws_ssm_parameter.al2023.value  # the image read above
  instance_type          = var.instance_type                    # t3.micro
  subnet_id              = aws_subnet.public.id                 # in our public subnet
  vpc_security_group_ids = [aws_security_group.web.id]          # behind our firewall
  iam_instance_profile   = aws_iam_instance_profile.server.name # wearing our role

  # The script the server runs once, at its first start (setup.sh.tftpl).
  # templatefile() fills in the two values before the script is sent to AWS.
  user_data = templatefile("${path.module}/setup.sh.tftpl", {
    ecr_repo_url = aws_ecr_repository.app.repository_url                # .../nvit-site
    ecr_registry = split("/", aws_ecr_repository.app.repository_url)[0] # the part before /
  })
  user_data_replace_on_change = true # a changed script means a new server

  metadata_options {
    http_tokens = "required" # IMDSv2 only: the safer way to read the role's keys
  }

  # The server's disk
  root_block_device {
    volume_type = "gp3" # the current general-purpose SSD type
    volume_size = 20    # GB, room for a few image versions
    encrypted   = true  # stored encrypted by AWS
  }

  tags = { Name = "${var.project}-web" }

  lifecycle {
    ignore_changes = [ami] # a newer Amazon Linux must not replace a running server
  }
}
