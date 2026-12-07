output "pet_name" {
  description = "Random pet name exposed to the parent module."
  value       = random_pet.name.id
}
