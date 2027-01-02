# Temps de jeu actif pour payer la traversée vers l'île 2, avec les réglages actuels (Config.luau, Items.luau).
# Hypothèses : 6 s entre deux caisses, 0,5 s par coup, 15 s par frottage, vente au prix moyen,
# aucune vente hors ligne ni conteneur. Lancer : python3 scripts/sim-ferry.py
import random, statistics as st

# (valeur, effet) par rareté
ITEMS = [
    [(10, "power"), (12, "power"), (14, "charm"), (18, "treasure"), (20, "charm")],
    [(45, "treasure"), (55, "charm"), (65, "power")],
    [(180, "charm"), (220, "treasure")],
    [(700, "treasure"), (900, "charm")],
    [(5000, "power")],
]
# fréquence, points de vie, nombre d'objets, chances par rareté
ZONE = [60, 25, 10, 4, 1]
CRATES = [
    (24, 30, [1], ZONE),
    (42, 80, [60, 30, 10], ZONE),
    (18, 260, [0, 0, 50, 35, 15], ZONE),
    (10, 360, [50, 50], [20, 40, 28, 10, 2]),
    (6, 1200, [0, 50, 40, 10], [0, 35, 40, 20, 5]),
]
SELL_SCALE = [1, 1.5, 2, 3, 4]
BOOST = [0.04, 0.08, 0.15, 0.3, 0.6]
BONUS, COST = [0.5, 0.75, 1.25], [0.08, 0.2, 0.35]
UNLOCKS, BENCH = [0, 250, 2000], [0, 150, 800, 3000, 12000]

def crates_for(level):
    return int(1.5 * (level - 1) ** 2) + level - 1

def run(seed, prices, limit=12 * 3600):
    R = random.Random(seed)
    t, money, steps, grade = 0.0, 0.0, 1, 1
    bag, shelves, found, reached = [], [], set(), {}
    opened, washes = 0, 10
    def effect(name, scale):
        boosts = sorted((BOOST[r] for r, i in found if ITEMS[r][i][1] == name), reverse=True)
        return sum(boosts[:2]) * scale
    while t < limit and len(reached) < len(prices):
        for sale in shelves[:]:
            if sale[0] <= t:
                money += sale[1]
                shelves.remove(sale)
        while True:
            if steps < 3 and money >= UNLOCKS[steps]:
                money -= UNLOCKS[steps]; steps += 1
            elif grade < 5 and money >= BENCH[grade] and any(r == grade for r, _ in found):
                money -= BENCH[grade]; grade += 1
            else:
                break
        for price in prices:
            if price not in reached and money >= price:
                reached[price] = t / 3600
        if len(bag) >= 10 and len(shelves) <= 4:
            bag.sort(key=lambda it: -ITEMS[it[0]][it[1]][0])
            while len(shelves) < 8 and bag:
                r, i = bag.pop(0)
                value, level = ITEMS[r][i][0], 0
                while level < steps and r < grade and money >= value * COST[level]:
                    if level == 0 and washes > 0:
                        washes -= 1
                    else:
                        money -= value * COST[level]
                    level += 1; t += 15
                worth = value * (1 + sum(BONUS[:level])) * (1 + effect("charm", 0.4))
                t += 3
                shelves.append((t + R.uniform(75, 180) * SELL_SCALE[r], worth))
            bag = bag[:90]
            t += 8
        else:
            _, health, counts, rarity = R.choices(CRATES, [c[0] for c in CRATES])[0]
            strength = 1
            while opened >= crates_for(strength + 1):
                strength += 1
            opened += 1
            # 10 % de coups critiques à x3
            damage = 10 * (1 + 0.25 * (strength - 1)) * (1 + effect("power", 1)) * 1.2
            t += 6 + 0.5 * -(-health // damage)
            for _ in range(R.choices(range(1, len(counts) + 1), counts)[0]):
                r = R.choices(range(5), rarity)[0]
                item = (r, R.randrange(len(ITEMS[r])))
                found.add(item)
                if len(bag) < 100:
                    bag.append(item)
    reached['opened'] = opened
    return reached

PRICES = [3000, 10000, 32500]
runs = [run(seed, PRICES) for seed in range(300)]
print('caisses ouvertes :', st.median(r['opened'] for r in runs))
for price in PRICES:
    hours = sorted(r.get(price, 12) for r in runs)
    print(f"{price:7} pièces : médiane {st.median(hours):.2f} h, 10 % {hours[30]:.2f}, 90 % {hours[270]:.2f}")
