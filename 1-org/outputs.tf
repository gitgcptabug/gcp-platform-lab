output "folder_ids" {
  value = { for k, f in google_folder.env : k => f.name }
}
