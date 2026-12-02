# Arranca PetCard apuntando a Supabase usando secrets.txt.
#
#   .\run.ps1                # ejecuta en el dispositivo/emulador por defecto
#   .\run.ps1 -d windows      # elige dispositivo
#
# Requiere tener un dispositivo conectado (emulador Android, Windows, etc.).

param([string]$d)

$ErrorActionPreference = 'Stop'

$secrets = @{}
Get-Content (Join-Path $PSScriptRoot 'secrets.txt') | ForEach-Object {
  if ($_ -match '^\s*([^#=]+)=(.*)$') {
    $secrets[$matches[1].Trim()] = $matches[2].Trim()
  }
}

$url = $secrets['supabase_url']
$key = $secrets['supabase_publishable_key']
if (-not $url -or -not $key) {
  throw 'Falta supabase_url o supabase_publishable_key en secrets.txt'
}

$defines = @(
  "--dart-define=SUPABASE_URL=$url"
  "--dart-define=SUPABASE_ANON_KEY=$key"
)

if ($d) {
  flutter run -d $d @defines @args
} else {
  flutter run @defines @args
}
