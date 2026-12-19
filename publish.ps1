$repo = "linplatform/python"

$allowedVersions = @("3.12", "3.13", "3.14", "3.15")
$defaultVersion = "3.14"

# Etiqueta de la imagen base oficial por version (S3: las cuatro usan <version>-slim).
$baseTags = @{
    "3.12" = "3.12-slim"
    "3.13" = "3.13-slim"
    "3.14" = "3.14-slim"
    "3.15" = "3.15-slim"
}

Write-Host "Versiones disponibles de Python: $($allowedVersions -join ', ')"
$pythonVersion = Read-Host "Ingrese la version de Python para esta imagen (Enter para $defaultVersion)"

if ([string]::IsNullOrWhiteSpace($pythonVersion)) {
    $pythonVersion = $defaultVersion
}

if ($allowedVersions -notcontains $pythonVersion) {
    Write-Host "Version no valida: $pythonVersion" -ForegroundColor Red
    Write-Host "Use una de estas opciones: $($allowedVersions -join ', ')" -ForegroundColor Yellow
    Read-Host "Proceso cancelado. Presione Enter para salir"
    exit 1
}

$imageTag = $pythonVersion
$baseTag = $baseTags[$pythonVersion]

Write-Host "Iniciando build de la imagen con Python $pythonVersion"
Write-Host "Tag resultante: ${repo}:${imageTag}"

$doPushStr = Read-Host "Desea subir la imagen a Docker Hub? (S/n)"
$doPush = $false
if ($doPushStr -eq "s") {
    $doPush = $true
}

docker build --build-arg "PYTHON_VERSION=$pythonVersion" --build-arg "BASE_TAG=$baseTag" -t "${repo}:${imageTag}" .

if ($LASTEXITCODE -ne 0) {
    Write-Host "El build fallo." -ForegroundColor Red
    Read-Host "Proceso terminado. Presione Enter para salir"
    exit $LASTEXITCODE
}

if ($doPush) {
    docker push "${repo}:${imageTag}"

    if ($LASTEXITCODE -ne 0) {
        Write-Host "El push del tag ${repo}:${imageTag} fallo." -ForegroundColor Red
        Read-Host "Proceso terminado. Presione Enter para salir"
        exit $LASTEXITCODE
    }

    if ($pythonVersion -eq $defaultVersion) {
        docker tag "${repo}:${imageTag}" "${repo}:latest"
        docker push "${repo}:latest"

        if ($LASTEXITCODE -ne 0) {
            Write-Host "El push del tag ${repo}:latest fallo." -ForegroundColor Red
            Read-Host "Proceso terminado. Presione Enter para salir"
            exit $LASTEXITCODE
        }

        Write-Host "Imagen subida como ${repo}:${imageTag} y ${repo}:latest"
    }
    else {
        Write-Host "Imagen subida como ${repo}:${imageTag}"
        Write-Host "No se actualizo ${repo}:latest porque la version por defecto es $defaultVersion"
    }
}
else {
    Write-Host "Build completado localmente. No se realizo el push."
}

Read-Host "Proceso completado. Presione Enter para salir"
