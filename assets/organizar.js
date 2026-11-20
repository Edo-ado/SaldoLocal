"use strict";
// Describe el objetivo y la pauta de aportes de una meta.
function goalSummary(g) {
  const value = money(g.limit, account(g.account).currency);
  if (!g.plan || g.plan === "Libre") return "Objetivo " + value;
  const weeks = Math.max(
    1,
    Math.ceil((Date.parse(g.end) - Date.now()) / 604800000),
  );
  const weekly = g.plan === "52 semanas" ? g.limit / 1378 : g.limit / weeks;
  return (
    g.plan +
    " · " +
    money(weekly, account(g.account).currency) +
    (g.plan === "52 semanas" ? " de incremento semanal" : " por semana") +
    " · " +
    value
  );
}
// Calcula la próxima fecha aplicable para un recordatorio.
function nextReminder(r) {
  const time = new Date(r.when).getTime();
  if (!Number.isFinite(time)) throw Error("Fecha de recordatorio inválida.");
  if (time >= Date.now() || !r.days) return time;
  const step = r.days * 86400000;
  return time + Math.ceil((Date.now() - time) / step) * step;
}
// Solicita a Android la programación de un aviso local.
function scheduleAlarm(r, request = false) {
  const time = nextReminder(r);
  if (window.Archivos && time > Date.now())
    Archivos.aviso(r.id, r.note, time, r.days, request);
}
// Muestra los recordatorios del libro activo.
function reminderMenu() {
  const list = (b().reminders || [])
    .map((r) =>
      row(
        "removeReminder",
        r.id,
        r.note,
        new Date(nextReminder(r)).toLocaleString(),
        "Quitar",
      ),
    )
    .join("");
  openForm(
    "Recordatorios",
    list || '<p class="empty">Sin recordatorios.</p>',
    null,
    "",
    action("reminder", "Nuevo recordatorio", "primary"),
  );
}
// Solicita los datos y programa un recordatorio.
function reminderForm() {
  openForm(
    "Nuevo recordatorio",
    input("note", "Mensaje") +
      input("when", "Fecha y hora", day() + "T18:00", "datetime-local") +
      select("cycle", "Repetición", ["Una vez", "Diaria", "Semanal"]),
    (v) => {
      const r = {
        id: uid(),
        note: textName(v.note),
        when: v.when,
        days: { "Una vez": 0, Diaria: 1, Semanal: 7 }[v.cycle],
      };
      if (nextReminder(r) <= Date.now()) throw Error("Elegí una hora futura.");
      mutate(() => b().reminders.push(r));
      scheduleAlarm(r, true);
      reminderMenu();
    },
  );
}
// Confirma la eliminación y cancela el aviso correspondiente.
function removeReminder(id) {
  openForm(
    "Quitar recordatorio",
    "<p>Se cancelará el aviso programado.</p>",
    () => {
      mutate(() => (b().reminders = b().reminders.filter((r) => r.id !== id)));
      if (window.Archivos) Archivos.aviso(id, "", 0, 0, false);
      reminderMenu();
    },
    "Quitar",
  );
}
// Estima el patrimonio futuro a partir del flujo de los últimos 30 días.
function projection() {
  const start = day(new Date(Date.now() - 29 * 86400000)),
    end = day();
  const base = b().entries.filter((e) => e.date >= start && e.date <= end);
  const net = sum(base, "Ingreso") - sum(base, "Gasto"),
    patrimony = worth(end);
  openForm(
    "Proyección",
    summary(
      "Flujo neto de los últimos 30 días",
      money(net),
      start + " — " + end,
    ) +
      '<p class="hint">Estimación lineal si se repiten los ingresos y gastos de esos 30 días.</p>' +
      [30, 60, 90]
        .map(
          (n) =>
            '<div class="row"><span>En ' +
            n +
            " días</span><b>" +
            money(patrimony + (net * n) / 30) +
            "</b></div>",
        )
        .join(""),
    null,
  );
}
// Filtra movimientos y presenta una vista previa antes de exportar.
function previewCsv() {
  const records = dated();
  openForm(
    "Exportar CSV",
    input("min", "Importe mínimo en moneda base", "", "number", false) +
      input("max", "Importe máximo en moneda base", "", "number", false) +
      select("member", "Miembro", [["", "Todos"], ...b().members]) +
      select("category", "Categoría", [
        ["", "Todas"],
        ...b().categories,
        "Transferencia",
      ]) +
      '<section id="sample"></section>',
    () => {
      exportCsv(filtered());
    },
    "Guardar CSV",
  );
  function filtered() {
    const min = $("f-min").value,
      max = $("f-max").value,
      member = $("f-member").value,
      category = $("f-category").value;
    return records.filter(
      (e) =>
        (min === "" || e.value * e.rate >= +min) &&
        (max === "" || e.value * e.rate <= +max) &&
        (!member || member === e.member) &&
        (!category || category === e.category),
    );
  }
  function preview() {
    const list = filtered();
    $("sample").innerHTML =
      "<h3>" +
      list.length +
      " movimientos</h3>" +
      list
        .slice(0, 6)
        .map(
          (e) =>
            '<div class="row"><span>' +
            esc(e.date + " · " + e.category) +
            "</span><b>" +
            money(e.value, account(e.account).currency) +
            "</b></div>",
        )
        .join("");
  }
  for (const key of ["min", "max", "member", "category"])
    $("f-" + key).oninput = preview;
  preview();
}
