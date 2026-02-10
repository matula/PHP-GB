<?php

// Initialize player at center of screen
$player_x = 76;
$player_y = 68;

move_sprite($player_x, $player_y);

while (true) {
    wait_vblank();
    update_inputs();

    if (key_right()) {
        $player_x++;
    }

    if (key_left()) {
        $player_x--;
    }

    if (key_up()) {
        $player_y--;
    }

    if (key_down()) {
        $player_y++;
    }

    move_sprite($player_x, $player_y);
}
