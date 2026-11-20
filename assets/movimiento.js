"use strict";
const categoryIcons = new Map(
  Object.entries({
    Alimentación: "🍲",
    Transporte: "🚌",
    Hogar: "🏡",
    Salario: "💼",
    Comisión: "🧾",
    Otros: "🗂️",
    Salud: "🩺",
    Educación: "📚",
    Ahorro: "🪙",
    Viajes: "🧳",
    Ropa: "👕",
  }),
);
// Construye opciones seleccionables para tipos y categorías de movimientos.
function choices(name, values, selected, style, label) {
  return (
    '<div role="group" aria-label="' +
    esc(label) +
    '" class="' +
    style +
    '">' +
    values
      .map(
        (value) =>
          '<label><input type="radio" name="' +
          name +
          '" value="' +
          esc(value) +
          '" ' +
          (value === selected ? "checked" : "") +
          "><span>" +
          (name === "category"
            ? '<i aria-hidden="true">' +
              (categoryIcons.get(value) || "🏷️") +
              "</i>"
            : "") +
          esc(value) +
          "</span></label>",
      )
      .join("") +
    "</div>"
  );
}
// Conecta pestañas, cuentas y calculadora del formulario de movimientos.
function setupEntryControls(entry, old, goal) {
  const tabs = document.querySelector(".type-tabs");
  const chosen = {};
  if (old) chosen[old.type] = old.category;
  const date = document.createElement("div");
  date.innerHTML = input("date", "Fecha", entry.date, "date");
  const panel = document.createElement("section");
  panel.id = "entry-calculator";
  panel.innerHTML =
    '<div class="calc-note"><input id="f-note" aria-label="Nota" name="note" placeholder="Añadir una nota…" value="' +
    esc(entry.note || "") +
    '"></div>' +
    '<div class="amount-line"><label for="f-value">Importe <small id="value-currency"></small></label><input id="f-value" name="value" inputmode="none" placeholder="0" autocomplete="off" value="' +
    esc(entry.value ?? "") +
    '"><output id="calc-result" aria-live="polite"></output></div>' +
    '<div class="keypad">' +
    [
      "7",
      "8",
      "9",
      "÷",
      "4",
      "5",
      "6",
      "×",
      "1",
      "2",
      "3",
      "−",
      ",",
      "0",
      "⌫",
      "+",
    ]
      .map(
        (k) =>
          '<button type="button" data-key="' +
          k +
          '"' +
          (k === "⌫" ? ' aria-label="Borrar un carácter"' : "") +
          ">" +
          k +
          "</button>",
      )
      .join("") +
    "</div>";
  $("fields").after(panel);
  const val = $("f-value");
  let replace = Boolean(old);
  function preview() {
    let result = "";
    const route = $("route-preview");
    if (route) route.textContent = "";
    if (route && !$("dest").hidden && val.value) {
      try {
        const sent = amount(val.value);
        const from = account($("f-account").value),
          to = account($("f-to").value);
        if (sent > 0 && from && to && from !== to) {
          const srcRate = old?.account === from.id ? old.rate : from.rate;
          const dstRate = old?.to === to.id ? old.destRate : to.rate;
          route.textContent =
            money(sent, from.currency) +
            " → " +
            money(round((sent * srcRate) / dstRate), to.currency);
        }
      } catch {
        /* Se actualiza al completar el importe. */
      }
    }
    if (/[+*/-]/.test(val.value.slice(1))) {
      try {
        result =
          "= " +
          money(amount(val.value), account($("f-account").value).currency);
      } catch {
        /* La operación puede estar a medio escribir. */
      }
    }
    $("calc-result").textContent = result;
  }
  val.oninput = () => {
    replace = false;
    preview();
  };
  panel.onclick = (event) => {
    const key = event.target.closest("[data-key]")?.dataset.key;
    if (!key) return;
    const digit = { "×": "*", "÷": "/", "−": "-" }[key] || key;
    if (replace && !["+", "-", "*", "/", "⌫"].includes(digit)) val.value = "";
    replace = false;
    if (digit === "⌫") val.value = val.value.slice(0, -1);
    else if (
      digit === "," &&
      !val.value
        .split(/[+*/-]/)
        .pop()
        .match(/[.,]/)
    )
      val.value += /[0-9]$/.test(val.value) ? "," : "0,";
    else if (digit !== ",") val.value += digit;
    preview();
  };
  function updateAccount() {
    $("value-currency").textContent =
      account($("f-account").value)?.currency || "";
    preview();
  }
  function show() {
    const type = tabs.querySelector(":checked").value;
    const transfer = type === "Transferencia";
    modal.dataset.movement = type;
    $("dest").hidden = $("transfer-options").hidden = !transfer;
    $("category").hidden = transfer;
    $("f-fee").disabled = !transfer;
    $("f-account").previousElementSibling.textContent = transfer
      ? "Desde"
      : "Cuenta";
    $("entry-date").hidden = transfer;
    (transfer ? $("transfer-date") : $("entry-date")).append(date);
    if (!transfer) {
      const known = b().categories;
      const recent = b()
        .entries.filter((e) => e.type === type)
        .slice()
        .reverse()
        .map((e) => e.category);
      const common =
        type === "Ingreso"
          ? [
              "Salario",
              "Otros",
              ...known.filter(
                (c) =>
                  !["Alimentación", "Transporte", "Hogar", "Comisión"].includes(
                    c,
                  ),
              ),
            ]
          : known.filter((c) => c !== "Salario");
      const categories = [
        ...new Set([...recent, ...common, chosen[type]].filter(Boolean)),
      ];
      const selected = chosen[type] || categories[0];
      $("category").innerHTML =
        '<div class="category-label">Categoría</div>' +
        choices(
          "category",
          categories,
          selected,
          "category-picks",
          "Categoría",
        );
      $("category").onchange = (event) => {
        chosen[type] = event.target.value;
      };
    }
    updateAccount();
  }
  tabs.onchange = show;
  const routePreview = document.createElement("div");
  routePreview.id = "route-preview";
  $("account-route").after(routePreview);
  $("f-to").onchange = preview;
  $("f-account").onchange = () => {
    if (!goal && $("f-to").value === $("f-account").value) {
      const next = b().accounts.find((a) => a.id !== $("f-account").value);
      if (next) $("f-to").value = next.id;
    }
    updateAccount();
  };
  show();
}
