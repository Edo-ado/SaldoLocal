"use strict";
const uid = () =>
  crypto.randomUUID
    ? crypto.randomUUID()
    : Date.now().toString(36) + Math.random().toString(36).slice(2);
const day = (d = new Date()) =>
  [
    d.getFullYear(),
    String(d.getMonth() + 1).padStart(2, "0"),
    String(d.getDate()).padStart(2, "0"),
  ].join("-");
const round = (n) => Math.round((n + Number.EPSILON) * 100) / 100;
// Crea un libro independiente con sus catálogos y colecciones iniciales.
function makeBook(name, base = "CRC") {
  return {
    id: uid(),
    name,
    base,
    accounts: [],
    entries: [],
    members: ["Yo"],
    categories: [
      "Alimentación",
      "Transporte",
      "Hogar",
      "Salario",
      "Comisión",
      "Otros",
    ],
    tags: [],
    budgets: [],
    goals: [],
    schedules: [],
    reminders: [],
  };
}
// Evalúa importes y operaciones con precedencia, valida el resultado y redondea a centavos.
function amount(expression) {
  const value = String(expression)
    .trim()
    .replaceAll(",", ".")
    .replaceAll(" ", "");
  if (!/^-?\d+(?:\.\d+)?(?:[+*/-]\d+(?:\.\d+)?)*$/.test(value))
    throw Error("Ingresá un importe o una operación válida.");
  const tokens = value.match(/^[-]?\d+(?:\.\d+)?|[+*/-]|\d+(?:\.\d+)?/g);
  let term = Number(tokens[0]),
    sum = 0;
  for (let i = 1; i < tokens.length; i += 2) {
    const op = tokens[i],
      n = Number(tokens[i + 1]);
    if (op === "*") term *= n;
    else if (op === "/") term /= n;
    else {
      sum += term;
      term = op === "-" ? -n : n;
    }
  }
  const result = round(sum + term);
  if (!Number.isSafeInteger(Math.round(result * 100)))
    throw Error("El importe queda fuera del rango admitido.");
  return result;
}
// Calcula el saldo de una cuenta hasta la fecha indicada, incluyendo transferencias.
function balance(book, account, until = "9999-12-31") {
  return round(
    book.entries
      .filter((e) => e.date <= until)
      .reduce(
        (n, e) =>
          n +
          (e.account === account.id
            ? e.type === "Ingreso"
              ? e.value
              : -e.value
            : 0) +
          (e.to === account.id ? e.received : 0),
        account.opened && account.opened > until ? 0 : account.initial,
      ),
  );
}
// Convierte cuentas incluidas a moneda base y separa activos, deuda y patrimonio neto.
function position(book, date) {
  let assets = 0,
    debt = 0;
  for (const a of book.accounts) {
    if (a.included === false) continue;
    const value = balance(book, a, date) * a.rate;
    if (value < 0) debt -= value;
    else assets += value;
  }
  return {
    assets: round(assets),
    debt: round(debt),
    net: round(assets - debt),
  };
}
// Valida y guarda un movimiento; una comisión se registra como gasto independiente.
function saveEntry(book, data, id) {
  const account = book.accounts.find((a) => a.id === data.account);
  const target = book.accounts.find((a) => a.id === data.to);
  const value = amount(data.value);
  if (!account || value <= 0 || !/^\d{4}-\d{2}-\d{2}$/.test(data.date))
    throw Error("Revisá cuenta, fecha e importe.");
  if (!["Ingreso", "Gasto", "Transferencia"].includes(data.type))
    throw Error("Tipo inválido.");
  const transfer = data.type === "Transferencia";
  if (transfer && (!target || account === target))
    throw Error("Elegí una cuenta de destino distinta.");
  const fee = transfer && data.fee ? amount(data.fee) : 0;
  if (fee < 0) throw Error("La comisión debe ser positiva.");
  const old = book.entries.find((e) => e.id === id);
  const rate = old && old.account === account.id ? old.rate : account.rate;
  const destRate =
    transfer && old && old.to === target.id
      ? old.destRate
      : transfer
        ? target.rate
        : 1;
  const entry = {
    id: id || uid(),
    type: data.type,
    value,
    account: account.id,
    to: transfer ? target.id : "",
    date: data.date,
    category: transfer ? "Transferencia" : data.category,
    member: data.member || "Yo",
    tag: data.tag || "",
    note: data.note || "",
    photo: data.photo || "",
    goal: data.goal || "",
    rate,
    destRate,
    received: transfer ? round((value * rate) / destRate) : 0,
  };
  if (old) book.entries[book.entries.indexOf(old)] = entry;
  else book.entries.push(entry);
  if (fee)
    book.entries.push({
      ...entry,
      id: uid(),
      type: "Gasto",
      category: data.feeCategory || "Comisión",
      value: fee,
      to: "",
      received: 0,
      goal: "",
      photo: "",
    });
  return entry;
}
// Calcula la siguiente fecha recurrente y conserva el día original cuando el mes lo permite.
function advance(date, cycle, anchor) {
  const d = new Date(date + "T12:00:00");
  if (cycle === "Mensual") {
    d.setDate(1);
    d.setMonth(d.getMonth() + 1);
    d.setDate(
      Math.min(
        anchor,
        new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate(),
      ),
    );
  } else d.setDate(d.getDate() + (cycle === "Semanal" ? 7 : 1));
  return day(d);
}
// Registra las ocurrencias vencidas y adelanta la próxima fecha de cada recurrencia.
function postDue(book, today = day()) {
  for (const s of book.schedules)
    while (s.next <= today) {
      if (
        !/^\d{4}-\d{2}-\d{2}$/.test(s.next) ||
        s.next < "1900-01-01" ||
        !Number.isInteger(s.anchor) ||
        s.anchor < 1 ||
        s.anchor > 31
      )
        throw Error("Fecha recurrente inválida.");
      saveEntry(book, { ...s.data, date: s.next });
      s.next = advance(s.next, s.cycle, s.anchor);
    }
}
// Lee filas CSV, incluidas celdas entre comillas y comillas escapadas.
function parseCsv(src) {
  const rows = [];
  let row = [],
    cell = "",
    quoted = false;
  src = src.replace(/^\uFEFF/, "");
  for (let i = 0; i < src.length; i++) {
    const c = src[i];
    if (c === '"') {
      if (quoted && src[i + 1] === '"') {
        cell += '"';
        i++;
      } else quoted = !quoted;
    } else if (!quoted && c === ",") {
      row.push(cell);
      cell = "";
    } else if (!quoted && c === "\n") {
      row.push(cell.replace(/\r$/, ""));
      rows.push(row);
      row = [];
      cell = "";
    } else cell += c;
  }
  if (quoted) throw Error("CSV incompleto.");
  if (cell || row.length) {
    row.push(cell.replace(/\r$/, ""));
    rows.push(row);
  }
  return rows;
}
