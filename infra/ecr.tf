# ecr.tf: 4. The private image registry (Amazon ECR)

# One repository: the place where every version of our image is kept
resource "aws_ecr_repository" "app" {
  name                 = var.project # nvit-site
  image_tag_mutability = "IMMUTABLE" # a tag, once pushed, always means the same image
  force_delete         = true        # let terraform destroy remove it with its images

  image_scanning_configuration {
    scan_on_push = true # check every new image for known vulnerabilities
  }
}

# A clean-up rule: keep the newest 10 images, delete older ones automatically
resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  # The rule, written as JSON (jsonencode turns this Terraform map into JSON)
  policy = jsonencode({
    rules = [{
      rulePriority = 1 # the order rules are applied in
      description  = "Keep the last 10 images"
      selection = {
        tagStatus   = "any"                # tagged or not
        countType   = "imageCountMoreThan" # "when there are more than..."
        countNumber = 10                   # "...10 images"
      }
      action = { type = "expire" } # "...delete the oldest ones"
    }]
  })
}
