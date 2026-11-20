"use strict";
const $ = (id) => document.getElementById(id);
const esc = (v) =>
  String(v ?? "").replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
const options = (list, v) =>
  list
    .map((item) => {
      const [key, name] = Array.isArray(item) ? item : [item, item];
      return (
        '<option value="' +
        esc(key) +
        '" ' +
        (key === v ? "selected" : "") +
        ">" +
        esc(name) +
        "</option>"
      );
    })
    .join("");
const field = (key, label, html) =>
  '<label for="f-' + key + '">' + esc(label) + "</label>" + html;
const input = (key, label, value = "", type = "text", required = true) =>
  field(
    key,
    label,
    '<input id="f-' +
      key +
      '" name="' +
      key +
      '" type="' +
      type +
      '" value="' +
      esc(value) +
      '" ' +
      (required ? "required" : "") +
      ">",
  );
const select = (key, label, list, value) =>
  field(
    key,
    label,
    '<select id="f-' +
      key +
      '" name="' +
      key +
      '">' +
      options(list, value) +
      "</select>",
  );
const action = (name, label, cls = "sub", id = "") =>
  '<button type="button" class="' +
  cls +
  '" data-action="' +
  name +
  '" data-id="' +
  esc(id) +
  '">' +
  esc(label) +
  "</button>";
const row = (name, id, title, desc, right = "", style = "", icon = "") =>
  '<button type="button" class="row" data-action="' +
  name +
  '" data-id="' +
  esc(id) +
  '">' +
  (icon
    ? '<i class="row-icon ' + style + '" aria-hidden="true">' + icon + "</i>"
    : "") +
  "<span>" +
  esc(title) +
  "<small>" +
  esc(desc) +
  '</small></span><strong class="' +
  style +
  '">' +
  esc(right) +
  "</strong></button>";
const money = (n, c = b().base) =>
  new Intl.NumberFormat("es-CR", {
    style: "currency",
    currency: c,
    maximumFractionDigits: 2,
  }).format(n);
const fmtMonth = () => day().slice(0, 7);
const initialBook = makeBook("Mi libro");
let state = JSON.parse(localStorage.getItem("saldo-v1") || "null") || {
  books: [initialBook],
  active: initialBook.id,
};
const b = () => state.books.find((x) => x.id === state.active);
const account = (id) => b().accounts.find((a) => a.id === id);
const accountList = () =>
  b().accounts.map((a) => [a.id, a.name + " · " + a.currency]);
let view = "Movimientos",
  period = fmtMonth(),
  query = "",
  group = "Categoría",
  from = "",
  until = "",
  filterAccount = "",
  committing,
  activeMenu = "";
const tabs = { Movimientos: "▤", Cuentas: "▰", Reportes: "◔", Organizar: "⊞" };
const menuIcons = {
  Libros: "📚",
  Presupuestos: "🧮",
  Metas: "🎯",
  Recurrencias: "🔁",
  Categorías: "🗂️",
  Miembros: "👥",
  Etiquetas: "🏷️",
  Recordatorios: "⏰",
  Proyección: "🔭",
  Archivos: "📁",
};
const modal = $("dialog");
// Guarda el estado completo en el almacenamiento local del WebView.
function persist() {
  localStorage.setItem("saldo-v1", JSON.stringify(state));
}
// Aplica un cambio y restaura el estado anterior si ocurre un error.
function mutate(work) {
  const before = JSON.stringify(state);
  try {
    work();
    persist();
  } catch (e) {
    state = JSON.parse(before);
    throw e;
  }
}
// Prepara el diálogo reutilizable y conecta la acción de guardado.
function openForm(title, html, submit, label = "Guardar", extra = "") {
  $("entry-calculator")?.remove();
  modal.classList.toggle("editing", Boolean(submit));
  $("title").textContent = title;
  $("fields").innerHTML = html;
  modal.classList.toggle(
    "movement-form",
    Boolean($("fields").querySelector(".type-tabs")),
  );
  if (submit && !modal.classList.contains("movement-form")) {
    for (const label of $("fields").querySelectorAll("label[for]")) {
      const control = label.nextElementSibling;
      if (
        !control ||
        control.id !== label.htmlFor ||
        !control.matches("input, select, textarea")
      )
        continue;
      const row = document.createElement("div");
      row.className = "form-setting";
      label.before(row);
      row.append(label, control);
    }
  }
  $("error").textContent = "";
  committing = submit;
  $("actions").innerHTML =
    extra +
    (submit ? '<button class="primary">' + esc(label) + "</button>" : "");
  if (!modal.open) modal.showModal();
  modal.scrollTop = 0;
  $("fields").scrollTop = 0;
}
// Construye una sección desplegable para campos opcionales.
function fold(title, fields, expanded = false) {
  return (
    '<details class="options-fold"' +
    (expanded ? " open" : "") +
    "><summary>" +
    esc(title) +
    "</summary><div>" +
    fields +
    "</div></details>"
  );
}
// Agrupa dos campos en una fila del formulario.
function pair(first, second) {
  return (
    '<div class="field-pair"><div>' +
    first +
    "</div><div>" +
    second +
    "</div></div>"
  );
}
// Construye el campo de moneda con sugerencias de códigos.
function currencyField(label, value) {
  const codes = [
    ...new Set([value, b().base, "CRC", "USD", "EUR", "MXN", "CAD", "GBP"]),
  ];
  return (
    input("currency", label, value).replace(
      'name="currency"',
      'name="currency" list="currency-list" maxlength="3" autocapitalize="characters"',
    ) +
    '<datalist id="currency-list">' +
    options(codes) +
    "</datalist>"
  );
}
// Cierra el diálogo activo.
function closeModal() {
  modal.close();
  committing = null;
}
$("close").onclick = closeModal;
$("form").onsubmit = async (e) => {
  e.preventDefault();
  if (!committing) return;
  const submit = committing;
  try {
    const values = Object.fromEntries(new FormData(e.target));
    await submit(values);
    if (committing === submit) closeModal();
    render();
  } catch (err) {
    $("error").textContent = err.message;
  }
};
const dated = () =>
  b().entries.filter(
    (e) =>
      (!period ||
        (view === "Reportes" && (from || until)) ||
        e.date.startsWith(period)) &&
      (view !== "Reportes" ||
        ((!from || e.date >= from) &&
          (!until || e.date <= until) &&
          (!filterAccount ||
            e.account === filterAccount ||
            e.to === filterAccount))),
  );
const sum = (rows, type) =>
  round(
    rows
      .filter((e) => e.type === type)
      .reduce((n, e) => n + e.value * e.rate, 0),
  );
const worth = (date) => position(b(), date).net;
// Construye la fila visible de un movimiento.
function entryRow(e) {
  const a = account(e.account),
    dest = account(e.to);
  return row(
    "entry",
    e.id,
    e.type === "Transferencia" ? a.name + " → " + dest.name : e.category,
    [e.date, a.name, e.member, e.tag, e.note].filter(Boolean).join(" · "),
    (e.type === "Gasto" ? "−" : "") + money(e.value, a.currency),
    e.type === "Gasto" ? "neg" : e.type === "Ingreso" ? "pos" : "transfer",
    e.category === "Alimentación"
      ? "🍴"
      : e.category === "Comisión"
        ? "🧾"
        : e.type === "Transferencia"
          ? "⇄"
          : e.type === "Ingreso"
            ? "↙"
            : "↗",
  );
}
// Construye una tarjeta de resumen con importe y detalle.
function summary(label, value, detail) {
  return (
    '<section class="panel"><small>' +
    esc(label) +
    '</small><span class="big">' +
    esc(value) +
    "</span><small>" +
    esc(detail) +
    "</small></section>"
  );
}
const periodInput = () =>
  '<input type="month" id="period" aria-label="Mes" value="' +
  esc(period) +
  '">';
// Actualiza la pantalla activa, sus controles y los reportes visibles.
function render() {
  const book = b();
  $("books").innerHTML =
    options(
      state.books.map((x) => [x.id, x.name]),
      state.active,
    ) + '<option value="+">＋ Nuevo libro</option>';
  $("nav").innerHTML = Object.entries(tabs)
    .map(
      ([k, i]) =>
        '<button class="' +
        (view === k ? "on" : "") +
        '" data-action="tab" data-id="' +
        k +
        '"><i>' +
        i +
        "</i>" +
        k +
        "</button>",
    )
    .join("");
  const rows = dated(),
    inc = sum(rows, "Ingreso"),
    exp = sum(rows, "Gasto");
  let html = "<h1>" + view + "</h1>";
  if (view === "Movimientos") {
    html =
      '<div class="page-title">' +
      html +
      periodInput() +
      "</div>" +
      '<section class="panel balance"><small>Balance del período</small><strong class="big">' +
      esc(money(inc - exp)) +
      '</strong><div class="splits"><span>↙ Ingresos<b>' +
      esc(money(inc)) +
      "</b></span><span>↗ Gastos<b>" +
      esc(money(exp)) +
      "</b></span></div></section>" +
      '<div class="quick">' +
      ["Gasto", "Ingreso", "Transferencia"]
        .map(
          (type, i) =>
            '<button type="button" data-action="quick" data-id="' +
            type +
            '"><i aria-hidden="true">' +
            ["↗", "↙", "⇄"][i] +
            "</i>" +
            type +
            "</button>",
        )
        .join("") +
      "</div>" +
      '<h2>Actividad</h2><input type="search" id="query" aria-label="Buscar movimiento" value="' +
      esc(query) +
      '" placeholder="Buscar movimiento"><div id="entries"></div>';
  } else if (view === "Cuentas") {
    const totals = position(book);
    html +=
      summary(
        "Patrimonio neto",
        money(totals.net),
        "Activos " + money(totals.assets) + " · Deudas " + money(totals.debt),
      ) +
      '<div class="line"><h2>Cuentas del libro</h2>' +
      action("account", "＋ Cuenta", "primary") +
      "</div>" +
      book.accounts
        .map((a) =>
          row(
            "account",
            a.id,
            a.name,
            a.kind + " · " + a.currency,
            money(balance(book, a), a.currency),
            "account",
            a.kind === "Por pagar"
              ? "↗"
              : a.kind === "Por cobrar"
                ? "↙"
                : "💳",
          ),
        )
        .join("");
  } else if (view === "Reportes") {
    html +=
      '<div class="filters">' +
      periodInput() +
      '<select id="group">' +
      options(["Categoría", "Cuenta", "Miembro", "Etiqueta"], group) +
      "</select></div>" +
      summary("Gastos del período", money(exp), "Ingresos " + money(inc)) +
      '<div class="filters">' +
      input("from", "Desde", from, "date", false) +
      input("until", "Hasta", until, "date", false) +
      "</div>" +
      select(
        "filter",
        "Cuenta",
        [["", "Todas"], ...accountList()],
        filterAccount,
      );
    for (const type of ["Gasto", "Ingreso"]) {
      const totals = new Map();
      for (const e of rows.filter((x) => x.type === type)) {
        const key =
          group === "Cuenta"
            ? account(e.account).name
            : group === "Miembro"
              ? e.member
              : group === "Etiqueta"
                ? e.tag || "Sin etiqueta"
                : e.category;
        totals.set(key, (totals.get(key) || 0) + e.value * e.rate);
      }
      html +=
        "<h3>" +
        type +
        " por " +
        group.toLowerCase() +
        "</h3>" +
        [...totals]
          .sort((x, y) => y[1] - x[1])
          .map(
            ([k, n]) =>
              '<div class="line"><span>' +
              esc(k) +
              "</span><b>" +
              money(n) +
              '</b></div><div class="bar"><b style="width:' +
              (100 * n) / (type === "Ingreso" ? inc : exp) +
              '%"></b></div>',
          )
          .join("");
    }
    const dates = new Set(rows.map((e) => e.date));
    const start =
      from || (period ? period + "-01" : [...dates].sort()[0] || day());
    dates.add(start);
    const trendDates = [...dates].sort();
    html +=
      "<h3>Evolución del patrimonio</h3>" +
      '<canvas id="trend" aria-label="Patrimonio por fecha"></canvas>' +
      trendDates
        .sort()
        .map(
          (d) =>
            '<div class="row">' +
            esc(d) +
            "<b>" +
            money(worth(d)) +
            "</b></div>",
        )
        .join("");
  } else {
    html +=
      '<div class="grid">' +
      [
        "Libros",
        "Presupuestos",
        "Metas",
        "Recurrencias",
        "Categorías",
        "Miembros",
        "Etiquetas",
        "Recordatorios",
        "Proyección",
        "Archivos",
      ]
        .map(
          (x) =>
            '<button type="button" class="tile" data-action="menu" data-id="' +
            x +
            '"><i aria-hidden="true">' +
            menuIcons[x] +
            "</i>" +
            x +
            "</button>",
        )
        .join("") +
      "</div>";
  }
  $("main").innerHTML = html;
  if (view === "Movimientos") {
    listEntries();
    $("query").oninput = (e) => {
      query = e.target.value;
      listEntries();
    };
  }
  if ($("period"))
    $("period").onchange = (e) => {
      period = e.target.value;
      render();
    };
  if ($("trend")) {
    const dates = [
      ...$("trend").parentElement.querySelectorAll("#trend ~ .row"),
    ].map((node) => node.firstChild.textContent);
    const canvas = $("trend");
    canvas.width = 640;
    canvas.height = 150;
    const ctx = canvas.getContext("2d");
    const values = dates.map(worth);
    const low = Math.min(...values),
      high = Math.max(...values);
    ctx.strokeStyle = "#7441d6";
    ctx.lineWidth = 4;
    ctx.beginPath();
    values.forEach((v, i) => {
      const x = 8 + (622 * i) / Math.max(1, values.length - 1);
      const y = high === low ? 76 : 138 - (124 * (v - low)) / (high - low);
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
      if (values.length === 1) ctx.lineTo(x + 5, y);
    });
    ctx.stroke();
  }
  if ($("group")) {
    $("group").onchange = (e) => {
      group = e.target.value;
      render();
    };
    for (const k of ["from", "until", "filter"])
      $("f-" + k).onchange = (e) => {
        if (k === "from") from = e.target.value;
        if (k === "until") until = e.target.value;
        if (k === "filter") filterAccount = e.target.value;
        render();
      };
  }
}
// Filtra y presenta los movimientos del período seleccionado.
function listEntries() {
  const list = dated()
    .filter((e) =>
      [
        e.type,
        e.category,
        e.tag,
        e.note,
        e.member,
        account(e.account).name,
        account(e.to)?.name,
      ]
        .join(" ")
        .toLowerCase()
        .includes(query.toLowerCase()),
    )
    .reverse()
    .sort((a, b) => b.date.localeCompare(a.date));
  $("entries").innerHTML =
    list.map(entryRow).join("") ||
    '<p class="empty">Sin movimientos en este período.</p>';
}
// Cambia el libro activo y actualiza la vista.
function switchBook(id) {
  mutate(() => {
    state.active = id;
  });
  query = "";
  filterAccount = "";
  from = "";
  until = "";
  period = fmtMonth();
  render();
}
$("books").onchange = (e) => {
  if (e.target.value === "+") {
    e.target.value = b().id;
    bookForm();
  } else switchBook(e.target.value);
};
// Solicita los datos para crear un libro.
function bookForm() {
  openForm(
    "Nuevo libro",
    input("name", "Nombre") + currencyField("Moneda base", "CRC"),
    (v) => {
      const base = currency(v.currency),
        name = textName(v.name);
      const book = makeBook(name, base);
      mutate(() => {
        state.books.push(book);
        state.active = book.id;
      });
      filterAccount = "";
      view = "Cuentas";
    },
  );
}
// Valida y normaliza un nombre ingresado.
function textName(s) {
  if (!s.trim()) throw Error("Escribí un nombre.");
  return s.trim();
}
// Valida y normaliza el código de moneda.
function currency(s) {
  s = s.trim().toUpperCase();
  if (!/^[A-Z]{3}$/.test(s)) throw Error("Usá un código de tres letras.");
  money(0, s);
  return s;
}
// Abre el formulario para crear o editar una cuenta.
function accountForm(id) {
  const a = account(id) || {
    name: "",
    currency: b().base,
    initial: 0,
    rate: 1,
  };
  openForm(
    id ? "Editar cuenta" : "Nueva cuenta",
    input("name", "Nombre", a.name) +
      select(
        "kind",
        "Tipo",
        [
          "Efectivo",
          "Banco",
          "Crédito",
          "Virtual",
          "Inversión",
          "Por cobrar",
          "Por pagar",
        ],
        a.kind,
      ) +
      input("initial", "Saldo inicial", a.initial) +
      fold(
        "Moneda y patrimonio",
        currencyField("Moneda", a.currency) +
          input("rate", "Valor de una unidad en " + b().base, a.rate) +
          select(
            "include",
            "Incluir en patrimonio",
            ["Sí", "No"],
            a.included === false ? "No" : "Sí",
          ),
        a.currency !== b().base || a.included === false,
      ),
    (v) => {
      const code = currency(v.currency),
        rate = code === b().base ? 1 : Number(v.rate);
      if (!Number.isFinite(rate) || rate <= 0)
        throw Error("Tipo de cambio inválido.");
      if (
        id &&
        code !== a.currency &&
        (b().entries.some((e) => e.account === id || e.to === id) ||
          b().goals.some((g) => g.account === id))
      )
        throw Error(
          "La cuenta ya tiene actividad. Creá otra para la nueva moneda.",
        );
      const item = {
        id: id || uid(),
        name: textName(v.name),
        currency: code,
        rate,
        initial:
          !id && v.kind === "Por pagar"
            ? -Math.abs(amount(v.initial))
            : amount(v.initial),
        opened: a.opened || day(),
        kind: v.kind,
        included: v.include === "Sí",
      };
      if (b().accounts.some((acc) => acc.id !== id && acc.name === item.name))
        throw Error("Ya hay una cuenta con ese nombre.");
      mutate(() => {
        if (id) Object.assign(a, item);
        else b().accounts.push(item);
        for (const peer of b().accounts)
          if (peer.currency === code) peer.rate = rate;
      });
    },
    "Guardar",
    id && ["Por pagar", "Por cobrar"].includes(a.kind)
      ? action(
          "settle",
          a.kind === "Por pagar" ? "Pagar deuda" : "Registrar cobro",
          "sub",
          id,
        )
      : "",
  );
  function initialLabel() {
    $("f-initial").previousElementSibling.textContent =
      !id && $("f-kind").value === "Por pagar"
        ? "Deuda inicial"
        : !id && $("f-kind").value === "Por cobrar"
          ? "Pendiente de cobro"
          : "Saldo inicial";
  }
  $("f-kind").onchange = initialLabel;
  initialLabel();
}
// Prepara una imagen de comprobante para guardarla en el movimiento.
async function photoData(file) {
  if (!file?.size) return "";
  if (!file.type.startsWith("image/")) throw Error("Elegí una imagen.");
  const bitmap = await createImageBitmap(file);
  const factor = Math.min(1, 900 / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(1, bitmap.width * factor);
  canvas.height = Math.max(1, bitmap.height * factor);
  canvas.getContext("2d").drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  bitmap.close();
  return canvas.toDataURL("image/jpeg", 0.65);
}
// Construye y guarda ingresos, gastos, transferencias o recurrencias.
function entryForm(id = "", mode = "", preset = "Gasto", settlement = null) {
  if (!b().accounts.length) {
    accountForm();
    return;
  }
  const old = b().entries.find((e) => e.id === id),
    goal = b().goals.find((g) => g.id === mode);
  const e = old || {
    type: goal ? "Transferencia" : preset,
    date: day(),
    account: settlement?.from,
    to: settlement?.to || goal?.account,
  };
  const types =
    old || goal || settlement
      ? [e.type]
      : ["Gasto", "Ingreso", "Transferencia"];
  const form =
    choices("type", types, e.type, "type-tabs", "Movimiento") +
    '<section id="category"></section>' +
    '<div id="account-route" class="field-pair"><div>' +
    select("account", "Cuenta", accountList(), e.account) +
    '</div><div id="dest">' +
    select("to", "Hacia", accountList(), e.to || b().accounts[1]?.id) +
    '</div><div id="entry-date"></div></div>' +
    '<div id="transfer-options">' +
    fold(
      "Añadir comisión",
      input("fee", "Importe de la comisión", "", "text", false) +
        select(
          "feeCategory",
          "Categoría del cargo",
          b().categories,
          "Comisión",
        ),
    ) +
    '</div><div id="transfer-date"></div>' +
    (mode === "schedule"
      ? select("cycle", "Repetir", ["Diaria", "Semanal", "Mensual"], "Mensual")
      : "") +
    fold(
      "Miembro y etiqueta",
      select("member", "Miembro", b().members, e.member) +
        input("tag", "Etiqueta", e.tag, "text", false) +
        '<datalist id="taglist">' +
        options(b().tags) +
        "</datalist>",
      Boolean(e.tag || (e.member && e.member !== b().members[0])),
    ) +
    (mode === "schedule"
      ? ""
      : fold(
          "Comprobante",
          field(
            "photo",
            "Comprobante",
            '<input id="f-photo" type="file" name="photo" accept="image/*">',
          ) +
            (e.photo
              ? '<img alt="Comprobante" class="receipt" src="' +
                esc(e.photo) +
                '">'
              : ""),
          Boolean(e.photo),
        ));
  openForm(
    settlement
      ? settlement.title
      : goal
        ? "Aportar a " + goal.name
        : mode === "schedule"
          ? "Nueva recurrencia"
          : old
            ? "Editar movimiento"
            : "Registrar movimiento",
    form,
    async (v) => {
      v.photo = (await photoData(v.photo)) || e.photo || "";
      if (goal) {
        v.to = goal.account;
        v.goal = goal.id;
      } else v.goal = e.goal || "";
      mutate(() => {
        if (v.tag && !b().tags.includes(v.tag)) b().tags.push(v.tag);
        if (mode === "schedule") {
          const sample = structuredClone(b());
          saveEntry(sample, v);
          b().schedules.push({
            id: uid(),
            data: v,
            next: v.date,
            anchor: Number(v.date.slice(-2)),
            cycle: v.cycle,
          });
          postDue(b());
        } else saveEntry(b(), v, id);
      });
    },
    "Guardar",
    old ? action("deleteEntry", "Eliminar", "sub danger", id) : "",
  );
  if (goal) {
    $("f-to").disabled = true;
    const source = b().accounts.find((a) => a.id !== goal.account);
    if (source) $("f-account").value = source.id;
  }
  $("f-tag").setAttribute("list", "taglist");
  setupEntryControls(e, old, goal);
  if (settlement) {
    const fixed = settlement.pay ? $("f-to") : $("f-account");
    const other = settlement.pay ? $("f-account") : $("f-to");
    for (const opt of fixed.options) opt.disabled = opt.value !== fixed.value;
    for (const opt of other.options) opt.disabled = opt.value === fixed.value;
  }
}
// Prepara una transferencia para pagar o cobrar una cuenta de préstamo.
function settle(id) {
  const loan = account(id);
  const other =
    b().accounts.find(
      (a) => a.id !== id && ["Banco", "Efectivo"].includes(a.kind),
    ) || b().accounts.find((a) => a.id !== id);
  if (!other) {
    $("error").textContent =
      "Creá otra cuenta para registrar la contrapartida.";
    return;
  }
  const pay = loan.kind === "Por pagar";
  entryForm("", "", "Transferencia", {
    pay,
    title: pay ? "Pagar deuda" : "Registrar cobro",
    from: pay ? other.id : id,
    to: pay ? id : other.id,
  });
}
// Solicita confirmación y elimina el movimiento seleccionado.
function eraseEntry(id) {
  openForm(
    "Eliminar movimiento",
    "<p>Se recalcularán los saldos de las cuentas del libro.</p>",
    () =>
      mutate(() => {
        b().entries = b().entries.filter((e) => e.id !== id);
      }),
    "Eliminar",
  );
}
// Presenta las opciones y registros de la sección Organizar.
function manage(name) {
  activeMenu = name;
  if (name === "Recordatorios") {
    reminderMenu();
    return;
  }
  if (name === "Proyección") {
    projection();
    return;
  }
  const book = b();
  let html = "",
    add = "";
  if (name === "Libros") {
    html = state.books
      .map((x) => row("switchBook", x.id, x.name, x.base))
      .join("");
    add = action("book", "Nuevo libro", "primary");
  } else if (name === "Archivos") {
    html =
      action("csvPreview", "Vista previa y exportación CSV", "tile") +
      action("csvTemplate", "Guardar plantilla CSV", "tile") +
      action("importCsv", "Importar CSV", "tile") +
      action("backup", "Guardar copia de todos los libros", "tile") +
      action("restore", "Restaurar copia", "tile") +
      (window.Archivos
        ? action(
            "lock",
            "Configurar bloqueo del dispositivo para esta app",
            "tile",
          )
        : "");
  } else if (name === "Presupuestos") {
    html = book.budgets
      .map((p) => {
        const window = budgetWindow(p, day());
        const matches = (e) =>
          !p.category ||
          (p.match === "Excluir"
            ? p.category !== e.category
            : p.category === e.category);
        const carried =
          p.carry === "Sí"
            ? window.previous * p.limit -
              sum(
                book.entries.filter(
                  (e) =>
                    e.date >= p.start && e.date < window.start && matches(e),
                ),
                "Gasto",
              )
            : 0;
        const available = p.limit + carried;
        const spent = sum(
          book.entries.filter(
            (e) => e.date >= window.start && e.date <= window.end && matches(e),
          ),
          "Gasto",
        );
        return row(
          "budget",
          p.id,
          p.name,
          window.start + " · Disponible " + money(available - spent),
          money(spent) + " / " + money(available),
        );
      })
      .join("");
    add = action("budget", "Nuevo presupuesto", "primary");
  } else if (name === "Metas") {
    html = book.goals
      .map((g) =>
        row(
          "goalDeposit",
          g.id,
          g.name,
          goalSummary(g),
          money(
            book.entries
              .filter((e) => e.goal === g.id)
              .reduce((n, e) => n + e.received, 0),
            account(g.account).currency,
          ),
        ),
      )
      .join("");
    add = action("goal", "Nueva meta", "primary");
  } else if (name === "Recurrencias") {
    html = book.schedules
      .map((s) =>
        row(
          "stopSchedule",
          s.id,
          s.data.type +
            " · " +
            money(amount(s.data.value), account(s.data.account).currency),
          s.cycle + " · próxima " + s.next,
          "Detener",
        ),
      )
      .join("");
    add = action("schedule", "Nueva recurrencia", "primary");
  } else {
    const key = {
      Categorías: "categories",
      Miembros: "members",
      Etiquetas: "tags",
    }[name];
    html = book[key]
      .map((s) => '<div class="row">' + esc(s) + "</div>")
      .join("");
    add = action("name", "Agregar", "primary", key);
  }
  openForm(
    name,
    html || '<p class="empty">Todavía no hay registros.</p>',
    null,
    "",
    add,
  );
}
// Edita los límites, fechas y filtros de un presupuesto.
function budgetForm(id) {
  const p = b().budgets.find((x) => x.id === id) || {},
    m = day().slice(0, 7);
  openForm(
    "Presupuesto",
    input("name", "Nombre", p.name) +
      input("limit", "Límite en " + b().base, p.limit) +
      pair(
        input("start", "Desde", p.start || m + "-01", "date"),
        input(
          "end",
          "Hasta",
          p.end ||
            day(
              new Date(new Date().getFullYear(), new Date().getMonth() + 1, 0),
            ),
          "date",
        ),
      ) +
      fold(
        "Categoría y filtro",
        select(
          "category",
          "Categoría",
          [["", "Todos los gastos"], ...b().categories],
          p.category,
        ) +
          select(
            "match",
            "Filtro de categoría",
            ["Incluir", "Excluir"],
            p.match,
          ),
        Boolean(p.category),
      ) +
      fold(
        "Repetición y saldo acumulado",
        select(
          "repeat",
          "Período",
          ["Fechas fijas", "Mensual", "Semanal"],
          p.repeat,
        ) +
          select(
            "carry",
            "Acumular sobrantes o excesos entre períodos",
            ["No", "Sí"],
            p.carry,
          ),
        Boolean(p.repeat && p.repeat !== "Fechas fijas"),
      ),
    (v) => {
      const limit = amount(v.limit);
      if (limit <= 0 || v.end < v.start)
        throw Error("Revisá el límite y las fechas.");
      mutate(() => {
        const item = { ...v, id: id || uid(), limit };
        if (id) Object.assign(p, item);
        else b().budgets.push(item);
      });
      manage("Presupuestos");
    },
  );
}
// Solicita los datos de una meta de ahorro.
function goalForm() {
  if (!b().accounts.length) {
    accountForm();
    return;
  }
  openForm(
    "Meta de ahorro",
    input("name", "Nombre") +
      input("limit", "Objetivo en moneda de destino") +
      select("account", "Cuenta de destino", accountList()) +
      pair(
        input("end", "Fecha objetivo", day(), "date"),
        select("plan", "Plan", ["Libre", "Semanal", "52 semanas"]),
      ),
    (v) => {
      const limit = amount(v.limit);
      if (limit <= 0) throw Error("Ingresá un objetivo positivo.");
      mutate(() => b().goals.push({ ...v, id: uid(), limit }));
      manage("Metas");
    },
  );
}
const csvKeys = [
  "date",
  "type",
  "account",
  "to",
  "value",
  "category",
  "member",
  "tag",
  "note",
];
// Envía un archivo generado al selector de guardado de Android.
function fileOut(name, data) {
  if (window.Archivos) {
    Archivos.guardar(name, data);
    return;
  }
  const url = URL.createObjectURL(new Blob([data]));
  const link = document.createElement("a");
  link.href = url;
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 2000);
}
// Serializa los movimientos seleccionados al formato CSV propio.
function exportCsv(selected = dated()) {
  const data = selected.map((e) => ({
    ...e,
    account: account(e.account).name,
    to: account(e.to)?.name || "",
  }));
  const rows = [csvKeys, ...data.map((e) => csvKeys.map((k) => e[k]))];
  fileOut(
    "movimientos.csv",
    rows
      .map((r) =>
        r
          .map((x) => '"' + String(x ?? "").replaceAll('"', '""') + '"')
          .join(","),
      )
      .join("\r\n"),
  );
}
// Solicita y valida un CSV o una copia antes de incorporarlos.
function importForm(isBackup) {
  openForm(
    isBackup ? "Restaurar libros" : "Importar movimientos",
    field(
      "file",
      "Archivo",
      '<input id="f-file" required type="file" name="file">',
    ) +
      '<p class="hint">' +
      (isBackup
        ? "La copia reemplazará todos los libros locales."
        : "Usá el formato exportado por Saldo Local. Las cuentas deben existir en este libro.") +
      "</p>",
    async (v) => {
      const src = await v.file.text();
      if (isBackup) {
        const copy = validateBackup(JSON.parse(src));
        const previousReminders = state.books.flatMap((x) => x.reminders || []);
        if (
          copy.version !== 1 ||
          !Array.isArray(copy.books) ||
          !copy.books.length ||
          !copy.books.some((x) => x.id === copy.active)
        )
          throw Error("Copia inválida.");
        for (const x of copy.books) {
          if (
            ![
              "accounts",
              "entries",
              "members",
              "categories",
              "tags",
              "budgets",
              "goals",
              "schedules",
            ].every((k) => Array.isArray(x[k]))
          )
            throw Error("Libro incompleto.");
          currency(x.base);
          for (const e of x.entries)
            if (
              !x.accounts.some((a) => a.id === e.account) ||
              (e.to && !x.accounts.some((a) => a.id === e.to))
            )
              throw Error("Cuenta ausente.");
        }
        mutate(() => {
          state = { books: copy.books, active: copy.active };
        });
        if (window.Archivos) {
          for (const r of previousReminders)
            Archivos.aviso(r.id, "", 0, 0, false);
          for (const book of state.books)
            for (const r of book.reminders) scheduleAlarm(r);
        }
        filterAccount = "";
        view = "Movimientos";
      } else {
        const [head, ...lines] = parseCsv(src);
        if (!head || head.join(",") !== csvKeys.join(","))
          throw Error("Encabezado CSV inválido.");
        const rows = lines
          .filter((r) => r.length > 1)
          .map((r) => Object.fromEntries(head.map((k, i) => [k, r[i] || ""])));
        const work = () => {
          for (const v of rows) {
            const lookup = (n) => b().accounts.find((a) => a.name === n)?.id;
            saveEntry(b(), {
              ...v,
              account: lookup(v.account),
              to: lookup(v.to),
            });
          }
        };
        const sample = JSON.stringify(state);
        try {
          work();
        } finally {
          state = JSON.parse(sample);
        }
        openForm(
          "Confirmar importación",
          "<p>" +
            rows.length +
            " movimientos en " +
            esc(b().name) +
            "</p>" +
            rows
              .slice(0, 8)
              .map(
                (r) =>
                  '<div class="row">' +
                  esc(r.date + " · " + r.category + " · " + r.value) +
                  "</div>",
              )
              .join(""),
          () => mutate(work),
          "Importar",
        );
      }
    },
  );
}
const commands = {
  settle,
  quick: (type) => entryForm("", "", type),
  lock: () => Archivos.configurarBloqueo(),
  csvPreview: previewCsv,
  csvTemplate: () => fileOut("plantilla.csv", csvKeys.join(",") + "\n"),
  reminder: reminderForm,
  removeReminder: removeReminder,
  tab: (id) => {
    view = id;
    render();
  },
  menu: manage,
  book: bookForm,
  switchBook: (id) => {
    closeModal();
    switchBook(id);
  },
  account: accountForm,
  entry: entryForm,
  deleteEntry: eraseEntry,
  budget: budgetForm,
  goal: goalForm,
  goalDeposit: (id) => entryForm("", id),
  schedule: () => entryForm("", "schedule"),
  stopSchedule: (id) =>
    openForm(
      "Detener recurrencia",
      "<p>Los movimientos ya registrados se conservan.</p>",
      () => {
        mutate(
          () => (b().schedules = b().schedules.filter((s) => s.id !== id)),
        );
        manage("Recurrencias");
      },
      "Detener",
    ),
  name: (key) =>
    openForm("Agregar a " + activeMenu, input("name", "Nombre"), (v) => {
      const s = textName(v.name);
      if (b()[key].includes(s)) throw Error("Ya existe.");
      mutate(() => b()[key].push(s));
      manage(activeMenu);
    }),
  csv: exportCsv,
  backup: () =>
    fileOut("saldo-local.json", JSON.stringify({ version: 1, ...state })),
  restore: () => importForm(true),
  importCsv: () => importForm(false),
};
document.addEventListener("click", (e) => {
  const el = e.target.closest("[data-action]");
  if (el) commands[el.dataset.action](el.dataset.id);
});
window.volver = () => {
  if (modal.open) {
    closeModal();
    return true;
  }
  if (view !== "Movimientos") {
    view = "Movimientos";
    render();
    return true;
  }
  return false;
};
// Actualiza los datos y la pantalla de la aplicación.
function refresh() {
  mutate(() => {
    for (const book of state.books) {
      postDue(book);
      book.reminders ??= [];
      for (const a of book.accounts)
        a.opened ??=
          book.entries
            .filter((e) => e.account === a.id || e.to === a.id)
            .map((e) => e.date)
            .sort()[0] || day();
    }
  });
  render();
}
document.addEventListener("visibilitychange", () => {
  if (!document.hidden) refresh();
});
refresh();
