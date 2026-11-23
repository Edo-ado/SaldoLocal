"use strict";
// Valida la estructura y referencias de una copia antes de restaurarla.
function validateBackup(copy) {
  function check(ok) {
    if (!ok) throw Error("Copia incompleta o incompatible.");
  }
  const date = (s) =>
    typeof s === "string" &&
    /^\d{4}-\d{2}-\d{2}$/.test(s) &&
    s >= "1900-01-01" &&
    s <= "9999-12-31" &&
    !Number.isNaN(Date.parse(s)) &&
    new Date(s).toISOString().slice(0, 10) === s;
  const finite = (n) => typeof n === "number" && Number.isFinite(n);
  const strings = (list) =>
    Array.isArray(list) && list.every((s) => typeof s === "string");
  const validIds = (list) =>
    Array.isArray(list) &&
    list.every((x) => x && typeof x.id === "string" && x.id.length > 0) &&
    new Set(list.map((x) => x.id)).size === list.length;
  check(
    copy?.version === 1 &&
      validIds(copy.books) &&
      copy.books.some((b) => b.id === copy.active),
  );
  for (const book of copy.books) {
    check(typeof book.name === "string" && /^[A-Z]{3}$/.test(book.base));
    for (const k of ["accounts", "entries", "goals", "budgets", "schedules"])
      check(validIds(book[k]));
    for (const k of ["members", "categories", "tags"]) check(strings(book[k]));
    for (const a of book.accounts)
      check(
        typeof a.name === "string" &&
          finite(a.initial) &&
          finite(a.rate) &&
          a.rate > 0 &&
          /^[A-Z]{3}$/.test(a.currency),
      );
    const accounts = new Set(book.accounts.map((a) => a.id));
    for (const e of book.entries) {
      check(
        accounts.has(e.account) &&
          date(e.date) &&
          finite(e.value) &&
          e.value > 0 &&
          finite(e.rate) &&
          e.rate > 0,
      );
      check(["Gasto", "Ingreso", "Transferencia"].includes(e.type));
      if (e.type === "Transferencia")
        check(
          accounts.has(e.to) &&
            e.account !== e.to &&
            finite(e.received) &&
            finite(e.destRate) &&
            e.destRate > 0,
        );
      if (e.photo)
        check(
          typeof e.photo === "string" &&
            /^data:image\/jpeg;base64,[a-zA-Z0-9+/=]+$/.test(e.photo),
        );
    }
    for (const p of book.budgets)
      check(
        finite(p.limit) &&
          p.limit > 0 &&
          date(p.start) &&
          date(p.end) &&
          p.end >= p.start,
      );
    for (const g of book.goals)
      check(
        finite(g.limit) &&
          g.limit > 0 &&
          accounts.has(g.account) &&
          date(g.end),
      );
    for (const s of book.schedules) {
      check(
        date(s.next) &&
          Number.isInteger(s.anchor) &&
          s.anchor >= 1 &&
          s.anchor <= 31 &&
          ["Diaria", "Semanal", "Mensual"].includes(s.cycle),
      );
      const test = { ...book, entries: [] };
      saveEntry(test, { ...s.data, date: s.next });
    }
    book.reminders ??= [];
    check(validIds(book.reminders));
    for (const r of book.reminders)
      check(
        typeof r.note === "string" &&
          Number.isFinite(Date.parse(r.when)) &&
          [0, 1, 7].includes(r.days),
      );
  }
  return copy;
}
