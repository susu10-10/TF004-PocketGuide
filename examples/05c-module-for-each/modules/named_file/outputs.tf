output "file_path" {
  description = "Exported path so the parent module can read it without reaching into internal resources."
  value       = local_file.this.filename
}
