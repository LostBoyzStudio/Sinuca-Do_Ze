# Sinuca do Zé

Sinuca 3D para Android feita em Godot 4.4.
**Atenção:** o código ainda não foi executado no Godot. Trate como primeira versão.

## Rodar
1. Abra o Godot 4.4+, clique em Importar e escolha `project.godot`.
2. Aperte F5.

## Gerar o APK
1. Editor > Gerenciar Modelos de Exportação > Baixar e instalar.
2. Instale o JDK 17 e o Android SDK (o Android Studio já traz o SDK).
3. Editor > Configurações do Editor > Exportar > Android: aponte o JDK e o SDK.
4. Projeto > Exportar > Adicionar > Android. Defina o nome do pacote.
5. Exportar Projeto (com "Exportar com Depuração" marcado) e instale o `.apk` no celular.

## Como jogar
Arraste na mesa para mirar, use `<` e `>` para ajuste fino, escolha a força e toque em TACADA.

## Modos
- **Clássico:** Bola 8 casual contra bot (3 níveis). Falta dá bola na mão.
- **Roguelite:** 8 andares. Limpe a mesa antes de acabarem as tacadas, escolha 1 de 3 perks,
  enfrente chefes nos andares 4 e 8. O giz ganho compra melhorias permanentes na Oficina.

## Arquitetura
| Arquivo | Responsabilidade |
|---|---|
| `physics.gd` | Simulação no plano, sem depender de tela: efeito na branca, colisão contínua, previsão da mira e snapshot para a rede |
| `rules.gd` | Regras da Bola 8 |
| `bot.gd` | IA por "bola fantasma" |
| `run.gd` | Corrida, perks, chefes, duelos contra bots (andares pares) e progresso salvo |
| `view.gd` | Mesa, bolas, taco, mira, câmeras (1ª pessoa / aberta / de cima) e reação aos eventos |
| `toon.gd` | Fábrica de malhas cartoon: luz toon + contorno preto |
| `bar.gd` | O buteco: ambiente, móveis, placas, luzes e clima (clássico / roguelite / chefe) |
| `sfx.gd` | Trechos das gravações de `fx/` (tacada, choque, caçapa, triângulo, giz) + sons sintetizados |
| `fx.gd` | Efeitos especiais do roguelite: brilhos, ondas de choque, textos de impacto, confete |
| `main.gd` | Estados, modos (clássico, roguelite, rede), menus, pausa e entrada |
| `hud.gd` | Interface: status, controles da partida e as duas camadas de menu (tela cheia `page()` e janela `popup()`/`dialog()`) |
| `menus.gd` | Telas: tela inicial (modos + dock), Clássico, Rei da Mesa, Multijogador, Oficina, Loja de tacos, Opções, Radiola e perks. Só layout: recebe dados e ações do `main.gd` |
| `ui_kit.gd` | Kit visual: cores, fonte de letreiro, botões, cartões, fichas e ícones desenhados em código |
| `widgets.gd` | Controles de toque: barra de força (puxar e soltar), bola de efeito, roda de ajuste fino |
| `net.gd` | Multijogador sem servidor: salas na mesma Wi-Fi (broadcast) e código de sala pela internet (UPnP) |
| `economy.gd` | Carteira: dinheiro, apostas, cerveja, bebedeira e tacos comprados |
| `skins.gd` | Catálogo da loja de tacos (nome, raridade, preço); os modelos ficam em `view.gd` |
| `pad.gd` | Controle (DualShock e outros): ações no InputMap e detecção de qual aparelho está em uso |

Em **1ª pessoa**, arraste para os lados para girar a mira; o botão "Câm" alterna as câmeras.
