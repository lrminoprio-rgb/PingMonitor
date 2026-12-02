# PingMonitor (WoW 1.12 / Azeroth Survivors)

A lightweight, minimalist, and highly customizable latency (**MS**) and framerate (**FPS**) monitor built natively for **World of Warcraft 1.12 (Lua 5.0)** and **Azeroth Survivors**.

---

## ✨ Features

* **Real-Time Latency & FPS:** Color-coded values (Green, Yellow, Red) with crisp outlined text and optional dark background.
* **Co-op & Network Modes:** Automatically detects party/raid sessions (`[CO-OP]`), displays the room host in the tooltip, warns on latency spikes (`[!]`), and lets you toggle between combined `Ping` or split `Local` and `World` MS.
* **Full Visual Customization:**
  * Resize text smoothly from `10px` to `28px` without shifting its screen anchor.
  * Switch between native client fonts (`Friz Quadrata`, `Arial Narrow`, `Morpheus`, `Skurri`).
  * Customize label colors (`Gold`, `White`, `Cyan`, `Orange`, `Light Gray`).
  * Toggle individual visibility for Ping, FPS, custom tooltip, and minimap button.
* **Session Telemetry & Memory Management:**
  * Tracks **Peak Max Ping** and **Lowest Min FPS** during your run.
  * Displays current Lua AddOn memory usage (`MB`) with a one-click **Garbage Collection** button (`collectgarbage()`) to prevent micro-stutters during long runs.
* **UI Compatibility:** Uses a standalone custom tooltip frame so it never conflicts with `SurvivorsDragonUI` tooltip anchors.

---

## 📦 Installation

### Via SurvivorsForge
1. Open **SurvivorsForge** and add this GitHub repository URL (or import the `PingMonitor.zip` from the Releases page).
2. Click **Install** and restart or `/reload` your game client.

### Manual Installation
1. Download the latest `PingMonitor.zip` (or clone this repository).
2. Extract the **`PingMonitor`** folder into your game's AddOns directory:
   ```text
   <WoW_Directory>\Interface\AddOns\PingMonitor\
   ```
3. Ensure the folder contains `PingMonitor.toc` and `PingMonitor.lua` directly inside it.
4. Restart the game or type `/reload` in chat.

---

## ⚙️ Commands & Controls

* **`/ping`** or **`/pingui`** — Opens or closes the configuration panel.
* **`/ping toggle`** — Quickly shows or hides the on-screen monitor.
* **Left-Click & Drag** — Moves the display anywhere on screen (when unlocked) or drags the minimap button around the minimap border.
* **Mouse Hover** — Displays session telemetry (Host, Max Ping, Min FPS, and AddOn RAM usage) right at your cursor.

---
---

# PingMonitor (Português)

Monitor leve, minimalista e personalizável de latência (**MS**) e taxa de quadros (**FPS**), desenvolvido nativamente para **World of Warcraft 1.12 (Lua 5.0)** e **Azeroth Survivors**.

---

## ✨ Recursos

* **Ping e FPS em Tempo Real:** Valores coloridos dinamicamente (Verde, Amarelo, Vermelho) com contorno nítido para leitura sem fundo e opção de fundo escuro.
* **Suporte a Co-op e Rede:** Detecta automaticamente partidas em grupo (`[CO-OP]`), exibe o Host da sala na caixa de informações, alerta sobre picos de lag (`[!]`) e permite escolher entre exibir `Ping` único ou `Local` e `World` separados.
* **Personalização Visual Completa:**
  * Ajuste o tamanho da fonte de `10` a `28` sem deslocar o texto do ponto fixado na tela.
  * Alterne entre fontes nativas do cliente (`Friz Quadrata`, `Arial Narrow`, `Morpheus`, `Skurri`).
  * Escolha a cor dos rótulos (`Dourado`, `Branco`, `Ciano`, `Laranja`, `Cinza Claro`).
  * Ative ou oculte separadamente Ping, FPS, tooltip de telemetria e ícone do minimapa.
* **Telemetria da Sessão e Limpeza de Memória:**
  * Registra o **Pico Máximo de Ping** e o **FPS Mínimo** da partida (com botão para zerar os picos).
  * Exibe o consumo de memória RAM dos AddOns (`MB`) com botão para executar a limpeza nativa do Lua (`collectgarbage()`) e evitar engasgos em partidas longas.
* **Compatibilidade Total:** Utiliza uma caixa de dica própria que não interfere na âncora de tooltips do `SurvivorsDragonUI`.

---

## 📦 Instalação

### Pelo SurvivorsForge
1. Abra o **SurvivorsForge** e adicione o link deste repositório do GitHub (ou importe o arquivo `PingMonitor.zip` da aba *Releases*).
2. Clique em **Install** e digite `/reload` dentro do jogo.

### Instalação Manual
1. Baixe o arquivo `PingMonitor.zip` mais recente.
2. Extraia a pasta **`PingMonitor`** para o diretório de AddOns do seu cliente:
   ```text
   <Pasta_do_WoW>\Interface\AddOns\PingMonitor\
   ```
3. Certifique-se de que os arquivos `PingMonitor.toc` e `PingMonitor.lua` estejam diretamente dentro da pasta `PingMonitor`.
4. Abra o jogo ou digite `/reload` no chat.

---

## ⚙️ Comandos e Controles

* **`/ping`** ou **`/pingui`** — Abre ou fecha a janela de configurações.
* **`/ping toggle`** — Mostra ou esconde rapidamente o texto na tela.
* **Clique Esquerdo e Arraste** — Move o monitor pela tela (quando destravado) ou gira o botão ao redor do minimapa.
* **Passar o Mouse** — Abre a telemetria da sessão (Host, Max Ping, Min FPS e Memória Lua) diretamente na ponta do cursor.

---

## 📄 License

Open-source for the **Azeroth Survivors** community. Feel free to inspect, fork, and submit improvements.