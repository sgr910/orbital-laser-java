# Orbital Laser — Minecraft Java (Fabric 26.3)

Porte do [Orbital Laser](https://github.com/Stink-O/orbital-laser) v0.5.16, de Stink-O, para o Minecraft Java Edition 26.3 com Fabric.

O mod original é escrito em Rust para o Horizon. Este porte roda o próprio código do mod, compilado para WebAssembly, dentro do Minecraft (com [Chicory](https://github.com/dylibso/chicory)), e faz o papel do Horizon: blocos, comandos, sons, rede e os efeitos visuais convertidos para shaders do Minecraft. Construído sobre o primeiro porte para Fabric, de [Ramingen](https://github.com/Ramingen).

## Requisitos

- Minecraft Java 26.3
- Fabric Loader 0.20.1 ou mais novo
- Fabric API
- Funciona com Sodium e Iris

Para jogar em servidor, o mod precisa estar no servidor e em todos os jogadores.

## O que tem

- Os 21 lasers do original, com destruição de terreno, sons e efeitos
- Multiplayer: cada jogador tem o seu laser, e todos veem e ouvem os disparos dos outros
- Eventos aleatórios: lasers caindo sozinhos perto de um jogador sorteado
- Modo letal: os lasers também matam jogadores (ligado por padrão)

## Comandos

**Laser**

| Comando | O que faz |
|---|---|
| `/orbital give` | Pega o designador |
| `/orbital <laser>` | Escolhe o laser pelo nome |
| `/orbital wheel` | Abre a roda de lasers |
| `/orbital stop` | Para o disparo em andamento |
| `/orbital terrain on\|off` | Destruir ou não o terreno |
| `/orbital knockback on\|off` | Ser arremessado pelo impacto |
| `/orbital quality full\|fast\|performance` | Qualidade dos efeitos |
| `/orbital hud on\|off` | Painel na tela |

**Eventos aleatórios e modo letal** (só operador)

| Comando | O que faz |
|---|---|
| `/orbital random on\|off` | Liga ou desliga os eventos |
| `/orbital random now` | Manda um laser agora |
| `/orbital random every <segundos>` | Intervalo (padrão 60) |
| `/orbital random distance <min> <max>` | Distância do jogador (padrão 48–160) |
| `/orbital random lasers all\|<lista>` | Quais lasers caem (padrão: todos) |
| `/orbital random announce on\|off` | Aviso de laser chegando |
| `/orbital lethal on\|off` | Lasers matam jogadores |

Os lasers caem em rodadas embaralhadas: cada um cai uma vez antes de qualquer um se repetir.

**Visual (no próprio PC)**

| Comando | O que faz |
|---|---|
| `/orbitalfx resolution 25\|50\|100\|auto` | Resolução dos efeitos (no `auto`, 25% em vídeo integrado e 100% em placa dedicada) |

Nomes dos lasers: plasma, godly, blackhole, meteor, mothership, downfall, planetkiller, crystalbloom, sinkhole, payload, nuke, rod, supercell, hurricane, tsunami, fold, supervolcano, skybreak, carpetbomb, worldeater, convergence.

## Compilar

Precisa do JDK 25.

```
./gradlew build
```

O jar sai em `build/libs/`.

### O módulo WebAssembly

`src/main/resources/orbital/orbital.wasm` já vem compilado. O código-fonte está em `wasm-mod/` (o mod original, com pequenas mudanças: funções grandes divididas para o Chicory compilar tudo, e o comando `strikeat` usado pelos eventos aleatórios). Para recompilar:

```
cd wasm-mod
cargo build --release --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/orbital_laser.wasm ../src/main/resources/orbital/orbital.wasm
```

Os shaders em `src/client/resources/assets/orbital/shaders/` são gerados a partir dos WGSL do mod pelas ferramentas em `tools/`.

## Problemas conhecidos

- Na primeira vez que cada laser aparece, o jogo prepara os efeitos e pode travar por um tempo. Em vídeo integrado, o World Eater leva alguns minutos.
- O Fold e o World Eater não dobram o mundo como no original.

## Licença

MIT. Veja `LICENSE`, além de `LICENSE-original` e `NOTICE-original` do mod original. Projeto de fã, sem ligação com a Mojang, a Microsoft ou o autor do Horizon.
