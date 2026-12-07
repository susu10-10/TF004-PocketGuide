output "file_path" {
  description = "Filesystem path of the greeting file created by this module."
  value       = local_file.greeting_file.filename
}
