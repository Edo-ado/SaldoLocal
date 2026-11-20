// Obtiene el período de presupuesto vigente y el número de períodos anteriores.
function budgetWindow(plan, today) {
  if (!["Semanal", "Mensual"].includes(plan.repeat))
    return { start: plan.start, end: plan.end, previous: 0 };
  const anchor = Number(plan.start.slice(-2));
  let start = plan.start,
    previous = 0,
    next = advance(start, plan.repeat, anchor);
  while (next <= today) {
    start = next;
    previous++;
    next = advance(start, plan.repeat, anchor);
  }
  const end = new Date(next + "T12:00:00");
  end.setDate(end.getDate() - 1);
  return { start, end: day(end), previous };
}
