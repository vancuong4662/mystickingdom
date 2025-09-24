#region MOVEMENTS SYSTEM
// Movement input
if keyboard_check(key_up)
{
    moving_ver_fact = -1
}
else if keyboard_check(key_down)
{
    moving_ver_fact = 1
}
else
{
    moving_ver_fact = 0
}

if keyboard_check(key_left)
{
    moving_hor_fact = -1
}
else if keyboard_check(key_right)
{
    moving_hor_fact = 1
}
else
{
    moving_hor_fact = 0
}

// Update nudge cooldown
if (nudge_cooldown > 0) {
    nudge_cooldown -= 1;
}

// Checking block collisions (with obj_block)
// Only check horizontal collision if there's horizontal movement
var inst_block_check = noone;
if (moving_hor_fact != 0) {
    inst_block_check = instance_place(x + moving_hor_fact * moving_spd, y, obj_block);
}
var inst_block_neighbor = noone;
if (inst_block_check != noone)
{
    // Snap to the block's edge
    if (moving_hor_fact == -1) // Moving left
    {
        x = inst_block_check.x + inst_block_check.sprite_width / 2 + hitbox_width / 2;
    }
    else if (moving_hor_fact == 1) // Moving right
    {
        x = inst_block_check.x - inst_block_check.sprite_width / 2 - hitbox_width / 2;
    }
    // Store original input before stopping movement
    var original_input_ver = (keyboard_check(key_up) ? -1 : (keyboard_check(key_down) ? 1 : 0));
    var original_input_hor = (keyboard_check(key_left) ? -1 : (keyboard_check(key_right) ? 1 : 0));
    
    // Stop horizontal movement
    moving_hor_fact = 0

    // If not moving vertically AND not trying to move vertically, try to nudge around the block
    if moving_ver_fact == 0 && original_input_ver == 0
    {
        // Check if continuing in the original input direction would still hit a block
        var still_blocked = (original_input_hor != 0) && (instance_place(x + original_input_hor * moving_spd, y, obj_block) != noone);
        
        // Also check if we're currently nudging and should continue
        var should_continue_nudging = (nudge_cooldown > 0) && (last_nudge_direction_y != 0) && 
                                     (instance_place(x + original_input_hor * moving_spd, y, obj_block) != noone);
        
        // Nudge if we're blocked OR if we should continue an existing nudge
        if (still_blocked || should_continue_nudging) {
            // Smart edge detection logic for HORIZONTAL collision (need to nudge UP/DOWN)
            
            // Check if there are adjacent blocks above and below the blocking block
            var has_top_neighbor = (instance_position(inst_block_check.x, inst_block_check.y - global.grid_size, obj_block) != noone);
            var has_bottom_neighbor = (instance_position(inst_block_check.x, inst_block_check.y + global.grid_size, obj_block) != noone);
            
            var chosen_direction = 0;
            nudge_speed = moving_spd;
            
            // Case 1: One side has no adjacent block, other side has
            if (!has_top_neighbor && has_bottom_neighbor) {
                chosen_direction = -1; // Go UP (no neighbor on top = shorter edge)
                if (y - nudge_speed <= inst_block_check.y - global.grid_size) {
                    y = inst_block_check.y - global.grid_size;
                    nudge_speed = 0;
                }
            } else if (has_top_neighbor && !has_bottom_neighbor) {
                chosen_direction = 1; // Go DOWN (no neighbor on bottom = shorter edge)
                if (y + nudge_speed >= inst_block_check.y + global.grid_size) {
                    y = inst_block_check.y + global.grid_size;
                    nudge_speed = 0;
                }
            }
            // Case 2: Both sides have no adjacent blocks
            else if (!has_top_neighbor && !has_bottom_neighbor) {
                // Check which edge of the block the player is closer to
                var block_top_edge = inst_block_check.y - global.grid_size / 2;
                var block_bottom_edge = inst_block_check.y + global.grid_size / 2;
                var distance_to_top_edge = abs(y - block_top_edge);
                var distance_to_bottom_edge = abs(y - block_bottom_edge);
                
                nudge_speed = moving_spd;
                if (distance_to_top_edge <= distance_to_bottom_edge) {
                    chosen_direction = -1; // Go UP
                    if (y - nudge_speed <= inst_block_check.y - global.grid_size) {
                        y = inst_block_check.y - global.grid_size;
                        nudge_speed = 0;
                    }
                } else {
                    chosen_direction = 1; // Go DOWN
                    if (y + nudge_speed >= inst_block_check.y + global.grid_size) {
                        y = inst_block_check.y + global.grid_size;
                        nudge_speed = 0;
                    }
                }
            }
            // Case 3: Both sides have adjacent blocks - count chain length
            else {
                nudge_speed = moving_spd;
                // Count chain length upward
                var top_chain_count = 0;
                var check_y = inst_block_check.y - global.grid_size;
                while (instance_position(inst_block_check.x, check_y, obj_block) != noone) {
                    top_chain_count++;
                    check_y -= global.grid_size;
                }
                
                // Count chain length downward
                var bottom_chain_count = 0;
                check_y = inst_block_check.y + global.grid_size;
                while (instance_position(inst_block_check.x, check_y, obj_block) != noone) {
                    bottom_chain_count++;
                    check_y += global.grid_size;
                }
                
                if (top_chain_count < bottom_chain_count) {
                    chosen_direction = -1; // Go UP (shorter chain)
                } else if (bottom_chain_count < top_chain_count) {
                    chosen_direction = 1; // Go DOWN (shorter chain)
                } else {
                    // Equal chain lengths - use distance to block edges like Case 2
                    var block_top_edge = inst_block_check.y - global.grid_size / 2;
                    var block_bottom_edge = inst_block_check.y + global.grid_size / 2;
                    var distance_to_top_edge = abs(y - block_top_edge);
                    var distance_to_bottom_edge = abs(y - block_bottom_edge);
                    
                    if (distance_to_top_edge <= distance_to_bottom_edge) {
                        chosen_direction = -1; // Go UP
                    } else {
                        chosen_direction = 1; // Go DOWN
                    }
                }
            }
            
            // Apply the chosen direction
            if (chosen_direction != 0) {
                moving_ver_fact = chosen_direction;
                last_nudge_direction_y = chosen_direction;
                nudge_cooldown = 1;
                
                // Check if next nudge movement would clear the obstacle
                var next_pos_y = y + chosen_direction * moving_spd * nudge_speed;
                var would_be_clear = (instance_place(x + original_input_hor * moving_spd, next_pos_y, obj_block) == noone);
                
                if (would_be_clear) {
                    // This is the final nudge - snap to block edge for precise positioning
                    if (chosen_direction == -1) {
                        // Moving UP - snap to TOP edge of blocking block
                        y = inst_block_check.y - global.grid_size / 2 - hitbox_height / 2;
                        moving_ver_fact = 0; // Stop nudging since we've snapped
                        nudge_cooldown = 0;
                    } else {
                        // Moving DOWN - snap to BOTTOM edge of blocking block
                        y = inst_block_check.y + global.grid_size / 2 + hitbox_height / 2;
                        moving_ver_fact = 0; // Stop nudging since we've snapped
                        nudge_cooldown = 0;
                    }
                }
            }
        }
    }
}
// Only check vertical collision if there's vertical movement
if (moving_ver_fact != 0) {
    inst_block_check = instance_place(x, y + moving_ver_fact * moving_spd, obj_block);
    if (inst_block_check != noone)
    {
        // Snap to the block's edge
        if (moving_ver_fact == -1) // Moving up
        {
            y = inst_block_check.y + inst_block_check.sprite_height / 2 + hitbox_height / 2;
        }
        else if (moving_ver_fact == 1) // Moving down
        {
            y = inst_block_check.y - inst_block_check.sprite_height / 2 - hitbox_height / 2;
        }
        // Store original input before stopping movement
        var original_input_hor_vert = (keyboard_check(key_left) ? -1 : (keyboard_check(key_right) ? 1 : 0));
        var original_input_ver_vert = (keyboard_check(key_up) ? -1 : (keyboard_check(key_down) ? 1 : 0));
        
        // Stop vertical movement
        moving_ver_fact = 0

        // If not moving horizontally AND not trying to move horizontally, try to nudge around the block
        if moving_hor_fact == 0 && original_input_hor_vert == 0
        {
            // Check if continuing in the original input direction would still hit a block
            var still_blocked = (original_input_ver_vert != 0) && (instance_place(x, y + original_input_ver_vert * moving_spd, obj_block) != noone);
            
            // Also check if we're currently nudging and should continue
            var should_continue_nudging = (nudge_cooldown > 0) && (last_nudge_direction_x != 0) && 
                                         (instance_place(x, y + original_input_ver_vert * moving_spd, obj_block) != noone);
            
            // Nudge if we're blocked OR if we should continue an existing nudge
            if (still_blocked || should_continue_nudging) {
            // Smart edge detection logic for VERTICAL collision (need to nudge LEFT/RIGHT)
            
            // Check if there are adjacent blocks on left and right of the blocking block
            var has_left_neighbor = (instance_position(inst_block_check.x - global.grid_size, inst_block_check.y, obj_block) != noone);
            var has_right_neighbor = (instance_position(inst_block_check.x + global.grid_size, inst_block_check.y, obj_block) != noone);
            
            var chosen_direction = 0;
            nudge_speed = moving_spd;
                
                // Case 1: One side has no adjacent block, other side has
                if (!has_left_neighbor && has_right_neighbor) {
                    chosen_direction = -1; // Go LEFT (no neighbor on left = shorter edge)
                    if (x - nudge_speed <= inst_block_check.x - global.grid_size) {
                        x = inst_block_check.x - global.grid_size;
                        nudge_speed = 0;
                    }
                } else if (has_left_neighbor && !has_right_neighbor) {
                    chosen_direction = 1; // Go RIGHT (no neighbor on right = shorter edge)
                    if (x + nudge_speed >= inst_block_check.x + global.grid_size) {
                        x = inst_block_check.x + global.grid_size;
                        nudge_speed = 0;
                    }
                }
                // Case 2: Both sides have no adjacent blocks
                else if (!has_left_neighbor && !has_right_neighbor) {
                    // Check which edge of the block the player is closer to
                    var block_left_edge = inst_block_check.x - global.grid_size / 2;
                    var block_right_edge = inst_block_check.x + global.grid_size / 2;
                    var distance_to_left_edge = abs(x - block_left_edge);
                    var distance_to_right_edge = abs(x - block_right_edge);
                    
                    nudge_speed = moving_spd;
                    
                    if (distance_to_left_edge <= distance_to_right_edge) {
                        chosen_direction = -1; // Go LEFT
                        if (x - nudge_speed <= inst_block_check.x - global.grid_size) {
                            x = inst_block_check.x - global.grid_size;
                            nudge_speed = 0;
                        }
                    } else {
                        chosen_direction = 1; // Go RIGHT
                        if (x + nudge_speed >= inst_block_check.x + global.grid_size) {
                            x = inst_block_check.x + global.grid_size;
                            nudge_speed = 0;
                        }
                    }
                }
                // Case 3: Both sides have adjacent blocks - count chain length
                else {
                    nudge_speed = moving_spd;
                    
                    // Count chain length to the left
                    var left_chain_count = 0;
                    var check_x = inst_block_check.x - global.grid_size;
                    while (instance_position(check_x, inst_block_check.y, obj_block) != noone) {
                        left_chain_count++;
                        check_x -= global.grid_size;
                    }
                    
                    // Count chain length to the right  
                    var right_chain_count = 0;
                    check_x = inst_block_check.x + global.grid_size;
                    while (instance_position(check_x, inst_block_check.y, obj_block) != noone) {
                        right_chain_count++;
                        check_x += global.grid_size;
                    }
                    
                    if (left_chain_count < right_chain_count) {
                        chosen_direction = -1; // Go LEFT (shorter chain)
                    } else if (right_chain_count < left_chain_count) {
                        chosen_direction = 1; // Go RIGHT (shorter chain)
                    } else {
                        // Equal chain lengths - use distance to block edges like Case 2
                        var block_left_edge = inst_block_check.x - global.grid_size / 2;
                        var block_right_edge = inst_block_check.x + global.grid_size / 2;
                        var distance_to_left_edge = abs(x - block_left_edge);
                        var distance_to_right_edge = abs(x - block_right_edge);
                        
                        if (distance_to_left_edge <= distance_to_right_edge) {
                            chosen_direction = -1; // Go LEFT
                        } else {
                            chosen_direction = 1; // Go RIGHT  
                        }
                    }
                }
                
                // Apply the chosen direction
                if (chosen_direction != 0) {
                    moving_hor_fact = chosen_direction;
                    last_nudge_direction_x = chosen_direction;
                    nudge_cooldown = 1;
                    
                    // Check if next nudge movement would clear the obstacle
                    var next_pos_x = x + chosen_direction * moving_spd * nudge_speed;
                    var would_be_clear = (instance_place(next_pos_x, y + original_input_ver_vert * moving_spd, obj_block) == noone);
                    
                    if (would_be_clear) {
                        // This is the final nudge - snap to block edge for precise positioning
                        if (chosen_direction == -1) {
                            // Moving LEFT - snap to LEFT edge of blocking block
                            x = inst_block_check.x - global.grid_size / 2 - hitbox_width / 2;
                            moving_hor_fact = 0; // Stop nudging since we've snapped
                            nudge_cooldown = 0;
                        } else {
                            // Moving RIGHT - snap to RIGHT edge of blocking block
                            x = inst_block_check.x + global.grid_size / 2 + hitbox_width / 2;
                            moving_hor_fact = 0; // Stop nudging since we've snapped
                            nudge_cooldown = 0;
                        }
                    }
                }
            }
        }
    }
}

// Apply movement
// Determine if we're nudging
var is_nudging = (nudge_cooldown > 0);

// Apply movement with appropriate speed
if (is_nudging) {
    // Use nudge speed when nudging
    x += moving_hor_fact * nudge_speed;
    y += moving_ver_fact * nudge_speed;
} else {
    // Use normal speed for regular movement
    x += moving_hor_fact * moving_spd;
    y += moving_ver_fact * moving_spd;
}
#endregion