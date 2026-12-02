$ErrorActionPreference = 'Stop'
$project = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$source = [IO.File]::ReadAllText((Join-Path $project 'lab02\lab02_classes.puml'))
$saved = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'metrics\ck_metrics.json') -Raw | ConvertFrom-Json
$classes = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
$parents = @{}
$children = @{}
$pairs = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
$blocks = [regex]::Matches($source, '(?m)^\s*(abstract class|class|interface)\s+(\w+)[^{]*\{([\s\S]*?)^\s*\}')
foreach ($block in $blocks) {
    $name = $block.Groups[2].Value
    $methods = @($block.Groups[3].Value -split '\r?\n' | Where-Object { $_ -match '^\s*\+.*\(' })
    $classes[$name] = @{ Methods = $methods; WMC = $methods.Count }
}
function Add-Coupling([string]$a, [string]$b) {
    if ($a -ne $b -and $classes.ContainsKey($a) -and $classes.ContainsKey($b)) {
        [void]$pairs.Add((@($a, $b) | Sort-Object -CaseSensitive) -join '|')
    }
}
foreach ($name in $classes.Keys) {
    foreach ($method in $classes[$name].Methods) {
        foreach ($word in [regex]::Matches($method, '\b[A-Za-z_]\w*\b')) {
            Add-Coupling $name $word.Value
        }
    }
}
foreach ($line in ($source -split '\r?\n')) {
    $m = [regex]::Match($line, '^(\w+)\s+(?:"[^"]+"\s+)?([.<|*o\->]+)\s+(?:"[^"]+"\s+)?(\w+)(?:\s|$)')
    if (!$m.Success) { continue }
    $a = $m.Groups[1].Value; $rel = $m.Groups[2].Value; $b = $m.Groups[3].Value
    if (!$classes.ContainsKey($a) -or !$classes.ContainsKey($b)) { continue }
    if ($rel -eq '<|--' -or $rel -eq '<|..') {
        $children[$a] = @($children[$a]) + @($b) | Where-Object { $null -ne $_ }
        if ($rel -eq '<|--') { $parents[$b] = $a }
    } else { Add-Coupling $a $b }
}
foreach ($row in $saved.metrics) {
    $name = $row.name
    $depth = 0; $current = $name
    while ($parents.ContainsKey($current)) {
        $depth++; $current = $parents[$current]
        if ($depth -gt $classes.Count) { throw 'Inheritance cycle' }
    }
    $noc = if ($children.ContainsKey($name)) { @($children[$name]).Count } else { 0 }
    $neighbors = @($pairs | ForEach-Object { $p = $_ -split '\|'; if ($p -contains $name) { $p | Where-Object { $_ -ne $name } } })
    if ($classes[$name].WMC -ne $row.WMC -or $depth -ne $row.DIT -or $noc -ne $row.NOC -or $neighbors.Count -ne $row.CBO) {
        throw "CK mismatch: $name; WMC=$($classes[$name].WMC)/$($row.WMC); DIT=$depth/$($row.DIT); NOC=$noc/$($row.NOC); CBO=$($neighbors.Count)/$($row.CBO); neighbors=$($neighbors -join ',')"
    }
    if (@(Compare-Object @($neighbors | Sort-Object) @($row.neighbors | Sort-Object)).Count -ne 0) { throw "CBO neighbors mismatch: $name" }
}
if ($classes.Count -ne 20 -or $pairs.Count -ne 36) { throw 'Unexpected model size' }

# RFC: outgoing calls only, excluding returns and self-calls.
$a = [IO.File]::ReadAllText((Join-Path $project 'lab06\lab06_meal_sequence.puml'))
$b = [IO.File]::ReadAllText((Join-Path $project 'lab06\lab06_workout_sequence.puml'))
$sessionCalls = @([regex]::Matches($a, '(?m)^\s*Session\s+->>?\s+(\w+)\s*:\s*(\w+)\(') | ForEach-Object { $_.Groups[1].Value + '.' + $_.Groups[2].Value } | Sort-Object -Unique)
$workoutCalls = @([regex]::Matches($b, '(?m)^\s*Workout\s+->>?\s+(\w+)\s*:\s*(\w+)\(') | Where-Object { $_.Groups[1].Value -ne 'Workout' } | ForEach-Object { $_.Groups[1].Value + '.' + $_.Groups[2].Value } | Sort-Object -Unique)
if ($sessionCalls.Count -ne 9 -or $workoutCalls.Count -ne 1) { throw 'RFC mismatch' }

$modules = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'metrics\module_metrics.json') -Raw | ConvertFrom-Json
$diagram = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Лаб9_діаграма_модулів.puml'))
$actualEdges = @([regex]::Matches($diagram, '(?m)^Rel\((\w+),\s*(\w+),') | ForEach-Object { $_.Groups[1].Value + '|' + $_.Groups[2].Value })
$storedEdges = @($modules.edges | ForEach-Object { $_[0] + '|' + $_[1] })
if (@(Compare-Object $actualEdges $storedEdges).Count -ne 0) { throw 'Component graph mismatch' }
foreach ($row in $modules.current.rows) {
    $ca = @($modules.edges | Where-Object { $_[1] -eq $row.name }).Count
    $ce = @($modules.edges | Where-Object { $_[0] -eq $row.name }).Count
    if ($ca -ne $row.Ca -or $ce -ne $row.Ce -or [Math]::Abs($ce / ($ca + $ce) - $row.I) -gt 0.00000001) { throw 'Module metric mismatch' }
}
foreach ($edge in $modules.edges) {
    $start = $modules.current.rows | Where-Object { $_.name -eq $edge[0] }
    $target = $modules.current.rows | Where-Object { $_.name -eq $edge[1] }
    if ($start.I -lt $target.I) { throw 'SDP violation' }
    $queue = [Collections.Generic.Queue[string]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new()
    $queue.Enqueue($edge[1])
    while ($queue.Count -gt 0) {
        $node = $queue.Dequeue()
        if ($node -eq $edge[0]) { throw 'ADP violation' }
        if (!$seen.Add($node)) { continue }
        foreach ($next in $modules.edges) { if ($next[0] -eq $node) { $queue.Enqueue($next[1]) } }
    }
}

$graphs = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'metrics\behaviour_graphs.json') -Raw | ConvertFrom-Json
foreach ($graph in @($graphs.activity, $graphs.state)) {
    $stats = if ($null -ne $graph.normalized) { $graph.normalized } else { $graph.stats }
    if ($graph.nodes.Count -ne $stats.N -or $graph.edges.Count -ne $stats.E) { throw 'Graph size mismatch' }
    foreach ($edge in $graph.edges) {
        if ($edge.from -notin $graph.nodes.id -or $edge.to -notin $graph.nodes.id) { throw 'Unknown graph node' }
    }
    if ($stats.E - $stats.N + 2 * $stats.P -ne $stats.V) { throw 'V(G) mismatch' }
}
$activitySource = [IO.File]::ReadAllText((Join-Path $project 'lab04\lab04_meal_activity.puml'))
$decisionCount = [regex]::Matches($activitySource, '(?m)^\s*(if\s*\(|repeat while\s*\()').Count
if ($decisionCount -ne 9) { throw 'Activity decision count mismatch' }
$expectedActions = 1..34 | ForEach-Object { 'A' + $_.ToString('00') }
$actualActions = @([regex]::Matches($activitySource, '(?m)^\s*:([A-Z]\d\d)\b') | ForEach-Object { $_.Groups[1].Value })
if (@(Compare-Object $expectedActions $actualActions).Count -ne 0) { throw 'Activity action set mismatch' }

[PSCustomObject]@{ CKTypes = $classes.Count; CouplingPairs = $pairs.Count; WMC = ($saved.metrics | Measure-Object WMC -Sum).Sum; RFCSession = 17; RFCWorkout = 9; ModuleEdges = $modules.edges.Count; ADP = 'PASS'; SDP = 'PASS'; ActivityV = $graphs.activity.normalized.V; StateV = $graphs.state.stats.V } | ConvertTo-Json -Compress
