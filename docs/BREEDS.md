# Breeds: research, stats and balance

The 15 breeds live in `data/breeds/*.tres` (`BreedData`). This file records where the numbers came from and how they were balanced. If you change a breed, change the `.tres` and this table together, then run the tests (`tests/test_breeds.gd`).

## The four combat stats

| Stat | Scale | Driven by (real dog) | Meaning in a fight |
|---|---|---|---|
| **HP** | about 65-130 | Body weight | How much punishment the dog takes |
| **Damage** | 1-100 | Body weight plus head and jaw build | Power of each hit |
| **Stamina** | 1-100 | What the breed was bred to do (endurance 1-5) | How long it keeps its pace |
| **Speed** | 1-100 | Sprint speed | Who moves first and how often |

## Real-world figures used

Adult male weight and height ranges follow the kennel-club breed standards (FCI / AKC; ABKC for the American Bully, which has no official weight, so its range is a typical Standard-type male). These are written from memory of the standards and were not re-fetched; treat them as close, not exact.

Sprint speeds are the commonly quoted approximate figures. Nobody has measured them rigorously per breed, so they are rounded and only used to rank the breeds against each other.

**Bite force is deliberately not used.** The PSI numbers quoted online for breeds (for example "Kangal 743 PSI") do not come from controlled measurements. Bite strength in dogs scales mainly with body size and skull width, so Damage uses weight plus a 0-2 "build" score instead (0 lean, 1 strong, 2 heavy head and jaw).

Endurance is a 1-5 judgement from the job the breed was developed for: 5 sled and all-day herding dogs, 4 working and hunting dogs, 3 guardians, 2 giant and short-muzzled breeds.

| Breed | Class | Weight kg | Height cm | Sprint km/h | Endurance | Build | Origin |
|---|---|---|---|---|---|---|---|
| Siberian Husky | Middleweight | 20-27 | 53-60 | 45 | 5 | 0 | Siberia |
| Belgian Malinois | Middleweight | 25-30 | 60-66 | 48 | 5 | 1 | Belgium |
| Labrador Retriever | Middleweight | 29-36 | 57-62 | 38 | 4 | 0 | Canada |
| German Shepherd | Middleweight | 30-40 | 60-65 | 48 | 4 | 1 | Germany |
| American Bully | Middleweight | 30-40 | 43-51 | 30 | 2 | 2 | United States |
| Alaskan Malamute | Heavyweight | 36-43 | 61-66 | 40 | 5 | 0 | Alaska |
| Doberman | Heavyweight | 40-45 | 68-72 | 51 | 4 | 1 | Germany |
| Dogo Argentino | Heavyweight | 40-45 | 60-68 | 40 | 4 | 2 | Argentina |
| Cane Corso | Heavyweight | 45-50 | 64-68 | 45 | 3 | 2 | Italy |
| Rottweiler | Heavyweight | 45-55 | 61-69 | 40 | 3 | 2 | Germany |
| American Akita | Super Heavyweight | 45-59 | 66-71 | 35 | 3 | 1 | Japan / United States |
| Bullmastiff | Super Heavyweight | 50-59 | 64-69 | 35 | 2 | 2 | England |
| Kangal | Super Heavyweight | 50-65 | 72-81 | 50 | 4 | 2 | Turkey |
| Great Dane | Super Heavyweight | 54-90 | 76-86 | 45 | 2 | 1 | Germany |
| Caucasian Shepherd | Super Heavyweight | 50-100 | 68-78 | 35 | 2 | 2 | Caucasus |

## Weight classes

Split by the midpoint of the male weight range, five breeds per class. Dogs only fight inside their class.

- **Middleweight** (up to 36 kg): Siberian Husky, Belgian Malinois, Labrador Retriever, German Shepherd, American Bully
- **Heavyweight** (36 to 51 kg): Alaskan Malamute, Doberman, Dogo Argentino, Cane Corso, Rottweiler
- **Super Heavyweight** (over 51 kg): American Akita, Bullmastiff, Kangal, Great Dane, Caucasian Shepherd

## From real figures to stats

With `m` = midpoint weight in kg, `v` = sprint speed in km/h:

```
HP      = 40 + 1.2 * m
Damage  = 20 + 0.7 * m + 6 * build
Stamina = 30 + 12 * endurance
Speed   = 1.8 * v
Rating  = (HP / 1.3 + Damage + Stamina + Speed) / 4
```

## Balance pass (by simulation)

The formula numbers above are only the starting point. Real balance comes from the fight simulation (`scripts/fight/fight_sim.gd`):

1. `tools/balance_breeds.gd` makes every breed fight every other breed in its weight class hundreds of times, at base stats.
2. A breed that wins more than half its fights has its HP and Damage scaled down a little; one that wins less has them scaled up. Stamina and Speed are never touched, so each breed keeps its character.
3. Repeat until every breed wins close to half its fights.

The first run showed how wrong a paper rating can be: before tuning, win rates inside a class ran from 2% (American Akita) to 88% (Great Dane). After tuning every breed sits between 46% and 54%. The numbers were tuned again when fights became real-time (movement and stamina matter more now), and once more when the dogs started to move around the whole pit and circle each other; every breed is between 46% and 53%.

Re-run the tool whenever the fight rules or a breed change:

```
godot --headless --path . -s tools/balance_breeds.gd              # report only
godot --headless --path . -s tools/balance_breeds.gd -- --apply   # tune and save the .tres files
godot --headless --path . -s tools/fight_stats.gd                 # knockout share, fight length, hype
```

`tests/test_breeds.gd` fails if any breed's win rate in its class leaves 42-58%.

## Final base stats

| Breed | Class | Style | HP | DMG | STA | SPD |
|---|---|---|---|---|---|---|
| Siberian Husky | Middleweight | Speedster | 73 | 37 | 90 | 81 |
| Belgian Malinois | Middleweight | Biter | 72 | 43 | 87 | 83 |
| Labrador Retriever | Middleweight | Tank | 83 | 45 | 79 | 70 |
| German Shepherd | Middleweight | Biter | 73 | 49 | 75 | 83 |
| American Bully | Middleweight | Tank | 97 | 65 | 58 | 58 |
| Alaskan Malamute | Heavyweight | Tank | 100 | 51 | 91 | 73 |
| Doberman | Heavyweight | Speedster | 89 | 56 | 77 | 90 |
| Dogo Argentino | Heavyweight | Biter | 100 | 70 | 78 | 72 |
| Cane Corso | Heavyweight | Biter | 102 | 71 | 66 | 81 |
| Rottweiler | Heavyweight | Tank | 105 | 72 | 66 | 72 |
| American Akita | Super Heavyweight | Biter | 129 | 80 | 69 | 66 |
| Bullmastiff | Super Heavyweight | Tank | 129 | 86 | 57 | 66 |
| Kangal | Super Heavyweight | Biter | 106 | 69 | 74 | 86 |
| Great Dane | Super Heavyweight | Speedster | 122 | 75 | 53 | 79 |
| Caucasian Shepherd | Super Heavyweight | Tank | 141 | 90 | 53 | 62 |

## What the stats and styles do in a fight

- **HP**: what a dog can lose before a knockout. A hurt dog (condition under 100%) starts with less.
- **Damage**: size of each hit.
- **Speed**: how fast a dog moves, winds up and bites again, and how often it connects or dodges.
- **Stamina**: how cheap each bite is and how fast breath comes back. Tired dogs hit softer, move slower and are easier to hit, so low-stamina giants fade late in a fight.
- **Tank**: takes 12% less damage and blocks half of a hit 15% of the time.
- **Biter**: lands big hits (x1.5) far more often.
- **Speedster**: is harder to hit and sometimes adds a quick second strike.
- **Temper**: hot-headed dogs land more big hits but miss more.
- **Loyalty**: a loyal dog may get up once from a knockout blow, and does what you shout from the corner sooner.

Fights run in real time, with no rounds: the dogs move around a round pit (across it and up and down it), circle each other, bite, dodge and block until one is knocked out or the bell goes at 60 seconds, when the judges pick the dog with more of its HP left. A fight lasts about 30 seconds on average (40 for the super heavyweights) and nearly all end in a knockout. From the corner you can shout Press, Steady or Cover up at your dog.

## Sprites

Each breed has its own sheet in `assets/sprites/dogs/breeds/`, built by `tools/generate_breed_sprites.gd` from the Pixel Dogs pack by Benvictus: coat colours and markings per breed, dark or rust muzzles, prick ears where the breed has them, longer or shorter legs, and a heavier outline for stocky and fluffy breeds. Edit the `BREEDS` table in that tool and re-run it to change a look.

## Limits

- Balance is measured at base stats and level 1. Levels, injuries and individual variation (up to 10% per stat) shift real fights.
- Weight classes are not balanced against each other on purpose; that is why classes exist.
- The real-world figures are from memory of the breed standards and were not re-checked online.
