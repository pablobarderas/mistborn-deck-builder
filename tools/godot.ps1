[CmdletBinding()]
param(
    [ValidateSet('run', 'editor', 'import', 'test', 'preview', 'network', 'test-network', 'preview-network', 'board', 'preview-board', 'preview-local', 'test-catalog', 'test-initial-content', 'test-initial-play', 'test-local-competitive', 'test-integrated-combat', 'test-integrated-survive', 'test-integrated-hide', 'test-integrated-asesinar', 'test-integrated-lanzamonedas', 'test-integrated-informador', 'test-integrated-infiltrarse', 'test-integrated-trifulca', 'test-integrated-rebelde', 'test-integrated-mataneblinos', 'test-missions', 'test-perseguir', 'test-state', 'test-engine', 'test-setup', 'test-cycle', 'test-cleanup', 'test-sequence', 'test-deferred', 'test-set-aside', 'test-finalization', 'test-integrated-trial', 'test-funding', 'test-training', 'test-start', 'test-mission-advance', 'test-permanents', 'test-m8', 'test-m1', 'test-m2', 'test-integrated-missions', 'test-infiltrarse', 'test-sobrevivir', 'test-soldado', 'test-brazo-peltre', 'test-rebelde', 'test-atium-play', 'test-soldado-brazo', 'test-brazo-esconderse', 'test-nube-cobre', 'test-esconderse', 'test-lanzamonedas', 'test-asesinar', 'test-perseguir-play', 'build-runtime-catalog', 'test-runtime-catalog', 'test-runtime-authoring')]
    [string]$Action = 'run',
    [string]$GodotPath = $env:GODOT_BIN
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$expectedVersion = (Get-Content -Raw -LiteralPath (Join-Path $projectRoot '.godot-version')).Trim()

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $portableEngine = Join-Path $projectRoot ".tools/godot/Godot_v$expectedVersion-stable_win64_console.exe"
    if (Test-Path -LiteralPath $portableEngine) {
        $GodotPath = $portableEngine
    } else {
        foreach ($engineName in @('godot', 'godot4')) {
            $engineCommand = Get-Command $engineName -CommandType Application -ErrorAction SilentlyContinue
            if ($null -ne $engineCommand) {
                $GodotPath = $engineCommand.Source
                break
            }
        }
    }
}
if ([string]::IsNullOrWhiteSpace($GodotPath) -or -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw "No se encuentra Godot $expectedVersion. Usa -GodotPath o GODOT_BIN. Consulta docs/desarrollo-local.md."
}
$GodotPath = (Resolve-Path -LiteralPath $GodotPath).Path
$engineVersion = (& $GodotPath --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or -not $engineVersion.StartsWith("$expectedVersion.stable.")) {
    throw "Version de Godot incompatible: '$engineVersion'. Se requiere $expectedVersion estable."
}
$logRoot = Join-Path $projectRoot 'tmp/godot'
New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
$temporaryIgnore = Join-Path $projectRoot 'tmp/.gdignore'
if (-not (Test-Path -LiteralPath $temporaryIgnore)) {
    [System.IO.File]::WriteAllText($temporaryIgnore, '')
}

function Invoke-ProjectGodot {
    param([string[]]$EngineArguments, [string]$LogName)
    # Windows PowerShell convierte stderr nativo en ErrorRecord incluso en casos
    # negativos esperados. El fallo real se decide por código y marcas de prueba.
    $previousErrorPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $engineOutput = & $GodotPath --path $projectRoot --log-file (Join-Path $logRoot "$LogName.log") @EngineArguments 2>&1
        $engineCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousErrorPreference
    }
    $engineOutput | ForEach-Object { Write-Host $_ }
    $engineText = ($engineOutput | ForEach-Object { [string]$_ }) -join "`n"
    if ($engineCode -ne 0) {
        throw "Godot fallo en '$LogName' con codigo $engineCode."
    }
    if ($engineText -match '(?m)^SCRIPT ERROR:') {
        throw "Godot contiene errores de script en '$LogName', aunque su proceso haya devuelto codigo 0."
    }
    if ($LogName -in @('import', 'test-initial-content', 'test-initial-play', 'test-local-competitive', 'test-integrated-combat', 'test-integrated-survive', 'test-integrated-hide', 'test-integrated-asesinar', 'test-integrated-lanzamonedas', 'test-integrated-informador', 'test-integrated-infiltrarse', 'test-integrated-trifulca', 'test-integrated-rebelde', 'test-integrated-mataneblinos', 'test-state', 'test-engine', 'test-setup', 'test-cycle', 'test-cleanup', 'test-sequence', 'test-deferred', 'test-set-aside', 'test-finalization', 'test-integrated-trial', 'test-funding', 'test-training', 'test-start', 'test-mission-advance', 'test-permanents', 'test-m8', 'test-m1', 'test-m2', 'test-integrated-missions', 'test-infiltrarse', 'test-sobrevivir', 'test-soldado', 'test-brazo-peltre', 'test-rebelde', 'test-atium-play', 'test-soldado-brazo', 'test-brazo-esconderse', 'test-nube-cobre', 'test-esconderse', 'test-lanzamonedas', 'test-asesinar', 'test-perseguir-play', 'build-runtime-catalog', 'test-runtime-catalog', 'test-runtime-authoring') -and ($engineText -match '(?m)^(SCRIPT ERROR|ERROR):')) {
        throw "La accion $LogName contiene errores. Revisa tmp/godot/$LogName.log."
    }
    foreach ($marker in @{ 'build-runtime-catalog' = 'P08_RUNTIME_BUILD_OK'; 'test-runtime-catalog' = 'P08_RUNTIME_CATALOG_OK'; 'test-runtime-authoring' = 'P08_RUNTIME_AUTHORING_OK' }.GetEnumerator()) {
        if ($LogName -eq $marker.Key -and $engineText -notmatch $marker.Value) { throw 'El ensayo de catalogo no alcanzo su marca final.' }
    }
    if ($LogName -eq 'test' -and $engineText -notmatch 'P03_STARTUP_OK') {
        throw 'Las pruebas no alcanzaron su marca de finalizacion.'
    }
    if ($LogName -eq 'preview' -and $engineText -notmatch 'P03_PREVIEW_OK') {
        throw 'No se genero la previsualizacion.'
    }
    if ($LogName -eq 'test-network' -and $engineText -notmatch 'P04_NETWORK_OK') {
        throw 'La prueba de red no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'preview-network' -and $engineText -notmatch 'P04_PREVIEW_OK') {
        throw 'No se completo la captura de conexion.'
    }
    if ($LogName -eq 'preview-board' -and $engineText -notmatch 'P05_BOARD_OK') {
        throw 'No se completo la verificacion y captura del tablero.'
    }
    if ($LogName -eq 'preview-local' -and $engineText -notmatch 'E2_LOCAL_SCREEN_OK') {
        throw 'No se completo el recorrido visual de la partida local.'
    }
    if ($LogName -eq 'test-catalog' -and $engineText -notmatch 'P06_CATALOG_OK') {
        throw 'No se completo la verificacion del contrato de catalogo.'
    }
    if ($LogName -eq 'test-initial-content' -and $engineText -notmatch 'P08_INITIAL_CONTENT_CATALOG_OK') {
        throw 'No se completo la verificacion del contenido inicial.'
    }
    if ($LogName -eq 'test-initial-play' -and $engineText -notmatch 'P08_INITIAL_COMPETITIVE_PLAY_OK') {
        throw 'No se completo la verificacion del ensayo competitivo inicial.'
    }
    if ($LogName -eq 'test-local-competitive' -and $engineText -notmatch 'P08_LOCAL_COMPETITIVE_PLAY_OK') {
        throw 'No se completo la partida competitiva local.'
    }
    if ($LogName -eq 'test-integrated-trifulca' -and $engineText -notmatch 'E3_INTEGRATED_TRIFULCA_OK') { throw 'Trifulca integrada no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-rebelde' -and $engineText -notmatch 'E3_INTEGRATED_REBELDE_OK') { throw 'Rebelde integrada no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-mataneblinos' -and $engineText -notmatch 'E3_INTEGRATED_MATANEBLINOS_OK') { throw 'Mataneblinos integrada no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-infiltrarse' -and $engineText -notmatch 'E3_INTEGRATED_INFILTRARSE_OK') { throw 'Infiltrarse integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-informador' -and $engineText -notmatch 'E3_INTEGRATED_INFORMADOR_OK') { throw 'Informador integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-lanzamonedas' -and $engineText -notmatch 'E3_INTEGRATED_LANZAMONEDAS_OK') { throw 'Lanzamonedas integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-asesinar' -and $engineText -notmatch 'E3_INTEGRATED_ASESINAR_OK') { throw 'Asesinar integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-hide' -and $engineText -notmatch 'E3_INTEGRATED_HIDE_OK') { throw 'Esconderse integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-survive' -and $engineText -notmatch 'E3_INTEGRATED_SURVIVE_OK') { throw 'Sobrevivir integrado no alcanzo su marca final.' }
    if ($LogName -eq 'test-integrated-combat' -and $engineText -notmatch 'E3_INTEGRATED_COMBAT_OK') {
        throw 'No se completo el corte integrado de combate.'
    }
    if ($LogName -eq 'test-missions' -and $engineText -notmatch 'P08_MISSION_CATALOG_OK') {
        throw 'No se completo la verificacion del catalogo de misiones.'
    }
    if ($LogName -eq 'test-perseguir' -and $engineText -notmatch 'P08_PERSEGUIR_CATALOG_OK') {
        throw 'No se completo la verificacion de Perseguir.'
    }
    if ($LogName -eq 'test-engine' -and $engineText -notmatch 'P07_ENGINE_OK') {
        throw 'No se completo la verificacion de acciones y privacidad.'
    }
    if ($LogName -eq 'test-state' -and $engineText -notmatch 'P07_STATE_OK') {
        throw 'No se completo la verificacion del estado de partida.'
    }
    if ($LogName -eq 'test-setup' -and $engineText -notmatch 'P08_SETUP_OK') {
        throw 'No se completo la verificacion de preparacion.'
    }
    if ($LogName -eq 'test-cycle' -and $engineText -notmatch 'P08_CYCLE_OK') {
        throw 'No se completo la verificacion del ciclo personal de cartas.'
    }
    if ($LogName -eq 'test-integrated-trial' -and $engineText -notmatch 'E3_INTEGRATED_OK') {
        throw "La prueba integrada no confirmó el resultado. Consulta los logs en $logRoot."
    }
    if ($LogName -eq 'test-finalization' -and $engineText -notmatch 'E3_FINALIZATION_OK') {
        throw 'El ensayo de finalizacion no alcanzo su marca final.'
    }
    if ($LogName -eq 'test-deferred' -and $engineText -notmatch 'E3_DEFERRED_OK') {
        throw "La prueba de reacciones diferidas no dio la marca de cierre."
    }
    if ($LogName -eq 'test-set-aside' -and $engineText -notmatch 'E3_SET_ASIDE_OK') {
        throw 'No se completo el ensayo de apartar y devolver.'
    }
    if ($LogName -eq 'test-sequence' -and $engineText -notmatch 'P08_SEQUENCE_OK') {
        throw 'La prueba de secuencias no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-funding' -and $engineText -notmatch 'P08_FUNDING_OK') {
        throw 'La prueba de Funding no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-training' -and $engineText -notmatch 'P08_TRAINING_OK') {
        throw 'La prueba de entrenamiento no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-mission-advance' -and $engineText -notmatch 'P08_MISSION_ADVANCE_OK') {
        throw 'La prueba de avance de misiones no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-lanzamonedas' -and $engineText -notmatch 'E3_LANZAMONEDAS_OK') { throw 'Lanzamonedas no alcanzo su marca final.' }
    if ($LogName -eq 'test-asesinar' -and $engineText -notmatch 'E3_ASESINAR_OK') { throw 'Asesinar no alcanzo su marca final.' }
    if ($LogName -eq 'test-esconderse' -and $engineText -notmatch 'E3_ESCONDERSE_OK') { throw 'Esconderse no alcanzo su marca final.' }
    if ($LogName -eq 'test-nube-cobre' -and $engineText -notmatch 'E3_NUBE_COBRE_OK') { throw 'Nube de cobre no alcanzo su marca final.' }
    if ($LogName -eq 'test-brazo-esconderse' -and $engineText -notmatch 'E3_BRAZO_ESCONDERSE_OK') { throw 'El ensayo combinado no alcanzo su marca final.' }
    if ($LogName -eq 'test-soldado-brazo' -and $engineText -notmatch 'E3_SOLDADO_BRAZO_OK') { throw 'Soldado y Brazo no alcanzaron su marca final.' }
    if ($LogName -eq 'test-brazo-peltre' -and $engineText -notmatch 'E3_BRAZO_PELTRE_OK') { throw 'Brazo de peltre no alcanzo su marca final.' }
    if ($LogName -eq 'test-rebelde' -and $engineText -notmatch 'E3_REBELDE_OK') { throw 'Rebelde no alcanzo su marca final.' }
    if ($LogName -eq 'test-atium-play' -and $engineText -notmatch 'E3_ATIUM_PLAY_OK') { throw 'Atium no alcanzo su marca final.' }
    if ($LogName -eq 'test-soldado' -and $engineText -notmatch 'E3_SOLDADO_OK') { throw 'Soldado no alcanzo su marca final.' }
    if ($LogName -eq 'test-sobrevivir' -and $engineText -notmatch 'E3_SOBREVIVIR_OK') { throw 'Sobrevivir no alcanzo su marca final.' }
    if ($LogName -eq 'test-infiltrarse' -and $engineText -notmatch 'E3_INFILTRARSE_OK') { throw 'Infiltrarse no alcanzo su marca final.' }
    if ($LogName -eq 'test-perseguir-play' -and $engineText -notmatch 'P08_PERSEGUIR_PLAY_OK') {
        throw 'No se completo la verificacion de juego de Perseguir.'
    }
    if ($LogName -eq 'test-integrated-missions' -and $engineText -notmatch 'P08_INTEGRATED_MISSIONS_OK') {
        throw 'La suite integrada no confirmo P08_INTEGRATED_MISSIONS_OK.'
    }
    if ($LogName -eq 'test-m2' -and $engineText -notmatch 'P08_M2_OK') {
        throw 'La suite M2 no confirmo P08_M2_OK.'
    }
    if ($LogName -eq 'test-m1' -and $engineText -notmatch 'P08_M1_OK') {
        throw 'La suite M1 no confirmo P08_M1_OK.'
    }
    if ($LogName -eq 'test-m8' -and $engineText -notmatch 'P08_M8_OK') {
        throw 'No se completo la verificacion M8.'
    }
    if ($LogName -eq 'test-permanents' -and $engineText -notmatch 'P08_PERMANENTS_OK') {
        throw 'La prueba de permanentes no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-start' -and $engineText -notmatch 'P08_START_OK') {
        throw 'La prueba de inicio competitivo no alcanzo su marca de finalizacion.'
    }
    if ($LogName -eq 'test-cleanup' -and $engineText -notmatch 'P08_CLEANUP_OK') {
        throw 'No se completo la verificacion del cierre de limpieza.'
    }
}

if ($Action -in @('run', 'import', 'test', 'preview', 'network', 'test-network', 'preview-network', 'board', 'preview-board', 'test-catalog', 'test-initial-content', 'test-initial-play', 'test-local-competitive', 'test-integrated-combat', 'test-integrated-survive', 'test-integrated-hide', 'test-integrated-asesinar', 'test-integrated-lanzamonedas', 'test-integrated-informador', 'test-integrated-infiltrarse', 'test-integrated-trifulca', 'test-integrated-rebelde', 'test-integrated-mataneblinos', 'test-missions', 'test-perseguir', 'test-state', 'test-engine', 'test-setup', 'test-cycle', 'test-cleanup', 'test-sequence', 'test-deferred', 'test-set-aside', 'test-finalization', 'test-integrated-trial', 'test-funding', 'test-training', 'test-start', 'test-mission-advance', 'test-permanents', 'test-m8', 'test-m1', 'test-m2', 'test-integrated-missions', 'test-infiltrarse', 'test-sobrevivir', 'test-soldado', 'test-brazo-peltre', 'test-rebelde', 'test-atium-play', 'test-soldado-brazo', 'test-brazo-esconderse', 'test-nube-cobre', 'test-esconderse', 'test-lanzamonedas', 'test-asesinar', 'test-perseguir-play', 'build-runtime-catalog', 'test-runtime-catalog', 'test-runtime-authoring')) {
    Invoke-ProjectGodot -EngineArguments @('--headless', '--editor', '--import') -LogName 'import'
}
switch ($Action) {
    'build-runtime-catalog' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tools/build_runtime_catalog.gd') -LogName 'build-runtime-catalog' }
    'test-runtime-catalog' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/runtime_catalog_test.gd') -LogName 'test-runtime-catalog' }
    'test-runtime-authoring' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/runtime_catalog_authoring_test.gd') -LogName 'test-runtime-authoring' }
    'run' { Invoke-ProjectGodot -EngineArguments @() -LogName 'run' }
    'editor' { Invoke-ProjectGodot -EngineArguments @('--editor') -LogName 'editor' }
    'test' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/startup_test.gd') -LogName 'test' }
    'preview' { Invoke-ProjectGodot -EngineArguments @('--audio-driver', 'Dummy', '--script', 'res://tests/capture_startup.gd') -LogName 'preview' }
    'network' { Invoke-ProjectGodot -EngineArguments @('res://scenes/ConnectionScreen.tscn') -LogName 'network' }
    'test-network' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/network_test.gd') -LogName 'test-network' }
    'preview-network' { Invoke-ProjectGodot -EngineArguments @('--audio-driver', 'Dummy', '--script', 'res://tests/capture_connection.gd') -LogName 'preview-network' }
    'board' { Invoke-ProjectGodot -EngineArguments @('res://scenes/BoardPreview.tscn') -LogName 'board' }
    'preview-board' { Invoke-ProjectGodot -EngineArguments @('--audio-driver', 'Dummy', '--script', 'res://tests/board_preview_test.gd') -LogName 'preview-board' }
    'preview-local' { Invoke-ProjectGodot -EngineArguments @('--audio-driver', 'Dummy', '--script', 'res://tests/e2_local_screen_test.gd') -LogName 'preview-local' }
    'test-engine' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/game_engine_test.gd') -LogName 'test-engine' }
    'test-state' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/game_state_test.gd') -LogName 'test-state' }
    'test-setup' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/game_setup_test.gd') -LogName 'test-setup' }
    'test-cycle' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/card_cycle_test.gd') -LogName 'test-cycle' }
    'test-integrated-trial' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_trial_test.gd') -LogName 'test-integrated-trial' }
    'test-finalization' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/finalization_test.gd') -LogName 'test-finalization' }
    'test-deferred' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/deferred_reaction_test.gd') -LogName 'test-deferred' }
    'test-sequence' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/sequence_test.gd') -LogName 'test-sequence' }
    'test-set-aside' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/set_aside_test.gd') -LogName 'test-set-aside' }
    'test-funding' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/funding_play_test.gd') -LogName 'test-funding' }
    'test-training' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/training_advance_test.gd') -LogName 'test-training' }
    'test-start' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/competitive_start_test.gd') -LogName 'test-start' }
    'test-cleanup' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/turn_cleanup_test.gd') -LogName 'test-cleanup' }
    'test-mission-advance' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/mission_advance_test.gd') -LogName 'test-mission-advance' }
    'test-lanzamonedas' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/lanzamonedas_test.gd') -LogName 'test-lanzamonedas' }
    'test-asesinar' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/asesinar_test.gd') -LogName 'test-asesinar' }
    'test-esconderse' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/esconderse_test.gd') -LogName 'test-esconderse' }
    'test-nube-cobre' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/nube_cobre_test.gd') -LogName 'test-nube-cobre' }
    'test-brazo-esconderse' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/brazo_esconderse_test.gd') -LogName 'test-brazo-esconderse' }
    'test-soldado-brazo' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/soldado_brazo_test.gd') -LogName 'test-soldado-brazo' }
    'test-brazo-peltre' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/brazo_peltre_test.gd') -LogName 'test-brazo-peltre' }
    'test-rebelde' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/rebelde_play_test.gd') -LogName 'test-rebelde' }
    'test-atium-play' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/atium_play_test.gd') -LogName 'test-atium-play' }
    'test-soldado' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/soldado_test.gd') -LogName 'test-soldado' }
    'test-sobrevivir' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/sobrevivir_test.gd') -LogName 'test-sobrevivir' }
    'test-infiltrarse' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/infiltrarse_test.gd') -LogName 'test-infiltrarse' }
    'test-perseguir-play' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/perseguir_play_test.gd') -LogName 'test-perseguir-play' }
    'test-integrated-missions' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_missions_test.gd') -LogName 'test-integrated-missions' }
    'test-m2' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/m2_test.gd') -LogName 'test-m2' }
    'test-m1' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/m1_test.gd') -LogName 'test-m1' }
    'test-m8' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/m8_test.gd') -LogName 'test-m8' }
    'test-permanents' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/permanents_test.gd') -LogName 'test-permanents' }
    'test-missions' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/mission_catalog_test.gd') -LogName 'test-missions' }
    'test-perseguir' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/perseguir_catalog_test.gd') -LogName 'test-perseguir' }
    'test-catalog' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/catalog_test.gd') -LogName 'test-catalog' }
    'test-initial-content' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/initial_content_catalog_test.gd') -LogName 'test-initial-content' }
    'test-initial-play' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/initial_competitive_play_test.gd') -LogName 'test-initial-play' }
    'test-local-competitive' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/local_competitive_play_test.gd') -LogName 'test-local-competitive' }
    'test-integrated-trifulca' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_trifulca_test.gd') -LogName 'test-integrated-trifulca' }
    'test-integrated-rebelde' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_rebelde_test.gd') -LogName 'test-integrated-rebelde' }
    'test-integrated-mataneblinos' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_mataneblinos_test.gd') -LogName 'test-integrated-mataneblinos' }
    'test-integrated-infiltrarse' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_infiltrarse_test.gd') -LogName 'test-integrated-infiltrarse' }
    'test-integrated-informador' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_informador_test.gd') -LogName 'test-integrated-informador' }
    'test-integrated-lanzamonedas' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_lanzamonedas_test.gd') -LogName 'test-integrated-lanzamonedas' }
    'test-integrated-asesinar' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_asesinar_test.gd') -LogName 'test-integrated-asesinar' }
    'test-integrated-hide' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_hide_test.gd') -LogName 'test-integrated-hide' }
    'test-integrated-survive' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_survive_test.gd') -LogName 'test-integrated-survive' }
    'test-integrated-combat' { Invoke-ProjectGodot -EngineArguments @('--headless', '--script', 'res://tests/integrated_combat_test.gd') -LogName 'test-integrated-combat' }
}
