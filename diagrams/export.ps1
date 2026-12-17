# Скрипт валідації та експорту C4-діаграм для Cube Lookahead (PowerShell)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

Write-Host "1. Валідація workspace.dsl..." -ForegroundColor Cyan
docker run --rm -v "${Root}:/usr/local/structurizr" structurizr/structurizr validate -workspace /usr/local/structurizr/workspace.dsl

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\plantuml", "$PSScriptRoot\mermaid", "$PSScriptRoot\json", "$PSScriptRoot\png" | Out-Null

Write-Host "2. Експорт у C4-PlantUML..." -ForegroundColor Cyan
docker run --rm -v "${Root}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format plantuml/c4plantuml -output /usr/local/structurizr/diagrams/plantuml

Write-Host "3. Експорт у Mermaid..." -ForegroundColor Cyan
docker run --rm -v "${Root}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format mermaid -output /usr/local/structurizr/diagrams/mermaid

Write-Host "4. Експорт у Structurizr JSON..." -ForegroundColor Cyan
docker run --rm -v "${Root}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format json -output /usr/local/structurizr/diagrams/json

Write-Host "Готово! Для перегляду в браузері та експорту PNG із легендами виконайте:" -ForegroundColor Green
Write-Host "  docker run -it --rm -p 8080:8080 -v `"${Root}:/usr/local/structurizr`" structurizr/structurizr local"
