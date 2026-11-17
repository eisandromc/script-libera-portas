# LiberaPorta

**Gerencie o acesso a servidores locais pela rede com poucos comandos no Windows.**

Este repositório reúne **duas ferramentas independentes** para Windows 10 e 11:

| Ferramenta | Arquivo | Para que serve |
| --- | --- | --- |
| [LiberaPorta](#1-liberaporta-liberaportabat) | `LiberaPorta.bat` | Utilitário genérico para liberar, fechar, listar e diagnosticar qualquer porta TCP, com menu interativo e redirecionamento de `localhost`. |
| [LiberarReact](#2-liberarreact-liberarreactps1) | `LiberarReact.ps1` | Script PowerShell enxuto, específico para expor servidores **React/Vite** (portas 5173 e 5174 por padrão) na rede local, com diagnóstico voltado ao Vite. |

> ⚠️ **As duas ferramentas precisam ser executadas como administrador** para alterar o Firewall do Windows. Veja [Como liberar a porta (passo a passo)](#como-liberar-a-porta-passo-a-passo) para o LiberarReact.
>
> **Escopo:** acesso pela rede local (LAN). Nenhuma das ferramentas configura roteadores nem publica serviços automaticamente na internet.

## Sumário

- [1. LiberaPorta (`LiberaPorta.bat`)](#1-liberaporta-liberaportabat)
  - [Funcionalidades](#funcionalidades)
  - [Requisitos](#requisitos)
  - [Como usar](#como-usar)
  - [Comandos disponíveis](#comandos-disponíveis)
  - [Exemplo de uso](#exemplo-de-uso)
  - [Como funciona](#como-funciona)
  - [Arquivos de estado e logs](#arquivos-de-estado-e-logs)
  - [Segurança e cuidados](#segurança-e-cuidados)
  - [Solução de problemas](#solução-de-problemas)
  - [Limitações conhecidas](#limitações-conhecidas)
- [2. LiberarReact (`LiberarReact.ps1`)](#2-liberarreact-liberarreactps1)
  - [O que o script faz](#o-que-o-script-faz)
  - [Requisitos do LiberarReact](#requisitos-do-liberarreact)
  - [Como liberar a porta (passo a passo)](#como-liberar-a-porta-passo-a-passo)
  - [Comandos e parâmetros](#comandos-e-parâmetros)
  - [Simulação, portas diferentes e reversão](#simulação-portas-diferentes-e-reversão)
  - [Configuração permanente opcional no Vite](#configuração-permanente-opcional-no-vite)
  - [Se continuar sem acesso](#se-continuar-sem-acesso)
  - [Por que o LiberaPorta pode não bastar para o Vite](#por-que-o-liberaporta-pode-não-bastar-para-o-vite)
  - [Validação e limites do LiberarReact](#validação-e-limites-do-liberarreact)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Referências](#referências)

---

## 1. LiberaPorta (`LiberaPorta.bat`)

O **LiberaPorta** é um utilitário para Windows 10 e 11 que permite **liberar, fechar, listar e diagnosticar portas TCP** usadas por aplicações locais, como servidores de desenvolvimento, APIs e aplicações web. Ele configura regras do Firewall do Windows e, quando necessário, cria um redirecionamento para serviços que escutam apenas em `localhost`.

É distribuído como um **único script híbrido Batch + PowerShell**, sem instalador e sem dependências de terceiros.

> **Versão identificada no código:** 1.1

### Funcionalidades

| Recurso | Descrição |
| --- | --- |
| Liberação de portas | Cria regras de entrada TCP no Firewall do Windows para a porta informada. |
| Fechamento de portas | Remove regras criadas pelo LiberaPorta e redirecionamentos correspondentes; pode identificar permissões de outras regras. |
| Acesso restrito à rede local | Usa `RemoteAddress LocalSubnet` nas regras que cria. |
| Detecção da rede | Identifica o IPv4 de uma interface conectada, dando preferência ao Wi-Fi. |
| Redirecionamento de `localhost` | Usa `netsh interface portproxy` se o serviço estiver escutando apenas em `127.0.0.1`, `::1` ou outro endereço específico. |
| Diagnóstico | Examina processo, endereço de escuta, firewall, redirecionamento e conectividade TCP local. |
| Listagem | Mostra as portas registradas no estado do utilitário. |
| Operações em lote | Aceita várias portas nos comandos `abrir` e `fechar`. |
| Persistência | Mantém um arquivo de estado e um log de operações. |
| Atualização do IP | Ao iniciar novamente o script, tenta atualizar os redirecionamentos registrados caso o IP local tenha mudado. |
| Elevação de privilégios | Solicita execução como administrador quando necessário. |

### Requisitos

- **Windows 10 ou Windows 11**, conforme a verificação implementada no código.
- **Windows PowerShell** e os comandos de rede e firewall fornecidos pelo Windows, incluindo o módulo `NetSecurity` e o utilitário `netsh.exe`.
- **Permissão de administrador** para alterar as configurações do firewall e dos redirecionamentos.
- Conexão de rede ativa, Wi-Fi ou Ethernet, com endereço IPv4 e gateway padrão, para liberar uma porta.
- Para o redirecionamento via `portproxy`, disponibilidade do serviço **Auxiliar IP** (`iphlpsvc`).

Não é necessário instalar Node.js, Python, bibliotecas adicionais ou executar um instalador para usar o utilitário. A aplicação cujas portas serão liberadas deve ser iniciada separadamente.

### Como usar

1. Salve o arquivo `LiberaPorta.bat` em uma pasta de sua preferência.
2. Abra-o com **duplo clique** para acessar o menu interativo ou execute-o pelo **Prompt de Comando** ou pelo **PowerShell**.
3. Autorize a solicitação do Windows (UAC), caso apareça.
4. Selecione a operação e informe uma porta TCP válida, de **1 a 65535**.
5. Para um serviço web em execução, utilize o endereço IPv4 e a porta apresentados pelo utilitário em outro dispositivo da mesma rede local.

#### Menu interativo

| Opção | Ação |
| --- | --- |
| `1` | Liberar uma porta |
| `2` | Fechar uma porta |
| `3` | Listar portas registradas |
| `4` | Diagnosticar uma porta |
| `5` | Fechar todas as portas registradas como liberadas pelo LiberaPorta |
| `0` | Sair |

> **Atenção ao nome do arquivo:** o script recebido chama-se `LiberaPorta.bat`. Alguns textos de ajuda internos mencionam `LiberaPorta.cmd`; nos exemplos deste README é usado o nome efetivo do arquivo fornecido. Os comandos devem ser adaptados se você renomear o arquivo.

### Comandos disponíveis

No **Prompt de Comando (CMD)**, dentro da pasta onde está o arquivo:

```bat
:: Abrir o menu interativo
LiberaPorta.bat

:: Liberar uma porta TCP
LiberaPorta.bat abrir 8080

:: Liberar várias portas TCP
LiberaPorta.bat abrir 5173 8080 3000

:: Fechar uma porta
LiberaPorta.bat fechar 8080

:: Fechar várias portas
LiberaPorta.bat fechar 5173 8080

:: Listar as portas registradas
LiberaPorta.bat listar

:: Diagnosticar uma porta
LiberaPorta.bat diagnostico 5173

:: Fechar todas as portas gerenciadas pelo utilitário
LiberaPorta.bat fechartodas

:: Exibir a ajuda
LiberaPorta.bat ajuda
```

No **PowerShell**, se estiver na mesma pasta, prefixe o nome do script com `./` ou `.\`:

```powershell
.\LiberaPorta.bat abrir 5173
.\LiberaPorta.bat diagnostico 5173
.\LiberaPorta.bat fechar 5173
```

**Aliases aceitos pelo código:** `liberar`/`open` para `abrir`; `close` para `fechar`; `list` para `listar`; `diag` para `diagnostico`; `closeall` para `fechartodas`; `help`, `/?` e `-h` para `ajuda`.

**Importante:** na execução por linha de comando, o modo é não interativo para as operações de abrir/fechar. Portanto, não solicita as mesmas confirmações do menu, inclusive para portas consideradas sensíveis ou para a desativação temporária de regras que bloqueiam o executável. Confira os argumentos antes de executar.

### Exemplo de uso

Imagine uma aplicação web de desenvolvimento executando na porta `5173` de um computador Windows.

1. **Inicie a aplicação** com o comando apropriado ao seu projeto.
2. No computador que hospeda a aplicação, abra o LiberaPorta e escolha **Liberar porta**, informando `5173`, ou execute:

   ```bat
   LiberaPorta.bat abrir 5173
   ```

3. Anote o endereço mostrado pelo script. **Exemplo ilustrativo** (o IP real é detectado na execução):

   ```text
   http://192.168.1.25:5173
   ```

4. Em outro computador ou celular conectado à mesma rede local, tente abrir o endereço no navegador.
5. Ao concluir o uso, remova a liberação criada:

   ```bat
   LiberaPorta.bat fechar 5173
   ```

O LiberaPorta também tenta copiar a URL apresentada para a área de transferência. **Liberar o firewall não inicia a aplicação**: a porta só responderá se houver um serviço ativo e acessível.

### Como funciona

O arquivo combina duas partes:

1. **Batch (CMD):** verifica o privilégio administrativo, solicita elevação via UAC se necessário e inicia o PowerShell.
2. **PowerShell:** detecta sistema e interface de rede, verifica a porta informada, administra regras do firewall, configura redirecionamento quando necessário e registra o estado.

#### Quando a aplicação escuta na rede

Se o serviço já estiver vinculado ao endereço de rede ou a todas as interfaces (por exemplo, `0.0.0.0`), o utilitário pode liberar o tráfego TCP de entrada por uma regra de firewall.

#### Quando a aplicação escuta apenas em localhost

Se o serviço estiver vinculado a `127.0.0.1` ou `::1`, o utilitário tenta criar um **portproxy**, encaminhando conexões destinadas ao IPv4 da rede para o endereço em que a aplicação escuta. Isso utiliza o serviço **Auxiliar IP** do Windows.

#### Nome e escopo das regras

As regras criadas pelo projeto seguem o padrão:

```text
LiberaPorta-TCP-<PORTA>
```

A regra é de **entrada**, protocolo **TCP**, ação **Allow**, endereço remoto **LocalSubnet** e perfil **Any**. O grupo registrado no firewall é `LiberaPorta`.

Esse escopo não significa isolamento absoluto: outros dispositivos da sub-rede local podem conseguir conectar-se ao serviço, e regras existentes do Windows também influenciam o resultado.

### Arquivos de estado e logs

O script utiliza a pasta:

```text
C:\ProgramData\LiberaPorta\
```

| Arquivo | Finalidade |
| --- | --- |
| `estado.json` | Guarda as portas gerenciadas, endereços IP, modo de liberação, redirecionamentos, regras de bloqueio temporariamente desativadas e outros dados necessários para tentar reverter as alterações. |
| `liberaporta.log` | Registra operações e erros com data e hora. |

A pasta é criada automaticamente quando o utilitário é executado. Para manter o histórico de alterações e o mecanismo de reversão, evite excluir manualmente o `estado.json` enquanto houver regras gerenciadas ativas.

### Segurança e cuidados

- **Use apenas em redes confiáveis.** Uma porta liberada para `LocalSubnet` pode ser acessível por outros equipamentos da mesma sub-rede.
- **Não é uma ferramenta de publicação na internet.** Não configura NAT, encaminhamento de portas no roteador, DNS ou HTTPS.
- **Não cria autenticação ou criptografia.** A segurança dos dados, das rotas e das credenciais continua sendo responsabilidade da aplicação exposta.
- **Exige privilégios elevados.** O script altera regras do firewall e pode configurar `portproxy` ou iniciar o serviço `iphlpsvc`.
- **Portas sensíveis exigem atenção especial.** O código avisa sobre portas normalmente associadas a FTP, SSH, Telnet, RPC, NetBIOS, SMB, Área de Trabalho Remota e WinRM, mas não impede sua liberação. Evite expor esses serviços sem uma política de segurança apropriada.
- **Regras externas podem interferir.** Ao fechar uma porta pelo menu, o utilitário identifica algumas regras de outros programas e pode oferecer sua desativação. Isso pode interromper o acesso de outras aplicações; avalie antes de confirmar.
- **O fechamento não encerra o servidor.** O comando remove configurações de acesso gerenciadas, sem desligar o processo que está escutando na porta.
- **Revise operações em lote.** O modo não interativo pode desativar temporariamente regras de bloqueio de programa sem perguntar e, no fechamento, não desativa automaticamente regras externas que ainda permitam o acesso.

### Solução de problemas

#### O endereço abre no próprio computador, mas não em outro dispositivo

Verifique se ambos estão na mesma rede local, se o IP apresentado está correto e se o roteador ou ponto de acesso utiliza **isolamento de clientes (AP isolation)**. Em redes corporativas, a política de segurança pode impedir a comunicação entre dispositivos.

Execute um diagnóstico:

```bat
LiberaPorta.bat diagnostico 5173
```

#### A porta foi liberada, mas não responde

Confirme que a aplicação realmente está em execução na porta informada. O utilitário pode criar uma regra de firewall mesmo quando nenhum processo está escutando. Se a aplicação foi iniciada depois, execute novamente a liberação ou o diagnóstico para verificar se é necessário configurar redirecionamento.

#### O redirecionamento de localhost não funciona

Confira se o serviço **Auxiliar IP (`iphlpsvc`)** está disponível, se a aplicação está escutando no endereço e na porta esperados e se há restrições adicionais de firewall. O diagnóstico mostra se o utilitário reconhece o redirecionamento.

#### O IP do computador mudou

Ao iniciar novamente, o LiberaPorta tenta sincronizar o IP registrado e refazer os redirecionamentos sob seu controle. Essa atualização **não é um serviço de monitoramento contínuo em segundo plano**.

#### A porta ainda está acessível após usar `fechar`

Pode haver uma regra de entrada criada por outra aplicação, por um administrador ou por uma política da organização. O LiberaPorta tenta identificar algumas dessas regras; fechar a porta no utilitário não garante revogação de todas as permissões possíveis. Faça a verificação também pelo Firewall do Windows e pela configuração do próprio serviço.

### Limitações conhecidas

- Gerencia **portas TCP**, não regras UDP.
- Seleciona uma interface de rede principal e prioriza Wi-Fi; redes com múltiplos adaptadores, VPNs ou interfaces virtuais podem exigir verificação adicional.
- A detecção da rede usada para liberar portas depende de **IPv4 com gateway padrão**.
- O redirecionamento é implementado pelo **portproxy do Windows**, com suas restrições próprias.
- O teste de conectividade implementado é uma **conexão TCP ao IP local**. Ele não substitui o teste real a partir de outro dispositivo e não valida respostas HTTP, HTTPS ou a segurança da aplicação.
- O estado é sincronizado **na execução**; não há um agente residente monitorando mudanças na rede.
- O comando `fechartodas` processa as portas registradas pelo LiberaPorta ou identificadas em seu grupo de regras, não todas as portas abertas no sistema.
- O código foi documentado por **inspeção estática**. A execução efetiva no Windows 10/11 e os cenários de firewall e redirecionamento ainda precisam ser validados em ambiente de teste.

---

## 2. LiberarReact (`LiberarReact.ps1`)

Script PowerShell complementar, focado em **disponibilizar servidores de desenvolvimento React/Vite** executados diretamente no Windows 10/11 (Node instalado no Windows, não no WSL) para outras máquinas da rede local.

Ele é **independente do LiberaPorta**: não usa o arquivo de estado nem os logs do `LiberaPorta.bat`, não cria `portproxy` e não altera regras criadas por ele.

### O que o script faz

| Ação | O que acontece | Precisa de admin? |
| --- | --- | --- |
| `abrir` | Cria (ou atualiza) regras de entrada **TCP** nas portas informadas, origem `LocalSubnet`, em **todos os perfis de rede** (Domínio, Privado e Público). Depois executa o diagnóstico. | **Sim** |
| `fechar` | Remove **apenas** as regras do grupo `Perestroika-ReactLAN` das portas informadas. Não encerra processos. | **Sim** |
| `diagnostico` (padrão) | Mostra perfis de rede, quem está escutando em cada porta (endereço, PID, processo), regras de bloqueio do executável, a regra do script, URLs candidatas por interface e os `portproxy` existentes (somente leitura). | Não |

Detalhes das regras criadas:

- Nome: `Perestroika-ReactLAN-TCP-<porta>` — Grupo: `Perestroika-ReactLAN` — Exibição: `ReactLAN TCP <porta>`.
- `RemoteAddress LocalSubnet`, `EdgeTraversalPolicy Block`, armazenadas no `PersistentStore`.
- O script é **repetível**: executar `abrir` de novo apenas atualiza as regras existentes.
- Se já existir uma regra com o mesmo nome em **outro grupo**, o script para sem alterá-la.
- Não altera a categoria da rede, não desliga o firewall e não desativa regras de terceiros.

### Requisitos do LiberarReact

- Windows 10 ou 11 com **Windows PowerShell 5.1** ou superior e o módulo `NetSecurity`.
- **PowerShell aberto como administrador** para `abrir` e `fechar`.
- Node.js e o projeto React/Vite instalados **no Windows**.
- Script npm `dev` que execute o Vite (padrão em projetos criados com `npm create vite`).

### Como liberar a porta (passo a passo)

> ⚠️ **Importante: é obrigatório executar como administrador.**
> Alterar o Firewall do Windows exige privilégios elevados. Se o PowerShell não estiver elevado, o script interrompe com a mensagem
> `Abra o PowerShell como administrador para abrir ou fechar regras.`
> Apenas o `diagnostico` e a simulação com `-WhatIf` funcionam sem administrador.

#### 1. Abra o PowerShell como administrador

- Pressione `Win`, digite **PowerShell**, clique com o botão direito em **Windows PowerShell** e escolha **Executar como administrador**.
- Confirme o aviso do Controle de Conta de Usuário (UAC).
- O título da janela deve começar com **Administrador:**.
- Navegue até a pasta do script:

```powershell
cd C:\caminho\para\script-libera-portas
```

#### 2. Libere as portas no firewall

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\LiberarReact.ps1 abrir
```

- Cria as regras TCP **5173** e **5174** para `LocalSubnet` em todos os perfis, **inclusive Público** — use apenas em rede confiável.
- O `-ExecutionPolicy Bypass` vale somente para esse processo; políticas da organização (GPO) podem impedir a execução.

#### 3. Inicie o Vite escutando na rede

Use um terminal **normal** (sem administrador), dentro da pasta do projeto React.

Pare o servidor anterior com `Ctrl+C` e execute:

```powershell
npm run dev -- --host 0.0.0.0 --port 5173 --strictPort
```

- `--host 0.0.0.0` faz o Vite escutar em todas as interfaces, e não apenas em `localhost`. **Esta costuma ser a causa principal de o acesso não funcionar.**
- `--strictPort` faz o Vite encerrar se a porta estiver ocupada, em vez de mudar silenciosamente para outra.
- Para uma segunda aplicação, use outro terminal/pasta e `--port 5174`.
- Mantenha o terminal do Vite aberto. **Não** é necessário executar o Vite como administrador.

#### 4. Rode o diagnóstico com o Vite em execução

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\LiberarReact.ps1 diagnostico
```

Confira se a porta aparece escutando em `0.0.0.0` (ou no IP da rede), e não só em `127.0.0.1`/`::1`, e anote a **URL candidata** da interface conectada à mesma rede do outro computador.

#### 5. Acesse de outra máquina da mesma rede

Abra `http://IP_DO_WINDOWS:5173` (ou `:5174`). Use o IPv4 da interface conectada a essa rede — `0.0.0.0` é endereço de escuta, **não** URL de destino.

### Comandos e parâmetros

| Parâmetro | Valores | Padrão |
| --- | --- | --- |
| `Acao` (posicional) | `abrir`, `diagnostico`, `fechar` | `diagnostico` |
| `-Portas` | Uma ou mais portas de 1 a 65535 | `5173,5174` |
| `-WhatIf` | Simula sem alterar nada | — |

### Simulação, portas diferentes e reversão

```powershell
# Simular (não altera o firewall, não exige admin)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\LiberarReact.ps1 abrir -WhatIf

# Dentro de um PowerShell (admin) com execução de scripts permitida:
.\LiberarReact.ps1 abrir -Portas 5173,5174,8080
.\LiberarReact.ps1 fechar
```

- `fechar` remove apenas as regras `Perestroika-ReactLAN` das portas informadas. **Se usou portas diferentes, passe a mesma lista ao fechar.**
- Outras regras (de outros programas ou do LiberaPorta) podem continuar permitindo o acesso.
- O script escreve mensagens no console. Para guardar um registro, use `Start-Transcript` antes e `Stop-Transcript` depois da execução.

### Configuração permanente opcional no Vite

Para não precisar passar os parâmetros toda vez, adicione apenas o bloco `server` ao `defineConfig` já existente em `vite.config.js`/`vite.config.ts`, preservando plugins e demais configurações:

```js
server: {
  host: '0.0.0.0',
  port: 5173,
  strictPort: true
}
```

Para acesso por IPv4, o Vite permite IPs por padrão; não é necessário `allowedHosts: true` nem `cors: true`.

### Se continuar sem acesso

- **Escuta em `127.0.0.1` ou `::1`:** reinicie o Vite com `--host 0.0.0.0`.
- **Nenhuma escuta:** inicie o projeto e confira a porta e os erros no terminal.
- **Porta ocupada:** consulte o PID no diagnóstico. Não encerre processos sem identificá-los.
- **Escuta na rede, mas bloqueio do `node.exe`:** revise a regra de bloqueio, seu perfil e escopo no *Firewall do Windows com Segurança Avançada*. O script não desativa regras de terceiros, e regras explícitas de bloqueio prevalecem sobre permissões.
- **Teste na outra máquina:** `Test-NetConnection IP_DO_WINDOWS -Port 5173`. TCP positivo não comprova resposta HTTP; abra também a página.
- **TCP falha:** confira IP, mesma rede, isolamento de clientes no Wi-Fi, VPN, firewall de terceiros (antivírus) e política corporativa.
- **TCP funciona, mas HTTP falha:** registre a mensagem do navegador, o status HTTP e a saída do terminal do Vite.
- **Proxies antigos:** o diagnóstico mostra `netsh interface portproxy show all`. O `LiberaPorta.bat` pode ter criado um listener no mesmo IP/porta, o que pode conflitar com a nova escuta do Vite. Revise a necessidade antes de removê-lo (por exemplo, com `LiberaPorta.bat fechar 5173`); o LiberarReact não o modifica.
- **Página abre, mas a API falha:** `localhost` no navegador do colega aponta para o computador dele. Use uma URL de backend acessível pela rede ou configure `server.proxy` no Vite; CORS e firewall do backend precisam de verificação própria.
- **WSL2, Docker e máquinas virtuais:** verifique também o encaminhamento/publicação de portas do respectivo ambiente.

### Por que o LiberaPorta pode não bastar para o Vite

Pela análise estática do `LiberaPorta.bat`:

- O código já cria regras TCP e tenta `portproxy` para `localhost` IPv4/IPv6.
- `Get-StatusPorta` pode marcar a porta como **Liberada** quando não existe nenhum processo escutando, ou quando há uma regra *Allow* sem considerar bloqueios explícitos do programa.
- Nesse caso, `Open-Porta` retorna cedo, antes do trecho que examina bloqueios — o que pode produzir mensagem de sucesso sem acesso real.
- O Apache funcionar na 8080 não comprova o bind nem as permissões do processo Node nas portas do Vite.

**Hipótese principal:** o Vite escutando apenas em `localhost`. Confirme com o `diagnostico` no Windows.

### Validação e limites do LiberarReact

- Revisão estática do código feita fora do Windows. Sintaxe pelo parser do PowerShell, alterações de firewall, reversão e acesso entre máquinas ainda estão **pendentes de teste no Windows**.
- O script não considera que uma regra de firewall equivale a acesso confirmado: regra + escuta não comprovam acesso remoto; confirme pelo navegador da outra máquina.
- Nenhum software é instalado, nenhuma regra externa é desativada e nenhum projeto React é editado.

---

## Estrutura do projeto

```text
script-libera-portas/
├── LiberaPorta.bat    # Utilitário genérico de portas (Batch + PowerShell)
├── LiberarReact.ps1   # Liberação e diagnóstico para React/Vite (PowerShell)
└── README.md          # Documentação do projeto
```

## Referências

- VITE. *Server Options*. <https://vite.dev/config/server-options>
- VITE. *Command Line Interface*. <https://vite.dev/guide/cli>
- MICROSOFT. *New-NetFirewallRule*. Microsoft Learn. <https://learn.microsoft.com/en-us/powershell/module/netsecurity/new-netfirewallrule>

---

**LiberaPorta 1.1 + LiberarReact** — utilitários para facilitar o acesso a servidores locais durante desenvolvimento, demonstrações e testes em redes confiáveis.
