# التحديث الجاي (5) — ملاحظات علي بعد تجربة التحديث 4 (26/12/2026 00:11)
n**26 Dec: Update 6 published** (sofort-Vorschau Kleidung/Gesicht, neue Boxclips anim4, Faust).
n**26 Dec: Update 7 published** (Login-Wartezustand ueberlebt App-Kill, Konto-Liste faellt immer auf Browser zurueck, unberuehrte alte Spielstaende starten Story, freie Strasse im Unterricht).
لا يبدأ البناء إلا بعد: طريقة الشخصيات + قائمة الناقص + «بلش». كلها بتحديث واحد. الصور يم هذا الملف.

| # | الملاحظة | السبب / الفكرة |
|---|---|---|
| 1 | درج السفينة يتداخل ويه الجسم | r5_fd91cd4c. القدم على الميل الأملس مو على الدرجة، ومسكات الدرج القديمة تعبر من الجسم. قدم على كل درجة، وشيل/تبعيد المسكات |
| 2 | يطفر من السفينة ويبقى يمشي فوگ الماي | r5_1fbf62bc. man.gd move(): إذا الشعاع ما يلگي گاع يستعمل gy = 0.0، والماي بـ SEA = -1.7. لازم يوگع للماي ويسبح |
| 3 | السلم يتداخل ويه اللاعب | r5_10f1378f. الجسم لازگ بالسلم والإيدين بعد الحبل داخل البدن. تبعيد الجسم ومسك الدرجة نفسها |
| 4 | يرجف من يوصل للساحل | r5_swim_video. حد الدخول للسباحة وحد الطلعة متداخلين (-0.90 و-0.95) فيتبدل كل فريم، والإشعار يتكرر. فرق بين الحدين + خوض بالماي |
| 5 | دائرة الهدف الصفرة تطلع فوگ السيارة | r5_f70815ea. تنشال من نص الشاشة. هم: أيقونتها مو بنص الدائرة |
| 6 | رگبة اللاعب مشوهة | r5_c9cb6fad، r5_5b8dadc4. راس x12 على جسم x9. تنحل نهائياً بالشخصيات الجديدة |
| 7 | الكاميرا ترتفع للسيارة العالية | r5_bd7365d2. ارتفاع النظر من hull_y |
| 8 | ناس متداخلين وواگفين، والسيارة تعبر منهم | r5_db1b54e5، 0a8ffa75، 33219eb4. life.gd _folk: stop=true للاثنين إذا أقرب من 0.55 م. وضربة السيارة تنحسب بس فوگ 4.5 م/ث |
| 9 | النزول من السيارة العالية بدون حركة | طفرة/نزلة حسب ارتفاع الكرسي، والصعود نفس الشي |
| 10 | زيد تأثير الدعمات | crash.gd settle() يحد الرفعة والميلان، والاحتكاك 7.4/3.2 م/ث² يوگفها بسرعة |
| 11 | صورة العملة النادرة | coin.jpg (أسد ذهبي). هذا قراره الأخير، يلغي «مو ذهب» |
| 12 | إضافة الماطورات | scooter / chopper / tour / race موجودين بـ cars.gd من 4.0 |
| 13 | احتفال الجامع: لا ينضاف | |

## التقارير الثلاثة (5، 6، 7) من 23:44 لحد 23:52
- ولا خطأ بالكود (err فارغ)، وبدون انهيار.
- hitch: 14 تقطيعة، 60 لحد 89 ملي ثانية، أكثرها بأول فتح للملابس/الغرفة. تحميل مسبق.
- stuck: مرتين العصا مدفوعة واللاعب واگف (ثانية 67)، وقفزة 1.22 م بفريم (ثانية 78): وقت السفينة، ويه رقم 1 و2.
- dead_button: 29 إنذار غلط، الصفحات الجديدة تتحدث بدون ما تنبني من جديد. تصليح rec.gd.

## خيارات الشخصيات (26/12)
1. MakeHuman/MPFB: الأصول CC0، جسم وهيكل واحد وملابس منفصلة. مجاني ونسويه هنا.
2. MetaHuman: مجاني تحت مليون دولار ومسموح بـ Godot، يحتاج Unreal وحاسبة قوية، وثقيل على التابلت.
3. Meshy/Tripo/V2Fun: كل شخصية قطعة وحدة، تبديل الملابس يبقى مشكلة، والحقوق بالاشتراك المدفوع.
4. Character Creator 5 ($299): تبديل ملابس داخل اللعبة قد يحتاج رخصة Enterprise. غير مناسب.
بانتظار موافقة علي على تجربة رقم 1.

## Characters: trial done 26 Dec 00:25 (awaiting Ali's verdict)
- Source: github ffunch/vrm-avatar-maker (code MIT, every asset CC0 per its ASSETS.md; MakeHuman bodies/clothes/hair/skins). Local copy /home/claude/mh/web, tools + picture in town/tools/people.
- exp.py = recipe -> VRM through headless Chrome; 6 people, 3.5-6 MB each raw, ~186k triangles together (about 31k each; needs lighter copies for passers-by).
- Same body mesh for all: clothes are separate and re-fit to every body, so no neck seam (note 6).
- Weak points: few modern clothes, hair edges, women's eyebrows, jeans short at the ankle with shoes02.

### Ali's decision (26 Dec 00:24)
- Characters APPROVED: use the MakeHuman people (CC0) for player and passers-by; add more characters if available.
- Passers-by: only a few, just for life in the street. Later, with an own server, none at all (players only) -> make the count one switch.
- All 12 notes go in the same single update. DO NOT START before he says «بلش».

### Ali's additions (26 Dec 00:35, still no «بلش»)
All proposals accepted (helmet + bike fall, crash sounds/dents, dishdasha/shemagh/abaya with picture first). Plus:
13. Menu to choose/enter the city (server list later), like the old versions.
14. "Delete data and start again" button with confirmation.
15. Remove run button: stick controls speed gradually + lock to keep running.
16. Fix slow running; also slow at the "الخشم" by the sea (meaning unclear: asked).
17. Dance button = dances only. Remove "pick up from ground".
18. Punch: hits the player/person in front, victim reacts with a motion.
19. Water coolers in some places, "drink" button appears next to them.
20. Remove sit button: appears only at chair/bench; sit exactly, no overlap/floating.
21. Login: visible success after Google; pressing another provider while signed in -> "you are signed in with X"; pressing the same -> "already signed in, sign out?"; Discord return page styled like the game.

### Ali's additions (26 Dec 00:52, still no «بلش»)
My decisions accepted (login message, stick speed, delete progress but keep login + 2 confirmations, city menu, greet button, dance together button, block + mute). Changes/new:
22. Punch lowers the victim's health a little.
23. "Weapon list"-like picker with a small stone drawn: held in hand, aim point in the screen centre, hit button throws it with real physics; misses if the target moves; hits wall/car/anything at the aimed place.
24. Chat visible on the play screen again: write field + send, last 3 messages small and clear.
25. Friends: add friend.
26. New-player story (skippable, game quality): arrives poor with 10 thousand; a man (mask/glasses, never seen elsewhere, only in missions) meets him; both get in the car; buttons appear ONE BY ONE with pointer: gas, left, right, handbrake, reverse, horn; gives 10 thousand; car is lent; then map target clothes shop: one outfit free (shirt, trousers, cap ...) first time only, prices back afterwards; then car wash/polish and so on through all places. Cutscene only at the first meeting; afterwards the player plays himself.
27. "الخشم" = wooden pier in the sea: player walks slowly on it.

### «بلش» given 26 Dec 00:56 for both parts, in order
Part 1: new characters, all 12 fixes, running/stick, chat on screen, login, city menu, sit/drink buttons, motorbikes (helmet, fall), dents/sounds.
Part 2: story+tutorial (start 10 thousand, man «أبو الليل»), punch (3 hp)/stone (6 hp, 1 s pause, aim dot only with stone; safe in shops/clinic/story), friends+block+mute (signed-in only), Iraqi clothes (picture first).

### Ali 26 Dec 02:19 (video SVID_20261226_015229 of One State start + settings), part of this same update
28. Start screen: top right gear + account chip (user name, provider name + icon). Press chip -> small popup "signed in with X" + "switch account" -> dark screen with "sign out / cancel" -> window with sign-in tiles (guest, Google, Discord) -> spinner "signing in" -> return page (big provider icon + yellow "return to game") -> green banner "signed in" on top. Bottom centre: pulsing "press to play", under it name + level + city pill with green dot.
29. Settings: full screen, slim icon rail on one side (graphics, controls, sound, profile, extras), steel grey-blue background, chosen option = light block, rows: label / segmented choices / slider with % / check box; preset cards with pictures.
30. After "press to play": lobby screen with player, his car, a view, buttons enter / exit / missions / everything arranged. His picture of that screen did NOT arrive (only the title picture came) -> asked him to send it in this same chat, not another one.
Progress: motorbikes, dents, chat, login page, cities page, sit/drink, pier, stairs tested OK (CI 02:07). Iraqi clothes baked (robe.py), picture sent for his approval.

### 26 Dec 04:10: update 5 PUBLISHED to the city test app (28 MB)
Lobby follows his picture (play button bottom right), update screen with picture/number/bar, hitches: studio warmed behind the loading screen, wardrobe pictures and hotel rooms decoded on threads. Next: his GLB files (sandal first, one dishdasha as trial), cloth movement (hem, shemagh, shawl), then bugs he reports. Update 5 is still fetched by the OLD updater (90 s limit); from 6 on the new screen is used.

### 26 Dec 15:55: new direction (RP like One State RP), ONE thing per update, same update number (v 6, only n goes up)
Order: 1 driving (done, car.gd) -> 2 player movement -> 3 car entry + key ("no key" message, passengers only when owner sits inside) -> 4 player car market (square, rectangle, price min/max, 5% taken from seller) -> 5 weapons (shop, hold/aim/shoot animations, crosshair in centre, blood, sound, death screen as in his video, wake up at clinic) -> 6 trading building + phone app (two lists: weapons, cars; ads with specs and own price; 8% cut) -> server, factions.
Measured from his video (pickup): 0-50 2-2.5 s, 0-90 5 s, 138-0 2.5 s, turning without gas keeps ~70 km/h.
Driving fix: tyre scrub in turns is given back (cars only), brake grip 1.75x, jeep and open cars lower centre of mass (they rolled over at 120). Bikes untouched: separate item.
Local test works in the cloud workspace: make.sh, import, xvfb + gl_compatibility, want.txt "p:drive".
Speeds per type set (push/power in game.gd _tuned; pickup mx 180). Update n9/v6 = driving. OPEN, bikes item: race bike does not move in p:bike, scooter fails upright (both also before this fix).
Ali 26 Dec 16:25: per type also different: vehicle height, and player's get-in / get-out motion -> item 3. His additions accepted: safe zones, only some ammo lost on death, trade ads end after 3 days.
Publishing: keys come from data/link.bin inside his city APK (never commit them); take the last cN.bin, swap changed files, raise n, keep v.

## Driving correction (city n10, still v6)
- No dents at all (his wish: cars never deform). Condition `e`: under 0.5 white hood smoke, 0 = black smoke and crawl ~10 km/h (`car.crawl`).
- Steering: `side` = grip * 1.62, angle from speed (`lim`), full steer cuts gas. 50 km/h about 60 deg/s, 80 about 45. No rollover in bench.
- Freeze at night (his video, dark crossing -> lamp street): each count of lamps/headlights on an object needs its own GPU pipeline (0, 1, more). `_warm_city` + `_warm_lights` draw all of them behind the loading bar. `p:roll` test: 88 new pipelines while driving -> 8. Not proven on the tablet yet; `rec.gd` now logs "freeze" with the real length and pipeline counts.
- Hood smoke is shared: "p" packet has an extra `e` only under 0.5 (old clients ignore it); `game.hood_puff` draws it for everybody.

## Only the newest version runs + notifications (city n12, APK 5.0.3)
- `live.first()` asks before the long load, `live.must()` pauses + saves + shows `gate.must_page` (no way back). Online room is `city1-<n>`, so versions never mix. Versions up to n11 do not have this and only show a toast.
- After every publish wake the players who are online: `select realtime.send('{"n":NEW}'::jsonb,'up','city1-OLD',false);` (they re-check news.json themselves).
- Notifications: `town/droid/MazadNews.java` + `NewsJob.java` (JobScheduler, every 15 min, no Google services, works with the game closed). Needs APK 5.0.3+. Phone test: want.txt `bld5 apk emu`, script `town/droid/emu.sh`.
- APK: want.txt `bld5 apk`, set `town/droid/live.json` to the current n first, then `sign.py` locally with his key (repo mazad, ci/) and link.bin/room1.bin from his last APK. Never commit those.
- Loading/update/notification picture = his own picture (`hero` in pics.bin, `droid/res/mz_news.jpg`).
- Game name since 26 Dec evening: Akkr Start (package id unchanged, so saves stay).
- Hotspot play (city n13): `town/lan.gd`, UDP 47811, every device talks to every other, the middle one relays when two cannot reach each other. Test with three network namespaces: want.txt `lan`, `town/tools/lan_test.sh`. A new script file must be added to the update zip by hand.

## Asked 27 Dec 00:30 (pictures in plan/look, NOT built yet, wait for his "بلش")
Order (he said mask FIRST), one per update: 1 mask + bag, 2 boat seen by others (online state 2 has no boat on the receiver), 3 freezes, 4 broken car far from fixer (starter kit + tow), 5 touch scrolling, 6 dots wheel / dance with NAME / greet NAME, 7 bag slots, 8 pistol.
- Mask: `tools/mask_try.gd` (`newmask`) builds a shell from the face itself, tested on 4 faces. Bag: drop the `strap_*` pieces.
- Freezes 1-8 s are still in reports 11-16 (v12/v13) on 4 devices with 0 new pipelines, so the light warm-up did not end them. TIME_PROCESS covers script + draw, so the recorder cannot tell them apart yet: add script/draw split (frame_pre_draw / frame_post_draw) first.
- Scrolling: list items take the touch, the ScrollContainer never sees the drag (reports show "dead_button" on clothes).
- Pistol source he should download: Glock by 4NIK4 (Sketchfab, CC-BY, separate slide/trigger/magazine).
- `tools/pub.py` packs updates; it needs lk.json made from the APK's link.bin (never commit it).

### His notes 27 Dec 01:04 (pictures v2 in plan/look2 replace look/1-9; still wait for "بلش")
- Wheel: person icon with "إضافة صديق", never a name. Press -> list of nearby players, press a name -> invite goes to them.
- Distances: friend list 5 m, dance together 3 m, greet 2 m (he said 5 m or less).
- Small bag button sits under the menu icon (top right); the 5 slots stay bottom middle, above the speed in the car.
- Whole HUD arranged like One State (map corner, chat top middle, small square icons, small speed with fuel/repair rings beside it). He may send more reference shots.
- After building: take real in-game shots and send them to him.

## Work order 27 Dec 01:39: EVERYTHING in one update, same number (v 6), push each finished part here
Mask first. Includes all of the two lists above plus:
1. «أبو الليل» is called «رجل الظل» everywhere, wears the new mask, his car gets all car fixes.
2. Shirt collar broken at the back, gap between neck and jacket while walking (video 1000165704). Check all clothes.
3. Girl's start outfit differs from the boy's.
4. Glass: one even tint, no holes, whole interior visible, all cars.
5. Prices: الرافد 100k, taxi 500k, جبّار 1M, ليالي بغداد 1.5M, تحفة 2.2M, الحصان 3.5M, الملكية 5M, tipper 6M, trailer 7M, شهاب 8M. Bicycle 25k, motorbikes graded up to 1.2M for الريح.
6. Shadow man scene: comes fast, brakes with sound + smoke + tyre marks, stops beside the player without hitting; player turns, is shocked, falls, gets up.
7. Dots wheel, car icon: inside = hazards, lock, engine off, lamps, left/right indicator. On foot only lock/unlock.
8. Lock: from 10 m, sound + hazard flash. Locked = nobody gets in, not even the owner; people inside may leave.
9. Indicator stops by itself after the turn, hazards cancel it. Everyone sees the lights.
10. Seats: top view of the car, own seat yellow, choose a free one.
11. Radio: stations with own names + free music, device music stays. Walkie-talkie = voice between friends.
12. English names for all cars, bikes, bicycle. Player names smaller with a circle holding the level; friends see each other's name in green.
### Progress
- DONE part 1: mask (`folk._mask`), collar (`_neck/_collar/_edge`, checked on all 16 kinds of tops), bag, girl start outfit.
- DONE part 2: glass (one layer, windows only), prices, English names, trucks + bicycle for sale and drivable, «رجل الظل» name, arrival scene (`tale._rush`, test p:cut), repair price now follows the car price.
- PUBLISHED city 14 (v 6): everything of the 27 Dec list + big fist/small jump. New files ride.gd, tunes.gd, voice.gd. Voice + microphone need the new APK (same version 5.0.3). Tests: p:hud p:cut p:kinds p:drive p:toss p:pals p:tale p:gate p:room lan. Open: pistol (waits for his GLB), freezes (clothes pictures now freed; read the new 'وقت' numbers in reports).
- city 15 published 29 Dec: shared clock/weather from server time (now_s), rain hidden indoors, label ارقص مع; notified city1-1..14
- after 29 Dec: bike _balance(), Cars.bars(), camera higher; test p:moto runs locally in 3 min with /tmp/run.sh
- freeze = own mesh evicted from Folk.meshes and rebuilt sync when LOD flipped at 7 m (driver). Fixed in human.gd/_set_lod + folk.gd LRU. Report now lists section ms. save() writes in worker. tunes.gd = one radio with reach. tests p:long p:fix
- 13 done: town/tools/map_col.py recolours pics.bin map (run once on the old one only), black plates _plate() in cars.gd, map button own car. online.gd: adaptive delay, curve, order, soft fix. test p:net
- Ali 23:16: no numbers on plates, only yellow AKKR START on black with yellow frame
- all of p:hud passes; p:moto on CI: car null after race, look
- 14: film.gd (scene player, voice.bin via /home/claude/work/pack_vo.py), anim5 (work/anim5.py), mouth.bin, tale _cut_boy/_cut_girl/_after. tests p:tale p:girl (film_run)
- Story chapters 1-7, daily/weekly/friend missions, login gift, weapons
- Body limits (_shield/_limit) and clash measuring tool
- Story chapters 1-3 pass
- البحر والحيوانات
- القصة كلها تعبر، الحيوانات والبحر
- إيد السايق على المقود بالضبط
- نشر مدينة 16 لكل اللاعبين
- city 18 published
- city 19 + APK 5.0.5 AKKR Stars published 30 Dec. mic live 10 m. folk.gd: _limbs/_wrap/_cuffs/_tuck/_shell/_bare = no gaps or poke-through (check: tools/wrist.gd). Blender: tools/chdump.gd -> ch.py (body), anim6.py (new motions, feet locked), seq.gd (records game poses), film.py (videos), audit.py (numbers). New motions NOT in the game until Ali has seen the video
- city 20 published 30 Dec: tank 300 km / 20K, softer crashes, chase you can lose (p:chase, saga.gd _chasers).
- WAITING for Ali's yes: town/plan/wait/man.gd.txt (real handshake, _clasp) replaces street/man.gd; town/plan/wait/cars.gd.txt (glossy paint, thinner door gaps) replaces cars.gd. Not in the game yet. Measure fps for the paint first.
- city 21 published 30 Dec: real handshake, glossy paint, soft take sound for eating/drinking.
- NEXT: Ali sends gun sounds (shot, hit, far shot). In gun.gd _sounds()/hear(): add <gun>_far and crossfade by distance, delay by 343 m/s.
- city 22 published 31 Dec: Ali's gun sounds, near/far by distance (gun.gd hear/_sound), im_body, test p:ears. Built by tools/gunsnd2.py (sources in his uploads, not in the repo). He sent no hit sounds.
- 31 Dec: 305 new story lines recorded (chapters 8-12, girl story 1-7, side stories, shouts), 7 new speakers max. Script + ogg are in the PRIVATE repo mazad, branch 'voices'. NOT in the game: discuss the story with Ali, then build with lines2.py + pack_vo.py.
- 31 Dec evening (city 23, his "بلش" 22:11): flicker = sea mesh drawn under the whole city, Maleoon tiles showed it through the road -> sea fragments over land are discarded and the sea draws last. Hill road entrances had an open gap (57 cm / 19 cm): fixed in city.bin with tools/hill_fix.py (run once on the old city.bin only). Seats panel (RTL mirrored the buttons), update screen (text on top, numbers below), night 25 real minutes of 144 + brighter, clock never runs back (set_clock), man.gd _tidy() (shoulders/chest swing, all loco clips at load) + _sit_pose(). Quick local tests: tools/mini.gd (DO=road,slow,seats,sit,night,sea,page), tools/pose.gd.
- city 23 published 31 Dec (same number 6). Key for signing: assets/data/link.bin inside his APK, ask him for the APK.
- city 24 published 2 Jan (number 6): AK47 takes the ak74 sights, gun.gd _scope()/gift() (S.akg, every player once, 120 rounds), hud _lens(). Test: tools/mini.gd DO=ak.
