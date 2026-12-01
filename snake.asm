# SNAKE GAME IN RISC V
# CS 21 Project
# by Allen D. Melican & Enjoce C. Lampa

# Register Conventions:
# sp      : Stack pointer
# ra      : Return address
# a0 - a1 : Argument and Return values
# t0 - t6 : Temporary (callee saved) variables
# s0 - s9 : Global (caller saved) variables
#       s0 : Board pointer
#       s1 : Snake coord head pointer
#       s2 : Line pointer
#       s3 : food_r
#       s4 : food_c
#       s5 : seed
#       s6 : length
#       s7 : score
#       s8 : turn
#       s9 : head_symbol
#       s10 : game_over
#       s11 : game_won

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
