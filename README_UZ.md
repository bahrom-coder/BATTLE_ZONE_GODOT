# BATTLE ZONE — Dry Creek (Godot)

Bu Godot 4.8 uchun yaratilgan, mahalliy tarmoqsiz ishlaydigan 3D battle royale prototipi. Loyiha alohida papkada turadi; Unity’dagi asl BATTLE ZONE fayllariga yozmaydi. Xarita ishga tushganda generatsiya qilinadi.

## Ishga tushirish

1. Godot 4.8’da `project.godot` faylini oching.
2. Asset importi tugagach `F6` yoki `F5` bosing.
3. O‘yin xaritani va botlarni ishga tushirish vaqtida yaratadi.

Terminaldan:

```sh
godot --path /home/bahrom/BATTLE_ZONE_GODOT
```

## Boshqaruv

- `W A S D` — yurish
- `Shift` — yugurish; stamina vaqt bilan tiklanadi
- `Space` — sakrash
- `C` — egilish
- `Mouse` — kamerani boshqarish
- `V` — uchinchi va birinchi shaxs ko‘rinishini almashtirish
- `RMB` — nishonga olish
- `LMB` — otish
- `R` — qayta o‘qlash
- `Mouse wheel` — qurol almashtirish; `1–9` — dastlabki qurollar
- `E` — ko‘rsatkich qaragan lootni olish
- `Esc` — kursorni bo‘shatish; oynaga bosish — qayta ushlash

## Hozir ishlaydigan prototip tizimlari

- 1500 × 1500 m procedural Dry Creek hududi: tepaliklar, daryo, ko‘prik, yo‘llar, qishloq, ferma, harbiy baza, angarlar, nazorat punktlari, daraxtlar va toshlar.
- Kollayderli terrain, uy devorlari, tomlar, angarlar, to‘siqlar va ko‘prik.
- Third-person boshqaruv, first-person ko‘rinish, yugurish, sakrash, egilish, kamera to‘qnashuvidan himoya, nishonga olish.
- Health, armor, stamina, o‘q-dori, qayta o‘qlash va 12 ta oddiy bot.
- Safe zone bosqichma-bosqich kichrayadi; hudud tashqarisida player va botlar damage oladi.
- 34 OBJ qurol modeli uchun alohida damage, fire rate, recoil, magazin, ammo va masofa parametrlari; mavjud TGA teksturalari mos nomlar bo‘yicha ulanadi.
- Health, armor, ammo loot; match tugashi va g‘alaba/yutqazish ko‘rsatkichi.

## Fayl tuzilishi

- `scenes/main.tscn` — o‘yin kirish sahnasi.
- `scenes/player.tscn` — player collision, kamera va qurol joyi.
- `scripts/main.gd` — match yig‘ilishi va g‘alaba holati.
- `scripts/world.gd` — procedural terrain, POI, bina, collider, loot spawn.
- `scripts/player_controller.gd` — player input, movement, health/armor/stamina.
- `scripts/weapon_system.gd` — 34 qurol, otish, hit detection, ammo va reload.
- `scripts/enemy.gd` — yengil PvE bot AI.
- `scripts/zone_controller.gd` — safe zone va damage.
- `scripts/hud.gd` — HUD.
- `assets/weapons/models/` va `assets/weapons/textures/` — asl loyihadan nusxalangan 34 model va 34 tekstura.

## Chegaralar

Bu playable offline MVP. Botlar oddiy to‘g‘ri chiziqli AI ishlatadi; animatsion skelet/rig, parashyut, loot inventory oynasi, audio, save/settings menu, online matchmaking va server-authoritative netcode kiritilmagan. Multiplayer yoki 100 o‘yinchilik ishlashni tasdiqlamaydi. ProBuilder bu Godot loyihasida ishlatilmaydi; xarita Godot’ning procedural mesh va collider API’lari bilan runtime’da quriladi. Godot muhiti bilan headless import va ishga tushirish tekshiruvi bajarilmaguncha, buildni tekshirildi deb hisoblamang.
