# Реестр

Авторские конфигурации, названия, сюжет, геометрия и анимации хранятся в исходниках проекта. Защищённые материалы сторонних франшиз не используются. Сторонние инструменты разработки и их исходники в place не включаются.

Геометрия из Geometry, Architecture, Landscape, Circuit, Creature, Chassis и Morph строится из штатных деталей Roblox. Скрипты tools/export.luau и tools/review.py воспроизводят форму тех же деталей в Blender, с отдельными материалами и освещением. Карточки Blender не попадают в Roblox.

Score и Synth — авторские партитуры и синтез на 48 кГц. Локальный AudioStreamWriter опционален (Studio вне Team Create). На других клиентах тот же ритм и партии звучат на встроенном инструменте, тембр отличается. Audio использует только ссылки rbxasset://sounds/ на volume_slider.ogg, action_falling.ogg, action_jump.mp3, action_get_up.mp3, action_footsteps_plastic.mp3, action_jump_land.mp3 и action_swim.mp3 из стандартной поставки клиента, сверенные с манифестом. Эти файлы не распространяются. Команда lune run tools/music.luau themes.f32 рендерит авторский PCM, без сэмплов клиента.

Стандартная текстура Roblox rbxasset://textures/particles/sparkles_main.dds связана с ограниченными эффектами превращения и дрифта. Отдельно не копируется. Титульный знак, флаги, шрифтовая вёрстка, кубки и арена заданы в Luau.
- Столица и Рубеж, руны и движения напарника построены кодом проекта. Пар над водой использует встроенную текстуру Roblox rbxasset://textures/particles/smoke_main.dds.
