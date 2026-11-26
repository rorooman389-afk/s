import pygame
import random
 
pygame.init()
W, H = 300, 500
screen = pygame.display.set_mode((W, H))
clock = pygame.time.Clock()
 
COLORS = [
    (255, 100, 100), (100, 200, 255), (100, 255, 150),
    (255, 200, 80), (200, 130, 255), (255, 150, 200),
    (130, 230, 230), (255, 170, 100),
]
BLOCK_H = 22
BASE_W = 140
BG = (25, 25, 45)
 
blocks = []
score = 0
combo = 0
perfect_streak = 0
game_over = False
started = False
cam_y = 0.0
 
move_x = 0.0
move_speed = 3.0
move_w = BASE_W
speed_surge = 0
 
# Falling pieces for overhang animation
falls = []  # [x, y, w, vy, color]
 
def get_color(i):
    return COLORS[i % len(COLORS)]
 
def reset():
    global blocks, score, combo, perfect_streak, game_over, started
    global cam_y, move_x, move_speed, move_w, speed_surge, falls
    blocks = [(W // 2 - BASE_W // 2, BASE_W)]
    score = 0
    combo = 0
    perfect_streak = 0
    game_over = False
    started = False
    cam_y = 0.0
    move_x = 0.0
    move_speed = 3.0
    move_w = BASE_W
    speed_surge = 0
    falls = []
 
reset()
 
running = True
while running:
    for event in pygame.event.get():
        if event.type == pygame.QUIT:
            running = False
        elif event.type == pygame.MOUSEBUTTONDOWN:
            if game_over:
                reset()
            elif not started:
                started = True
            else:
                prev_x, prev_w = blocks[-1]
                ix = int(move_x)
 
                left = max(ix, prev_x)
                right = min(ix + move_w, prev_x + prev_w)
                overlap = right - left
 
                if overlap <= 2:
                    game_over = True
                else:
                    perfect = abs(ix - prev_x) < 3 and abs(move_w - prev_w) < 3
 
                    if perfect:
                        blocks.append((prev_x, prev_w))
                        perfect_streak += 1
                        combo += 1
                        # Widen block after 3 consecutive perfects
                        if perfect_streak >= 3:
                            move_w = min(BASE_W, move_w + 20)
                            perfect_streak = 0
                    else:
                        # Spawn falling overhang piece
                        c = get_color(len(blocks))
                        by = H - 50 - (len(blocks) + 1) * BLOCK_H + int(cam_y)
                        if ix < prev_x:
                            fw = prev_x - ix
                            falls.append([ix, by, fw, 0.0, c])
                        elif ix + move_w > prev_x + prev_w:
                            fx = prev_x + prev_w
                            fw = ix + move_w - fx
                            falls.append([fx, by, fw, 0.0, c])
 
                        blocks.append((left, overlap))
                        move_w = overlap
                        perfect_streak = 0
                        combo = 0
 
                    # Score with combo multiplier
                    mult = min(combo + 1, 5)
                    score += mult
                    move_x = 0.0
 
                    # Speed: base + random surge
                    base_spd = 3.0 + min(len(blocks) * 0.12, 4.0)
                    speed_surge = random.choice([0, 0, 0, 1.0, 1.5, -0.5])
                    spd = base_spd + speed_surge
                    move_speed = spd if move_speed > 0 else -spd
 
                    # Camera
                    block_top = H - 50 - len(blocks) * BLOCK_H
                    if block_top < 200:
                        cam_y = 200 - block_top
 
    if started and not game_over:
        move_x += move_speed
        if move_x + move_w > W:
            move_speed = -abs(move_speed)
        elif move_x < 0:
            move_speed = abs(move_speed)
 
    # Update falling pieces
    for f in falls:
        f[3] += 0.8
        f[1] += f[3]
    falls = [f for f in falls if f[1] < H + 50]
 
    # Draw
    screen.fill(BG)
 
    # Placed blocks
    for i, (bx, bw) in enumerate(blocks):
        by = H - 50 - (i + 1) * BLOCK_H + int(cam_y)
        c = get_color(i)
        pygame.draw.rect(screen, c,
                         (bx, by, bw, BLOCK_H - 2), border_radius=3)
        hi = (min(c[0] + 30, 255), min(c[1] + 30, 255), min(c[2] + 30, 255))
        pygame.draw.rect(screen, hi, (bx, by, bw, 3), border_radius=1)
 
    # Falling overhang pieces
    for f in falls:
        pygame.draw.rect(screen, f[4],
                         (f[0], int(f[1]), f[2], BLOCK_H - 2), border_radius=3)
 
    # Moving block
    if started and not game_over:
        by = H - 50 - (len(blocks) + 1) * BLOCK_H + int(cam_y)
        c = get_color(len(blocks))
        pygame.draw.rect(screen, c,
                         (int(move_x), by, move_w, BLOCK_H - 2), border_radius=3)
 
    # HUD
    font = pygame.font.Font(None, 36)
    screen.blit(font.render(str(score), True, (255, 255, 255)),
                (W // 2 - 10, 20))
 
    # Combo display
    if combo >= 2 and not game_over:
        cf = pygame.font.Font(None, 28)
        ct = cf.render(f'x{min(combo + 1, 5)} combo!', True, (255, 220, 80))
        screen.blit(ct, ct.get_rect(center=(W // 2, 55)))
 
    # Perfect streak indicator
    if perfect_streak > 0 and not game_over:
        dots = ""
        for i in range(3):
            dots += "* " if i < perfect_streak else "- "
        pf = pygame.font.Font(None, 22)
        pt = pf.render(dots.strip(), True, (255, 200, 100))
        screen.blit(pt, pt.get_rect(center=(W // 2, 75)))
 
    if game_over:
        panel = pygame.Rect(W // 2 - 100, H // 2 - 55, 200, 110)
        pygame.draw.rect(screen, (30, 30, 30), panel, border_radius=12)
        pygame.draw.rect(screen, (80, 80, 80), panel, 2, border_radius=12)
        bf = pygame.font.Font(None, 38)
        gt = bf.render('Game Over!', True, (255, 80, 80))
        screen.blit(gt, gt.get_rect(center=(W // 2, H // 2 - 28)))
        sf = pygame.font.Font(None, 26)
        st = sf.render(f'Height: {len(blocks) - 1}   Score: {score}', True, (255, 255, 255))
        screen.blit(st, st.get_rect(center=(W // 2, H // 2 + 2)))
        hf = pygame.font.Font(None, 20)
        ht = hf.render('Tap to restart', True, (180, 180, 180))
        screen.blit(ht, ht.get_rect(center=(W // 2, H // 2 + 30)))
    elif not started:
        panel = pygame.Rect(W // 2 - 80, H // 2 - 25, 160, 50)
        pygame.draw.rect(screen, (30, 30, 30), panel, border_radius=12)
        pygame.draw.rect(screen, (80, 80, 80), panel, 2, border_radius=12)
        hf = pygame.font.Font(None, 28)
        ht = hf.render('Tap to stack!', True, (255, 255, 255))
        screen.blit(ht, ht.get_rect(center=(W // 2, H // 2)))
 
    pygame.display.flip()
    clock.tick(30)
 
pygame.quit()
 