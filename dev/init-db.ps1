Param(
  [string]$ComposeFile = "dev/docker-compose.yml",
  [string]$EnvFile = "dev/.env",
  [string]$ContainerName = "esist-postgres-dev",
  [string]$DbName = "esist_dev",
  [string]$DbUser = "esist",
  [string]$SchemaFile = "database/database_cloud.sql",
  [string]$SeedFile = "database/populate_cloud.sql"
)

$ErrorActionPreference = "Stop"

Write-Host "Starting Postgres container..."
docker compose --env-file $EnvFile -f $ComposeFile up -d

Write-Host "Waiting for Postgres to be ready..."
for ($i = 0; $i -lt 30; $i++) {
  $ready = docker exec $ContainerName pg_isready -U $DbUser -d $DbName 2>$null
  if ($LASTEXITCODE -eq 0) { break }
  Start-Sleep -Seconds 1
}

if ($LASTEXITCODE -ne 0) {
  throw "Postgres is not ready. Check container logs: docker logs $ContainerName"
}

Write-Host "Applying schema: $SchemaFile"
Get-Content -Raw $SchemaFile | docker exec -i $ContainerName psql -U $DbUser -d $DbName

Write-Host "Applying seed data: $SeedFile"
Get-Content -Raw $SeedFile | docker exec -i $ContainerName psql -U $DbUser -d $DbName

Write-Host "Done."
