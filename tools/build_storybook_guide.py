from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor, white
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from PIL import Image, ImageDraw, ImageFont
import textwrap, shutil

ROOT = Path(r"C:\work\chilldev")
OUT = ROOT / "output" / "pdf"
TMP = ROOT / "tmp" / "pdfs"
OUT.mkdir(parents=True, exist_ok=True)
TMP.mkdir(parents=True, exist_ok=True)
PDF = OUT / "storybook-guide-for-designers-v7.pdf"

imgs = [
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-66a1fca1-0780-4b6e-9a1a-9fd6383a48b2.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-9cc93468-71d5-4d77-9603-0ae706a26744.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-8a16155c-de24-4185-a26f-8c51facea882.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-3d39874f-6d95-40e0-93db-29c4fdc0fc30.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-9110175e-0cdf-4e85-9b3c-70fd7f90d2fe.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-77010c1c-dd2f-4666-8317-f393846f9da1.png"),
 Path(r"C:\Users\User\AppData\Local\Temp\codex-clipboard-4e6dbe38-bdd9-4a8c-97b1-1a9dcddbf067.png"),
]

font = Path(r"C:\Windows\Fonts\arial.ttf")
font_b = Path(r"C:\Windows\Fonts\arialbd.ttf")
pdfmetrics.registerFont(TTFont("UI", str(font)))
pdfmetrics.registerFont(TTFont("UIB", str(font_b)))

def annotated_navigation(source, target):
    im = Image.open(source).convert("RGBA")
    draw = ImageDraw.Draw(im)
    marker_font = ImageFont.truetype(str(font_b), 20)
    # Search field, Default story, another story.
    for number, (x, y) in enumerate([(276, 258), (276, 478), (276, 505)], 1):
        radius = 17
        draw.ellipse((x-radius, y-radius, x+radius, y+radius), fill="#2F6FEB", outline="white", width=3)
        label = str(number)
        box = draw.textbbox((0, 0), label, font=marker_font)
        tw, th = box[2]-box[0], box[3]-box[1]
        draw.text((x-tw/2, y-th/2-2), label, font=marker_font, fill="white")
    im.save(target)

nav_annotated = TMP / "navigation-annotated.png"
annotated_navigation(imgs[0], nav_annotated)

def annotated_toolbar(source, target):
    im = Image.open(source).convert("RGBA")
    draw = ImageDraw.Draw(im)
    marker_font = ImageFont.truetype(str(font_b), 15)
    # Reload, grid, background, measure, outlines, viewport, right-side viewing tools.
    points = [(323, 51), (353, 51), (382, 51), (410, 51), (438, 51), (467, 51), (825, 51)]
    for number, (x, y) in enumerate(points, 1):
        radius = 12
        draw.line((x, y-radius, x, 28), fill="#2F6FEB", width=2)
        draw.ellipse((x-radius, y-radius, x+radius, y+radius), fill="#2F6FEB", outline="white", width=2)
        label = str(number)
        box = draw.textbbox((0, 0), label, font=marker_font)
        tw, th = box[2]-box[0], box[3]-box[1]
        draw.text((x-tw/2, y-th/2-1), label, font=marker_font, fill="white")
    im.save(target)

toolbar_annotated = TMP / "toolbar-annotated.png"
annotated_toolbar(imgs[1], toolbar_annotated)

W,H=A4; M=42
INK=HexColor("#18202B"); MUTED=HexColor("#667085"); BLUE=HexColor("#2F6FEB")
PINK=HexColor("#FF4785"); PALE=HexColor("#F4F7FB"); LINE=HexColor("#DCE3EC")

def wrap(s, n): return textwrap.wrap(s, width=n, break_long_words=False)
def header(c, title, kicker):
    c.setFillColor(PINK); c.setFont("UIB",9); c.drawString(M,H-37,kicker.upper())
    c.setFillColor(INK); c.setFont("UIB",22)
    y=H-68
    for line in wrap(title,42): c.drawString(M,y,line); y-=26
    return y-8
def footer(c, n):
    c.setStrokeColor(LINE); c.line(M,27,W-M,27)
    c.setFillColor(MUTED); c.setFont("UI",8)
    c.drawString(M,15,"Storybook: инструкция для дизайнера")
    c.drawRightString(W-M,15,str(n))
def para(c, text, x,y,w, size=10.5, leading=15, color=INK):
    c.setFillColor(color); c.setFont("UI",size)
    maxc=max(20,int(w/(size*.52)))
    for line in wrap(text,maxc):
        c.drawString(x,y,line); y-=leading
    return y
def bullets(c, items, x,y,w):
    for item in items:
        c.setFillColor(BLUE); c.circle(x+3,y+3,2.3,fill=1,stroke=0)
        y=para(c,item,x+14,y,w-14,10.2,14)-5
    return y
def image_fit(c,path,x,y,w,h):
    im=Image.open(path); iw,ih=im.size
    s=min(w/iw,h/ih); nw,nh=iw*s,ih*s
    c.drawImage(str(path),x+(w-nw)/2,y+(h-nh)/2,nw,nh,preserveAspectRatio=True,mask='auto')
def callout(c, num, text, x,y,w):
    c.setFillColor(BLUE); c.circle(x+10,y-2,10,fill=1,stroke=0)
    c.setFillColor(white); c.setFont("UIB",9); c.drawCentredString(x+10,y-5,str(num))
    return para(c,text,x+27,y+2,w-27,9.5,13)
def page(c,n,title,kicker,body=None):
    y=header(c,title,kicker)
    if body: y=para(c,body,M,y,W-2*M,11,16)
    footer(c,n); return y

c=canvas.Canvas(str(PDF),pagesize=A4)
c.setTitle("Storybook: инструкция для дизайнера")

# 1 cover
c.setFillColor(INK); c.rect(0,0,W,H,fill=1,stroke=0)
c.setFillColor(PINK); c.roundRect(M,H-155,42,42,8,fill=1,stroke=0)
c.setFillColor(white); c.setFont("UIB",24); c.drawCentredString(M+21,H-145,"S")
c.setFont("UIB",30); c.drawString(M,H-220,"Storybook")
c.setFont("UI",18); c.drawString(M,H-252,"инструкция для дизайнера")
c.setFillColor(HexColor("#B9C2D0")); c.setFont("UI",11)
c.drawString(M,H-290,"Как открыть компонент и использовать инструменты просмотра")
image_fit(c,imgs[0],M,72,W-2*M,390)
c.setFillColor(white); c.setFont("UI",8); c.drawRightString(W-M,35,"Краткое руководство")
c.showPage()

# 2 navigation
y=page(c,2,"Начало работы","01 · Навигация",
"Слева находится каталог компонентов. Раскройте нужный раздел и выберите вариант компонента.")
image_fit(c,nav_annotated,M,270,W-2*M,410)
y=245
for number, description in [
    (1, "Поиск помогает быстро найти компонент по названию."),
    (2, "Default — основной интерактивный вариант компонента."),
    (3, "Другие stories показывают отдельные состояния или конфигурации."),
]:
    c.setFillColor(BLUE); c.setFont("UIB",10.5); c.drawString(M,y,str(number))
    c.setFillColor(INK); c.setFont("UI",10); c.drawString(M+24,y,description)
    y-=22
c.setFillColor(PALE); c.roundRect(M,55,W-2*M,63,8,fill=1,stroke=0)
para(c,"Docs содержит информацию преимущественно для разработчиков.",M+14,99,W-2*M-28,9.8,14)
c.showPage()

# 3 toolbar
y=page(c,3,"Верхняя панель","02 · Режимы просмотра",
"Кнопки над Canvas меняют способ отображения компонента. Доступный набор может отличаться в разных проектах.")
image_fit(c,toolbar_annotated,M,335,W-2*M,360)
y=310
for number, description in enumerate([
"Перезагрузка — заново отрисовать текущую story.",
"Сетка — включить вспомогательную сетку.",
"Фон — выбрать светлый, тёмный или другой подготовленный фон.",
"Измерение — увидеть размеры выбранного блока и расстояния вокруг него.",
"Контуры — показать границы элементов и контейнеров.",
"Viewport — выбрать тип экрана и его размеры.",
"Масштаб, полноэкранный режим и открытие Canvas отдельно помогают освободить рабочее пространство."
],1):
    c.setFillColor(BLUE); c.setFont("UIB",10.2); c.drawString(M,y,str(number))
    y=para(c,description,M+24,y,W-2*M-24,10.2,14)-5
c.showPage()

# 4 measure
y=page(c,4,"Измерение размеров и отступов","03 · Измерение",
"Режим измерения помогает увидеть размеры выбранного элемента и расстояния вокруг него.")
image_fit(c,imgs[2],90,275,415,415)
y=245
y=bullets(c,[
"Включите инструмент измерения в верхней панели.",
"Наведите курсор на нужный элемент в Canvas.",
"Storybook покажет ширину, высоту и отступы цветными метками.",
"Для точного просмотра используйте масштаб 100%."
],M,y,W-2*M)
c.showPage()

# 5 outlines
y=page(c,5,"Контуры элементов","04 · Контуры",
"Режим контуров показывает прямоугольные границы элементов и контейнеров внутри компонента.")
image_fit(c,imgs[1],M,285,W-2*M,420)
y=255
y=bullets(c,[
"Нажмите кнопку контуров в верхней панели.",
"Границы элементов появятся поверх компонента.",
"Режим можно сочетать с viewport, языком и Controls.",
"Нажмите кнопку повторно, чтобы скрыть контуры."
],M,y,W-2*M)
c.showPage()

# 6 background
y=page(c,6,"Смена темы","05 · Тема",
"Переключатель темы позволяет посмотреть компонент на светлом, тёмном или другом подготовленном фоне.")
image_fit(c,imgs[3],90,275,415,415)
y=245
y=bullets(c,[
"Откройте переключатель темы в верхней панели.",
"Выберите доступный вариант, например dark.",
"Меняется окружение Canvas, а не обязательно тема самого компонента.",
"Чтобы вернуться, снова откройте меню и выберите исходную тему."
],M,y,W-2*M)
c.showPage()

# 7 viewport
y=page(c,7,"Просмотр на разных экранах","06 · Viewport",
"Откройте меню Viewport и выберите подготовленный размер, например Small mobile.")
image_fit(c,imgs[4],110,230,375,470)
y=205
y=bullets(c,[
"Поля W и H показывают текущую ширину и высоту Canvas.",
"Размер можно изменить вручную, если нужного пресета нет.",
"Кнопка со стрелками меняет ширину и высоту местами.",
"Чтобы вернуться к обычному виду, выберите стандартный режим Viewport."
],M,y,W-2*M)
c.showPage()

# 8 locale
y=page(c,8,"Переключение языка","07 · Локализация",
"В панели с иконкой глобуса выберите язык. Компонент перерисуется с соответствующими переводами.")
image_fit(c,imgs[5],M,300,W-2*M,390)
y=275
y=bullets(c,[
"Активный язык отображается прямо на кнопке.",
"Меню содержит локали, подключённые в текущем Storybook.",
"Язык можно сочетать с мобильным viewport и другими режимами просмотра.",
"Если отдельный текст встроен в изображение, он может не измениться вместе с локалью."
],M,y,W-2*M)
c.showPage()

# 9 controls
y=page(c,9,"Изменение параметров","08 · Controls",
"Нижняя панель Controls позволяет менять данные текущей story без редактирования кода.")
image_fit(c,imgs[6],M,300,W-2*M,405)
y=276
y=bullets(c,[
"Каждая строка — доступный параметр компонента: например currency, price или lang.",
"Введите значение, выберите вариант из списка или переключите доступную настройку.",
"Изменения применяются сразу и работают вместе с инструментами верхней панели.",
"Кнопка сброса возвращает параметры к исходным значениям story."
],M,y,W-2*M)
c.showPage()

c.save()
print(PDF)
