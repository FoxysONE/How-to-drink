# Build mode (V0.6)
Key B inside the saloon (gamepad: D-pad up). Furniture is bought in the general store (Furniture tab) and goes to a stock; placing uses the stock, storing returns it.

| Action | Keyboard | Gamepad |
|---|---|---|
| Place | interact (E / click) | X |
| Rotate (15 deg, 90 deg with grid) | R | D-pad down |
| Grid + wall magnet on/off | V | right stick click |
| Material finish (4) | F | D-pad right |
| Next / previous item | Tab, wheel | right bumper |
| Grab (move) the piece under the crosshair | Q (A on AZERTY) | Y |
| Store it | X | B |
| Undo / redo | Z / Y | D-pad left / - |
| Exit | B | D-pad up |

Rules: floor pieces need floor inside the room and no overlap with a collider (physics box query); wall pieces stick to the wall under the crosshair, facing into the room, 1.2-2.7 m high, 1 per spot. Solid pieces get a collider; after each placement the navmesh is rebaked and the piece is refused (and removed) if it makes any table seat unreachable from the west gate. Rugs and wall pieces never block.
Saves: `placed` list (id, item, position, rotation, finish). V0.5 slot layouts are converted on load.
Known limits: wall pieces can overlap windows/doors (no window collider); the NPC reachability check covers customer seats, not the bar-back working area; no multi-select.
