import fs from "node:fs/promises";
import path from "node:path";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const root = process.cwd();
const outputDir = path.join(root, "outputs", "019ff5f7-bf52-7dc0-9927-dc1862a0f4e2");
const outputPath = path.join(outputDir, "item_overhaul_catalog.xlsx");

const rarityNames = { common: "Обычный", quality: "Качественный", rare: "Редкий", epic: "Эпический" };
const slotNames = {
  head: "Голова", chest: "Тело", hands: "Руки", legs: "Ноги", auto_attack: "Автоатака", active_attack: "Активная атака",
  off_hand: "Вторая рука", ring: "Кольцо", necklace: "Ожерелье",
};
const statNames = {
  max_health: "Макс. здоровье (особенность узника)", active_attack_damage: "Урон активной атаки",
  active_attack_projectile_damage: "Урон режима снаряда активной атаки", auto_attack_damage: "Урон автоатаки",
  move_speed: "Скорость движения", dash_speed: "Скорость рывка",
  active_attack_projectile_range: "Дальность режима снаряда активной атаки", vision_radius: "Радиус обзора",
  dash_cooldown_reduction: "Сокращение перезарядки рывка", on_kill_heal: "Лечение за убийство",
  active_attack_radius: "Радиус активной атаки", auto_attack_radius: "Радиус автоатаки",
  auto_attack_radius_percent: "Радиус автоатаки",
  auto_attack_windup_reduction: "Сокращение подготовки автоатаки", dash_duration: "Длительность рывка",
  active_attack_projectile_cooldown_reduction: "Сокращение перезарядки режима снаряда активной атаки", healing_bonus: "Бонус лечения",
  active_attack_cooldown_reduction: "Сокращение перезарядки активной атаки (с)",
  dodge_chance: "Шанс полностью избежать урона",
  frost_resistance: "Сопротивление морозному урону",
  fire_resistance: "Сопротивление огненному урону",
  incoming_damage_reduction: "Снижение всего входящего урона",
};
const setNames = {
  prisoner: "Стойкость узника", shadow_runner: "Бегущий по теням", duelist: "Дуэлянт",
  titan: "Титан", ranger: "Следопыт", castle_flame: "Пламя замка",
  ice_guard: "Ледяная стража", plague_doctor: "Чумной лекарь",
  poison_fang: "Ядовитый клык", gate_guard: "Страж ворот", messenger: "Гонец",
  night_hunter: "Ночной охотник",
};
const legacySets = {
  health_helmet: "prisoner", health_armor: "prisoner", health_gloves: "prisoner",
  health_boots: "prisoner", shield: "gate_guard",
};
const setDefs = {
  prisoner: { full: 4, tiers: { 4: { health: 10, on_kill_heal: 5 } } },
  shadow_runner: { full: 4, tiers: { 4: { dash_speed: 50, dash_cooldown_reduction: 0.25, dash_damage_active: true } } },
  duelist: { full: 3, tiers: { 3: { auto_radius: 15, third_auto_bonus: 20 } } },
  titan: { full: 3, tiers: { 3: { auto_windup_reduction: 0.1, auto_radius: 40 } } },
  ranger: { full: 3, tiers: { 3: { active_projectile_cooldown_reduction: 0.15, active_projectile_range: 60, target_range: 40, secondary_projectile: true } } },
  castle_flame: { full: 3, tiers: { 3: { auto_fire: true, auto_fire_damage_ratio: 0.2, auto_fire_duration: 20, auto_fire_tick_interval: 1 } } },
  ice_guard: { full: 3, tiers: { 3: { auto_frost: true, auto_frost_slow_multiplier: 0.65, auto_frost_duration: 2 } } },
  plague_doctor: { full: 3, tiers: { 3: { healing_bonus: 20, heal_after_potion: 5, combat_health_regen: 1 } } },
  poison_fang: { full: 3, tiers: { 3: { auto_radius: 10, auto_poison: true, auto_poison_damage_ratio: 0.5, auto_poison_duration: 10, auto_poison_tick_interval: 1 } } },
  gate_guard: { full: 4, tiers: { 4: { damage_reflection_ratio: 0.3 } } },
  messenger: { full: 3, tiers: { 3: { dash_duration: 0.03, move_speed: 40, dash_speed: 100 } } },
  night_hunter: { full: 4, tiers: { 4: { vision_radius: 40, active_projectile_cooldown_reduction: 0.2, target_range: 80, projectile_pierce: true } } },
};

function scalar(text, key, fallback = "") {
  const m = text.match(new RegExp(`^${key}\\s*=\\s*(.+)$`, "m"));
  if (!m) return fallback;
  const raw = m[1].trim();
  if (raw.startsWith('"')) { try { return JSON.parse(raw); } catch { return raw.slice(1, -1); } }
  if (raw === "true") return true;
  if (raw === "false") return false;
  const n = Number(raw);
  return Number.isNaN(n) ? raw : n;
}

function dictionary(text, key) {
  const m = text.match(new RegExp(`^${key}\\s*=\\s*\\{([^}]*)\\}`, "m"));
  if (!m) return {};
  const out = {};
  for (const pair of m[1].split(",")) {
    const pm = pair.match(/"([^"]+)"\s*:\s*(-?\d+(?:\.\d+)?)/);
    if (pm) out[pm[1]] = Number(pm[2]);
  }
  return out;
}
function stringArray(text, key) {
  const m = text.match(new RegExp(`^${key}\\s*=\\s*\\[([^\\]]*)\\]`, "m"));
  return m ? [...m[1].matchAll(/"([^"]+)"/g)].map(x => x[1]) : [];
}

function fmtNumber(value) {
  const rounded = Math.round(Number(value) * 10000) / 10000;
  return Number.isInteger(rounded) ? String(rounded) : String(rounded).replace(".", ",");
}
function pct(value) { return `${Math.round(value * 100)}%`; }
function formatStats(stats, resistances = []) {
  const parts = ["+5 Макс. здоровье (за надетый предмет)"];
  parts.push(...Object.entries(stats).filter(([,v]) => Number(v) !== 0).map(([k,v]) => {
    const value = ["dash_cooldown_reduction", "auto_attack_windup_reduction", "active_attack_projectile_cooldown_reduction", "dodge_chance", "frost_resistance", "fire_resistance", "incoming_damage_reduction", "auto_attack_radius_percent"].includes(k) ? pct(Number(v)) : fmtNumber(Number(v));
    return `+${value} ${statNames[k] ?? k}`;
  }));
  for (const resistance of resistances) parts.push(`Сопротивление: ${{fire:"огонь",frost:"мороз",poison:"яд"}[resistance] ?? resistance}`);
  return parts.join("; ") || "—";
}
function formatUpgrade(upgrades) {
  return Object.entries(upgrades).map(([k,v]) => {
    const value = ["dash_cooldown_reduction", "auto_attack_windup_reduction", "active_attack_projectile_cooldown_reduction", "dodge_chance", "frost_resistance", "fire_resistance", "incoming_damage_reduction", "auto_attack_radius_percent"].includes(k) ? pct(Number(v)) : fmtNumber(Number(v));
    return `+${value} ${statNames[k] ?? k} за уровень`;
  }).join("; ") || "—";
}
function formatAtFive(stats, upgrades, resistances = []) {
  const keys = new Set([...Object.keys(stats), ...Object.keys(upgrades)]);
  const total = {};
  for (const k of keys) total[k] = Number(stats[k] || 0) + Number(upgrades[k] || 0) * 5;
  return formatStats(total, resistances);
}
function formatBonus(key, value) {
  const labels = {
    health: "Макс. здоровье", on_kill_heal: "Лечение за убийство", dash_speed: "Скорость рывка",
    dash_cooldown_reduction: "Сокращение перезарядки рывка", auto_radius: "Радиус автоатаки",
    third_auto_bonus: "Бонус 3-й автоатаки", auto_windup_reduction: "Сокращение подготовки автоатаки",
    auto_radius: "Радиус автоатаки", active_projectile_cooldown_reduction: "Сокращение перезарядки режима снаряда активной атаки",
    active_projectile_range: "Дальность режима снаряда активной атаки", target_range: "Дальность захвата цели",
    healing_bonus: "Бонус лечения", heal_after_potion: "Лечение после зелья", dash_duration: "Длительность рывка",
    move_speed: "Скорость движения", vision_radius: "Радиус обзора",
  };
  if (key === "resistance") return `Сопротивление: ${value === "fire" ? "огонь" : "мороз"}`;
  if (key === "resistances") return `Сопротивления: ${value.map(x => ({fire:"огонь",frost:"мороз",poison:"яд"}[x] ?? x)).join(", ")}`;
  if (key === "auto_radius") return `Радиус автоатаки увеличен на ${fmtNumber(value)}`;
  if (key === "third_auto_bonus") return `каждая 3-я автоатака наносит дополнительно ${fmtNumber(value)} урона`;
  if (key === "auto_fire") return "Автоатаки поджигают";
  if (key === "auto_fire_damage_ratio") return `Горение наносит дополнительные ${Math.round(value * 100)}% от урона автоатаки`;
  if (key === "auto_fire_duration") return `Длительность горения: ${fmtNumber(value)} с`;
  if (key === "auto_fire_tick_interval") return `Период урона: каждые ${fmtNumber(value)} с`;
  if (key === "auto_frost") return "Автоатаки накладывают морозное замедление";
  if (key === "auto_frost_slow_multiplier") return `Мороз снижает скорость врага на ${Math.round((1 - value) * 100)}%`;
  if (key === "auto_frost_duration") return `Длительность морозного замедления: ${fmtNumber(value)} с`;
  if (key === "auto_poison") return "Автоатаки отравляют";
  if (key === "auto_poison_damage_ratio") return `Яд наносит дополнительные ${Math.round(value * 100)}% от урона автоатаки`;
  if (key === "auto_poison_duration") return `Длительность отравления: ${fmtNumber(value)} с`;
  if (key === "auto_poison_tick_interval") return `Период урона: каждые ${fmtNumber(value)} с`;
  if (key === "dash_damage_active") return "Рывок наносит пройденным насквозь врагам урон, равный урону активной атаки (один раз за рывок)";
  if (key === "projectile_pierce") return "Стрелы проходят сквозь врагов и наносят полный урон каждому врагу на пути (один раз на врага от каждой стрелы)";
  if (key === "secondary_projectile") return "Дальняя активная атака выпускает дополнительный снаряд в ближайшую к выделенной другую цель в радиусе атаки";
  if (key === "damage_reflection_ratio") return `Атакующий враг получает в ответ ${Math.round(value * 100)}% нанесённого им прямого урона`;
  if (key === "combat_health_regen") return `Во время боя восстанавливает ${fmtNumber(value)} здоровья в секунду; без живых врагов в комнате регенерация не работает`;
  const percentKeys = new Set(["dash_cooldown_reduction", "auto_windup_reduction", "active_projectile_cooldown_reduction"]);
  return `+${percentKeys.has(key) ? pct(value) : fmtNumber(value)} ${labels[key] ?? key}`;
}
function tierText(tiers, onlyFull = false) {
  const entries = Object.entries(tiers).sort((a,b) => Number(a[0])-Number(b[0]));
  const filtered = onlyFull ? entries.slice(-1) : entries;
  return filtered.map(([count, bonuses]) => `${count} шт.: ${Object.entries(bonuses).map(([k,v]) => formatBonus(k,v)).join("; ")}`).join("\n");
}

async function collectItems() {
  const items = [];
  for (const rarity of Object.keys(rarityNames)) {
    const dir = path.join(root, "scenes", "items", rarity);
    for (const file of await fs.readdir(dir)) {
      if (!file.endsWith(".tscn")) continue;
      const text = await fs.readFile(path.join(dir, file), "utf8");
      const type = scalar(text, "item_type", "equipment");
      const slot = scalar(text, "equipment_slot", "");
      if (type !== "equipment" || !slot) continue;
      const id = scalar(text, "item_id", path.basename(file, ".tscn"));
      const stats = {};
      for (const [field, key] of [["max_health_bonus","max_health"],["active_attack_damage_bonus","active_attack_damage"],["active_attack_projectile_damage_bonus","active_attack_projectile_damage"],["auto_attack_damage_bonus","auto_attack_damage"],["move_speed_bonus","move_speed"],["dash_speed_bonus","dash_speed"],["active_attack_projectile_range_bonus","active_attack_projectile_range"],["vision_radius_bonus","vision_radius"],["dash_cooldown_reduction","dash_cooldown_reduction"],["on_kill_heal","on_kill_heal"],["active_attack_radius_bonus","active_attack_radius"],["auto_attack_radius_bonus","auto_attack_radius"],["auto_attack_radius_percent","auto_attack_radius_percent"],["auto_attack_windup_reduction","auto_attack_windup_reduction"],["dash_duration_bonus","dash_duration"],["active_attack_projectile_cooldown_reduction","active_attack_projectile_cooldown_reduction"],["active_attack_cooldown_reduction","active_attack_cooldown_reduction"],["healing_bonus","healing_bonus"],["dodge_chance","dodge_chance"],["frost_resistance","frost_resistance"],["fire_resistance","fire_resistance"],["incoming_damage_reduction","incoming_damage_reduction"]]) {
        const v = Number(scalar(text, field, 0)); if (v) stats[key] = v;
      }
      items.push({ id, name: scalar(text, "display_name", id), rarity: scalar(text, "rarity_id", rarity), slot, twoHanded: scalar(text, "two_handed", false), setId: scalar(text, "set_id", legacySets[id] ?? "") || legacySets[id] || "", stats, upgrades: dictionary(text, "upgrade_bonuses"), resistances: stringArray(text, "resistances") });
    }
  }
  return items.sort((a,b) => a.name.localeCompare(b.name, "ru"));
}

function styleSheet(sheet, titleRange, headerRange, bodyRange, widths) {
  sheet.showGridLines = false;
  sheet.getRange(titleRange).format = { fill: "#172033", font: { bold: true, color: "#FFFFFF", size: 16 }, verticalAlignment: "center" };
  sheet.getRange(titleRange).format.rowHeight = 34;
  sheet.getRange(headerRange).format = { fill: "#2A3B57", font: { bold: true, color: "#FFFFFF" }, wrapText: true, verticalAlignment: "center", borders: { preset: "inside", style: "thin", color: "#4C607F" } };
  sheet.getRange(headerRange).format.rowHeight = 32;
  sheet.getRange(bodyRange).format = { verticalAlignment: "top", wrapText: true, borders: { insideHorizontal: { style: "thin", color: "#DCE3EC" } } };
  widths.forEach((w, i) => sheet.getRangeByIndexes(0, i, 1, 1).format.columnWidth = w);
  sheet.freezePanes.freezeRows(3);
}

const items = await collectItems();
const setItems = items.filter(x => x.setId);
const standalone = items.filter(x => !x.setId);
const wb = Workbook.create();
const overview = wb.worksheets.add("Обзор сетов");
const setsSheet = wb.worksheets.add("Предметы сетов");
const standaloneSheet = wb.worksheets.add("Вне сетов");

overview.mergeCells("A1:E1");
overview.getRange("A1").values = [["Сеты экипировки — бонусы комплекта"]];
overview.mergeCells("A2:E2");
overview.getRange("A2").values = [["Бонус активируется только при полностью собранном комплекте. Неполный сет бонусов не даёт."]];
overview.getRange("A3:E3").values = [["Сет", "Нужно для полного сета", "Предметов в каталоге", "Бонус полного сета", "ID сета"]];
const overviewRows = Object.entries(setDefs).map(([id, def]) => [setNames[id] ?? id, def.full, setItems.filter(x => x.setId === id).length, tierText(def.tiers), id]);
overview.getRangeByIndexes(3,0,overviewRows.length,5).values = overviewRows;
styleSheet(overview, "A1:E1", "A3:E3", `A4:E${3+overviewRows.length}`, [24,18,18,70,20]);
overview.getRange("A2:E2").format = { fill: "#E8EEF6", font: { italic: true, color: "#40516B" }, wrapText: true };
overview.getRange(`B4:C${3+overviewRows.length}`).format.horizontalAlignment = "center";
overview.getRange(`C4:C${3+overviewRows.length}`).conditionalFormats.addCustom("=C4<B4", { fill: "#FFE4E6", font: { color: "#9F1239", bold: true } });
overview.tables.add(`A3:E${3+overviewRows.length}`, true, "SetsOverviewTable").style = "TableStyleMedium2";

setsSheet.mergeCells("A1:J1");
setsSheet.getRange("A1").values = [["Надеваемые предметы по сетам"]];
setsSheet.mergeCells("A2:J2");
setsSheet.getRange("A2").values = [["Каждый надетый предмет даёт +5 HP. Статы +5 рассчитаны как общий бонус экипировки + базовая особенность + 5 × шаг улучшения."]];
setsSheet.getRange("A3:J3").values = [["Сет", "Предмет", "Слот", "Редкость", "Базовые статы (+0)", "Шаг улучшения (+1)", "Итоговые статы (+5)", "Полный сет", "Все бонусы полного сета", "ID предмета"]];
const setRows = setItems.sort((a,b) => (setNames[a.setId] ?? a.setId).localeCompare(setNames[b.setId] ?? b.setId, "ru") || a.name.localeCompare(b.name,"ru")).map(x => {
  const def = setDefs[x.setId];
  return [setNames[x.setId] ?? x.setId, x.name, `${slotNames[x.slot] ?? x.slot}${x.twoHanded ? " (двуручное)" : ""}`, rarityNames[x.rarity], formatStats(x.stats,x.resistances), formatUpgrade(x.upgrades), formatAtFive(x.stats,x.upgrades,x.resistances), def?.full ?? "—", def ? tierText(def.tiers) : "—", x.id];
});
setsSheet.getRangeByIndexes(3,0,setRows.length,10).values = setRows;
styleSheet(setsSheet, "A1:J1", "A3:J3", `A4:J${3+setRows.length}`, [24,27,18,15,36,39,38,12,44,24]);
setsSheet.getRange("A2:J2").format = { fill: "#E8EEF6", font: { italic: true, color: "#40516B" }, wrapText: true };
setsSheet.tables.add(`A3:J${3+setRows.length}`, true, "SetItemsTable").style = "TableStyleMedium2";

standaloneSheet.mergeCells("A1:G1");
standaloneSheet.getRange("A1").values = [["Надеваемые предметы вне сетов"]];
standaloneSheet.mergeCells("A2:G2");
standaloneSheet.getRange("A2").values = [["Каждый предмет даёт +5 HP за факт экипировки. Расходники и материалы улучшения сюда не включены."]];
standaloneSheet.getRange("A3:G3").values = [["Предмет", "Слот", "Редкость", "Базовые статы (+0)", "Шаг улучшения (+1)", "Итоговые статы (+5)", "ID предмета"]];
const standaloneRows = standalone.map(x => [x.name, `${slotNames[x.slot] ?? x.slot}${x.twoHanded ? " (двуручное)" : ""}`, rarityNames[x.rarity], formatStats(x.stats,x.resistances), formatUpgrade(x.upgrades), formatAtFive(x.stats,x.upgrades,x.resistances), x.id]);
standaloneSheet.getRangeByIndexes(3,0,standaloneRows.length,7).values = standaloneRows;
styleSheet(standaloneSheet, "A1:G1", "A3:G3", `A4:G${3+standaloneRows.length}`, [28,19,15,38,40,38,25]);
standaloneSheet.getRange("A2:G2").format = { fill: "#E8EEF6", font: { italic: true, color: "#40516B" }, wrapText: true };
standaloneSheet.tables.add(`A3:G${3+standaloneRows.length}`, true, "StandaloneItemsTable").style = "TableStyleMedium2";

await fs.mkdir(outputDir, { recursive: true });
for (const [sheetName, fileName] of [["Обзор сетов","preview_sets_overview.png"],["Предметы сетов","preview_set_items.png"],["Вне сетов","preview_standalone.png"]]) {
  const preview = await wb.render({ sheetName, autoCrop: "all", scale: 1, format: "png" });
  await fs.writeFile(path.join(outputDir,fileName), new Uint8Array(await preview.arrayBuffer()));
}
const keyCheck = await wb.inspect({ kind: "table", range: `Обзор сетов!A1:E${3+overviewRows.length}`, include: "values,formulas", tableMaxRows: 20, tableMaxCols: 10 });
const errorCheck = await wb.inspect({ kind: "match", searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A", options: { useRegex: true, maxResults: 100 }, summary: "final formula error scan" });
const output = await SpreadsheetFile.exportXlsx(wb);
await output.save(outputPath);
console.log(JSON.stringify({ outputPath, counts: { equipment: items.length, setItems: setItems.length, standalone: standalone.length, sets: overviewRows.length }, keyCheck: keyCheck.ndjson, errorCheck: errorCheck.ndjson }, null, 2));
