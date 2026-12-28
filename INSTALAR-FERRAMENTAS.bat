@echo off
setlocal DisableDelayedExpansion
title PRESA - Instalar ComfyUI e Blender
set "PRESA_INSTALADOR=%~f0"
set "PRESA_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PRESA_PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
"%PRESA_PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $s=[IO.File]::ReadAllText($env:PRESA_INSTALADOR); $m='# PRESA_INSTALADOR'+'_POWERSHELL'; $i=$s.LastIndexOf($m); if ($i -lt 0) { throw 'Arquivo instalador incompleto.' }; Invoke-Expression ($s.Substring($i+$m.Length)) } catch { Write-Host ''; Write-Host ('Erro: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
set "PRESA_RESULTADO=%errorlevel%"
echo.
echo Pressione qualquer tecla para fechar esta janela.
pause >nul
exit /b %PRESA_RESULTADO%
# PRESA_INSTALADOR_POWERSHELL
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$script:Log = $null

function Juntar([string]$base, [string]$filho) {
    $filho = $filho.Replace('\', [string][IO.Path]::DirectorySeparatorChar)
    return [IO.Path]::Combine($base, $filho)
}

function Existe-Arquivo([string]$caminho) {
    return [IO.File]::Exists($caminho)
}

function Existe-Pasta([string]$caminho) {
    return [IO.Directory]::Exists($caminho)
}

function Criar-Pasta([string]$caminho) {
    [void][IO.Directory]::CreateDirectory($caminho)
}

function Mensagem([string]$texto, [string]$cor = 'Gray') {
    Write-Host $texto -ForegroundColor $cor
    if ($script:Log) {
        try {
            [IO.File]::AppendAllText($script:Log, ('[{0}] {1}{2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $texto, [Environment]::NewLine), (New-Object Text.UTF8Encoding($false)))
        } catch {}
    }
}

function Formatar-GB([long]$bytes) {
    return (($bytes / 1000000000.0).ToString('0.00', [Globalization.CultureInfo]::GetCultureInfo('pt-BR')) + ' GB')
}

function Perguntar([string]$texto) {
    $r = Read-Host $texto
    if ($null -eq $r) { throw 'A entrada foi encerrada. Execute o instalador novamente para continuar.' }
    return ([string]$r).Trim()
}

function Confirmar([string]$texto, [bool]$padrao) {
    $opcoes = '[s/N]'
    if ($padrao) { $opcoes = '[S/n]' }
    while ($true) {
        $r = (Perguntar "$texto $opcoes").ToLowerInvariant()
        if ($r -eq '') { return $padrao }
        if ($r -eq 's' -or $r -eq 'sim') { return $true }
        if ($r -eq 'n' -or $r -eq 'nao' -or $r -eq 'não') { return $false }
        Mensagem 'Digite S para sim ou N para não.' 'Yellow'
    }
}

function Obter-Sistema {
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    $arch = [string]$env:PROCESSOR_ARCHITECTURE
    if ($env:PROCESSOR_ARCHITEW6432) { $arch = [string]$env:PROCESSOR_ARCHITEW6432 }
    try {
        $nativa = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -ErrorAction Stop).PROCESSOR_ARCHITECTURE
        if ($nativa) { $arch = [string]$nativa }
    } catch {}
    if (-not [Environment]::Is64BitOperatingSystem -or $arch -notin @('AMD64', 'ARM64')) {
        throw 'Este instalador requer Windows de 64 bits.'
    }
    if ([int]$os.BuildNumber -lt 10240) {
        throw 'Este instalador requer Windows 10 ou Windows 11.'
    }
    return [pscustomobject]@{ Arquitetura = $arch.ToUpperInvariant(); Build = [int]$os.BuildNumber }
}

function Obter-GPUs {
    $lista = @()
    try {
        $lista = @(Get-CimInstance Win32_VideoController -ErrorAction Stop)
    } catch {
        try {
            $lista = @(Get-WmiObject Win32_VideoController -ErrorAction Stop)
        } catch {
            Mensagem ('Aviso: não foi possível identificar a placa de vídeo. ' + $_.Exception.Message) 'Yellow'
            return
        }
    }
    foreach ($g in $lista) {
        [pscustomobject]@{
            Nome = [string]$g.Name
            Id = [string]$g.PNPDeviceID
            Fabricante = [string]$g.AdapterCompatibility
            Erro = [int]$g.ConfigManagerErrorCode
        }
    }
}

function Testar-NvidiaAntiga([string]$nome) {
    $n = $nome.ToUpperInvariant()
    if ($n -match '\bRTX\b|\bGTX\s*16\d{2}\b') { return $false }
    if ($n -match '\b(GTX|GTS|GT)\s*\d{2,4}\b') { return $true }
    if ($n -match '\bMX\s*(110|130|150|230|250|330)\b') { return $true }
    if ($n -match '\bGEFORCE\s+(GT?\s*)?\d{3,4}(M|MX)?\b') { return $true }
    if ($n -match '\bTITAN\b') { return $true }
    if ($n -match '\bQUADRO\b') {
        if ($n -match '\bQUADRO\s+T\d') { return $false }
        return $true
    }
    if ($n -match '\bTESLA\s+[KMPV]\d|\bNVS\b') { return $true }
    return $false
}

function Selecionar-Comfy($gpus, [string]$arquitetura = 'AMD64') {
    $candidatos = @()
    foreach ($g in @($gpus)) {
        if ($null -eq $g) { continue }
        $nome = [string]$g.Nome
        $id = [string]$g.Id
        $fabricante = [string]$g.Fabricante
        if ([int]$g.Erro -eq 22) { continue }
        $tipo = ''
        $prioridade = 0
        if ($id -match 'VEN_10DE' -or $nome -match 'NVIDIA|GeForce|Quadro') {
            $tipo = 'nvidia'; $prioridade = 100
            if (Testar-NvidiaAntiga $nome) { $tipo = 'nvidia_cu126'; $prioridade = 95 }
        } elseif ($id -match 'VEN_1002|VEN_1022' -or $nome -match '\bAMD\b|Radeon|\bATI\b' -or $fabricante -match 'Advanced Micro Devices') {
            $tipo = 'amd'; $prioridade = 60
            if ($nome -match '\bRX\s*[679]\d{3}|\bPRO\s+W[67]\d{3}|\bR9700\b') { $prioridade = 90 }
        } elseif ($id -match 'VEN_8086' -or $nome -match '\bIntel\b') {
            $tipo = 'intel'; $prioridade = 50
            if ($nome -match '\bArc\b') { $prioridade = 80 }
            if ($nome -match '\b(HD|UHD)\s+Graphics\b' -and $nome -notmatch '\bArc\b') {
                $tipo = 'cpu'; $prioridade = 10
            }
        }
        if ($tipo) {
            $candidatos += [pscustomobject]@{ Tipo = $tipo; Nome = $nome; Prioridade = $prioridade; Erro = [int]$g.Erro }
        }
    }
    $escolhido = $candidatos | Sort-Object -Property Prioridade -Descending | Select-Object -First 1
    $tipoFinal = 'cpu'
    $nomeFinal = 'Nenhuma GPU compatível identificada'
    $erroFinal = 0
    if ($null -ne $escolhido) {
        $tipoFinal = [string]$escolhido.Tipo
        $nomeFinal = [string]$escolhido.Nome
        $erroFinal = [int]$escolhido.Erro
    }
    $pacote = $tipoFinal
    if ($tipoFinal -eq 'cpu') { $pacote = 'nvidia' }
    if ($arquitetura -eq 'ARM64' -and $tipoFinal -eq 'nvidia') { $pacote = 'nvidia_arm64' }
    return [pscustomobject]@{
        Tipo = $tipoFinal
        Nome = $nomeFinal
        Pacote = "ComfyUI_windows_portable_$pacote.7z"
        CPU = ($tipoFinal -eq 'cpu')
        Erro = $erroFinal
    }
}

function Nova-Requisicao([string]$url, [string]$metodo = 'GET') {
    $uri = [Uri]$url
    if ($uri.Scheme -ne 'https') { throw "Endereço de download inseguro: $url" }
    $req = [Net.HttpWebRequest][Net.WebRequest]::Create($uri)
    $req.UserAgent = 'PRESA-Instalador/1.0'
    $req.Method = $metodo
    $req.Timeout = 30000
    $req.ReadWriteTimeout = 60000
    $req.AllowAutoRedirect = $true
    $req.MaximumAutomaticRedirections = 10
    try {
        $proxy = [Net.WebRequest]::DefaultWebProxy
        if ($null -ne $proxy) {
            $proxy.Credentials = [Net.CredentialCache]::DefaultNetworkCredentials
            $req.Proxy = $proxy
        }
    } catch {}
    return $req
}

function Obter-Texto([string]$url) {
    $ultimo = $null
    for ($i = 1; $i -le 3; $i++) {
        $resp = $null
        $reader = $null
        try {
            $req = Nova-Requisicao $url
            $resp = $req.GetResponse()
            $reader = New-Object IO.StreamReader($resp.GetResponseStream())
            return $reader.ReadToEnd()
        } catch {
            $ultimo = $_.Exception.Message
            if ($i -lt 3) { Start-Sleep -Seconds $i }
        } finally {
            if ($null -ne $reader) { $reader.Dispose() }
            if ($null -ne $resp) { $resp.Close() }
        }
    }
    throw "Não foi possível consultar $url. Verifique a conexão com a internet. Detalhe: $ultimo"
}

function Obter-Json([string]$url) {
    $texto = Obter-Texto $url
    return (ConvertFrom-Json -InputObject $texto)
}

function Obter-TamanhoRemoto([string]$url) {
    $resp = $null
    try {
        $req = Nova-Requisicao $url 'HEAD'
        $resp = $req.GetResponse()
        if ($resp.ContentLength -gt 0) { return [long]$resp.ContentLength }
    } catch {
    } finally {
        if ($null -ne $resp) { $resp.Close() }
    }
    $resp = $null
    try {
        $req = Nova-Requisicao $url
        $req.AddRange([long]0, [long]0)
        $resp = $req.GetResponse()
        $cr = [string]$resp.Headers['Content-Range']
        if ($cr -match '/(\d+)$') { return [long]$Matches[1] }
        throw 'O servidor não informou o tamanho do arquivo.'
    } catch {
        throw "Não foi possível consultar o tamanho de $url. $($_.Exception.Message)"
    } finally {
        if ($null -ne $resp) { $resp.Close() }
    }
}

function Novo-Pacote([string]$nome, [string]$url, [long]$tamanho, [string]$hash, [string]$versao) {
    if ($hash -notmatch '^[a-fA-F0-9]{64}$' -or $tamanho -le 0) {
        throw "Não foi possível obter os dados de verificação de $nome."
    }
    return [pscustomobject]@{
        Nome = $nome
        Url = $url
        Alternativas = @()
        Tamanho = $tamanho
        Sha256 = $hash.ToLowerInvariant()
        Versao = $versao
    }
}

function Converter-Asset($asset, [string]$versao, [string]$repo) {
    $url = [string]$asset.browser_download_url
    $prefixo = "https://github.com/$repo/releases/download/"
    if (-not $url.StartsWith($prefixo, [StringComparison]::OrdinalIgnoreCase)) {
        throw "O endereço do pacote não pertence ao repositório oficial: $url"
    }
    $digest = [string]$asset.digest
    if ($digest -notmatch '^sha256:([a-fA-F0-9]{64})$') {
        throw "A versão oficial não informou o código SHA-256 de $($asset.name). Tente novamente mais tarde."
    }
    return (Novo-Pacote ([string]$asset.name) $url ([long]$asset.size) $Matches[1] $versao)
}

function Obter-PacoteComfy($selecao) {
    $repo = 'Comfy-Org/ComfyUI'
    $release = Obter-Json "https://api.github.com/repos/$repo/releases/latest"
    $asset = @($release.assets) | Where-Object { $_.name -ceq $selecao.Pacote } | Select-Object -First 1
    if ($null -eq $asset) {
        $releases = Obter-Json "https://api.github.com/repos/$repo/releases?per_page=10"
        foreach ($r in @($releases)) {
            if ($r.draft -or $r.prerelease) { continue }
            $a = @($r.assets) | Where-Object { $_.name -ceq $selecao.Pacote } | Select-Object -First 1
            if ($null -ne $a) { $release = $r; $asset = $a; break }
        }
    }
    if ($null -eq $asset) { throw "Não foi encontrado o pacote oficial $($selecao.Pacote) nas versões do ComfyUI." }
    return (Converter-Asset $asset ([string]$release.tag_name) $repo)
}

function Obter-PacoteBlender([string]$arquitetura = 'AMD64') {
    $arch = 'x64'
    if ($arquitetura -eq 'ARM64') { $arch = 'arm64' }
    $bases = @('https://download.blender.org/release/', 'https://mirror.blender.org/release/')
    $erros = @()
    foreach ($baseUrl in $bases) {
        try {
            $indice = Obter-Texto $baseUrl
            $series = @()
            foreach ($m in [regex]::Matches($indice, 'Blender(\d+)\.(\d+)/')) {
                $series += [version]($m.Groups[1].Value + '.' + $m.Groups[2].Value)
            }
            $series = @($series | Sort-Object -Descending -Unique)
            if ($series.Count -eq 0) { throw 'A lista de versões do Blender está vazia.' }
            $tentativas = 0
            foreach ($serie in $series) {
                $tentativas++
                if ($tentativas -gt 4) { break }
                $pasta = 'Blender{0}.{1}/' -f $serie.Major, $serie.Minor
                $html = Obter-Texto ($baseUrl + $pasta)
                $versoes = @()
                $padrao = 'blender-(\d+\.\d+\.\d+)-windows-' + $arch + '\.zip'
                foreach ($m in [regex]::Matches($html, $padrao)) {
                    $versoes += [version]$m.Groups[1].Value
                }
                $versoes = @($versoes | Sort-Object -Descending -Unique)
                foreach ($v in $versoes) {
                    $vs = $v.ToString(3)
                    $nome = "blender-$vs-windows-$arch.zip"
                    if ($html.IndexOf("blender-$vs.sha256", [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
                    $somas = Obter-Texto ($baseUrl + $pasta + "blender-$vs.sha256")
                    $hash = ''
                    foreach ($linha in ($somas -split "`r?`n")) {
                        if ($linha -match ('^([a-fA-F0-9]{64})\s+\*?' + [regex]::Escape($nome) + '\s*$')) {
                            $hash = $Matches[1]
                            break
                        }
                    }
                    if (-not $hash) { continue }
                    $url = $baseUrl + $pasta + $nome
                    $tamanho = Obter-TamanhoRemoto $url
                    $p = Novo-Pacote $nome $url $tamanho $hash $vs
                    $p.Alternativas = @($bases | Where-Object { $_ -ne $baseUrl } | ForEach-Object { $_ + $pasta + $nome })
                    return $p
                }
            }
            throw 'Nenhuma versão estável do Blender para Windows foi encontrada.'
        } catch {
            $erros += $_.Exception.Message
        }
    }
    throw ('Não foi possível localizar o Blender nos servidores oficiais. ' + ($erros -join ' | '))
}

function Obter-PacotesExtrator {
    $repo = 'ip7z/7zip'
    $release = Obter-Json "https://api.github.com/repos/$repo/releases/latest"
    $inicial = @($release.assets) | Where-Object { $_.name -ceq '7zr.exe' } | Select-Object -First 1
    $extra = @($release.assets) | Where-Object { $_.name -match '^7z\d+-extra\.7z$' } | Select-Object -First 1
    if ($null -eq $inicial -or $null -eq $extra) {
        throw 'Não foi encontrado o descompactador oficial 7-Zip.'
    }
    return [pscustomobject]@{
        Inicial = (Converter-Asset $inicial ([string]$release.tag_name) $repo)
        Extra = (Converter-Asset $extra ([string]$release.tag_name) $repo)
    }
}

function Obter-Modelos {
    return @(
        (Novo-Pacote 'flux-2-klein-4b-fp8.safetensors' 'https://huggingface.co/black-forest-labs/FLUX.2-klein-4b-fp8/resolve/5b4408e59397a4a37ccb46afe426d8ed86379441/flux-2-klein-4b-fp8.safetensors' 4070624520 '97ed34fe0567e436200f2faee3939b88f2b5d99f8af2a4dc16532c4245c0ccb6' 'diffusion_models'),
        (Novo-Pacote 'qwen_3_4b_fp4_flux2.safetensors' 'https://huggingface.co/Comfy-Org/flux2-klein/resolve/5b3abca5c0dc1ecd4eaf3340868d09063fc1c965/split_files/text_encoders/qwen_3_4b_fp4_flux2.safetensors' 3848213998 '3eab03a77adb0ee5304a4e677d5c10ac22f9049c1d7c894adca4f8bb39206ca8' 'text_encoders'),
        (Novo-Pacote 'flux2-small-decoder.safetensors' 'https://huggingface.co/black-forest-labs/FLUX.2-small-decoder/resolve/a3efc24f613ef42d9428af62fdbd6f5fd8856c4a/full_encoder_small_decoder.safetensors' 249519092 'ea4273f02d1fafbf8e1d1c2cf6018ed8748652eb0bf34f2dd91171f16f15ab62' 'vae')
    )
}

function Ler-Comfy([string]$dir) {
    if (-not $dir -or -not (Existe-Pasta $dir)) { return $null }
    $py = Juntar $dir 'python_embeded\python.exe'
    $main = Juntar $dir 'ComfyUI\main.py'
    if ((Existe-Arquivo $py) -and (Existe-Arquivo $main)) {
        return [pscustomobject]@{
            Raiz = $dir; Python = $py; Main = $main
            Trabalho = $dir; Modelos = (Juntar $dir 'ComfyUI\models'); Portatil = $true
        }
    }
    $main = Juntar $dir 'main.py'
    if (Existe-Arquivo $main) {
        foreach ($rel in @('.venv\Scripts\python.exe', 'venv\Scripts\python.exe')) {
            $py = Juntar $dir $rel
            if (Existe-Arquivo $py) {
                return [pscustomobject]@{
                    Raiz = $dir; Python = $py; Main = $main
                    Trabalho = $dir; Modelos = (Juntar $dir 'models'); Portatil = $false
                }
            }
        }
    }
    return $null
}

function Ler-Blender([string]$dir) {
    if (-not $dir -or -not (Existe-Pasta $dir)) { return $null }
    $exe = Juntar $dir 'blender.exe'
    if (Existe-Arquivo $exe) {
        return [pscustomobject]@{ Raiz = $dir; Exe = $exe }
    }
    return $null
}

function Procurar-Existentes([string]$tipo) {
    $candidatos = New-Object System.Collections.ArrayList
    $unidades = @()
    try {
        $unidades = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and $_.DriveType -eq [IO.DriveType]::Fixed })
    } catch {}
    $bases = New-Object System.Collections.ArrayList
    foreach ($u in $unidades) { [void]$bases.Add($u.RootDirectory.FullName) }
    foreach ($b in @($env:USERPROFILE, $env:LOCALAPPDATA, (Juntar $env:USERPROFILE 'Downloads'))) {
        if ($b) { [void]$bases.Add($b) }
    }
    foreach ($b in $bases) {
        if ($tipo -eq 'ComfyUI') {
            foreach ($rel in @('ComfyUI', 'ComfyUI_windows_portable', 'ComfyUI\ComfyUI', 'ComfyUI\ComfyUI_windows_portable')) {
                [void]$candidatos.Add((Juntar $b $rel))
            }
        } else {
            [void]$candidatos.Add((Juntar $b 'Blender'))
        }
    }
    if ($tipo -eq 'Blender') {
        foreach ($pf in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
            if (-not $pf) { continue }
            $fundacao = Juntar $pf 'Blender Foundation'
            if (Existe-Pasta $fundacao) {
                try {
                    foreach ($d in @(Get-ChildItem -LiteralPath $fundacao -Directory -ErrorAction Stop | Sort-Object Name -Descending)) {
                        [void]$candidatos.Add($d.FullName)
                    }
                } catch {}
            }
        }
    }
    $vistos = @{}
    foreach ($c in $candidatos) {
        $chave = $c.ToLowerInvariant()
        if ($vistos.ContainsKey($chave)) { continue }
        $vistos[$chave] = $true
        if ($tipo -eq 'ComfyUI') { $achado = Ler-Comfy $c } else { $achado = Ler-Blender $c }
        if ($null -ne $achado) { $achado }
    }
}

function Normalizar-Pasta([string]$entrada) {
    $p = [Environment]::ExpandEnvironmentVariables($entrada.Trim().Trim('"').Trim())
    $p = $p.Replace('/', '\')
    if ($p -match '^[A-Za-z]:$') { $p += '\' }
    if ($p -notmatch '^[A-Za-z]:\\') {
        throw 'Digite um caminho completo em um disco local, por exemplo D:\PRESA-Ferramentas.'
    }
    if ($p.Substring(2) -match '[<>:"|?*\x00-\x1f%]') {
        throw 'O caminho contém caracteres inválidos.'
    }
    $p = [IO.Path]::GetFullPath($p)
    if ($p.Length -le 3) { $p = Juntar $p 'PRESA-Ferramentas' }
    $p = $p.TrimEnd('\')
    if ($p.Length -gt 80) {
        throw 'O caminho é muito longo. Escolha uma pasta com até 80 caracteres, por exemplo D:\PRESA.'
    }
    if ((Existe-Arquivo $p)) { throw 'O caminho informado é um arquivo. Escolha uma pasta.' }
    if ($null -ne (Ler-Comfy $p) -or $null -ne (Ler-Blender $p)) {
        throw 'Essa pasta já contém um aplicativo. Escolha uma pasta separada para o instalador; ele poderá reutilizar os aplicativos existentes.'
    }
    $drive = New-Object IO.DriveInfo([IO.Path]::GetPathRoot($p))
    if (-not $drive.IsReady) { throw 'O disco informado não está disponível.' }
    return $p
}

function Caminho-Config {
    return (Juntar $env:LOCALAPPDATA 'PRESA\instalador-ferramentas.txt')
}

function Escolher-Pasta {
    $padrao = Juntar $env:USERPROFILE 'PRESA-Ferramentas'
    $config = Caminho-Config
    if (Existe-Arquivo $config) {
        try {
            $salvo = [IO.File]::ReadAllText($config).Trim()
            if ($salvo) { $padrao = Normalizar-Pasta $salvo }
        } catch {
            Mensagem 'Aviso: não foi possível ler a pasta usada anteriormente.' 'Yellow'
        }
    }
    while ($true) {
        Mensagem ''
        Mensagem "Pasta de instalação: $padrao"
        $r = Perguntar 'Pressione Enter para usar esta pasta ou digite outro caminho (ex.: D:\PRESA)'
        if (-not $r) { $r = $padrao }
        try { return (Normalizar-Pasta $r) }
        catch { Mensagem $_.Exception.Message 'Yellow' }
    }
}

function Obter-Disco([string]$caminho) {
    $raiz = [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($caminho))
    $d = New-Object IO.DriveInfo($raiz)
    if (-not $d.IsReady) { throw "O disco $raiz não está disponível." }
    return [pscustomobject]@{
        Raiz = $raiz.ToUpperInvariant()
        Livre = [long]$d.AvailableFreeSpace
        Formato = [string]$d.DriveFormat
    }
}

function Arquivo-Cache([string]$trabalho, $pacote) {
    return (Juntar $trabalho ('downloads\' + $pacote.Sha256.Substring(0, 16) + '-' + $pacote.Nome + '.part'))
}

function Tamanho-Parcial([string]$caminho, [long]$esperado) {
    if (Existe-Arquivo $caminho) {
        $n = (New-Object IO.FileInfo($caminho)).Length
        if ($n -le $esperado) { return [long]$n }
    }
    return [long]0
}

function Adicionar-Espaco($mapa, [string]$caminho, [long]$bytes, [long]$maiorArquivo = 0) {
    $d = Obter-Disco $caminho
    $chave = [string]$d.Raiz
    if (-not $mapa.ContainsKey($chave)) {
        $mapa[$chave] = [pscustomobject]@{ Raiz = $chave; Necessario = [long]0; MaiorArquivo = [long]0 }
    }
    $mapa[$chave].Necessario = [long]$mapa[$chave].Necessario + $bytes
    if ($maiorArquivo -gt $mapa[$chave].MaiorArquivo) { $mapa[$chave].MaiorArquivo = $maiorArquivo }
}

function Verificar-Espaco($mapa) {
    foreach ($chave in @($mapa.Keys)) {
        $item = $mapa[$chave]
        if ($item.Necessario -le 0) { continue }
        $d = Obter-Disco $item.Raiz
        $total = [long]$item.Necessario + [long]1GB
        Mensagem ("Disco {0} espaço livre: {1}; necessário com margem de segurança: {2}." -f $d.Raiz, (Formatar-GB $d.Livre), (Formatar-GB $total))
        if ($d.Formato -match '^FAT' -and $item.MaiorArquivo -gt 4294967295) {
            throw "O disco $($d.Raiz) usa $($d.Formato), que não aceita arquivos maiores que 4 GB. Escolha um disco NTFS ou exFAT."
        }
        if ($d.Livre -lt $total) {
            throw "Espaço insuficiente no disco $($d.Raiz). Libere $(Formatar-GB ($total - $d.Livre)) ou execute novamente e escolha outro disco. Se você escolheu baixar os modelos, também pode executar novamente e responder N para essa opção."
        }
    }
}

function Calcular-Espaco($plano) {
    $mapa = @{}
    $trabalho = Juntar $plano.Raiz '.presa-tmp'
    if ($null -ne $plano.ComfyPacote) {
        $p = $plano.ComfyPacote
        $restante = [long]$p.Tamanho - (Tamanho-Parcial (Arquivo-Cache $trabalho $p) $p.Tamanho)
        $extraido = [long][Math]::Max([double]8GB, [double](4 * $p.Tamanho))
        Adicionar-Espaco $mapa $plano.Raiz ($restante + $extraido + 100MB) $p.Tamanho
    }
    if ($null -ne $plano.BlenderPacote) {
        $p = $plano.BlenderPacote
        $restante = [long]$p.Tamanho - (Tamanho-Parcial (Arquivo-Cache $trabalho $p) $p.Tamanho)
        $extraido = [long][Math]::Max([double]2GB, [double](4 * $p.Tamanho))
        Adicionar-Espaco $mapa $plano.Raiz ($restante + $extraido) $p.Tamanho
    }
    foreach ($m in @($plano.Modelos)) {
        if ($null -eq $m) { continue }
        $destino = Juntar $plano.ModelosDestino ($m.Versao + '\' + $m.Nome)
        if (-not (Existe-Arquivo $destino)) {
            $parcial = $destino + '.presa-download'
            $restante = [long]$m.Tamanho - (Tamanho-Parcial $parcial $m.Tamanho)
            Adicionar-Espaco $mapa $destino $restante $m.Tamanho
        }
    }
    return ,$mapa
}

function Obter-Hash([string]$caminho) {
    return (Get-FileHash -LiteralPath $caminho -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Testar-Arquivo($pacote, [string]$caminho) {
    if (-not (Existe-Arquivo $caminho)) { return $false }
    if ((New-Object IO.FileInfo($caminho)).Length -ne [long]$pacote.Tamanho) { return $false }
    Mensagem "Verificando a integridade de $($pacote.Nome)..."
    return ((Obter-Hash $caminho) -eq $pacote.Sha256)
}

function Transferir([string]$url, $pacote, [string]$parcial) {
    $resp = $null
    $entrada = $null
    $saida = $null
    try {
        [long]$inicio = Tamanho-Parcial $parcial $pacote.Tamanho
        if ((Existe-Arquivo $parcial) -and ((New-Object IO.FileInfo($parcial)).Length -gt [long]$pacote.Tamanho)) {
            [IO.File]::Delete($parcial)
        }
        $req = Nova-Requisicao $url
        if ($inicio -gt 0) { $req.AddRange([long]$inicio) }
        $resp = $req.GetResponse()
        if ($resp.ResponseUri.Scheme -ne 'https') { throw 'O servidor redirecionou o download para uma conexão insegura.' }
        $status = [int]$resp.StatusCode
        if ($inicio -gt 0 -and $status -eq 206) {
            $cr = [string]$resp.Headers['Content-Range']
            if ($cr -notmatch '^bytes (\d+)-' -or [long]$Matches[1] -ne $inicio) {
                throw 'O servidor retornou uma posição inválida ao continuar o download.'
            }
        } elseif ($status -eq 200) {
            $inicio = 0
        } elseif ($inicio -eq 0 -and $status -eq 206) {
            $cr = [string]$resp.Headers['Content-Range']
            if ($cr -notmatch '^bytes 0-') { throw 'O servidor retornou um download incompleto.' }
        } else {
            throw "Resposta inesperada do servidor: $status."
        }
        $modo = [IO.FileMode]::Create
        if ($inicio -gt 0) { $modo = [IO.FileMode]::Append }
        $saida = New-Object IO.FileStream($parcial, $modo, [IO.FileAccess]::Write, [IO.FileShare]::None)
        $entrada = $resp.GetResponseStream()
        $buffer = New-Object byte[] 1048576
        [long]$recebido = $inicio
        $relogio = [Diagnostics.Stopwatch]::StartNew()
        [long]$ultimo = 0
        while (($n = $entrada.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $saida.Write($buffer, 0, $n)
            $recebido += $n
            if ($recebido -gt [long]$pacote.Tamanho) { throw 'O download excedeu o tamanho esperado.' }
            if (($relogio.ElapsedMilliseconds - $ultimo) -ge 3000) {
                $pct = [int][Math]::Floor(100.0 * $recebido / $pacote.Tamanho)
                Write-Host ("  {0}% - {1} de {2}" -f $pct, (Formatar-GB $recebido), (Formatar-GB $pacote.Tamanho))
                $ultimo = $relogio.ElapsedMilliseconds
            }
        }
        if ($recebido -ne [long]$pacote.Tamanho) {
            throw 'A conexão foi interrompida antes do fim do download.'
        }
    } finally {
        if ($null -ne $entrada) { $entrada.Dispose() }
        if ($null -ne $saida) { $saida.Dispose() }
        if ($null -ne $resp) { $resp.Close() }
    }
}

function Baixar($pacote, [string]$parcial) {
    Criar-Pasta ([IO.Path]::GetDirectoryName($parcial))
    if (Testar-Link $parcial) { throw "O arquivo temporário é um link e não será alterado: $parcial" }
    if ((Existe-Arquivo $parcial) -and ((New-Object IO.FileInfo($parcial)).Length -ge [long]$pacote.Tamanho)) {
        if (Testar-Arquivo $pacote $parcial) { return }
        [IO.File]::Delete($parcial)
    }
    $urls = @([string]$pacote.Url) + @($pacote.Alternativas | Where-Object { $_ })
    $ultimo = ''
    for ($i = 1; $i -le 3; $i++) {
        $url = [string]$urls[($i - 1) % $urls.Count]
        try {
            Mensagem ("Baixando {0} ({1}), tentativa {2} de 3..." -f $pacote.Nome, (Formatar-GB $pacote.Tamanho), $i) 'Cyan'
            $restante = [long]$pacote.Tamanho - (Tamanho-Parcial $parcial $pacote.Tamanho)
            $d = Obter-Disco $parcial
            if ($d.Livre -lt $restante) { throw "Espaço insuficiente no disco $($d.Raiz) para baixar $($pacote.Nome)." }
            Transferir $url $pacote $parcial
            if (-not (Testar-Arquivo $pacote $parcial)) {
                if (Existe-Arquivo $parcial) { [IO.File]::Delete($parcial) }
                throw "O arquivo $($pacote.Nome) não passou na verificação SHA-256."
            }
            Mensagem "Download verificado: $($pacote.Nome)" 'Green'
            return
        } catch {
            $ultimo = $_.Exception.Message
            Mensagem "Aviso: $ultimo" 'Yellow'
            if ($i -lt 3) { Start-Sleep -Seconds (2 * $i) }
        }
    }
    throw "Falha ao baixar $($pacote.Nome). $ultimo Execute o instalador novamente para tentar continuar."
}

function Testar-Link([string]$caminho) {
    if (-not (Existe-Arquivo $caminho) -and -not (Existe-Pasta $caminho)) { return $false }
    return (([IO.File]::GetAttributes($caminho) -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Apagar-ConteudoTemporario([string]$caminho) {
    if (Testar-Link $caminho) {
        if (Existe-Pasta $caminho) { [IO.Directory]::Delete($caminho, $false) }
        else { [IO.File]::Delete($caminho) }
        return
    }
    if (Existe-Pasta $caminho) {
        foreach ($item in [IO.Directory]::GetFileSystemEntries($caminho)) {
            Apagar-ConteudoTemporario $item
        }
        [IO.Directory]::Delete($caminho, $false)
    } elseif (Existe-Arquivo $caminho) {
        [IO.File]::SetAttributes($caminho, [IO.FileAttributes]::Normal)
        [IO.File]::Delete($caminho)
    }
}

function Preparar-Trabalho([string]$raiz) {
    $trabalho = Juntar $raiz '.presa-tmp'
    $marca = Juntar $trabalho 'PRESA-INSTALADOR.txt'
    if (Testar-Link $raiz) { throw "A pasta de instalação é um link ou uma junção. Escolha uma pasta comum: $raiz" }
    if ((Test-Path -LiteralPath $trabalho)) {
        if ((Testar-Link $trabalho) -or -not (Existe-Pasta $trabalho) -or -not (Existe-Arquivo $marca)) {
            throw "Já existe um item que não pertence a este instalador: $trabalho. Renomeie esse item ou escolha outra pasta."
        }
        if ([IO.File]::ReadAllText($marca) -ne 'PRESA-INSTALADOR-FERRAMENTAS') {
            throw "A pasta temporária não pertence a este instalador: $trabalho"
        }
    } else {
        Criar-Pasta $trabalho
        [IO.File]::WriteAllText($marca, 'PRESA-INSTALADOR-FERRAMENTAS')
    }
    foreach ($sub in @('downloads', 'x', '7z')) {
        if (Testar-Link (Juntar $trabalho $sub)) { throw "A pasta temporária contém um link: $(Juntar $trabalho $sub)" }
    }
    Apagar-ConteudoTemporario (Juntar $trabalho 'x')
    return $trabalho
}

function Limpar-Temporario([string]$caminho) {
    try { Apagar-ConteudoTemporario $caminho }
    catch { Mensagem "Aviso: não foi possível remover os arquivos temporários em ${caminho}: $($_.Exception.Message)" 'Yellow' }
}

function Executar-Extrator([string]$exe, [string[]]$argumentos, [string]$descricao) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = (($argumentos | ForEach-Object {
        if ($_ -match '"') { throw 'Argumento inválido para o descompactador.' }
        '"' + $_ + '"'
    }) -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $proc = New-Object Diagnostics.Process
    $proc.StartInfo = $psi
    try {
        [void]$proc.Start()
        $saida = $proc.StandardOutput.ReadToEndAsync()
        $erro = $proc.StandardError.ReadToEndAsync()
        $relogio = [Diagnostics.Stopwatch]::StartNew()
        while (-not $proc.WaitForExit(5000)) {
            Write-Host ("  {0}... {1} s" -f $descricao, [int]$relogio.Elapsed.TotalSeconds)
        }
        $proc.WaitForExit()
        $textoErro = $erro.Result
        [void]$saida.Result
        if ($proc.ExitCode -ne 0) {
            throw "Falha ao descompactar ($descricao). Código $($proc.ExitCode). $textoErro"
        }
    } finally {
        $proc.Dispose()
    }
}

function Preparar-Extrator($pacotes, [string]$trabalho, [string]$arquitetura) {
    $dir = Juntar $trabalho '7z'
    Criar-Pasta $dir
    $inicial = Juntar $dir '7zr.exe'
    $cacheInicial = Arquivo-Cache $trabalho $pacotes.Inicial
    $cacheExtra = Arquivo-Cache $trabalho $pacotes.Extra
    Baixar $pacotes.Inicial $cacheInicial
    Baixar $pacotes.Extra $cacheExtra
    [IO.File]::Copy($cacheInicial, $inicial, $true)
    $rel = 'x64\7za.exe'
    if ($arquitetura -eq 'ARM64') { $rel = 'arm64\7za.exe' }
    $saida = Juntar $dir 'extra'
    Apagar-ConteudoTemporario $saida
    Criar-Pasta $saida
    Executar-Extrator $inicial @('x', $cacheExtra, "-o$saida", '-y', '-bso0', '-bsp0') 'Preparando o descompactador'
    $exe = Juntar $saida $rel
    if (-not (Existe-Arquivo $exe)) { throw 'O descompactador 7-Zip não foi extraído corretamente.' }
    return $exe
}

function Extrair-Zip([string]$arquivo, [string]$destino) {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($arquivo)
    try {
        $prefixo = [IO.Path]::GetFullPath($destino).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
        $total = $zip.Entries.Count
        $i = 0
        $relogio = [Diagnostics.Stopwatch]::StartNew()
        foreach ($e in $zip.Entries) {
            $i++
            $rel = $e.FullName.Replace('/', [IO.Path]::DirectorySeparatorChar).Replace('\', [IO.Path]::DirectorySeparatorChar)
            $alvo = [IO.Path]::GetFullPath([IO.Path]::Combine($destino, $rel))
            if (-not $alvo.StartsWith($prefixo, [StringComparison]::OrdinalIgnoreCase)) {
                throw "O arquivo compactado contém um caminho inválido: $($e.FullName)"
            }
            if ($rel.EndsWith([string][IO.Path]::DirectorySeparatorChar)) {
                Criar-Pasta $alvo
            } else {
                Criar-Pasta ([IO.Path]::GetDirectoryName($alvo))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $alvo, $false)
            }
            if ($relogio.ElapsedMilliseconds -ge 5000) {
                Write-Host ("  Descompactando Blender... {0}%" -f [int](100 * $i / [Math]::Max(1, $total)))
                $relogio.Restart()
            }
        }
    } finally {
        $zip.Dispose()
    }
}

function Gravar-Texto([string]$caminho, [string]$texto) {
    [IO.File]::WriteAllText($caminho, $texto, (New-Object Text.UTF8Encoding($false)))
}

function Instalar-Pacote([string]$tipo, $pacote, [string]$raiz, [string]$trabalho, [string]$extrator, $selecao) {
    $destino = Juntar $raiz $tipo
    if (Test-Path -LiteralPath $destino) { throw "A pasta $destino já existe e foi preservada." }
    $cache = Arquivo-Cache $trabalho $pacote
    Baixar $pacote $cache
    $extracao = Juntar $trabalho 'x'
    Apagar-ConteudoTemporario $extracao
    Criar-Pasta $extracao
    try {
        Mensagem "Descompactando $tipo. Isso pode levar alguns minutos..." 'Cyan'
        if ($extrator) {
            Executar-Extrator $extrator @('x', $cache, "-o$extracao", '-y', '-bso0', '-bsp0') "Descompactando $tipo"
        } elseif ($tipo -eq 'Blender') {
            Extrair-Zip $cache $extracao
        } else {
            throw 'O descompactador do ComfyUI não está disponível.'
        }
        $origem = $null
        $candidatos = @($extracao) + @(Get-ChildItem -LiteralPath $extracao -Directory -Force | ForEach-Object { $_.FullName })
        foreach ($c in $candidatos) {
            if ($tipo -eq 'ComfyUI') { $achado = Ler-Comfy $c } else { $achado = Ler-Blender $c }
            if ($null -ne $achado) { $origem = $c; break }
        }
        if (-not $origem) { throw "O pacote de $tipo foi descompactado, mas os arquivos esperados não foram encontrados." }
        $modo = 'blender'
        if ($tipo -eq 'ComfyUI') { $modo = [string]$selecao.Tipo }
        $meta = [ordered]@{ instalador = 'PRESA'; versao = $pacote.Versao; modo = $modo; pacote = $pacote.Nome }
        Gravar-Texto (Juntar $origem 'presa-instalacao.json') (ConvertTo-Json $meta)
        if (Test-Path -LiteralPath $destino) { throw "A pasta $destino já existe e foi preservada." }
        [IO.Directory]::Move($origem, $destino)
        Mensagem "$tipo $($pacote.Versao) instalado em $destino" 'Green'
    } finally {
        Limpar-Temporario $extracao
    }
    Limpar-Temporario $cache
}

function Aspas([string]$texto) {
    return "'" + $texto.Replace("'", "''") + "'"
}

function Expressao-Caminho([string]$caminho, [string]$raiz) {
    $prefixo = $raiz.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if ($caminho.StartsWith($prefixo, [StringComparison]::OrdinalIgnoreCase)) {
        return ('[IO.Path]::Combine($base, ' + (Aspas $caminho.Substring($prefixo.Length)) + ')')
    }
    return (Aspas $caminho)
}

function Montar-Iniciador([string]$titulo, [string]$corpo) {
    $cabecalho = @'
@echo off
setlocal DisableDelayedExpansion
rem PRESA-INSTALADOR-FERRAMENTAS
set "PRESA_ABRIR=%~f0"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $s=[IO.File]::ReadAllText($env:PRESA_ABRIR); $m='# PRESA_ABRIR'+'_POWERSHELL'; Invoke-Expression ($s.Substring($s.LastIndexOf($m)+$m.Length)) } catch { Write-Host ''; Write-Host ('Erro: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 (
  echo.
  echo Pressione qualquer tecla para fechar.
  pause >nul
)
exit /b
# PRESA_ABRIR_POWERSHELL
'@
    $texto = $cabecalho + "`n" + '$ErrorActionPreference = ''Stop''' + "`n" +
        ('$Host.UI.RawUI.WindowTitle = ' + (Aspas $titulo) + "`n") +
        '$base = [IO.Path]::GetDirectoryName($env:PRESA_ABRIR)' + "`n" + $corpo + "`n"
    return $texto.Replace("`r`n", "`n").Replace("`n", "`r`n")
}

function Salvar-Iniciador([string]$raiz, [string]$nome, [string]$conteudo) {
    for ($i = 1; $i -le 100; $i++) {
        $atual = $nome
        if ($i -gt 1) { $atual = [IO.Path]::GetFileNameWithoutExtension($nome) + "-$i.bat" }
        $caminho = Juntar $raiz $atual
        if (Test-Path -LiteralPath $caminho) {
            if ((Testar-Link $caminho) -or -not (Existe-Arquivo $caminho)) { continue }
            $existente = [IO.File]::ReadAllText($caminho)
            if ($existente -ceq $conteudo) { return $caminho }
            if ($existente -notmatch '(?m)^rem PRESA-INSTALADOR-FERRAMENTAS\r?$') { continue }
        }
        Gravar-Texto $caminho $conteudo
        return $caminho
    }
    throw "Não foi possível criar o iniciador $nome em $raiz."
}

function Obter-AreaDeTrabalho {
    $desktop = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
    if (-not $desktop) { throw 'Não foi possível localizar a Área de Trabalho do Windows.' }
    return $desktop
}

function Criar-Atalho([string]$desktop, [string]$nome, [string]$alvo, [string]$raiz, [string]$icone) {
    Criar-Pasta $desktop
    $shell = New-Object -ComObject WScript.Shell
    try {
        for ($i = 1; $i -le 100; $i++) {
            $atual = $nome
            if ($i -gt 1) { $atual = "$nome ($i)" }
            $caminho = Juntar $desktop ($atual + '.lnk')
            if (Test-Path -LiteralPath $caminho) {
                if ((Testar-Link $caminho) -or -not (Existe-Arquivo $caminho)) { continue }
                $anterior = $shell.CreateShortcut($caminho)
                if ([string]$anterior.TargetPath -ine $alvo) { continue }
                return $caminho
            }
            $atalho = $shell.CreateShortcut($caminho)
            $atalho.TargetPath = $alvo
            $atalho.WorkingDirectory = $raiz
            $atalho.Description = $nome
            if ($icone) { $atalho.IconLocation = "$icone,0" }
            $atalho.Save()
            return $caminho
        }
        throw "Não foi possível criar o atalho $nome."
    } finally {
        if ($null -ne $shell) { [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shell) }
    }
}

function Usar-CPU([string]$dir, $selecao) {
    $meta = Juntar $dir 'presa-instalacao.json'
    if (Existe-Arquivo $meta) {
        try {
            $dados = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($meta))
            if ($dados.modo -eq 'cpu') { return $true }
            if ($dados.modo -and $dados.modo -ne $selecao.Tipo) {
                Mensagem "Aviso: o ComfyUI existente foi instalado para $($dados.modo), mas a GPU atual corresponde a $($selecao.Tipo). A instalação foi preservada. Se houver problemas, use ABRIR-COMFYUI-CPU.bat." 'Yellow'
            }
            return [bool]$selecao.CPU
        } catch {
            Mensagem 'Aviso: não foi possível ler as informações da instalação existente do ComfyUI.' 'Yellow'
        }
    }
    return [bool]$selecao.CPU
}

function Criar-Iniciadores([string]$raiz, $comfy, $blender, $selecao) {
    $cpu = Usar-CPU $comfy.Raiz $selecao
    $resultado = @{}
    foreach ($modo in @('normal', 'cpu')) {
        $usarCpu = ($cpu -or $modo -eq 'cpu')
        $corpo = '$python = ' + (Expressao-Caminho $comfy.Python $raiz) + "`n"
        $corpo += '$main = ' + (Expressao-Caminho $comfy.Main $raiz) + "`n"
        $corpo += '$trabalho = ' + (Expressao-Caminho $comfy.Trabalho $raiz) + "`n"
        $corpo += @'
if (-not [IO.File]::Exists($python) -or -not [IO.File]::Exists($main)) {
    throw 'Arquivos do ComfyUI nao encontrados. Execute INSTALAR-FERRAMENTAS.bat novamente.'
}
$porta = 8188
foreach ($p in 8188..8198) {
    $teste = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, [int]$p)
    try {
        $teste.Start()
        $teste.Stop()
        $porta = $p
        break
    } catch {
        try { $teste.Stop() } catch {}
    }
}
$argumentos = @('-s', $main, '--auto-launch', '--listen', '127.0.0.1', '--port', [string]$porta)
'@
        $corpo += "`n"
        if ($comfy.Portatil) { $corpo += '$argumentos += ''--windows-standalone-build''' + "`n" }
        if ($usarCpu) { $corpo += '$argumentos += ''--cpu''' + "`n" }
        $corpo += @'
Write-Host 'Iniciando o ComfyUI. Mantenha esta janela aberta durante o uso.'
Set-Location -LiteralPath $trabalho
$ErrorActionPreference = 'Continue'
& $python @argumentos
$codigo = $LASTEXITCODE
if ($codigo -ne 0) {
    throw "O ComfyUI foi encerrado com o codigo $codigo. Confira a mensagem acima. Voce tambem pode tentar ABRIR-COMFYUI-CPU.bat na pasta de instalacao."
}
'@
        $nome = 'ABRIR-COMFYUI.bat'
        $titulo = 'PRESA - ComfyUI'
        if ($modo -eq 'cpu') { $nome = 'ABRIR-COMFYUI-CPU.bat'; $titulo = 'PRESA - ComfyUI (CPU)' }
        $resultado[$modo] = Salvar-Iniciador $raiz $nome (Montar-Iniciador $titulo $corpo)
    }
    $corpoBlender = '$blender = ' + (Expressao-Caminho $blender.Exe $raiz) + "`n" + @'
if (-not [IO.File]::Exists($blender)) {
    throw 'Blender nao encontrado. Execute INSTALAR-FERRAMENTAS.bat novamente.'
}
Start-Process -FilePath $blender -WorkingDirectory ([IO.Path]::GetDirectoryName($blender))
'@
    $resultado['blender'] = Salvar-Iniciador $raiz 'ABRIR-BLENDER.bat' (Montar-Iniciador 'PRESA - Blender' $corpoBlender)

    try {
        $desktop = Obter-AreaDeTrabalho
        [void](Criar-Atalho $desktop 'PRESA - ComfyUI' $resultado['normal'] $raiz '')
        [void](Criar-Atalho $desktop 'PRESA - Blender' $resultado['blender'] $raiz $blender.Exe)
        Mensagem 'Atalhos criados na Área de Trabalho.' 'Green'
    } catch {
        Mensagem "Aviso: não foi possível criar todos os atalhos da Área de Trabalho. $($_.Exception.Message)" 'Yellow'
        Mensagem "Use os iniciadores na pasta $raiz." 'Yellow'
    }
    Mensagem "Iniciadores: $raiz"
    return $resultado
}

function Instalar-Modelos($modelos, [string]$destinoModelos) {
    foreach ($m in @($modelos)) {
        if ($null -eq $m) { continue }
        $dir = Juntar $destinoModelos $m.Versao
        $destino = Juntar $dir $m.Nome
        if (Existe-Arquivo $destino) {
            Mensagem "Modelo existente preservado: $destino"
            if ((New-Object IO.FileInfo($destino)).Length -ne [long]$m.Tamanho) {
                Mensagem 'Aviso: o tamanho desse modelo é diferente do esperado. Confira o arquivo se o ComfyUI apresentar erros.' 'Yellow'
            }
            continue
        }
        if (Test-Path -LiteralPath $destino) { throw "Não foi possível salvar o modelo porque já existe uma pasta em $destino." }
        Criar-Pasta $dir
        $parcial = $destino + '.presa-download'
        Baixar $m $parcial
        [IO.File]::Move($parcial, $destino)
        Mensagem "Modelo instalado: $destino" 'Green'
    }
}

function Resolver-Instalacao([string]$tipo, [string]$raiz) {
    $destino = Juntar $raiz $tipo
    if (Test-Path -LiteralPath $destino) {
        if ($tipo -eq 'ComfyUI') { $local = Ler-Comfy $destino } else { $local = Ler-Blender $destino }
        if ($null -ne $local) {
            Mensagem "$tipo já está instalado e será preservado: $destino" 'Green'
            return $local
        }
        throw "A pasta $destino já existe, mas não contém uma instalação reconhecida de $tipo. Ela foi preservada. Escolha outra pasta de instalação ou renomeie a pasta existente."
    }
    $existentes = @(Procurar-Existentes $tipo)
    if ($existentes.Count -gt 0) {
        $e = $existentes[0]
        Mensagem "$tipo existente encontrado em: $($e.Raiz)"
        if (Confirmar "Deseja reutilizar essa instalação de $tipo" $true) { return $e }
    }
    return $null
}

function Executar-Instalador {
    try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch {}
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    Mensagem '==============================================' 'Cyan'
    Mensagem ' PRESA - Instalar ComfyUI e Blender' 'Cyan'
    Mensagem '==============================================' 'Cyan'
    Mensagem 'A instalação é feita para o seu usuário e não requer administrador.'
    Mensagem ''
    Mensagem '[1/6] Verificando o Windows e a placa de vídeo...' 'Cyan'
    $sistema = Obter-Sistema
    $gpus = @(Obter-GPUs)
    foreach ($g in $gpus) { Mensagem "  Placa de vídeo: $($g.Nome)" }
    $selecao = Selecionar-Comfy $gpus $sistema.Arquitetura
    Mensagem "Configuração escolhida para o ComfyUI: $($selecao.Pacote)"
    if ($selecao.CPU) {
        Mensagem 'O ComfyUI será iniciado no modo CPU. A geração de imagens será bem mais lenta.' 'Yellow'
    } elseif ($selecao.Tipo -eq 'nvidia_cu126') {
        Mensagem 'Foi selecionada a versão de compatibilidade para placas NVIDIA mais antigas.'
    }
    if ($selecao.Tipo -eq 'amd' -and $sistema.Build -lt 22000) {
        Mensagem 'Aviso: o ComfyUI recomenda Windows 11 para aceleração em placas AMD.' 'Yellow'
    }
    if ($selecao.Erro -ne 0) {
        Mensagem 'Aviso: o Windows informou um problema nessa placa de vídeo. Atualize o driver do fabricante se o ComfyUI não abrir.' 'Yellow'
    }

    $raiz = Escolher-Pasta
    $disco = Obter-Disco $raiz
    Mensagem ("[2/6] Espaço livre no disco {0}: {1}" -f $disco.Raiz, (Formatar-GB $disco.Livre)) 'Cyan'

    $comfy = Resolver-Instalacao 'ComfyUI' $raiz
    $blender = Resolver-Instalacao 'Blender' $raiz

    Mensagem ''
    Mensagem '[3/6] Consultando as versões oficiais...' 'Cyan'
    $comfyPacote = $null
    $blenderPacote = $null
    $extratorPacotes = $null
    if ($null -eq $comfy) {
        $comfyPacote = Obter-PacoteComfy $selecao
        $extratorPacotes = Obter-PacotesExtrator
        Mensagem "  ComfyUI $($comfyPacote.Versao): $($comfyPacote.Nome) - $(Formatar-GB $comfyPacote.Tamanho)"
    }
    if ($null -eq $blender) {
        $blenderPacote = Obter-PacoteBlender $sistema.Arquitetura
        Mensagem "  Blender $($blenderPacote.Versao): $($blenderPacote.Nome) - $(Formatar-GB $blenderPacote.Tamanho)"
    }
    if ($null -eq $comfyPacote -and $null -eq $blenderPacote) {
        Mensagem 'Os dois aplicativos já estão disponíveis. Nenhum aplicativo será baixado novamente.'
    }

    $modelos = @()
    $destinoModelos = Juntar $raiz 'ComfyUI\ComfyUI\models'
    if ($null -ne $comfy) { $destinoModelos = $comfy.Modelos }
    $todosModelos = @(Obter-Modelos)
    [long]$totalModelos = 0
    foreach ($m in $todosModelos) {
        if (-not (Existe-Arquivo (Juntar $destinoModelos ($m.Versao + '\' + $m.Nome)))) {
            $totalModelos += [long]$m.Tamanho
        }
    }
    Mensagem ''
    if ($totalModelos -gt 0) {
        Mensagem "Modelos de imagem opcionais do PRESA: $(Formatar-GB $totalModelos) (FLUX.2 Klein, licença Apache 2.0)."
        Mensagem 'Esses modelos foram usados anteriormente em uma NVIDIA RTX 5060. Em outros computadores, podem ser mais lentos ou apresentar incompatibilidades.'
        Mensagem 'Você pode instalar somente os aplicativos agora e executar este instalador novamente depois para baixar os modelos.'
        if (Confirmar 'Deseja baixar também os modelos de imagem' $false) { $modelos = $todosModelos }
    } else {
        Mensagem 'Os modelos de imagem opcionais já estão presentes e serão preservados.'
    }

    $plano = [pscustomobject]@{
        Raiz = $raiz
        ComfyPacote = $comfyPacote
        BlenderPacote = $blenderPacote
        Modelos = $modelos
        ModelosDestino = $destinoModelos
    }
    Mensagem ''
    Mensagem '[4/6] Conferindo o espaço em disco...' 'Cyan'
    $mapa = Calcular-Espaco $plano
    Verificar-Espaco $mapa

    if (-not (Confirmar 'Pressione Enter para iniciar ou digite N para cancelar. Continuar' $true)) {
        Mensagem 'Instalação cancelada. Nenhum aplicativo foi alterado.' 'Yellow'
        return
    }

    $trabalho = $null
    $sucesso = $false
    try {
        Criar-Pasta $raiz
        $trabalho = Preparar-Trabalho $raiz
        # O registro fica fora da pasta temporária para continuar disponível após a limpeza.
        $log = Juntar $raiz 'instalacao-presa.log'
        if (-not (Testar-Link $log)) { $script:Log = $log }
        Mensagem "Iniciando a instalação em $raiz"
        try {
            $config = Caminho-Config
            Criar-Pasta ([IO.Path]::GetDirectoryName($config))
            Gravar-Texto $config $raiz
        } catch {
            Mensagem 'Aviso: não foi possível memorizar a pasta de instalação.' 'Yellow'
        }

        Mensagem ''
        Mensagem '[5/6] Instalando os aplicativos...' 'Cyan'
        $extrator = ''
        if ($null -ne $comfyPacote) {
            $extrator = Preparar-Extrator $extratorPacotes $trabalho $sistema.Arquitetura
            Instalar-Pacote 'ComfyUI' $comfyPacote $raiz $trabalho $extrator $selecao
        }
        if ($null -ne $blenderPacote) {
            Instalar-Pacote 'Blender' $blenderPacote $raiz $trabalho $extrator $selecao
        }
        if ($null -eq $comfy) { $comfy = Ler-Comfy (Juntar $raiz 'ComfyUI') }
        if ($null -eq $blender) { $blender = Ler-Blender (Juntar $raiz 'Blender') }
        if ($null -eq $comfy -or $null -eq $blender) { throw 'Não foi possível confirmar a instalação dos aplicativos.' }

        Mensagem ''
        Mensagem '[6/6] Criando iniciadores e atalhos...' 'Cyan'
        [void](Criar-Iniciadores $raiz $comfy $blender $selecao)

        if (@($modelos).Count -gt 0) {
            Mensagem ''
            Mensagem 'Baixando os modelos de imagem opcionais...' 'Cyan'
            Instalar-Modelos $modelos $comfy.Modelos
        }
        $sucesso = $true
        Mensagem ''
        Mensagem "Instalação concluída! Abra o ComfyUI e o Blender pelos atalhos da Área de Trabalho ou pelos iniciadores em $raiz." 'Green'
        if (@($modelos).Count -eq 0 -and $totalModelos -gt 0) {
            Mensagem 'Os modelos opcionais não foram baixados. Para adicioná-los, execute este instalador novamente.'
        }
    } catch {
        $mensagemErro = $_.Exception.Message
        Mensagem '' 
        Mensagem "Erro durante a instalação: $mensagemErro" 'Red'
        Mensagem 'Os aplicativos já instalados foram preservados. Corrija o problema e execute INSTALAR-FERRAMENTAS.bat novamente.' 'Yellow'
        if ($script:Log) { Mensagem "Registro da instalação: $script:Log" }
        throw 'A instalação não foi concluída.'
    } finally {
        if ($trabalho) {
            if ($sucesso) {
                Limpar-Temporario $trabalho
            } else {
                Limpar-Temporario (Juntar $trabalho 'x')
                Mensagem "Os downloads parciais foram mantidos em $trabalho para continuar na próxima execução."
            }
        }
    }
}

function Iniciar {
    $mutex = New-Object System.Threading.Mutex($false, 'Local\PRESA-Instalar-Ferramentas')
    $adquirido = $false
    try {
        try { $adquirido = $mutex.WaitOne(0) }
        catch [System.Threading.AbandonedMutexException] { $adquirido = $true }
        if (-not $adquirido) { throw 'Outro instalador do PRESA já está aberto. Aguarde o término ou feche a outra janela.' }
        Executar-Instalador
    } finally {
        if ($adquirido) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

Iniciar
