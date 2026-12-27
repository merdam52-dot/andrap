@echo off
setlocal DisableDelayedExpansion
title PRESA
set "PRESA_LAUNCHER=%~f0"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $s=[IO.File]::ReadAllText($env:PRESA_LAUNCHER); $m='# PRESA'+'_POWERSHELL'; Invoke-Expression ($s.Substring($s.LastIndexOf($m)+$m.Length)) } catch { Write-Host ''; Write-Host ('Nao foi possivel abrir o jogo: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 (
  echo.
  echo Pressione qualquer tecla para fechar.
  pause >nul
)
exit /b
# PRESA_POWERSHELL
$ErrorActionPreference = 'Stop'

$base = [IO.Path]::GetDirectoryName($env:PRESA_LAUNCHER)
$web = [IO.Path]::Combine($base, 'web')
if (-not [IO.File]::Exists([IO.Path]::Combine($web, 'index.html'))) {
    if ([IO.File]::Exists([IO.Path]::Combine($base, 'index.html'))) {
        $web = $base
    } else {
        throw 'Arquivos do jogo nao encontrados. Clique com o botao direito no ZIP, escolha Extrair Tudo e abra JOGAR.bat dentro da pasta extraida.'
    }
}

# Somente os arquivos desta pasta sao disponibilizados ao navegador.
$arquivos = @{}
$tipos = @{
    '.html' = 'text/html; charset=utf-8'
    '.js' = 'application/javascript; charset=utf-8'
    '.wasm' = 'application/wasm'
    '.pck' = 'application/octet-stream'
    '.png' = 'image/png'
    '.ico' = 'image/x-icon'
    '.svg' = 'image/svg+xml'
    '.json' = 'application/json'
}
foreach ($f in [IO.Directory]::GetFiles($web)) {
    $arquivos[[IO.Path]::GetFileName($f)] = $f
}

$listener = $null
$porta = 0
# Tenta manter a mesma porta para preservar o progresso salvo no navegador.
$preferidas = @(18765, 18766, 18767, 28765, 38765, 47653, 0)
foreach ($p in $preferidas) {
    $tentativa = New-Object System.Net.Sockets.TcpListener([Net.IPAddress]::Loopback, [int]$p)
    try {
        $tentativa.ExclusiveAddressUse = $true
        $tentativa.Start()
        $listener = $tentativa
        $porta = ([Net.IPEndPoint]$listener.LocalEndpoint).Port
        break
    } catch {
        try { $tentativa.Stop() } catch {}
        if ($p -ne 0) {
            try {
                $req = [Net.WebRequest]::Create("http://127.0.0.1:$p/__presa__")
                $req.Proxy = $null
                $req.Timeout = 500
                $resp = $req.GetResponse()
                $reader = New-Object IO.StreamReader($resp.GetResponseStream())
                $id = $reader.ReadToEnd()
                $reader.Close()
                $resp.Close()
                if ($id -eq ('PRESA|' + $web)) {
                    Start-Process "http://127.0.0.1:$p/"
                    exit 0
                }
            } catch {}
        }
    }
}
if ($null -eq $listener) {
    throw 'O Windows nao liberou nenhuma porta local para o jogo.'
}

$url = "http://127.0.0.1:$porta/"
$clientes = New-Object System.Collections.ArrayList

function Enviar-Resposta($cliente, [string]$status, [string]$tipo, [long]$tamanho, [byte[]]$dados, [string]$caminho, [bool]$somenteCabecalho) {
    $cab = "HTTP/1.1 $status`r`nContent-Type: $tipo`r`nContent-Length: $tamanho`r`nCache-Control: no-cache`r`nX-Content-Type-Options: nosniff`r`nConnection: close`r`n`r`n"
    $bytes = [Text.Encoding]::ASCII.GetBytes($cab)
    $cliente.Stream.Write($bytes, 0, $bytes.Length)
    if ($somenteCabecalho) { return }
    if ($caminho) {
        $fs = [IO.File]::OpenRead($caminho)
        try {
            $buffer = New-Object byte[] 65536
            while (($n = $fs.Read($buffer, 0, $buffer.Length)) -gt 0) {
                $cliente.Stream.Write($buffer, 0, $n)
            }
        } finally {
            $fs.Dispose()
        }
    } elseif ($null -ne $dados -and $dados.Length -gt 0) {
        $cliente.Stream.Write($dados, 0, $dados.Length)
    }
}

try {
    Write-Host ''
    Write-Host 'PRESA esta aberto no navegador.' -ForegroundColor Green
    Write-Host "Se o navegador nao abrir, acesse: $url"
    Write-Host 'Mantenha esta janela aberta enquanto joga. Feche-a quando terminar.'
    Write-Host ''
    if ($env:PRESA_SEM_NAVEGADOR -ne '1') {
        try { Start-Process $url } catch {
            Write-Host "Abra este endereco no navegador: $url"
        }
    }

    while ($true) {
        while ($listener.Pending()) {
            $tcp = $listener.AcceptTcpClient()
            $tcp.SendTimeout = 15000
            $tcp.NoDelay = $true
            [void]$clientes.Add(@{
                Tcp = $tcp
                Stream = $tcp.GetStream()
                Texto = ''
                Inicio = [DateTime]::UtcNow
            })
        }

        $trabalhou = $false
        for ($i = $clientes.Count - 1; $i -ge 0; $i--) {
            $c = $clientes[$i]
            $fechar = $false
            try {
                if ($c.Stream.DataAvailable) {
                    $trabalhou = $true
                    $buf = New-Object byte[] 8192
                    $n = $c.Stream.Read($buf, 0, $buf.Length)
                    if ($n -le 0) {
                        $fechar = $true
                    } else {
                        $c.Texto += [Text.Encoding]::ASCII.GetString($buf, 0, $n)
                    }
                } elseif ($c.Tcp.Client.Poll(0, [Net.Sockets.SelectMode]::SelectRead) -and $c.Tcp.Available -eq 0) {
                    $fechar = $true
                }

                if (-not $fechar -and $c.Texto.Contains("`r`n`r`n")) {
                    $linhas = $c.Texto -split "`r`n"
                    $pedido = $linhas[0] -split ' '
                    $metodo = $pedido[0]
                    $alvo = ''
                    if ($pedido.Length -ge 2) { $alvo = $pedido[1] }
                    $alvo = ($alvo -split '\?', 2)[0]
                    $hostOk = $false
                    foreach ($l in $linhas) {
                        if ($l -match '^Host:\s*(.+?)\s*$') {
                            $h = $Matches[1].ToLowerInvariant()
                            if ($h -eq "127.0.0.1:$porta" -or $h -eq "localhost:$porta") { $hostOk = $true }
                        }
                    }
                    $head = ($metodo -eq 'HEAD')
                    if (-not $hostOk) {
                        Enviar-Resposta $c '403 Forbidden' 'text/plain' 0 $null '' $head
                    } elseif ($metodo -ne 'GET' -and -not $head) {
                        Enviar-Resposta $c '405 Method Not Allowed' 'text/plain' 0 $null '' $false
                    } elseif ($alvo -eq '/__presa__') {
                        $dados = [Text.Encoding]::UTF8.GetBytes('PRESA|' + $web)
                        Enviar-Resposta $c '200 OK' 'text/plain; charset=utf-8' $dados.Length $dados '' $head
                    } else {
                        $nome = [Uri]::UnescapeDataString($alvo.TrimStart('/'))
                        if ($nome -eq '') { $nome = 'index.html' }
                        if ($arquivos.ContainsKey($nome)) {
                            $caminho = [string]$arquivos[$nome]
                            $ext = [IO.Path]::GetExtension($caminho).ToLowerInvariant()
                            $tipo = 'application/octet-stream'
                            if ($tipos.ContainsKey($ext)) { $tipo = $tipos[$ext] }
                            $tamanho = (New-Object IO.FileInfo($caminho)).Length
                            Enviar-Resposta $c '200 OK' $tipo $tamanho $null $caminho $head
                        } else {
                            Enviar-Resposta $c '404 Not Found' 'text/plain' 0 $null '' $head
                        }
                    }
                    $fechar = $true
                }
                if (([DateTime]::UtcNow - $c.Inicio).TotalSeconds -gt 15) { $fechar = $true }
            } catch {
                $fechar = $true
            }
            if ($fechar) {
                try { $c.Tcp.Close() } catch {}
                $clientes.RemoveAt($i)
            }
        }
        if (-not $trabalhou) { Start-Sleep -Milliseconds 10 }
    }
} finally {
    foreach ($c in $clientes) {
        try { $c.Tcp.Close() } catch {}
    }
    $listener.Stop()
}
