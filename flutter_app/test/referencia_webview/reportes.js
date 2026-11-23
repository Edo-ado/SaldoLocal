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
