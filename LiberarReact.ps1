#requires -Version 5.1

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('abrir', 'diagnostico', 'fechar')]
    [string]$Acao = 'diagnostico',
    [ValidateRange(1, 65535)]
    [int[]]$Portas = @(5173, 5174)
)
$ErrorActionPreference = 'Stop'
try {
    if ($env:OS -ne 'Windows_NT') { throw 'Execute no Windows, com o Node instalado diretamente no Windows.' }
    Import-Module NetSecurity -ErrorAction Stop
    if ($Acao -ne 'diagnostico' -and -not $WhatIfPreference) {
        $identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identidade)
        if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
            throw 'Abra o PowerShell como administrador para abrir ou fechar regras.'
        }
    }
    $Portas = @($Portas | Sort-Object -Unique)
    foreach ($porta in $Portas) {
        $nome = "Perestroika-ReactLAN-TCP-$porta"
        $regra = Get-NetFirewallRule -PolicyStore PersistentStore -Name $nome -ErrorAction SilentlyContinue
        if ($regra -and $regra.Group -ne 'Perestroika-ReactLAN') {
            throw "A regra $nome pertence a outro grupo. Nenhuma alteracao feita nela."
        }
        if ($Acao -eq 'abrir' -and $PSCmdlet.ShouldProcess("TCP $porta / LocalSubnet", 'Criar ou atualizar regra de entrada')) {
            $opcoes = @{
                Direction = 'Inbound'; Protocol = 'TCP'; LocalPort = "$porta"
                RemoteAddress = 'LocalSubnet'; Profile = 'Any'; Action = 'Allow'
                Enabled = 'True'; EdgeTraversalPolicy = 'Block'; PolicyStore = 'PersistentStore'
            }
            if ($regra) {
                Set-NetFirewallRule -Name $nome @opcoes | Out-Null
            } else {
                New-NetFirewallRule -Name $nome -DisplayName "ReactLAN TCP $porta" `
                    -Group 'Perestroika-ReactLAN' -Description 'Acesso TCP da sub-rede local para desenvolvimento React/Vite.' @opcoes | Out-Null
            }
            Write-Host "Regra configurada: TCP $porta, origem LocalSubnet, todos os perfis."
        }
        if ($Acao -eq 'fechar' -and $regra -and $PSCmdlet.ShouldProcess($nome, 'Remover regra propria')) {
            $regra | Remove-NetFirewallRule
            Write-Host "Regra propria removida: $nome"
        }
    }
    if ($Acao -eq 'fechar') {
        Write-Host 'Outras regras e redirecionamentos existentes podem continuar permitindo acesso.'
        exit 0
    }
    if ($WhatIfPreference) { exit 0 }
    Write-Host "`nPerfis de rede:"
    Get-NetConnectionProfile | Select-Object InterfaceAlias, NetworkCategory | Format-Table -AutoSize
    $ips = @(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.AddressState -eq 'Preferred' -and $_.IPAddress -notmatch '^(127\.|169\.254\.)'
    })
    foreach ($porta in $Portas) {
        Write-Host "`n=== Porta $porta ==="
        $escutas = @(Get-NetTCPConnection -State Listen -LocalPort $porta -ErrorAction SilentlyContinue)
        if (-not $escutas) {
            Write-Warning "Nenhum processo escutando. Inicie o Vite: npm run dev -- --host 0.0.0.0 --port $porta --strictPort"
        } else {
            $escutas | Select-Object LocalAddress, LocalPort, OwningProcess | Format-Table -AutoSize
            $externas = @($escutas | Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') })
            if (-not $externas) {
                Write-Warning "Escuta apenas local. Reinicie com: npm run dev -- --host 0.0.0.0 --port $porta --strictPort"
            }
            foreach ($processoId in @($escutas.OwningProcess | Sort-Object -Unique)) {
                $proc = Get-Process -Id $processoId -ErrorAction SilentlyContinue
                if ($proc) { Write-Host "Processo: $($proc.ProcessName) / PID $processoId" }
                if ($proc -and $proc.Path) {
                    $bloqueios = @(Get-NetFirewallRule -PolicyStore ActiveStore -Direction Inbound -Action Block -Enabled True |
                        Get-NetFirewallApplicationFilter | Where-Object {
                            [Environment]::ExpandEnvironmentVariables($_.Program) -eq $proc.Path
                        } | Get-NetFirewallRule)
                    if ($bloqueios) {
                        Write-Warning 'Regras de bloqueio do executavel encontradas. Verifique perfil e filtros com o administrador; nao foram alteradas.'
                        $bloqueios | Select-Object Name, DisplayName, Profile | Format-Table -AutoSize
                    }
                }
            }
        }
        Get-NetFirewallRule -PolicyStore ActiveStore -Name "Perestroika-ReactLAN-TCP-$porta" -ErrorAction SilentlyContinue |
            Select-Object DisplayName, Enabled, Profile, Action | Format-Table -AutoSize
        foreach ($ip in $ips) {
            Write-Host "URL candidata ($($ip.InterfaceAlias)): http://$($ip.IPAddress):$porta"
        }
    }
    Write-Host "`nRedirecionamentos existentes (somente leitura):"
    & netsh.exe interface portproxy show all
    Write-Host 'Escolha o IPv4 da mesma rede do outro computador; VPNs e adaptadores virtuais tambem podem aparecer.'
    Write-Host 'Na OUTRA maquina, teste: Test-NetConnection IP_DO_SERVIDOR -Port 5173'
    Write-Host 'Regra e escuta nao comprovam acesso remoto. Confirme pelo navegador da outra maquina.'
} catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
}
