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

## Balance pass

The raw numbers are realistic but not fair: inside one class the best breed out-rated the worst by up to 20% (Kangal 81 vs Bullmastiff 67). Each breed was therefore scaled halfway toward its class average rating: every stat multiplied by `sqrt(class average / own rating)`. Strong breeds lose a little, weak breeds gain a little, and each breed keeps its shape (the Husky is still the stamina dog, the Bully still the slow hitter).

Result: every breed is within 8% of its class average (enforced by a test), and class averages rise with weight.

| Breed | Class | Style | Raw HP/DMG/STA/SPD | Final HP | DMG | STA | SPD | Rating |
|---|---|---|---|---|---|---|---|---|
| Siberian Husky | Middleweight | Speedster | 68/36/90/81 | **68** | **36** | **90** | **81** | 65 |
| Belgian Malinois | Middleweight | Biter | 73/45/90/86 | **70** | **44** | **87** | **83** | 67 |
| Labrador Retriever | Middleweight | Tank | 79/43/78/68 | **80** | **43** | **79** | **70** | 63 |
| German Shepherd | Middleweight | Biter | 82/50/78/86 | **79** | **49** | **75** | **83** | 67 |
| American Bully | Middleweight | Tank | 82/56/54/54 | **87** | **60** | **58** | **58** | 61 |
| Alaskan Malamute | Heavyweight | Tank | 87/48/90/72 | **89** | **48** | **91** | **73** | 70 |
| Doberman | Heavyweight | Speedster | 91/56/78/92 | **89** | **55** | **77** | **90** | 73 |
| Dogo Argentino | Heavyweight | Biter | 91/62/78/72 | **91** | **62** | **78** | **72** | 70 |
| Cane Corso | Heavyweight | Biter | 97/65/66/81 | **97** | **65** | **66** | **81** | 72 |
| Rottweiler | Heavyweight | Tank | 100/67/66/72 | **100** | **67** | **66** | **72** | 70 |
| American Akita | Super Heavyweight | Biter | 102/62/66/63 | **107** | **65** | **69** | **66** | 71 |
| Bullmastiff | Super Heavyweight | Tank | 105/70/54/63 | **110** | **74** | **57** | **66** | 70 |
| Kangal | Super Heavyweight | Biter | 109/72/78/90 | **104** | **69** | **74** | **86** | 77 |
| Great Dane | Super Heavyweight | Speedster | 126/76/54/81 | **123** | **75** | **53** | **79** | 75 |
| Caucasian Shepherd | Super Heavyweight | Tank | 130/84/54/63 | **128** | **84** | **53** | **62** | 74 |

- Middleweight average rating: 64.6 (range 61-67)
- Heavyweight average rating: 71.1 (range 70-73)
- Super Heavyweight average rating: 73.6 (range 70-77)

## Limits of this balance

- It balances a single rating number. Real balance depends on how the fight sim weighs each stat; once the sim exists, run every pairing inside each class a few thousand times and retune any breed that wins much more or less than half.
- Stamina and Speed count the same as Damage in the rating. If the sim makes one of them matter more, the weights here need to follow.
- Individual dogs vary by up to 10% per stat from their breed (`DogFactory`).
- Style (Tank / Biter / Speedster) is a default per breed so each class offers all three; it has no rules attached yet.
