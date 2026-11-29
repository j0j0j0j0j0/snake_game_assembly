# SNAKE GAME IN RISC V
# CS 21 Project
# by Allen D. Melican & Enjoce C. Lampa

# Status: initial global data

# Translation Checklist (x not done, / done):
# [x] main
# [x] foo
# [x] gee
# ...


.data
board:        .space 64        # 1 byte per cell
snake_coord:  .space 16        # 1 byte per coordinate int
food_r:       .word 0
food_c:       .word 0
seed:         .word 676767
length:       .word 0
score:        .word 0
turn:         .word 0
game_over:    .word 0
game_won:     .word 0
head_symbol:  .word 0
