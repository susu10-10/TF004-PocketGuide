output "record_path" {
  description = "Filesystem path of the record created by the consumer module."
  value       = local_file.record.filename
}
