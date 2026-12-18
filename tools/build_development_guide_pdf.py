from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    BaseDocTemplate,
    Frame,
    HRFlowable,
    KeepTogether,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "output" / "pdf" / "castle_escape_development_guide.pdf"

PAGE_WIDTH, PAGE_HEIGHT = A4
MARGIN_X = 19 * mm
MARGIN_TOP = 18 * mm
MARGIN_BOTTOM = 17 * mm

INK = colors.HexColor("#20242A")
MUTED = colors.HexColor("#606873")
GOLD = colors.HexColor("#B98735")
GOLD_LIGHT = colors.HexColor("#F3E6CD")
BLUE = colors.HexColor("#3C6E91")
PANEL = colors.HexColor("#F5F6F7")
LINE = colors.HexColor("#D9DDE1")
WHITE = colors.white


pdfmetrics.registerFont(TTFont("GuideRegular", r"C:\Windows\Fonts\arial.ttf"))
pdfmetrics.registerFont(TTFont("GuideBold", r"C:\Windows\Fonts\arialbd.ttf"))


class GuideDocTemplate(BaseDocTemplate):
    def __init__(self, filename: str):
        super().__init__(
            filename,
            pagesize=A4,
            leftMargin=MARGIN_X,
            rightMargin=MARGIN_X,
            topMargin=MARGIN_TOP,
            bottomMargin=MARGIN_BOTTOM,
            title="Castle Escape - инструкция по расширению проекта",
            author="Castle Escape Development Team",
            subject="Комнаты, враги, паки, модификаторы, награды и бесконечный забег",
        )
        frame = Frame(
            self.leftMargin,
            self.bottomMargin,
            self.width,
            self.height,
            id="main",
            leftPadding=0,
            rightPadding=0,
            topPadding=0,
            bottomPadding=0,
        )
        self.addPageTemplates(PageTemplate(id="guide", frames=[frame], onPage=draw_page))


def draw_page(canvas, doc):
    canvas.saveState()
    if doc.page > 1:
        canvas.setStrokeColor(LINE)
        canvas.setLineWidth(0.6)
        canvas.line(MARGIN_X, PAGE_HEIGHT - 12 * mm, PAGE_WIDTH - MARGIN_X, PAGE_HEIGHT - 12 * mm)
        canvas.setFont("GuideRegular", 8.5)
        canvas.setFillColor(MUTED)
        canvas.drawString(MARGIN_X, PAGE_HEIGHT - 9.5 * mm, "CASTLE ESCAPE  /  РУКОВОДСТВО ПО РАЗРАБОТКЕ")
    canvas.setStrokeColor(LINE)
    canvas.line(MARGIN_X, 12 * mm, PAGE_WIDTH - MARGIN_X, 12 * mm)
    canvas.setFont("GuideRegular", 8.5)
    canvas.setFillColor(MUTED)
    canvas.drawString(MARGIN_X, 8.2 * mm, "Godot 4.6  |  Модульная архитектура")
    canvas.drawRightString(PAGE_WIDTH - MARGIN_X, 8.2 * mm, f"{doc.page}")
    canvas.restoreState()


styles = getSampleStyleSheet()
TITLE = ParagraphStyle(
    "GuideTitle",
    fontName="GuideBold",
    fontSize=29,
    leading=34,
    textColor=INK,
    alignment=TA_LEFT,
    spaceAfter=12,
)
SUBTITLE = ParagraphStyle(
    "GuideSubtitle",
    fontName="GuideRegular",
    fontSize=13.5,
    leading=19,
    textColor=MUTED,
    spaceAfter=10,
)
H1 = ParagraphStyle(
    "GuideH1",
    fontName="GuideBold",
    fontSize=20,
    leading=24,
    textColor=INK,
    spaceBefore=5,
    spaceAfter=9,
)
H2 = ParagraphStyle(
    "GuideH2",
    fontName="GuideBold",
    fontSize=13.5,
    leading=17,
    textColor=BLUE,
    spaceBefore=8,
    spaceAfter=5,
)
BODY = ParagraphStyle(
    "GuideBody",
    fontName="GuideRegular",
    fontSize=10.3,
    leading=15.2,
    textColor=INK,
    spaceAfter=6,
)
BULLET = ParagraphStyle(
    "GuideBullet",
    parent=BODY,
    leftIndent=12,
    firstLineIndent=-8,
    bulletIndent=0,
    spaceAfter=3.5,
)
STEP = ParagraphStyle(
    "GuideStep",
    parent=BODY,
    leftIndent=18,
    firstLineIndent=-14,
    spaceAfter=4,
)
CALLOUT = ParagraphStyle(
    "GuideCallout",
    fontName="GuideRegular",
    fontSize=10,
    leading=14.5,
    textColor=INK,
    leftIndent=10,
    rightIndent=10,
    spaceBefore=5,
    spaceAfter=5,
)
CODE = ParagraphStyle(
    "GuideCode",
    fontName="Courier",
    fontSize=8.8,
    leading=12.5,
    textColor=colors.HexColor("#27313A"),
    backColor=colors.HexColor("#EEF1F3"),
    borderPadding=8,
    spaceBefore=5,
    spaceAfter=8,
)
SMALL = ParagraphStyle(
    "GuideSmall",
    fontName="GuideRegular",
    fontSize=8.8,
    leading=12.2,
    textColor=MUTED,
)


def p(text, style=BODY):
    return Paragraph(text, style)


def bullet(text):
    return Paragraph(f"• {text}", BULLET)


def step(number, text):
    return Paragraph(f"<b>{number}.</b> {text}", STEP)


def section_title(number, title, subtitle=None):
    items = [p(f"{number}. {title}", H1), HRFlowable(width="100%", thickness=1.1, color=GOLD, spaceAfter=8)]
    if subtitle:
        items.append(p(subtitle, SUBTITLE))
    return items


def callout(title, text, color=GOLD_LIGHT):
    table = Table(
        [[p(f"<b>{title}</b><br/>{text}", CALLOUT)]],
        colWidths=[PAGE_WIDTH - 2 * MARGIN_X],
    )
    table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, -1), color),
                ("BOX", (0, 0), (-1, -1), 0.7, GOLD),
                ("LEFTPADDING", (0, 0), (-1, -1), 8),
                ("RIGHTPADDING", (0, 0), (-1, -1), 8),
                ("TOPPADDING", (0, 0), (-1, -1), 7),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
            ]
        )
    )
    return table


def module_table(rows):
    data = [[p("Модуль", H2), p("Ответственность", H2)]]
    data.extend([[p(a, BODY), p(b, BODY)] for a, b in rows])
    table = Table(data, colWidths=[50 * mm, 122 * mm], repeatRows=1)
    table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), INK),
                ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
                ("GRID", (0, 0), (-1, -1), 0.5, LINE),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PANEL]),
                ("LEFTPADDING", (0, 0), (-1, -1), 7),
                ("RIGHTPADDING", (0, 0), (-1, -1), 7),
                ("TOPPADDING", (0, 0), (-1, -1), 6),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )
    return table


story = []

# Cover
story.extend(
    [
        Spacer(1, 23 * mm),
        p("CASTLE ESCAPE", ParagraphStyle("Kicker", parent=H2, fontSize=12, textColor=GOLD, spaceAfter=14)),
        p("Руководство по расширению проекта", TITLE),
        p(
            "Практический процесс создания комнат, врагов, паков, модификаторов, наград и билдов для бесконечного 2D-изометрического рогалика на Godot 4.6.",
            SUBTITLE,
        ),
        Spacer(1, 7 * mm),
        HRFlowable(width="100%", thickness=2.2, color=GOLD, spaceAfter=12),
        module_table(
            [
                ("BaseRoom", "Геометрия комнаты, враги, двери, зачистка и модификаторы."),
                ("BaseEnemy", "Здоровье, смерть, цель, видимость и эффекты атак."),
                ("Enemy Pack", "Готовая расстановка одного или нескольких типов врагов."),
                ("Room Modifier", "Правила, которые меняют врагов, игрока или всю комнату."),
                ("Reward", "Постоянное усиление билда или предмет инвентаря."),
            ]
        ),
        Spacer(1, 10 * mm),
        callout(
            "Главный принцип",
            "Игрок существует отдельно от комнат. Поэтому здоровье, характеристики, награды, инвентарь и статистика сохраняются до смерти персонажа.",
        ),
        Spacer(1, 18 * mm),
        p("Версия документа: 1.0", SMALL),
        p("Проект: C:\\work\\chilldev", SMALL),
        PageBreak(),
    ]
)

# Architecture
story.extend(section_title("1", "Архитектура бесконечного забега"))
story.append(p("Стартовая комната создаётся только первой. После неё игра независимо выбирает сцену комнаты и пак врагов из зарегистрированных пулов, а затем добавляет модификаторы. Обе двери ведут в одну комбинацию комнаты и пака, но предлагают разные модификаторы и метаданные риска."))
flow = [
    "СТАРТОВАЯ КОМНАТА",
    "БОЙ И ЗАЧИСТКА",
    "ВЫБОР НАГРАДЫ",
    "ВЫБОР ДВЕРИ",
    "СТАТИСТИКА И ИНВЕНТАРЬ",
    "СЛУЧАЙНЫЕ КОМНАТА + ПАК ВРАГОВ",
]
flow_data = []
for index, label in enumerate(flow):
    flow_data.append([p(label, ParagraphStyle(f"Flow{index}", parent=BODY, alignment=TA_CENTER, fontName="GuideBold", textColor=INK))])
    if index < len(flow) - 1:
        flow_data.append([p("↓", ParagraphStyle(f"Arrow{index}", parent=H1, alignment=TA_CENTER, textColor=GOLD, spaceAfter=0, spaceBefore=0))])
flow_table = Table(flow_data, colWidths=[150 * mm])
flow_table.setStyle(TableStyle([("BOX", (0, 0), (-1, -1), 0.6, LINE), ("BACKGROUND", (0, 0), (-1, -1), PANEL), ("TOPPADDING", (0, 0), (-1, -1), 5), ("BOTTOMPADDING", (0, 0), (-1, -1), 5)]))
story.append(flow_table)
story.append(Spacer(1, 7 * mm))
story.append(callout("Завершение забега", "Цикл повторяется без ограничения. Смерть уничтожает состояние текущего Game и возвращает игрока в главное меню."))
story.append(p("Основные постоянные данные забега:", H2))
for item in ["текущее и максимальное здоровье;", "числовые усиления атак и рывка;", "инвентарь;", "число убитых врагов и пройденных комнат;", "будущие пассивные и активные способности."]:
    story.append(bullet(item))
story.append(PageBreak())

# Rooms
story.extend(section_title("2", "Создание новой комнаты", "Основа: scenes/rooms/base_room.tscn"))
for n, text in enumerate([
    "Создать New Inherited Scene от base_room.tscn.",
    "Сохранить сцену в scenes/rooms/types/<имя>/<имя>.tscn.",
    "Настроить в Inspector размеры, изометрическую клетку, высоту стен, цвета и player_spawn_position.",
    "Добавить освещение в Torches.",
    "Оставить контейнер Enemies пустым: выбранный пак будет установлен во время игры.",
    "Добавить две сцены room_exit.tscn в Exits.",
    "Зарегистрировать PackedScene в ROOM_SCENES и идентификатор в ROOM_IDS файла game.gd.",
], 1):
    story.append(step(n, text))
story.append(p("Что уже делает BaseRoom", H2))
for item in ["рисует изометрический пол и стены;", "создаёт физические границы;", "устанавливает выбранный во время игры пак в Enemies и регистрирует его врагов;", "считает смерти и отправляет room_cleared;", "открывает двери после победы;", "содержит контейнеры Enemies, Torches, Exits и Modifiers."]:
    story.append(bullet(item))
story.append(callout("Ограничение", "StartRoom не добавляется в ROOM_IDS. Она является единственной разрешённой первой комнатой."))
story.append(p("Минимальная структура сцены", H2))
story.append(p("BaseRoom<br/>├─ Darkness<br/>├─ Boundaries<br/>├─ Torches<br/>├─ Enemies<br/>├─ Exits<br/>└─ Modifiers", CODE))
story.append(PageBreak())

# Enemies and packs
story.extend(section_title("3", "Создание нового врага", "Основа: scenes/enemies/base_enemy.tscn"))
for n, text in enumerate([
    "Создать унаследованную сцену от base_enemy.tscn.",
    "Создать отдельный скрипт и наследовать base_enemy.gd.",
    "Вызывать super._ready() и super._physics_process(delta).",
    "Реализовать внешний вид, перемещение, обнаружение и момент атаки.",
    "Передавать базовый урон через deal_damage_to_player(attack_damage).",
], 1):
    story.append(step(n, text))
story.append(p("BaseEnemy автоматически предоставляет здоровье, health bar, смерть, группу enemies, изометрическую видимость, выделение цели, элементальный цвет и список эффектов атаки."))
story.append(p("Принцип атаки", H2))
story.append(p("deal_damage_to_player(attack_damage)", CODE))
story.append(p("Этот вызов важен: через него проходят огненные, морозные и будущие эффекты. Прямой вызов player.take_damage() обойдёт систему модификаторов."))

story.append(p("Создание пака врагов", H1))
story.append(p("Пример: scenes/rooms/layouts/orc_pack.tscn"))
for n, text in enumerate([
    "Создать сцену с корневым Node2D.",
    "Добавить экземпляры нужных типов врагов.",
    "Расставить их в локальных координатах комнаты.",
    "Сохранить сцену в scenes/rooms/layouts/.",
    "Зарегистрировать PackedScene в ENEMY_PACK_SCENES и идентификатор в ENEMY_PACK_IDS файла game.gd.",
], 1):
    story.append(step(n, text))
story.append(callout("Runtime-композиция", "Пак не встраивается в комнату вручную. Game выбирает его отдельно, а BaseRoom устанавливает пак в Enemies и подключает сигналы смерти. Поэтому любой зарегистрированный пак совместим с любой зарегистрированной комнатой."))
story.append(PageBreak())

# Modifiers
story.extend(section_title("4", "Создание модификаторов", "Расположение: scenes/modifiers/"))
story.append(module_table([
    ("FireEnemies", "Добавляет атакам врагов периодический огненный урон."),
    ("FrostEnemiesModifier", "Добавляет атакам дополнительный холодный урон."),
    ("PoisonRoomModifier", "Наносит периодический урон игроку до зачистки комнаты."),
]))
story.append(Spacer(1, 5 * mm))
for n, text in enumerate([
    "Создать сцену с корневым Node.",
    "Получить текущую комнату через родительский контейнер Modifiers.",
    "Найти игрока, Enemies или другие узлы, которые должен изменить модификатор.",
    "Применить эффект в _ready() или во время _physics_process().",
    "Если эффект должен закончиться после боя, подключиться к room_cleared.",
    "Зарегистрировать сцену в MODIFIER_SCENES файла game.gd.",
    "Добавить идентификатор в варианты генератора дверей.",
], 1):
    story.append(step(n, text))
story.append(callout("Композиция", "В одну комнату можно добавить несколько сцен-модификаторов. Например: огненные враги + отравленная комната."))
story.append(p("Хороший модификатор не должен знать конкретное имя комнаты. Он работает через общие контейнеры и сигналы BaseRoom."))
story.append(PageBreak())

# Rewards and builds
story.extend(section_title("5", "Награды и формирование билда"))
story.append(p("Карты наград определены в scenes/ui/reward_selection/reward_selection.gd, а эффекты применяются в scenes/game/game.gd."))
for n, text in enumerate([
    "Создать уникальный строковый идентификатор.",
    "Добавить текст карты в REWARD_TEXT.",
    "Добавить идентификатор в reward_pool.",
    "Добавить обработку в _on_reward_selected().",
    "Изменение характеристики оформить отдельным методом Player.",
], 1):
    story.append(step(n, text))
story.append(p("Пример метода награды", H2))
story.append(p("func add_dash_speed_bonus(amount: float) -&gt; void:<br/>    dash_speed += amount", CODE))
story.append(p("Текущий билд складывается из:", H2))
for item in ["базовых параметров персонажа;", "числовых усилений автоатаки и активной атаки;", "режима снаряда активной атаки;", "будущих пассивных эффектов;", "предметов инвентаря."]:
    story.append(bullet(item))
story.append(callout("Следующий архитектурный шаг", "Когда наград станет много, определения стоит перенести в Godot Resource. Тогда контент можно будет создавать через Inspector без расширения большого match."))
story.append(PageBreak())

# Doors and QA
story.extend(section_title("6", "Двери, маршрутизация и метаданные"))
story.append(p("При создании комнаты игра один раз выбирает следующую сцену и пак врагов. Обе двери получают одинаковые destination_room_id и enemy_pack_id, но разные modifier_ids. После зачистки игрок подходит к открытой двери и нажимает K. Рядом с дверью появляется подсказка."))
story.append(module_table([
    ("modifier_ids", "До двух условий будущей комнаты: огонь, мороз, яд или обычный вариант."),
    ("difficulty_stars", "Случайная сложность от 1 до 5 звёзд."),
    ("rarity_id", "Серый, синий, фиолетовый или золотой цвет ожидаемой ценности."),
    ("destination_room_id", "Общая следующая сцена для обеих дверей."),
    ("enemy_pack_id", "Общий пак врагов для обеих дверей."),
]))
story.append(Spacer(1, 5 * mm))
story.append(p("Сейчас цвет и звёзды являются метаданными. В будущем функция предпросмотра сможет вычислять их из состава пака, модификаторов, сложности и ценности лута."))
story.append(callout("Интерфейс забега", "Вверху экрана постоянно показан номер текущей комнаты. Экран между комнатами содержит статистику, характеристики и инвентарь, а также кнопку выхода в главное меню."))

story.append(p("Контрольный список перед добавлением контента", H1))
checklist = [
    "Сцена наследуется от правильной базы.",
    "Новый идентификатор зарегистрирован в game.gd.",
    "Стартовая комната не попала в ROOM_IDS.",
    "В комнате есть две двери, а контейнер Enemies оставлен пустым.",
    "Пак врагов зарегистрирован отдельно в ENEMY_PACK_SCENES и ENEMY_PACK_IDS.",
    "Эффекты прекращаются после room_cleared, если это требуется.",
    "Переход сохраняет один и тот же экземпляр Player.",
    "Добавлен или обновлён smoke-тест.",
    "Headless-запуск Godot не содержит игровых ошибок.",
]
for item in checklist:
    story.append(bullet(f"□ {item}"))
story.append(PageBreak())

# File map
story.extend(section_title("7", "Карта основных файлов"))
story.append(module_table([
    ("scenes/game/game.gd", "Маршрутизация, статистика, применение наград и модификаторов."),
    ("scenes/rooms/base_room.*", "Переиспользуемая основа комнаты."),
    ("scenes/rooms/room_exit.*", "Предложение двери, визуальная редкость и переход."),
    ("scenes/enemies/base_enemy.*", "Переиспользуемая основа врага."),
    ("scenes/rooms/layouts/", "Паки врагов и повторяемые раскладки комнаты."),
    ("scenes/modifiers/", "Сцены правил комнаты и элементальных врагов."),
    ("scenes/ui/reward_selection/reward_selection.*", "Карты выбора награды."),
    ("scenes/ui/room_transition/room_transition.*", "Статистика, характеристики и инвентарь между комнатами."),
    ("tests/", "Smoke-тесты полного игрового потока."),
]))
story.append(Spacer(1, 8 * mm))
story.append(callout("Итог", "Добавление контента сводится к созданию унаследованных сцен и регистрации их идентификаторов. Игровой цикл сам комбинирует комнаты, паки, двери, модификаторы и награды до смерти игрока."))
story.append(Spacer(1, 8 * mm))
story.append(p("Полная текстовая версия инструкции также закреплена в README.md проекта.", SMALL))


def build():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc = GuideDocTemplate(str(OUTPUT))
    doc.build(story)
    print(OUTPUT)


if __name__ == "__main__":
    build()
