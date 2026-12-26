# 안 쓰는 것으로 보이는 파일·함수 (2026-12-26 다시 잼)

지우지 않음. 지울지는 사용자가 정함. 다시 뽑기: `python3 3d/tools/check/unused.py`
12/23에 잰 것에서 하나 늘었음: 새 천막으로 바꾸면서 안 쓰게 된 tent_detailedOpen.glb. 함수·상수는 이번에 처음 잼: 없어진 기능(유리·흥정·온도)의 흔적이고 용량은 거의 없음.

```
안 쓰는 것으로 보이는 파일 15개, 0.4 MB
    241 KB  assets/models/kiln_ai.glb
     23 KB  assets/sfx/doorOpen_1.ogg
     18 KB  assets/models/detail_crystalLarge.glb
     16 KB  assets/fx/magic_02.png
     15 KB  assets/models/tent_detailedOpen.glb
     15 KB  assets/emotes/emote_sleeps.png
     13 KB  assets/emotes/emote_idea.png
     13 KB  assets/emotes/emote_star.png
     12 KB  assets/emotes/emote_faceHappy.png
     12 KB  assets/fx/spark_05.png
      9 KB  assets/sfx/chipsHandle1.ogg
      9 KB  assets/sfx/chipsHandle2.ogg
      5 KB  assets/fx/star_04.png
      2 KB  assets/ui/icons/check.png
      2 KB  assets/ui/icons/plus.png

안 부르는 함수·상수 24개
  dessert.gd:474  func _cycle_costume
  economy.gd:32  var temp
  economy.gd:33  var overheat
  economy.gd:71  func temp_zone
  economy.gd:75  func temp_in_zone
  economy.gd:79  func pad_working
  economy.gd:117  func feed_kiln
  field_3d.gd:889  func _corner_h
  field_3d.gd:893  func _corner_col
  fx_3d.gd:309  func show_needle
  game_state.gd:107  const DESSERT_UNLOCK_STAGE
  game_state.gd:1000  var order_cd
  game_state.gd:1426  const SHOVEL_UNLOCK_PROGRESS
  game_state.gd:1548  func kiln_slots
  game_state.gd:1551  func kiln_time
  game_state.gd:1554  func glass_per_sack
  heroine.gd:12  const IMAGE_HAPPY
  heroine_sek.gd:9  const ID
  hud.gd:1040  func window_open
  hud.gd:1274  const MERCHANT_NAME
  hud.gd:2621  const ACH_ICON
  vacuum.gd:5  var hose
  workshop.gd:21  const MERCHANT_FACE
  workshop.gd:703  func _mark
```
