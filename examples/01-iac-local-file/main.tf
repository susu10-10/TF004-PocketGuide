terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "my_lesson" {
  content  = "Infrastructure as Code is declarative."
  filename = "${path.module}/lesson_1.txt"
}

output "file_greeting" {
  value = "I have created the file: ${local_file.my_lesson.filename}"
}
