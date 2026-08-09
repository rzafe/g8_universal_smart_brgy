# Apply all migrations in order, then seed dev users.
# Requires the `mysql` CLI on PATH. Run from backend/database/.
param(
  [string]$EnvFile = ".env"
)
if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)=(.*)$') { Set-Item -Path "env:$($matches[1].Trim())" -Value $matches[2].Trim() }
  }
}
$db = $env:DB_NAME; if (-not $db) { $db = "smart_barangay_360_db" }
& mysql -h $env:DB_HOST -u $env:DB_USER "--password=$($env:DB_PASSWORD)" -e "CREATE DATABASE IF NOT EXISTS \`$db\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-ChildItem -Path "migrations" -Filter "*.sql" | Sort-Object Name | ForEach-Object {
  Write-Host "applying $($_.Name)"
  & mysql -h $env:DB_HOST -u $env:DB_USER "--password=$($env:DB_PASSWORD)" $db -e "source migrations/$($_.Name)"
}
Write-Host "migrations applied to $db"
