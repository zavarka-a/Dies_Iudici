# Портреты протагониста

Финальных портретов пока нет. Файлы не подставлены, поля портретов в
`res://resources/characters/protagonist.tres` пустые — диалоговая система
должна показывать окно без портрета, пока художник их не добавит.

Ожидаемые файлы (пиксель-арт, бюст, одна рамка, палитра `assets/palettes/`):

| Эмоция | Файл | Поле CharacterData |
|---|---|---|
| нейтральная | `protagonist_neutral.png` | `portrait_neutral` |
| грусть | `protagonist_sad.png` | `portrait_sad` |
| гнев | `protagonist_angry.png` | `portrait_angry` |
| удивление | `protagonist_surprised.png` | `portrait_surprised` |
| решимость | `protagonist_determined.png` | `portrait_determined` |
| усталость | `protagonist_tired.png` | `portrait_tired` |

Если эмоции нет, `CharacterData.get_portrait()` возвращает нейтральный портрет.
Имя героя скрыто: `display_name` пустой → в окне диалога показывается «???».
