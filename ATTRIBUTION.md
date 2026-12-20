# Ассеты и компоненты

Геометрия, материалы и звуки синтезируются программно для этого проекта. Отдельно скачанных моделей, текстур, шрифтов, музыки и аудиозаписей нет. Для текста используется встроенный шрифт Godot; движок содержит сторонние компоненты и шрифты, перечисленные в официальном файле `licenses/GODOT_COPYRIGHT.txt` вместе с авторами, лицензиями и условиями. Эти компоненты проектом не изменялись.

- Godot Engine 4.8-stable — Godot Engine contributors, Juan Linietsky и Ariel Manzur; MIT/Expat; исходник лицензии: https://github.com/godotengine/godot/blob/4.8-stable/LICENSE.txt. Копия: `licenses/GODOT_LICENSE.txt`.
- Сведения о компонентах и шрифтах Godot, их авторах и лицензиях: https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt. Копия: `licenses/GODOT_COPYRIGHT.txt`.

Голос Kutie Kim не используется: аудиофайлы и разрешение на публичное распространение не предоставлены.

Пользователь предоставил два изображения как референсы только для общего дизайна и цветов одежды. Сами изображения, элементы интерфейса, лицо и узнаваемая внешность на них в проект не включены; геометрия и цвета одежды созданы для игры программно.

## Изолированная проверка кандидата CharacterCreator

Во временном каталоге GitHub Actions для проверки импорта используются файлы `base_body_anim.glb`, `hair_long01.glb`, `clothing_jacket.glb`, `clothing_skirt.glb`, `clothing_bra.glb`, `clothing_panties.glb` и `clothing_shoes.glb` из [CharacterCreator, коммит e41b9b4368fe923ea2d83e4e635b898ce233d815](https://github.com/kblood/CharacterCreator/tree/e41b9b4368fe923ea2d83e4e635b898ce233d815/output), автор Kasper Olesen и участники MakeHuman. Автор проекта указывает для этих сгенерированных GLB и входящих анимаций **CC0 1.0**: [точные условия по файлам](https://github.com/kblood/CharacterCreator/blob/e41b9b4368fe923ea2d83e4e635b898ce233d815/LICENSE-NOTES.md#generated-files-owner-decision-2026-10-03). Код генератора имеет отдельную лицензию GPL-3.0-or-later и в проект не включён. Файлы загружаются только для диагностики, не изменены, не включены в игру и не заменяют действующую модель.
