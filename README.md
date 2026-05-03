# Sobreviu a la fabrica dels monstres

Projecte base d'un videojoc 2D de supervivencia i terror inspirat en l'exploracio, l'esquiva d'enemics i la tensio d'un entorn tancat.

## Concepte

Dins d'una fabrica abandonada, un supervivent intenta escapar, trobar una cura o destruir l'origen dels monstres creats per experiments fallits.

## Stack tecnic

- Motor: Godot 4.5
- Tipus de joc: 2D top-down
- Estat actual: prototip inicial amb escena principal, jugador i enemics placeholder

## Com executar-lo

1. Obre el projecte amb Godot.
2. Carrega la carpeta del repositori.
3. Executa l'escena principal.

També pots arrencar-lo per terminal:

```bash
godot --path .
```

## Controls actuals

- `WASD` o fletxes: moure's
- `Shift`: sprint
- `E`: interactuar (placeholder)
- `Esc`: sortir

## Estructura

- `project.godot`: configuracio del projecte
- `scenes/`: escenes Godot
- `scripts/`: logica GDScript
- `docs/`: documentacio de disseny
- `assets/`: recursos visuals i sonors

## Seguents passos

- Definir monstres concrets i habilitats
- Crear sistema de llum, soroll i deteccio
- Afegir puzzles i objectius de partida
- Fer un mapa modular de la fabrica

