# security.tf: 2. The firewall around the server (a security group).
# A security group starts closed: only what a rule allows can get through.

resource "aws_security_group" "web" {
  name        = "${var.project}-web"
  description = "Web from anywhere, nothing else"
  vpc_id      = aws_vpc.main.id # the firewall belongs to our VPC

  tags = { Name = "${var.project}-web" }
}

# Rule in: port 80 (HTTP) from anywhere, so anyone can open the website
resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id # add the rule to the group above
  description       = "HTTP from anywhere"
  cidr_ipv4         = "0.0.0.0/0" # from any IPv4 address
  ip_protocol       = "tcp"       # web traffic is TCP
  from_port         = 80          # a range of ports: from 80...
  to_port           = 80          # ...to 80, so only port 80
}

# No port 22: nobody logs in with SSH. We look inside with Session Manager.

# Rule out: the server may reach anything (updates, ECR, Systems Manager)
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.web.id
  description       = "All outgoing traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # -1 means every protocol and every port
}
